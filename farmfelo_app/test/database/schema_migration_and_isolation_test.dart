import 'dart:convert';
import 'dart:io';

import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/database/schema_ddl.dart';
import 'package:farmfelo/core/database/secure_key_vault.dart';
import 'package:farmfelo/core/database/seed_data.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/features/animals/animal_repository.dart';
import 'package:farmfelo/features/farms/farm_repository.dart';
import 'package:farmfelo/features/identity/identity_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('farmfelo_db_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('verifies ALL 112 concrete tables + FTS5 = 113 schema objects, raw ciphertext & wrong-key rejection', () async {
    expect(kAuthoritativeConcreteTables.length, 112, reason: 'Reconciled inventory must list exactly 112 concrete tables');

    final dbPath = p.join(tempDir.path, 'full_schema.sqlite');
    final vault = InMemoryKeyVault(initialDbKey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa');
    final db = await FarmFeloDatabase.open(dbPath: dbPath, vault: vault);

    try {
      FoundationSeedService.seedReferenceData(db);
      final health = db.runIntegrityCheck(persistRecord: true);
      expect(health.isHealthy, isTrue, reason: health.details);
      expect(health.tableCount, 112, reason: 'SQLite database must contain all 112 concrete tables');
      expect(health.hasFts5, isTrue, reason: 'knowledge_search_fts FTS5 virtual table must exist');
      expect(health.schemaVersion, kCurrentSchemaVersion);

      // Assert every single named table in AUTHORITATIVE_TABLE_INVENTORY.md exists!
      final existing = db
          .select("SELECT name FROM sqlite_master WHERE type='table';")
          .map((r) => r['name'] as String)
          .toSet();
      for (final tableName in kAuthoritativeConcreteTables) {
        expect(existing.contains(tableName), isTrue, reason: 'Missing authoritative table: $tableName');
      }
      expect(existing.contains(kKnowledgeFtsTableName), isTrue);
    } finally {
      db.close();
    }

    // Verify raw file on disk is true ciphertext (no "SQLite format 3" header!)
    final raw = await File(dbPath).readAsBytes();
    expect(ascii.decode(raw.sublist(0, 16), allowInvalid: true).startsWith('SQLite format 3'), isFalse);

    // Wrong key MUST fail to open
    await expectLater(
      FarmFeloDatabase.open(
        dbPath: dbPath,
        vault: InMemoryKeyVault(initialDbKey: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'),
      ),
      throwsA(isA<DatabaseEncryptionException>()),
    );
  });

  test('executes real v1 -> v2 forward migration with automatic pre-migration snapshot & zero data loss', () async {
    final dbPath = p.join(tempDir.path, 'migrated.sqlite');
    final snapDir = p.join(tempDir.path, 'pre_mig_snaps');
    final vault = InMemoryKeyVault(initialDbKey: '111122223333444455556666777788889999aaaabbbbccccddddeeeeffff0000');

    // 1. Open explicitly at schema v1 and insert live records
    final v1Db = await FarmFeloDatabase.open(
      dbPath: dbPath,
      vault: vault,
      targetVersion: 1,
      preMigrationBackupDir: snapDir,
    );
    try {
      expect(v1Db.getSchemaVersion(), 1);
      FoundationSeedService.seedReferenceData(v1Db);
      final idRepo = IdentityRepository(v1Db);
      final user = await idRepo.createUserProfile(displayNameBn: 'করিম খামারি', role: FarmRole.farmOwner);
      v1Db.execute(
        'INSERT INTO farms (id, owner_user_id, name_bn, name_en, farm_type, is_active, created_at_utc, updated_at_utc) '
        "VALUES ('farm_v1', ?, 'পুরনো খামার v1', 'Legacy Farm v1', 'dairy', 1, '2026-01-01T00:00:00Z', '2026-01-01T00:00:00Z');",
        <Object?>[user.id],
      );
    } finally {
      v1Db.close();
    }

    // 2. Re-open at current schema v2 -> triggers automatic pre-migration snapshot + v1->v2 DDL!
    final v2Db = await FarmFeloDatabase.open(
      dbPath: dbPath,
      vault: vault,
      targetVersion: 2,
      preMigrationBackupDir: snapDir,
    );
    try {
      expect(v2Db.getSchemaVersion(), 2);
      final snaps = Directory(snapDir).listSync().whereType<File>().toList();
      expect(snaps.isNotEmpty, isTrue, reason: 'Pre-migration hot snapshot must be created automatically');

      final farmRow = v2Db.select("SELECT name_bn, registration_no FROM farms WHERE id = 'farm_v1';").first;
      expect(farmRow['name_bn'], 'পুরনো খামার v1');
      expect(farmRow['registration_no'], '');

      final health = v2Db.runIntegrityCheck();
      expect(health.isHealthy, isTrue);
    } finally {
      v2Db.close();
    }
  });

  test('enforces strict multi-farm isolation and poultry daily count reconciliation CHECK', () async {
    final db = await FarmFeloDatabase.open(
      dbPath: p.join(tempDir.path, 'isolation.sqlite'),
      vault: InMemoryKeyVault(initialDbKey: 'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210'),
    );
    try {
      FoundationSeedService.seedReferenceData(db);
      final idRepo = IdentityRepository(db);
      final farmRepo = FarmRepository(db);
      final animalRepo = AnimalRepository(db);

      final u = await idRepo.createUserProfile(displayNameBn: 'মালিক', role: FarmRole.farmOwner);
      final actor = UserContext(userId: u.id, role: FarmRole.farmOwner);

      final farmA = farmRepo.createFarm(actor: actor, nameBn: 'খামার ক', farmType: 'dairy');
      final farmB = farmRepo.createFarm(actor: actor, nameBn: 'খামার খ', farmType: 'poultry');

      animalRepo.createAnimal(
        actor: actor,
        farmId: farmA.id,
        registryKind: 'livestock',
        speciesCode: 'cattle',
        tagCode: 'A-001',
        nameBn: 'গাভী ক',
      );
      animalRepo.createAnimal(
        actor: actor,
        farmId: farmB.id,
        registryKind: 'livestock',
        speciesCode: 'goat',
        tagCode: 'B-001',
        nameBn: 'ছাগল খ',
      );

      final listA = animalRepo.listAnimals(farmId: farmA.id);
      final listB = animalRepo.listAnimals(farmId: farmB.id);
      expect(listA.length, 1);
      expect(listA.first.tagCode, 'A-001');
      expect(listB.length, 1);
      expect(listB.first.tagCode, 'B-001');

      // Poultry daily reconciliation blocks negative closing count!
      final batchId = animalRepo.createPoultryBatch(
        actor: actor,
        farmId: farmB.id,
        batchCode: 'BR-ISO-01',
        nameBn: 'ব্রয়লার ব্যাচ',
        poultryType: 'broiler',
        initialCount: 100,
      );
      expect(
        () => animalRepo.logPoultryDailyRecord(
          actor: actor,
          batchId: batchId,
          recordDate: '2026-11-22',
          mortalityCount: 105, // Impossible > 100!
        ),
        throwsA(isA<ArgumentError>()),
      );
      // Valid reconciliation succeeds and updates live count to 95
      animalRepo.logPoultryDailyRecord(
        actor: actor,
        batchId: batchId,
        recordDate: '2026-11-22',
        mortalityCount: 2,
        soldCount: 3,
        feedGrams: 12000,
        avgWeightGrams: 850,
      );
      expect(animalRepo.listPoultryBatches(farmId: farmB.id).first.currentCount, 95);
    } finally {
      db.close();
    }
  });
}
