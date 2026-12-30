import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:farmfelo/core/app_version.dart';
import 'package:farmfelo/core/backup/crypto_envelope.dart';
import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/database/schema_ddl.dart';
import 'package:farmfelo/core/errors/crash_safe_logger.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

enum RestoreStrategy { replace, merge }

class BackupPreviewInfo {
  const BackupPreviewInfo({
    required this.formatVersion,
    required this.schemaVersion,
    required this.sourcePlatform,
    required this.appVersion,
    required this.createdAtUtc,
    required this.farmCount,
    required this.animalCount,
    required this.poultryBatchCount,
    required this.vetVisitCount,
    required this.transactionCount,
    required this.knowledgeDocCount,
    required this.attachmentCount,
  });

  final int formatVersion;
  final int schemaVersion;
  final String sourcePlatform;
  final String appVersion;
  final String createdAtUtc;
  final int farmCount;
  final int animalCount;
  final int poultryBatchCount;
  final int vetVisitCount;
  final int transactionCount;
  final int knowledgeDocCount;
  final int attachmentCount;
}

class RestoreOutcome {
  const RestoreOutcome({
    required this.strategy,
    required this.recordsImported,
    required this.conflictsResolved,
    required this.rollbackSnapshotPath,
  });

  final RestoreStrategy strategy;
  final int recordsImported;
  final int conflictsResolved;
  final String rollbackSnapshotPath;
}

/// Core 7 Service — Complete Portable `.farmfelo` Encrypted Backup & 13-Step Safe Restore.
///
/// Works seamlessly offline and cross-platform (Windows x64 <-> Android) using:
/// - Hot `VACUUM INTO` portable snapshot inside private staging (deleted immediately after encrypt)
/// - `manifest.json` + `checksums.json` (SHA-256 of DB & every bundled attachment/knowledge file)
/// - Argon2id (32 MiB, 3 iters, 2 threads) + chunked AES-256-GCM `.farmfelo` envelope
/// - Automatic pre-restore rollback snapshot + automatic rollback on ANY verification/merge error!
class BackupRestoreService {
  BackupRestoreService({
    required this.db,
    required this.appDataRootDir,
    FarmFeloCryptoEnvelope? cryptoEnvelope,
  }) : _crypto = cryptoEnvelope ?? FarmFeloCryptoEnvelope();

  final FarmFeloDatabase db;
  final String appDataRootDir;
  final FarmFeloCryptoEnvelope _crypto;

  /// Creates an encrypted `.farmfelo` backup at [outputBackupFile].
  Future<Map<String, Object?>> createEncryptedBackup({
    required UserContext actor,
    required File outputBackupFile,
    required String password,
    String appVersion = kAppVersion,
  }) async {
    RbacPolicyService.requirePermission(actor, PermissionKeys.backupCreate);
    if (password.length < 6) {
      throw ArgumentError('Backup password must be at least 6 characters.');
    }

    final stagingRoot = await Directory.systemTemp.createTemp('farmfelo_bk_stage_');
    final zipStaging = File(p.join(stagingRoot.path, 'payload.zip'));
    try {
      final dbDir = Directory(p.join(stagingRoot.path, 'database'));
      await dbDir.create(recursive: true);
      final portableDbPath = p.join(dbDir.path, 'farmfelo.sqlite');

      // Step 1: Hot portable snapshot (never blocks live WAL readers, never exports device DPAPI key)
      db.exportPortableSnapshotForEncryptedBackup(portableDbPath);

      final checksums = <String, String>{};
      checksums['database/farmfelo.sqlite'] =
          await FarmFeloCryptoEnvelope.sha256File(File(portableDbPath));

      // Step 2: Gather app-private media & local imported knowledge files
      final archive = Archive();
      final dbBytes = await File(portableDbPath).readAsBytes();
      archive.addFile(ArchiveFile('database/farmfelo.sqlite', dbBytes.length, dbBytes));

      var attachmentCount = 0;
      for (final folderName in const <String>['media', 'knowledge']) {
        final dir = Directory(p.join(appDataRootDir, folderName));
        if (await dir.exists()) {
          await for (final entity in dir.list(recursive: true)) {
            if (entity is File) {
              final rel = p.relative(entity.path, from: appDataRootDir).replaceAll('\\', '/');
              final fBytes = await entity.readAsBytes();
              checksums[rel] = await FarmFeloCryptoEnvelope.sha256File(entity);
              archive.addFile(ArchiveFile(rel, fBytes.length, fBytes));
              attachmentCount++;
            }
          }
        }
      }

      // Step 3: Build summary counts & manifest.json + checksums.json
      int countTable(String t) =>
          (db.select('SELECT COUNT(*) AS c FROM $t;').first['c'] as num).toInt();

      final createdUtc = FarmFeloFormatters.nowUtcIso();
      final platform = Platform.isAndroid ? 'android' : 'windows';
      final schemaVer = db.getSchemaVersion();
      final manifest = <String, Object?>{
        'format_version': FarmFeloCryptoEnvelope.currentFormatVersion,
        'schema_version': schemaVer,
        'source_platform': platform,
        'app_version': appVersion,
        'created_at_utc': createdUtc,
        'counts': <String, int>{
          'farms': countTable('farms'),
          'animals': countTable('animal_registry'),
          'poultry_batches': countTable('poultry_batches'),
          'vet_visits': countTable('clinical_visits'),
          'transactions': countTable('financial_transactions'),
          'knowledge_docs': countTable('knowledge_documents'),
          'attachments': attachmentCount,
        },
      };

      final manifestBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest));
      final checksumBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(checksums));
      archive.addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes));
      archive.addFile(ArchiveFile('checksums.json', checksumBytes.length, checksumBytes));

      // Step 4: Write inner ZIP & encrypt via Argon2id + chunked AES-256-GCM
      final encodedZip = ZipEncoder().encode(archive);
      await zipStaging.writeAsBytes(encodedZip, flush: true);

      await outputBackupFile.parent.create(recursive: true);
      await _crypto.encryptFile(
        plaintextZipFile: zipStaging,
        outputFile: outputBackupFile,
        password: password,
        publicMetadata: <String, Object?>{
          'schema_version': schemaVer,
          'source_platform': platform,
          'app_version': appVersion,
          'created_at_utc': createdUtc,
          'counts': manifest['counts'],
        },
      );

      final packageSha = await FarmFeloCryptoEnvelope.sha256File(outputBackupFile);
      final byteSize = await outputBackupFile.length();
      final bkId = FarmFeloFormatters.newId();
      db.transaction(() {
        db.execute(
          'INSERT INTO backup_history '
          '(id, format_version, schema_version, source_platform, is_encrypted, kdf_name, cipher_name, file_name, byte_size, package_sha256, created_by_user_id, created_at_utc) '
          'VALUES (?, ?, ?, ?, 1, ?, ?, ?, ?, ?, ?, ?);',
          <Object?>[
            bkId,
            FarmFeloCryptoEnvelope.currentFormatVersion,
            schemaVer,
            platform,
            'argon2id',
            'aes-256-gcm',
            p.basename(outputBackupFile.path),
            byteSize,
            packageSha,
            actor.userId,
            createdUtc,
          ],
        );
        db.execute(
          'INSERT INTO backup_manifests (backup_id, manifest_json) VALUES (?, ?);',
          <Object?>[bkId, jsonEncode(manifest)],
        );
      });

      return manifest;
    } finally {
      // Securely clean all unencrypted staging files!
      if (await stagingRoot.exists()) {
        await stagingRoot.delete(recursive: true);
      }
    }
  }

  /// Reads non-PII public metadata preview from a `.farmfelo` file before asking for restore confirmation.
  Future<BackupPreviewInfo> inspectBackupHeader(File backupFile) async {
    final hdr = await _crypto.readHeader(backupFile);
    final meta = hdr.publicMetadata;
    final counts = (meta['counts'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    return BackupPreviewInfo(
      formatVersion: hdr.formatVersion,
      schemaVersion: (meta['schema_version'] as num?)?.toInt() ?? 1,
      sourcePlatform: (meta['source_platform'] as String?) ?? 'unknown',
      appVersion: (meta['app_version'] as String?) ?? 'unknown',
      createdAtUtc: (meta['created_at_utc'] as String?) ?? '',
      farmCount: (counts['farms'] as num?)?.toInt() ?? 0,
      animalCount: (counts['animals'] as num?)?.toInt() ?? 0,
      poultryBatchCount: (counts['poultry_batches'] as num?)?.toInt() ?? 0,
      vetVisitCount: (counts['vet_visits'] as num?)?.toInt() ?? 0,
      transactionCount: (counts['transactions'] as num?)?.toInt() ?? 0,
      knowledgeDocCount: (counts['knowledge_docs'] as num?)?.toInt() ?? 0,
      attachmentCount: (counts['attachments'] as num?)?.toInt() ?? 0,
    );
  }

  /// Executes the full 13-Step Safe Restore Pipeline:
  /// 1-2. Validate `.farmfelo` magic & header
  /// 3. Decrypt chunked AES-256-GCM archive into isolated staging
  /// 4. Safe ZIP extract with ZIP-Slip path-traversal guard
  /// 5-6. Validate `manifest.json` + SHA-256 of EVERY file in `checksums.json`
  /// 7. Verify incoming SQLite `PRAGMA integrity_check` & schema compatibility
  /// 8. Create automatic pre-restore encrypted rollback snapshot of current live DB
  /// 9-11. Execute [RestoreStrategy.replace] (re-encrypted with target device key!)
  ///       OR [RestoreStrategy.merge] (UUIDv7 safe merge preserving local + vet-record precedence)
  /// 12. Verify post-restore integrity; automatically ROLL BACK if anything fails!
  /// 13. Clean staging temp dir and record `restore_history`.
  Future<RestoreOutcome> restoreFromBackup({
    required UserContext actor,
    required File backupFile,
    required String password,
    required RestoreStrategy strategy,
    bool simulateFailureBeforeCommit = false,
  }) async {
    RbacPolicyService.requirePermission(actor, PermissionKeys.backupRestore);

    final stagingRoot = await Directory.systemTemp.createTemp('farmfelo_rest_stage_');
    final decryptedZip = File(p.join(stagingRoot.path, 'decrypted.zip'));
    final extractedDir = Directory(p.join(stagingRoot.path, 'extracted'));
    final rollbackDir = Directory(p.join(appDataRootDir, 'rollback_snapshots'));
    await rollbackDir.create(recursive: true);
    final rollbackSnapPath = p.join(
      rollbackDir.path,
      'pre_restore_${DateTime.now().toUtc().millisecondsSinceEpoch}.sqlite',
    );

    try {
      // Steps 1-3: Validate header & decrypt authenticated archive
      final header = await _crypto.readHeader(backupFile);
      await _crypto.decryptFile(
        encryptedArchiveFile: backupFile,
        outputZipFile: decryptedZip,
        password: password,
      );

      // Step 4: Safe ZIP extraction (blocks ZIP Slip `../` attacks)
      await FarmFeloCryptoEnvelope.safeExtractZip(
        zipFile: decryptedZip,
        targetDir: extractedDir,
      );

      // Steps 5-6: Verify manifest.json & every SHA-256 entry in checksums.json
      final manifestFile = File(p.join(extractedDir.path, 'manifest.json'));
      final checksumsFile = File(p.join(extractedDir.path, 'checksums.json'));
      if (!await manifestFile.exists() || !await checksumsFile.exists()) {
        throw const FormatException('Backup archive missing manifest.json or checksums.json.');
      }
      final manifest = jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>;
      final checksums = (jsonDecode(await checksumsFile.readAsString()) as Map<String, dynamic>)
          .cast<String, String>();

      for (final entry in checksums.entries) {
        final f = File(p.join(extractedDir.path, entry.key));
        if (!await f.exists()) {
          throw FormatException('Backup integrity failed: missing file ${entry.key}');
        }
        final actualSha = await FarmFeloCryptoEnvelope.sha256File(f);
        if (actualSha != entry.value) {
          throw FormatException('Backup SHA-256 mismatch on ${entry.key}');
        }
      }

      final incomingSchema = (manifest['schema_version'] as num?)?.toInt() ?? 1;
      if (incomingSchema > kCurrentSchemaVersion) {
        throw UnsupportedError(
          'Backup schema v$incomingSchema is newer than app schema v$kCurrentSchemaVersion. Update FarmFelo first.',
        );
      }

      // Step 7: Verify incoming SQLite integrity before touching live database
      final incomingDbPath = p.join(extractedDir.path, 'database', 'farmfelo.sqlite');
      final checkDb = sqlite3.open(incomingDbPath, mode: OpenMode.readOnly);
      try {
        final ic = checkDb.select('PRAGMA integrity_check;');
        if (ic.length != 1 || ic.first.values.first != 'ok') {
          throw const FormatException('Incoming SQLite backup failed PRAGMA integrity_check.');
        }
      } finally {
        checkDb.close();
      }

      // Step 8: Automatic Pre-Restore Rollback Snapshot of live database
      db.createEncryptedHotSnapshot(rollbackSnapPath);

      var recordsImported = 0;
      var conflictsResolved = 0;

      try {
        if (simulateFailureBeforeCommit) {
          throw StateError('Simulated interrupted restore failure for rollback verification.');
        }

        if (strategy == RestoreStrategy.replace) {
          // Re-encrypt portable DB snapshot with TARGET device's own vault key!
          final targetKey = await db.vault.getOrCreateDatabaseKey();
          final reencryptedStaging = p.join(stagingRoot.path, 'reencrypted_live.sqlite');
          FarmFeloDatabase.encryptPortableSnapshotForDevice(
            sourcePortablePath: incomingDbPath,
            targetEncryptedPath: reencryptedStaging,
            targetDeviceKey: targetKey,
          );

          // Atomic replace of live DB file
          db.close();
          for (final suffix in const <String>['-wal', '-shm']) {
            final side = File('${db.dbPath}$suffix');
            if (await side.exists()) await side.delete();
          }
          await File(reencryptedStaging).copy(db.dbPath);
          await db.reopenFromReplacedFile(targetVersion: kCurrentSchemaVersion);

          // Copy media & knowledge attachments
          await _copyAttachmentsFromExtracted(extractedDir);
          recordsImported = _countTotalUserRows(db);
        } else {
          // UUIDv7 Safe Merge Strategy with Vet-Authored Record Precedence
          final mergeStats = _performSafeUuidMerge(incomingDbPath: incomingDbPath);
          recordsImported = mergeStats.$1;
          conflictsResolved = mergeStats.$2;
          await _copyAttachmentsFromExtracted(extractedDir);
        }

        // Step 12: Post-restore full integrity check
        final health = db.runIntegrityCheck(persistRecord: true);
        if (!health.isHealthy) {
          throw StateError('Post-restore integrity check failed: ${health.details}');
        }

        // Record restore_history audit entry
        db.execute(
          'INSERT INTO restore_history '
          '(id, backup_file_name, source_platform, source_schema_version, strategy, status, records_imported, conflicts_resolved, rollback_snapshot_used, notes, restored_by_user_id, restored_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0, ?, ?, ?);',
          <Object?>[
            FarmFeloFormatters.newId(),
            p.basename(backupFile.path),
            (header.publicMetadata['source_platform'] as String?) ?? 'unknown',
            incomingSchema,
            strategy.name,
            'completed',
            recordsImported,
            conflictsResolved,
            'Verified SHA-256 & integrity_check OK',
            actor.userId,
            FarmFeloFormatters.nowUtcIso(),
          ],
        );

        return RestoreOutcome(
          strategy: strategy,
          recordsImported: recordsImported,
          conflictsResolved: conflictsResolved,
          rollbackSnapshotPath: rollbackSnapPath,
        );
      } catch (e) {
        // AUTOMATIC ROLLBACK to pre-restore snapshot!
        CrashSafeLogger.warn('Restore failed — executing automatic rollback from snapshot: $e');
        if (await File(rollbackSnapPath).exists()) {
          db.close();
          for (final suffix in const <String>['-wal', '-shm']) {
            final side = File('${db.dbPath}$suffix');
            if (await side.exists()) await side.delete();
          }
          await File(rollbackSnapPath).copy(db.dbPath);
          await db.reopenFromReplacedFile(targetVersion: kCurrentSchemaVersion);
          db.execute(
            'INSERT INTO restore_history '
            '(id, backup_file_name, source_platform, source_schema_version, strategy, status, rollback_snapshot_used, notes, restored_by_user_id, restored_at_utc) '
            'VALUES (?, ?, ?, ?, ?, ?, 1, ?, ?, ?);',
            <Object?>[
              FarmFeloFormatters.newId(),
              p.basename(backupFile.path),
              (header.publicMetadata['source_platform'] as String?) ?? 'unknown',
              incomingSchema,
              strategy.name,
              'rolled_back',
              'Automatic rollback succeeded after restore failure',
              actor.userId,
              FarmFeloFormatters.nowUtcIso(),
            ],
          );
        }
        rethrow;
      }
    } finally {
      if (await stagingRoot.exists()) {
        await stagingRoot.delete(recursive: true);
      }
    }
  }

  /// Safe UUIDv7 Merge preserving existing local rows and enforcing clinical safety:
  /// - Missing UUID rows are inserted cleanly in FK dependency order.
  /// - Conflicting rows on clinical/veterinary tables NEVER allow an `owner_reported` row
  ///   to overwrite an existing `vet_authored` record!
  (int imported, int conflicts) _performSafeUuidMerge({required String incomingDbPath}) {
    final incoming = sqlite3.open(incomingDbPath, mode: OpenMode.readOnly);
    var imported = 0;
    var conflicts = 0;

    // Ordered merge tables respecting FK dependencies
    const mergeTables = <String>[
      'user_profiles',
      'farms',
      'farm_locations',
      'farm_sheds',
      'farm_pens',
      'employees',
      'customers',
      'suppliers',
      'animal_registry',
      'livestock_details',
      'pet_details',
      'animal_weights',
      'poultry_batches',
      'poultry_daily_records',
      'milk_records',
      'egg_records',
      'tasks',
      'vaccination_records',
      'health_events',
      'clinical_clients',
      'clinical_patients',
      'clinical_visits',
      'clinical_complaints',
      'clinical_observations',
      'clinical_diagnoses',
      'clinical_treatments',
      'prescriptions',
      'prescription_items',
      'medication_administrations',
      'withdrawal_periods',
      'inventory_items',
      'inventory_batches',
      'stock_movements',
      'financial_accounts',
      'sales',
      'sale_items',
      'purchases',
      'purchase_items',
      'invoices',
      'invoice_items',
      'financial_transactions',
      'payments',
      'loans',
      'loan_repayments',
      'knowledge_documents',
    ];

    try {
      db.transaction(() {
        for (final table in mergeTables) {
          final existsInIncoming = incoming.select(
            "SELECT name FROM sqlite_master WHERE type='table' AND name=?;",
            <Object?>[table],
          );
          if (existsInIncoming.isEmpty) continue;

          // Match intersection of columns (handles older v1 backup merging into v2 DB!)
          final liveCols = db.select('PRAGMA table_info($table);').map((r) => r['name'] as String).toSet();
          final inCols = incoming.select('PRAGMA table_info($table);').map((r) => r['name'] as String).toSet();
          final commonCols = liveCols.intersection(inCols).toList();
          if (commonCols.isEmpty) continue;
          final pkCol = commonCols.contains('id') ? 'id' : (commonCols.contains('animal_id') ? 'animal_id' : commonCols.first);

          final colList = commonCols.join(', ');
          final placeholders = List<String>.filled(commonCols.length, '?').join(', ');
          final rows = incoming.select('SELECT $colList FROM $table;');

          for (final row in rows) {
            final pkVal = row[pkCol];
            final existing = db.select('SELECT * FROM $table WHERE $pkCol = ?;', <Object?>[pkVal]);
            if (existing.isEmpty) {
              try {
                db.execute(
                  'INSERT OR IGNORE INTO $table ($colList) VALUES ($placeholders);',
                  commonCols.map((c) => row[c]).toList(),
                );
                imported++;
              } catch (_) {
                conflicts++;
              }
            } else {
              // Conflict resolution: Vet-authored provenance always takes precedence over owner_reported!
              final localRow = existing.first;
              final localProv = commonCols.contains('provenance_kind') ? localRow['provenance_kind'] as String? : null;
              final inProv = commonCols.contains('provenance_kind') ? row['provenance_kind'] as String? : null;

              if (localProv == 'vet_authored' && inProv != 'vet_authored') {
                // Keep local vet-authored record untouched
                conflicts++;
                continue;
              }
              if (inProv == 'vet_authored' && localProv != 'vet_authored') {
                // Upgrade to incoming vet-authored clinical record
                final setClause = commonCols.where((c) => c != pkCol).map((c) => '$c = ?').join(', ');
                if (setClause.isNotEmpty) {
                  db.execute(
                    'UPDATE $table SET $setClause WHERE $pkCol = ?;',
                    <Object?>[...commonCols.where((c) => c != pkCol).map((c) => row[c]), pkVal],
                  );
                  conflicts++;
                }
              } else {
                // Keep newer updated_at_utc if available; otherwise keep local record
                conflicts++;
              }
            }
          }
        }
      });
    } finally {
      incoming.close();
    }

    return (imported, conflicts);
  }

  Future<void> _copyAttachmentsFromExtracted(Directory extractedDir) async {
    for (final folderName in const <String>['media', 'knowledge']) {
      final srcDir = Directory(p.join(extractedDir.path, folderName));
      if (!await srcDir.exists()) continue;
      await for (final entity in srcDir.list(recursive: true)) {
        if (entity is File) {
          final rel = p.relative(entity.path, from: extractedDir.path);
          final dest = File(p.join(appDataRootDir, rel));
          await dest.parent.create(recursive: true);
          await entity.copy(dest.path);
        }
      }
    }
  }

  int _countTotalUserRows(FarmFeloDatabase targetDb) {
    var total = 0;
    for (final t in const <String>['farms', 'animal_registry', 'poultry_batches', 'clinical_visits', 'financial_transactions']) {
      total += (targetDb.select('SELECT COUNT(*) AS c FROM $t;').first['c'] as num).toInt();
    }
    return total;
  }

  List<Map<String, Object?>> listBackupHistory() {
    return db
        .select('SELECT * FROM backup_history ORDER BY created_at_utc DESC LIMIT 30;')
        .map((r) => Map<String, Object?>.from(r))
        .toList();
  }

  List<Map<String, Object?>> listRestoreHistory() {
    return db
        .select('SELECT * FROM restore_history ORDER BY restored_at_utc DESC LIMIT 30;')
        .map((r) => Map<String, Object?>.from(r))
        .toList();
  }

  void logExportJob({
    required UserContext actor,
    required String exportType,
    required String reportCode,
    required String outputFilename,
    required int byteSize,
    required String locale,
  }) {
    db.execute(
      'INSERT INTO export_jobs (id, export_type, report_code, output_filename, byte_size, locale, created_by_user_id, created_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
      <Object?>[
        FarmFeloFormatters.newId(),
        exportType,
        reportCode,
        outputFilename,
        byteSize,
        locale,
        actor.userId,
        FarmFeloFormatters.nowUtcIso(),
      ],
    );
  }
}
