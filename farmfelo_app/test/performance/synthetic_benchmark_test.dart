import 'dart:io';

import 'package:farmfelo/core/backup/backup_restore_service.dart';
import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/database/secure_key_vault.dart';
import 'package:farmfelo/core/database/seed_data.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:farmfelo/features/animals/animal_repository.dart';
import 'package:farmfelo/features/farms/farm_repository.dart';
import 'package:farmfelo/features/identity/identity_repository.dart';
import 'package:farmfelo/features/knowledge/knowledge_repository.dart';
import 'package:farmfelo/features/operations/operations_and_vet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Prompt 4 Section 9.6 — REAL Performance Benchmark on Production-Scale Synthetic Dataset:
/// - 600 cattle (individual animal_registry + livestock_details + weights)
/// - 50,000 poultry birds via realistic batch tracking (25 batches x 2,000 birds + daily records)
/// - 10,000 veterinary visits (clinical_visits + complaints + diagnoses)
/// - 500 offline reference documents indexed in SQLite FTS5 (`knowledge_search_fts`)
void main() {
  test('Measures ACTUAL performance on 600 cattle, 50,000 poultry birds (batched), 10,000 vet visits & 500 FTS5 references', () async {
    final tempDir = await Directory.systemTemp.createTemp('farmfelo_perf_bench_');
    final dbPath = p.join(tempDir.path, 'bench_encrypted.sqlite');
    final vault = InMemoryKeyVault(initialDbKey: 'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789');

    FarmFeloDatabase? dbHandle;
    try {
      final swOpen = Stopwatch()..start();
      final db = await FarmFeloDatabase.open(dbPath: dbPath, vault: vault);
      dbHandle = db;
      swOpen.stop();

      FoundationSeedService.seedReferenceData(db);
      final idRepo = IdentityRepository(db);
      final farmRepo = FarmRepository(db);
      final animalRepo = AnimalRepository(db);
      final opsVetRepo = OperationsAndVetRepository(db);
      final kbRepo = KnowledgeRepository(db, appDataRootDir: tempDir.path);
      final bkService = BackupRestoreService(db: db, appDataRootDir: tempDir.path);

      final ownerProfile = await idRepo.createUserProfile(displayNameBn: 'বেঞ্চমার্ক মালিক', role: FarmRole.farmOwner);
      final vetProfile = await idRepo.createUserProfile(displayNameBn: 'ডা. বেঞ্চমার্ক', role: FarmRole.veterinarian);
      final owner = UserContext(userId: ownerProfile.id, role: FarmRole.farmOwner);
      final farm = farmRepo.createFarm(actor: owner, nameBn: 'বৃহৎ বাণিজ্যিক খামার', farmType: 'mixed');
      final shedId = farmRepo.createShed(actor: owner, farmId: farm.id, code: 'SH-B1', nameBn: 'মেগা শেড', shedKind: 'mixed', capacity: 60000);

      final now = FarmFeloFormatters.nowUtcIso();
      final swSeed = Stopwatch()..start();

      // Bulk-seed inside a single encrypted WAL transaction (realistic SQLite batching)
      db.transaction(() {
        // 1. 600 Cattle
        final cowStmt = db.raw.prepare(
          'INSERT INTO animal_registry (id, farm_id, registry_kind, species_code, tag_code, name_bn, name_en, breed, sex, current_shed_id, status, current_weight_grams, created_at_utc, updated_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        );
        final ldStmt = db.raw.prepare('INSERT INTO livestock_details (animal_id, purpose, purchase_price_poisha) VALUES (?, ?, ?);');
        final wtStmt = db.raw.prepare('INSERT INTO animal_weights (id, animal_id, weight_grams, recorded_date, method, created_at_utc) VALUES (?, ?, ?, ?, ?, ?);');

        late String sampleCowId;
        for (var i = 1; i <= 600; i++) {
          final id = 'cow_b_${i.toString().padLeft(4, '0')}';
          if (i == 1) sampleCowId = id;
          cowStmt.execute(<Object?>[
            id, farm.id, 'livestock', 'cattle', 'COW-${i.toString().padLeft(4, '0')}',
            'গাভী $i', 'Cow $i', i.isEven ? 'হলস্টেইন-দেশি' : 'শাহীওয়াল', 'female',
            shedId, 'active', 380000 + (i % 90) * 1000, now, now,
          ]);
          ldStmt.execute(<Object?>[id, 'dairy', 14000000]);
          wtStmt.execute(<Object?>['wt_$id', id, 380000 + (i % 90) * 1000, '2026-11-22', 'scale', now]);
        }
        cowStmt.close();
        ldStmt.close();
        wtStmt.close();

        // 2. 50,000 Poultry birds via 25 realistic batches x 2,000 birds + 10 daily logs each
        final pbStmt = db.raw.prepare(
          'INSERT INTO poultry_batches (id, farm_id, shed_id, batch_code, name_bn, poultry_type, placement_date, initial_count, current_count, chick_unit_cost_poisha, status, created_at_utc, updated_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        );
        final pdrStmt = db.raw.prepare(
          'INSERT INTO poultry_daily_records (id, batch_id, record_date, age_days, opening_count, added_count, mortality_count, cull_count, sold_count, closing_count, feed_grams, water_ml, avg_weight_grams, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, 0, ?, 0, 0, ?, ?, 200000, ?, ?);',
        );
        for (var b = 1; b <= 25; b++) {
          final bid = 'pb_b_${b.toString().padLeft(3, '0')}';
          pbStmt.execute(<Object?>[
            bid, farm.id, shedId, 'BR-B-${b.toString().padLeft(3, '0')}',
            'ব্রয়লার ব্যাচ $b', b.isEven ? 'broiler' : 'sonali', '2026-11-01', 2000, 1980, 4800, 'active', now, now,
          ]);
          var openCnt = 2000;
          for (var d = 1; d <= 10; d++) {
            final closeCnt = openCnt - 2;
            pdrStmt.execute(<Object?>[
              'pdr_${bid}_$d', bid, '2026-11-${d.toString().padLeft(2, '0')}', d,
              openCnt, 2, closeCnt, 160000, 400 + d * 80, now,
            ]);
            openCnt = closeCnt;
          }
        }
        pbStmt.close();
        pdrStmt.close();

        // 3. 10,000 Veterinary Clinical Visits (+ client, patient, complaint, diagnosis)
        db.execute(
          'INSERT INTO clinical_clients (id, farm_id, client_type, full_name_bn, created_at_utc, updated_at_utc) VALUES (?, ?, ?, ?, ?, ?);',
          <Object?>['bench_cc_1', farm.id, 'farm_client', farm.nameBn, now, now],
        );
        db.execute(
          'INSERT INTO clinical_patients (id, client_id, animal_id, patient_code, species_label, display_name_bn, created_at_utc) VALUES (?, ?, ?, ?, ?, ?, ?);',
          <Object?>['bench_cp_1', 'bench_cc_1', sampleCowId, 'PAT-BENCH-1', 'cattle', 'গাভী ১ (COW-0001)', now],
        );
        final cvStmt = db.raw.prepare(
          'INSERT INTO clinical_visits (id, farm_id, patient_id, client_id, attending_vet_user_id, case_code, visit_date, visit_type, status, consultation_fee_poisha, created_at_utc, updated_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        );
        final ccStmt = db.raw.prepare(
          'INSERT INTO clinical_complaints (id, visit_id, chief_complaint_bn, provenance_kind, reported_by_name, created_at_utc) VALUES (?, ?, ?, ?, ?, ?);',
        );
        final cdStmt = db.raw.prepare(
          'INSERT INTO clinical_diagnoses (id, visit_id, diagnosis_type, diagnosis_name_bn, provenance_kind, authored_by_user_id, created_at_utc) VALUES (?, ?, ?, ?, ?, ?, ?);',
        );
        for (var v = 1; v <= 10000; v++) {
          final vid = 'cv_b_${v.toString().padLeft(5, '0')}';
          cvStmt.execute(<Object?>[
            vid, farm.id, 'bench_cp_1', 'bench_cc_1', vetProfile.id, 'VET-B-$v',
            '2026-11-${((v % 28) + 1).toString().padLeft(2, '0')}', 'farm_call', 'closed', 50000, now, now,
          ]);
          ccStmt.execute(<Object?>['s_$vid', vid, 'ক্ষুধামন্দা ও জ্বর পর্যবেক্ষণ #$v', 'owner_reported', 'কর্মী', now]);
          cdStmt.execute(<Object?>['a_$vid', vid, 'working', 'রুটিন ক্লিনিক্যাল মূল্যায়ন #$v', 'vet_authored', vetProfile.id, now]);
        }
        cvStmt.close();
        ccStmt.close();
        cdStmt.close();

        // 4. 500 Offline Veterinary Knowledge Reference Docs + FTS5 Indexing
        final kdStmt = db.raw.prepare(
          'INSERT INTO knowledge_documents (id, source_id, topic_code, species_code, doc_type, language_code, title_bn, title_en, summary_bn, body_text, attribution_text, trust_status, is_offline_available, created_at_utc, updated_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        );
        final ftsStmt = db.raw.prepare(
          'INSERT INTO knowledge_search_fts (doc_id, title_bn, title_en, summary_bn, body_text, tags_text) VALUES (?, ?, ?, ?, ?, ?);',
        );
        for (var k = 1; k <= 500; k++) {
          final kid = 'kdoc_b_${k.toString().padLeft(4, '0')}';
          final titleBn = 'ভেটেরিনারি অফলাইন রেফারেন্স নথি #$k — ${k % 10 == 0 ? 'খুরারোগ ও জৈব-নিরাপত্তা' : 'খামার স্বাস্থ্য নির্দেশিকা'}';
          final titleEn = 'Veterinary Offline Guide #$k — ${k % 10 == 0 ? 'FMD Biosecurity' : 'Herd Health Protocol'}';
          final body = 'বিস্তারিত অফলাইন ভেটেরিনারি তথ্যসূত্র #$k গরু, ছাগল, পোল্ট্রি ও পোষা প্রাণীর পরিচর্যার জন্য।';
          kdStmt.execute(<Object?>[kid, 'ksrc_dls', 'disease', 'cattle', 'local_pdf', 'bilingual', titleBn, titleEn, body, body, 'DLS/BLRI Reference #$k', 'approved', now, now]);
          ftsStmt.execute(<Object?>[kid, titleBn, titleEn, body, body, 'cattle health FMD খুরারোগ']);
        }
        kdStmt.close();
        ftsStmt.close();
      });
      swSeed.stop();

      // Verify exact dataset counts
      final cattleCnt = (db.select("SELECT COUNT(*) AS c FROM animal_registry WHERE species_code='cattle';").first['c'] as num).toInt();
      final poultrySum = (db.select('SELECT SUM(initial_count) AS s FROM poultry_batches;').first['s'] as num).toInt();
      final visitCnt = (db.select('SELECT COUNT(*) AS c FROM clinical_visits;').first['c'] as num).toInt();
      final kbCnt = (db.select('SELECT COUNT(*) AS c FROM knowledge_documents;').first['c'] as num).toInt();
      expect(cattleCnt, 600);
      expect(poultrySum, 50000);
      expect(visitCnt, 10000);
      expect(kbCnt, greaterThanOrEqualTo(500));

      // Benchmark 1: Livestock Paginated Query + Search
      final swLivestock = Stopwatch()..start();
      final cows = animalRepo.listAnimals(farmId: farm.id, registryKind: 'livestock', searchQuery: 'COW-04', limit: 50);
      swLivestock.stop();
      expect(cows.isNotEmpty, isTrue);

      // Benchmark 2: Poultry 50,000-bird Batch KPI Aggregation (25 batches x 10 daily logs)
      final swPoultry = Stopwatch()..start();
      final batches = animalRepo.listPoultryBatches(farmId: farm.id);
      swPoultry.stop();
      expect(batches.length, 25);

      // Benchmark 3: Vet Desk Recent 100 Visits out of 10,000 Visits
      final swVet = Stopwatch()..start();
      final recentVisits = opsVetRepo.listClinicalVisits(farmId: farm.id, limit: 100);
      swVet.stop();
      expect(recentVisits.length, 100);

      // Benchmark 4: Offline FTS5 + Bilingual Synonym Search across 500+ Docs
      final swFts = Stopwatch()..start();
      final ftsHits = kbRepo.searchDocuments(query: 'খুরারোগ', limit: 50);
      swFts.stop();
      expect(ftsHits.length, greaterThanOrEqualTo(50));

      // Benchmark 5: Full Encrypted `.farmfelo` Backup of this Production-Scale DB
      final bkFile = File(p.join(tempDir.path, 'bench_full.farmfelo'));
      final swBackup = Stopwatch()..start();
      await bkService.createEncryptedBackup(actor: owner, outputBackupFile: bkFile, password: 'BenchPassword#2026');
      swBackup.stop();
      final bkSizeKb = (await bkFile.length()) / 1024.0;
      final dbSizeKb = (await File(dbPath).length()) / 1024.0;

      // Benchmark 6: Full Verified Restore (Replace All) onto same DB
      final swRestore = Stopwatch()..start();
      await bkService.restoreFromBackup(actor: owner, backupFile: bkFile, password: 'BenchPassword#2026', strategy: RestoreStrategy.replace);
      swRestore.stop();

      final rssMb = ProcessInfo.currentRss / (1024 * 1024);

      // Print ACTUAL measured telemetry for truthful inclusion in FINAL_RELEASE_REPORT.md!
      // ignore: avoid_print
      print('''
================ FARMFELO ACTUAL PERFORMANCE BENCHMARK ================
Dataset        : $cattleCnt cattle | $poultrySum poultry birds (25 batches) | $visitCnt vet visits | $kbCnt FTS5 docs
Encrypted DB   : ${dbSizeKb.toStringAsFixed(1)} KB | .farmfelo Backup: ${bkSizeKb.toStringAsFixed(1)} KB
DB Open/Unlock : ${swOpen.elapsedMilliseconds} ms
Bulk Seed Time : ${swSeed.elapsedMilliseconds} ms
Livestock Query: ${swLivestock.elapsedMilliseconds} ms (${cows.length} hits)
Poultry KPIs   : ${swPoultry.elapsedMilliseconds} ms (25 batches / 50,000 birds)
Vet 100/10,000 : ${swVet.elapsedMilliseconds} ms
FTS5 Synonym   : ${swFts.elapsedMilliseconds} ms (${ftsHits.length} hits)
.farmfelo Bkup : ${swBackup.elapsedMilliseconds} ms (incl. VACUUM INTO + Argon2id 32MiB + AES-256-GCM)
.farmfelo Rest : ${swRestore.elapsedMilliseconds} ms (incl. Argon2id + decrypt + SHA-256 + re-encrypt + integrity_check)
Process RSS    : ${rssMb.toStringAsFixed(1)} MB
=======================================================================
''');

      // Reasonable upper-bound sanity assertions (all should easily clear!)
      expect(swLivestock.elapsedMilliseconds, lessThan(1500));
      expect(swPoultry.elapsedMilliseconds, lessThan(1500));
      expect(swVet.elapsedMilliseconds, lessThan(2000));
      expect(swFts.elapsedMilliseconds, lessThan(1500));
    } finally {
      dbHandle?.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });
}
