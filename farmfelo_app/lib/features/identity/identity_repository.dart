import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/utilities/formatters.dart';

class UserProfileModel {
  const UserProfileModel({
    required this.id,
    required this.displayNameBn,
    required this.displayNameEn,
    required this.role,
    this.phone,
    this.bvcRegistrationNo,
    this.hasPin = false,
    this.biometricEnabled = false,
  });

  final String id;
  final String displayNameBn;
  final String displayNameEn;
  final FarmRole role;
  final String? phone;
  final String? bvcRegistrationNo;
  final bool hasPin;
  final bool biometricEnabled;
}

class UserPreferencesModel {
  const UserPreferencesModel({
    required this.userId,
    required this.locale,
    required this.themeMode,
    required this.useBanglaNumerals,
    this.defaultFarmId,
    this.autoLockMinutes = 5,
  });

  final String userId;
  final String locale; // 'bn' | 'en'
  final String themeMode; // 'light' | 'dark' | 'system'
  final bool useBanglaNumerals;
  final String? defaultFarmId;
  final int autoLockMinutes;
}

/// Core 1 Repository — Local Profiles, Argon2id PIN Auth, RBAC, Preferences & Audit Trail.
class IdentityRepository {
  IdentityRepository(this.db);

  final FarmFeloDatabase db;

  /// Registers/updates current local device in `devices`.
  Future<String> registerCurrentDevice({required String appVersion}) async {
    final deviceId = await db.vault.getOrCreateDeviceId();
    final platform = Platform.isAndroid ? 'android' : 'windows';
    final now = FarmFeloFormatters.nowUtcIso();
    final existing = db.select('SELECT id FROM devices WHERE id = ?;', <Object?>[deviceId]);
    if (existing.isEmpty) {
      db.execute(
        'INSERT INTO devices (id, platform, device_label, app_version, created_at_utc, last_seen_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?);',
        <Object?>[deviceId, platform, Platform.localHostname, appVersion, now, now],
      );
    } else {
      db.execute(
        'UPDATE devices SET app_version = ?, last_seen_at_utc = ? WHERE id = ?;',
        <Object?>[appVersion, now, deviceId],
      );
    }
    return deviceId;
  }

  List<UserProfileModel> listActiveUsers() {
    final rows = db.select('''
      SELECT u.id, u.display_name_bn, u.display_name_en, u.phone,
             u.bvc_registration_no, u.pin_hash, u.biometric_enabled,
             COALESCE(r.code, 'farm_owner') AS role_code
      FROM user_profiles u
      LEFT JOIN user_roles ur ON ur.user_id = u.id
      LEFT JOIN roles r ON r.id = ur.role_id
      WHERE u.is_active = 1 AND u.deleted_at_utc IS NULL
      GROUP BY u.id
      ORDER BY u.created_at_utc ASC;
    ''');
    return rows.map((r) {
      return UserProfileModel(
        id: r['id'] as String,
        displayNameBn: r['display_name_bn'] as String,
        displayNameEn: r['display_name_en'] as String,
        phone: r['phone'] as String?,
        bvcRegistrationNo: r['bvc_registration_no'] as String?,
        hasPin: (r['pin_hash'] as String?)?.isNotEmpty == true,
        biometricEnabled: (r['biometric_enabled'] as int? ?? 0) == 1,
        role: FarmRole.fromCode(r['role_code'] as String),
      );
    }).toList();
  }

  Future<UserProfileModel> createUserProfile({
    required String displayNameBn,
    String? displayNameEn,
    required FarmRole role,
    String? phone,
    String? bvcRegistrationNo,
    String? pin,
    String locale = 'bn',
    String themeMode = 'system',
  }) async {
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    String? pinHash;
    String? pinSalt;
    if (pin != null && pin.isNotEmpty) {
      final hashed = await _hashPin(pin);
      pinHash = hashed.$1;
      pinSalt = hashed.$2;
    }

    db.transaction(() {
      db.execute(
        'INSERT INTO user_profiles '
        '(id, display_name_bn, display_name_en, phone, bvc_registration_no, pin_hash, pin_salt, biometric_enabled, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, 0, 1, ?, ?);',
        <Object?>[
          id,
          displayNameBn.trim(),
          (displayNameEn?.trim().isNotEmpty == true ? displayNameEn!.trim() : displayNameBn.trim()),
          phone?.trim(),
          bvcRegistrationNo?.trim(),
          pinHash,
          pinSalt,
          now,
          now,
        ],
      );
      db.execute(
        'INSERT INTO user_roles (id, user_id, role_id, farm_id, farm_scope, assigned_at_utc) '
        'VALUES (?, ?, ?, NULL, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), id, 'role_${role.code}', '__global__', now],
      );
      db.execute(
        'INSERT INTO user_preferences (user_id, locale, theme_mode, use_bangla_numerals, updated_at_utc) '
        'VALUES (?, ?, ?, 1, ?);',
        <Object?>[id, locale, themeMode, now],
      );
      writeAuditLog(
        actorUserId: id,
        entityType: 'user_profile',
        entityId: id,
        action: 'create',
        afterData: <String, Object?>{'role': role.code, 'has_pin': pinHash != null},
      );
    });

    return UserProfileModel(
      id: id,
      displayNameBn: displayNameBn.trim(),
      displayNameEn: displayNameEn?.trim().isNotEmpty == true ? displayNameEn!.trim() : displayNameBn.trim(),
      role: role,
      phone: phone?.trim(),
      bvcRegistrationNo: bvcRegistrationNo?.trim(),
      hasPin: pinHash != null,
      biometricEnabled: false,
    );
  }

  /// Who used this device last. It stays on the device, because local sync brings the profiles of
  /// other devices too.
  String? lastUserId() {
    final rows = db.select("SELECT value_json FROM app_settings WHERE key = 'last_user_id';");
    return rows.isEmpty ? null : jsonDecode(rows.first['value_json'] as String) as String?;
  }

  void rememberUser(String userId) {
    db.execute(
      "INSERT OR REPLACE INTO app_settings (key, value_json, updated_at_utc) VALUES ('last_user_id', ?, ?);",
      <Object?>[jsonEncode(userId), FarmFeloFormatters.nowUtcIso()],
    );
  }

  Future<void> setUserPin({required String userId, required String pin}) async {
    if (pin.length < 4) {
      throw ArgumentError('PIN must be at least 4 digits/characters.');
    }
    final (hash, salt) = await _hashPin(pin);
    db.execute(
      'UPDATE user_profiles SET pin_hash = ?, pin_salt = ?, updated_at_utc = ? WHERE id = ?;',
      <Object?>[hash, salt, FarmFeloFormatters.nowUtcIso(), userId],
    );
  }

  Future<void> clearUserPin({required String userId}) async {
    db.execute(
      'UPDATE user_profiles SET pin_hash = NULL, pin_salt = NULL, updated_at_utc = ? WHERE id = ?;',
      <Object?>[FarmFeloFormatters.nowUtcIso(), userId],
    );
  }

  Future<bool> verifyUserPin({required String userId, required String pin}) async {
    final rows = db.select(
      'SELECT pin_hash, pin_salt FROM user_profiles WHERE id = ?;',
      <Object?>[userId],
    );
    if (rows.isEmpty) return false;
    final storedHash = rows.first['pin_hash'] as String?;
    final storedSalt = rows.first['pin_salt'] as String?;
    if (storedHash == null || storedSalt == null) return true;
    final derived = await _derivePinHash(pin, base64Decode(storedSalt));
    return _constantTimeEquals(derived, storedHash);
  }

  UserPreferencesModel getPreferences(String userId) {
    final rows = db.select('SELECT * FROM user_preferences WHERE user_id = ?;', <Object?>[userId]);
    if (rows.isEmpty) {
      return UserPreferencesModel(
        userId: userId,
        locale: 'bn',
        themeMode: 'system',
        useBanglaNumerals: true,
      );
    }
    final r = rows.first;
    return UserPreferencesModel(
      userId: userId,
      locale: r['locale'] as String,
      themeMode: r['theme_mode'] as String,
      useBanglaNumerals: (r['use_bangla_numerals'] as int) == 1,
      defaultFarmId: r['default_farm_id'] as String?,
      autoLockMinutes: r['auto_lock_minutes'] as int? ?? 5,
    );
  }

  void updatePreferences({
    required String userId,
    String? locale,
    String? themeMode,
    bool? useBanglaNumerals,
    String? defaultFarmId,
    int? autoLockMinutes,
  }) {
    final cur = getPreferences(userId);
    db.execute(
      'INSERT OR REPLACE INTO user_preferences '
      '(user_id, locale, theme_mode, use_bangla_numerals, default_farm_id, auto_lock_minutes, updated_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?);',
      <Object?>[
        userId,
        locale ?? cur.locale,
        themeMode ?? cur.themeMode,
        (useBanglaNumerals ?? cur.useBanglaNumerals) ? 1 : 0,
        defaultFarmId ?? cur.defaultFarmId,
        autoLockMinutes ?? cur.autoLockMinutes,
        FarmFeloFormatters.nowUtcIso(),
      ],
    );
  }

  void switchUserRole({
    required String userId,
    required FarmRole newRole,
    required UserContext actor,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.userManage);
    final now = FarmFeloFormatters.nowUtcIso();
    db.transaction(() {
      db.execute('DELETE FROM user_roles WHERE user_id = ?;', <Object?>[userId]);
      db.execute(
        'INSERT INTO user_roles (id, user_id, role_id, farm_id, farm_scope, assigned_at_utc) '
        'VALUES (?, ?, ?, NULL, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), userId, 'role_${newRole.code}', '__global__', now],
      );
      writeAuditLog(
        actorUserId: actor.userId,
        entityType: 'user_role',
        entityId: userId,
        action: 'update',
        afterData: <String, Object?>{'new_role': newRole.code},
      );
    });
  }

  void writeAuditLog({
    String? actorUserId,
    String? farmId,
    required String entityType,
    required String entityId,
    required String action,
    Map<String, Object?>? beforeData,
    Map<String, Object?>? afterData,
    String? reason,
  }) {
    db.execute(
      'INSERT INTO audit_logs '
      '(id, actor_user_id, farm_id, entity_type, entity_id, action, before_json, after_json, reason, created_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
      <Object?>[
        FarmFeloFormatters.newId(),
        actorUserId,
        farmId,
        entityType,
        entityId,
        action,
        beforeData == null ? null : jsonEncode(beforeData),
        afterData == null ? null : jsonEncode(afterData),
        reason,
        FarmFeloFormatters.nowUtcIso(),
      ],
    );
  }

  List<Map<String, Object?>> listRecentAuditLogs({int limit = 50}) {
    return db
        .select('SELECT * FROM audit_logs ORDER BY created_at_utc DESC LIMIT ?;', <Object?>[limit])
        .map((r) => Map<String, Object?>.from(r))
        .toList();
  }

  Future<(String, String)> _hashPin(String pin) async {
    final rng = Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    final hash = await _derivePinHash(pin, salt);
    return (hash, base64Encode(salt));
  }

  Future<String> _derivePinHash(String pin, List<int> salt) async {
    final argon = Argon2id(
      parallelism: 1,
      memory: 16384, // 16 MiB fast mobile-friendly PIN KDF
      iterations: 2,
      hashLength: 32,
    );
    final key = await argon.deriveKeyFromPassword(password: pin, nonce: salt);
    final bytes = await key.extractBytes();
    return base64Encode(bytes);
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
