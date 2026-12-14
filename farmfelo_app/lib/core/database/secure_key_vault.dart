import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraction for device-local database encryption key storage.
/// Production uses OS keystore (Windows DPAPI / Android Keystore).
/// Tests use [InMemoryKeyVault] for deterministic offline/cross-device verification.
abstract class KeyVaultPort {
  Future<String> getOrCreateDatabaseKey();
  Future<String> getOrCreateDeviceId();
  Future<String?> readSecret(String key);
  Future<void> writeSecret(String key, String value);
  Future<void> deleteSecret(String key);
}

/// Generates a 256-bit cryptographically random hex string (64 hex chars).
String generateRandomHex256() {
  final rng = Random.secure();
  final bytes = List<int>.generate(32, (_) => rng.nextInt(256));
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// Production key vault backed by `flutter_secure_storage`.
class SecureStorageKeyVault implements KeyVaultPort {
  SecureStorageKeyVault({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const String _dbKeyName = 'farmfelo_sqlite_master_key_v1';
  static const String _deviceIdKeyName = 'farmfelo_device_uuid_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String> getOrCreateDatabaseKey() async {
    final existing = await _storage.read(key: _dbKeyName);
    if (existing != null && existing.length >= 32) {
      return existing;
    }
    final generated = generateRandomHex256();
    await _storage.write(key: _dbKeyName, value: generated);
    return generated;
  }

  @override
  Future<String> getOrCreateDeviceId() async {
    final existing = await _storage.read(key: _deviceIdKeyName);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final id = 'dev-${generateRandomHex256().substring(0, 16)}';
    await _storage.write(key: _deviceIdKeyName, value: id);
    return id;
  }

  @override
  Future<String?> readSecret(String key) => _storage.read(key: key);

  @override
  Future<void> writeSecret(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> deleteSecret(String key) => _storage.delete(key: key);
}

/// Deterministic in-memory key vault for automated tests and cross-device restore drills.
class InMemoryKeyVault implements KeyVaultPort {
  InMemoryKeyVault({String? initialDbKey, String? initialDeviceId}) {
    if (initialDbKey != null) {
      _store['farmfelo_sqlite_master_key_v1'] = initialDbKey;
    }
    if (initialDeviceId != null) {
      _store['farmfelo_device_uuid_v1'] = initialDeviceId;
    }
  }

  final Map<String, String> _store = <String, String>{};

  @override
  Future<String> getOrCreateDatabaseKey() async {
    return _store.putIfAbsent('farmfelo_sqlite_master_key_v1', generateRandomHex256);
  }

  @override
  Future<String> getOrCreateDeviceId() async {
    return _store.putIfAbsent(
      'farmfelo_device_uuid_v1',
      () => 'test-dev-${generateRandomHex256().substring(0, 12)}',
    );
  }

  @override
  Future<String?> readSecret(String key) async => _store[key];

  @override
  Future<void> writeSecret(String key, String value) async {
    _store[key] = value;
  }

  @override
  Future<void> deleteSecret(String key) async {
    _store.remove(key);
  }
}
