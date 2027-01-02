import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:farmfelo/core/database/schema_ddl.dart';
import 'package:farmfelo/core/database/secure_key_vault.dart';
import 'package:farmfelo/core/errors/crash_safe_logger.dart';
import 'package:farmfelo/core/utilities/formatters.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

class IntegrityReport {
  const IntegrityReport({
    required this.sqliteOk,
    required this.foreignKeysOk,
    required this.schemaVersion,
    required this.tableCount,
    required this.hasFts5,
    required this.details,
  });

  final bool sqliteOk;
  final bool foreignKeysOk;
  final int schemaVersion;
  final int tableCount;
  final bool hasFts5;
  final String details;

  bool get isHealthy => sqliteOk && foreignKeysOk;
}

class DatabaseEncryptionException implements Exception {
  DatabaseEncryptionException(this.message);
  final String message;
  @override
  String toString() => 'DatabaseEncryptionException: $message';
}

/// Core encrypted local SQLite database engine (`sqlite3mc` SQLCipher v4 profile).
///
/// Guarantees:
/// - Full AES-256 encryption at rest (WAL + main DB) with zero plaintext header
/// - Strict `PRAGMA foreign_keys = ON` and WAL mode
/// - Atomic transactions with savepoints for nested calls
/// - Pre-migration hot snapshot (`VACUUM INTO`) before schema upgrades
/// - Portable snapshot export/import for Windows <-> Android `.farmfelo` backup/restore
class FarmFeloDatabase {
  FarmFeloDatabase._({
    required this.dbPath,
    required this.vault,
    required Database rawDb,
    required String activeKey,
  })  : _db = rawDb,
        _activeKey = activeKey;

  final String dbPath;
  final KeyVaultPort vault;
  Database _db;
  final String _activeKey;
  int _savepointDepth = 0;
  bool _isClosed = false;

  Database get raw {
    if (_isClosed) {
      throw StateError('FarmFeloDatabase is already closed.');
    }
    return _db;
  }

  bool get isClosed => _isClosed;

  /// Opens (or creates) the encrypted database, applies pending schema migrations
  /// up to [targetVersion], and verifies cipher activation + integrity.
  static Future<FarmFeloDatabase> open({
    required String dbPath,
    required KeyVaultPort vault,
    int targetVersion = kCurrentSchemaVersion,
    String? preMigrationBackupDir,
  }) async {
    final parent = Directory(p.dirname(dbPath));
    if (!await parent.exists()) {
      await parent.create(recursive: true);
    }

    final dbKey = await vault.getOrCreateDatabaseKey();
    final db = _openAndUnlock(dbPath, dbKey);

    final instance = FarmFeloDatabase._(
      dbPath: dbPath,
      vault: vault,
      rawDb: db,
      activeKey: dbKey,
    );

    try {
      await instance._runMigrations(
        targetVersion: targetVersion,
        preMigrationBackupDir: preMigrationBackupDir,
      );
    } catch (e) {
      instance.close();
      rethrow;
    }

    return instance;
  }

  static Database _openAndUnlock(String dbPath, String hexOrPassKey) {
    final safeKey = hexOrPassKey.replaceAll("'", "''");
    final db = sqlite3.open(dbPath);
    try {
      db.execute("PRAGMA cipher = 'sqlcipher';");
      db.execute('PRAGMA legacy = 4;');
      db.execute("PRAGMA key = '$safeKey';");
      // Verify encryption engine is truly active
      final cipherRes = db.select('PRAGMA cipher;');
      if (cipherRes.isEmpty || cipherRes.first.values.first != 'sqlcipher') {
        throw DatabaseEncryptionException('sqlite3mc sqlcipher engine did not activate.');
      }
      // Touch sqlite_master immediately to fail fast if key is wrong
      db.select('SELECT count(*) FROM sqlite_master;');
      db.execute('PRAGMA foreign_keys = ON;');
      db.execute('PRAGMA journal_mode = WAL;');
      db.execute('PRAGMA busy_timeout = 5000;');
      db.execute('PRAGMA synchronous = NORMAL;');
      return db;
    } catch (e) {
      db.close();
      if (e is DatabaseEncryptionException) rethrow;
      throw DatabaseEncryptionException('Failed to unlock encrypted database: $e');
    }
  }

  /// Current schema version stored in `schema_migrations` (0 if uninitialized).
  int getSchemaVersion() {
    final tableCheck = raw.select(
      "SELECT name FROM sqlite_master WHERE type='table' AND name='schema_migrations';",
    );
    if (tableCheck.isEmpty) return 0;
    final res = raw.select('SELECT COALESCE(MAX(version), 0) AS v FROM schema_migrations;');
    return (res.first['v'] as int?) ?? 0;
  }

  Future<void> _runMigrations({
    required int targetVersion,
    String? preMigrationBackupDir,
  }) async {
    var current = getSchemaVersion();
    if (current > targetVersion) {
      throw StateError(
        'Database schema version ($current) is newer than supported app schema ($targetVersion).',
      );
    }

    if (current == targetVersion) {
      return;
    }

    // Create automatic pre-migration safety snapshot whenever upgrading an existing DB
    if (current > 0) {
      final snapDir = preMigrationBackupDir ?? p.join(p.dirname(dbPath), 'pre_migration_snapshots');
      await Directory(snapDir).create(recursive: true);
      final ts = DateTime.now().toUtc().millisecondsSinceEpoch;
      final snapPath = p.join(snapDir, 'pre_v${current}_to_v${targetVersion}_$ts.sqlite');
      createEncryptedHotSnapshot(snapPath);
      CrashSafeLogger.info('Created pre-migration snapshot before v$current -> v$targetVersion');
    }

    if (current < 1 && targetVersion >= 1) {
      transaction(() {
        raw.execute(kSchemaV1FullDdl);
        _recordMigration(1, 'v1_reconciled_112_tables_and_fts5', kSchemaV1FullDdl);
      });
      current = 1;
    }

    if (current < 2 && targetVersion >= 2) {
      transaction(() {
        raw.execute(kMigrationV1ToV2Ddl);
        _recordMigration(2, 'v2_farm_registration_and_milk_index', kMigrationV1ToV2Ddl);
      });
      current = 2;
    }

    final report = runIntegrityCheck(persistRecord: true);
    if (!report.isHealthy) {
      throw StateError('Post-migration integrity check failed: ${report.details}');
    }
  }

  void _recordMigration(int version, String name, String ddl) {
    final checksum = sha256.convert(utf8.encode(ddl)).toString();
    raw.execute(
      'INSERT OR REPLACE INTO schema_migrations (version, name, checksum, applied_at_utc) '
      'VALUES (?, ?, ?, ?);',
      <Object?>[version, name, checksum, FarmFeloFormatters.nowUtcIso()],
    );
  }

  /// Executes [action] inside an atomic SQLite transaction (using SAVEPOINT if nested).
  T transaction<T>(T Function() action) {
    final depth = _savepointDepth++;
    final sp = 'ff_sp_$depth';
    if (depth == 0) {
      raw.execute('BEGIN IMMEDIATE;');
    } else {
      raw.execute('SAVEPOINT $sp;');
    }
    try {
      final result = action();
      if (depth == 0) {
        raw.execute('COMMIT;');
      } else {
        raw.execute('RELEASE SAVEPOINT $sp;');
      }
      return result;
    } catch (e) {
      try {
        if (depth == 0) {
          raw.execute('ROLLBACK;');
        } else {
          raw.execute('ROLLBACK TO SAVEPOINT $sp;');
          raw.execute('RELEASE SAVEPOINT $sp;');
        }
      } catch (_) {}
      rethrow;
    } finally {
      _savepointDepth--;
    }
  }

  /// The same for local sync, whose steps are futures. [action] must only wait for futures that
  /// are complete already. Then no timer or tap runs in between, and a [transaction] that other
  /// code starts becomes a savepoint inside this one.
  Future<T> transactionInSteps<T>(Future<T> Function() action) async {
    if (_savepointDepth != 0) throw StateError('A transaction is open.');
    raw.execute('BEGIN IMMEDIATE;');
    _savepointDepth++;
    try {
      final result = await action();
      raw.execute('COMMIT;');
      return result;
    } catch (_) {
      try {
        raw.execute('ROLLBACK;');
      } catch (_) {}
      rethrow;
    } finally {
      _savepointDepth--;
    }
  }

  ResultSet select(String sql, [List<Object?> params = const <Object?>[]]) {
    return raw.select(sql, params);
  }

  void execute(String sql, [List<Object?> params = const <Object?>[]]) {
    raw.execute(sql, params);
  }

  /// Runs SQLite `PRAGMA integrity_check` + `PRAGMA foreign_key_check` and counts tables.
  IntegrityReport runIntegrityCheck({bool persistRecord = false}) {
    final icRows = raw.select('PRAGMA integrity_check;');
    final sqliteOk = icRows.length == 1 && icRows.first.values.first == 'ok';
    final fkRows = raw.select('PRAGMA foreign_key_check;');
    final foreignKeysOk = fkRows.isEmpty;

    final tables = raw.select(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name NOT LIKE 'sqlite_%' "
      "AND name NOT LIKE 'knowledge_search_fts%';",
    );
    final ftsRows = raw.select(
      "SELECT name FROM sqlite_master WHERE type='table' AND name=?;",
      <Object?>[kKnowledgeFtsTableName],
    );

    final details = sqliteOk && foreignKeysOk
        ? 'ok'
        : 'integrity=${icRows.map((r) => r.values.join(':')).join('; ')} | fk_violations=${fkRows.length}';

    if (persistRecord && tables.any((r) => r['name'] == 'integrity_checks')) {
      raw.execute(
        'INSERT INTO integrity_checks (id, sqlite_integrity_ok, foreign_keys_ok, reconciliation_notes, checked_at_utc) '
        'VALUES (?, ?, ?, ?, ?);',
        <Object?>[
          FarmFeloFormatters.newId(),
          sqliteOk ? 1 : 0,
          foreignKeysOk ? 1 : 0,
          details,
          FarmFeloFormatters.nowUtcIso(),
        ],
      );
    }

    return IntegrityReport(
      sqliteOk: sqliteOk,
      foreignKeysOk: foreignKeysOk,
      schemaVersion: getSchemaVersion(),
      tableCount: tables.length,
      hasFts5: ftsRows.isNotEmpty,
      details: details,
    );
  }

  /// Creates an encrypted consistent hot snapshot using SQLite `VACUUM INTO`.
  void createEncryptedHotSnapshot(String destinationPath) {
    final destFile = File(destinationPath);
    if (destFile.existsSync()) {
      destFile.deleteSync();
    }
    final escaped = destinationPath.replaceAll("'", "''");
    raw.execute("VACUUM INTO '$escaped';");
  }

  /// Exports a portable SQLite snapshot (for bundling INSIDE an encrypted `.farmfelo`
  /// Argon2id + AES-256-GCM archive so Windows <-> Android restore never depends on
  /// the source device's DPAPI/Android Keystore key).
  ///
  /// Caller MUST keep [destinationPortablePath] inside app-private staging and
  /// delete it immediately after `.farmfelo` encryption!
  void exportPortableSnapshotForEncryptedBackup(String destinationPortablePath) {
    final destFile = File(destinationPortablePath);
    if (destFile.existsSync()) {
      destFile.deleteSync();
    }
    // Step 1: Hot encrypted snapshot via VACUUM INTO (WAL-safe, zero lock contention)
    final tempEncPath = '$destinationPortablePath.enc.tmp';
    final tempEncFile = File(tempEncPath);
    if (tempEncFile.existsSync()) {
      tempEncFile.deleteSync();
    }
    try {
      createEncryptedHotSnapshot(tempEncPath);
      // Step 2: Re-key ONLY the staging copy to portable SQLite inside staging
      final stagingDb = _openAndUnlock(tempEncPath, _activeKey);
      try {
        stagingDb.execute('PRAGMA journal_mode = DELETE;');
        stagingDb.execute("PRAGMA rekey = '';");
      } finally {
        stagingDb.close();
      }
      // Clean WAL/SHM sidecars if any
      for (final suffix in const <String>['-wal', '-shm']) {
        final side = File('$tempEncPath$suffix');
        if (side.existsSync()) side.deleteSync();
      }
      tempEncFile.renameSync(destinationPortablePath);
    } catch (_) {
      if (tempEncFile.existsSync()) tempEncFile.deleteSync();
      rethrow;
    }
  }

  /// Converts a portable decrypted SQLite snapshot (extracted from `.farmfelo`) into
  /// a fully encrypted `sqlite3mc` SQLCipher v4 database using [targetDeviceKey].
  static void encryptPortableSnapshotForDevice({
    required String sourcePortablePath,
    required String targetEncryptedPath,
    required String targetDeviceKey,
  }) {
    final targetFile = File(targetEncryptedPath);
    if (targetFile.existsSync()) {
      targetFile.deleteSync();
    }
    // Copy portable snapshot to target, then encrypt in-place with target key
    File(sourcePortablePath).copySync(targetEncryptedPath);
    final safeKey = targetDeviceKey.replaceAll("'", "''");
    final db = sqlite3.open(targetEncryptedPath);
    try {
      db.execute("PRAGMA cipher = 'sqlcipher';");
      db.execute('PRAGMA legacy = 4;');
      // Verify portable DB is readable unencrypted first
      db.select('SELECT count(*) FROM sqlite_master;');
      db.execute('PRAGMA journal_mode = DELETE;');
      db.execute("PRAGMA rekey = '$safeKey';");
    } finally {
      db.close();
    }
    // Re-open with the new key to guarantee encryption & WAL activation
    final verified = _openAndUnlock(targetEncryptedPath, targetDeviceKey);
    try {
      final ic = verified.select('PRAGMA integrity_check;');
      if (ic.length != 1 || ic.first.values.first != 'ok') {
        throw DatabaseEncryptionException('Re-encrypted restored database failed integrity_check.');
      }
    } finally {
      verified.close();
    }
  }

  /// Replaces the live database file atomically after closing the current handle,
  /// then re-opens and runs any needed migrations. Used by Safe Restore!
  Future<void> reopenFromReplacedFile({int targetVersion = kCurrentSchemaVersion}) async {
    close();
    _db = _openAndUnlock(dbPath, _activeKey);
    _isClosed = false;
    await _runMigrations(targetVersion: targetVersion);
  }

  void close() {
    if (!_isClosed) {
      try {
        _db.execute('PRAGMA wal_checkpoint(TRUNCATE);');
      } catch (_) {}
      _db.close();
      _isClosed = true;
    }
  }
}
