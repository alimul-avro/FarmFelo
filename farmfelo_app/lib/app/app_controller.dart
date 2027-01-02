import 'dart:io';

import 'package:farmfelo/core/app_version.dart';
import 'package:farmfelo/core/backup/backup_restore_service.dart';
import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/database/farmfelo_sync.dart';
import 'package:farmfelo/core/database/secure_key_vault.dart';
import 'package:farmfelo/core/database/seed_data.dart';
import 'package:farmfelo/core/export/bangla_pdf_service.dart';
import 'package:farmfelo/core/local_sync/local_sync.dart';
import 'package:farmfelo/core/localization/app_strings.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/features/animals/animal_repository.dart';
import 'package:farmfelo/features/farms/farm_repository.dart';
import 'package:farmfelo/features/finance/inventory_finance_repository.dart';
import 'package:farmfelo/features/identity/identity_repository.dart';
import 'package:farmfelo/features/knowledge/knowledge_repository.dart';
import 'package:farmfelo/features/operations/operations_and_vet_repository.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// All 16 primary FarmFelo modules (Modules A–P from Stage 2 Design Authority).
enum FarmFeloModule {
  dashboard,
  farms,
  livestock,
  poultry,
  pets,
  operations,
  vetDesk,
  inventory,
  salesPurchases,
  finance,
  employees,
  reports,
  knowledge,
  backupRestore,
  settings,
}

/// Central offline-first application controller wired 100% to the live encrypted SQLite DB.
class FarmFeloAppController extends ChangeNotifier {
  FarmFeloAppController._({
    required this.db,
    required this.appDataRootDir,
    required this.identityRepo,
    required this.farmRepo,
    required this.animalRepo,
    required this.opsVetRepo,
    required this.financeRepo,
    required this.knowledgeRepo,
    required this.backupService,
    required this.pdfService,
  });

  final FarmFeloDatabase db;
  final String appDataRootDir;
  final IdentityRepository identityRepo;
  final FarmRepository farmRepo;
  final AnimalRepository animalRepo;
  final OperationsAndVetRepository opsVetRepo;
  final InventoryFinanceRepository financeRepo;
  final KnowledgeRepository knowledgeRepo;
  final BackupRestoreService backupService;
  final PdfBackendPort pdfService;

  /// Off until the person turns it on in the settings.
  late final LocalSync localSync = farmFeloSync(db, appDataRootDir, onApplied: _onSynced);

  UserProfileModel? _currentUser;
  FarmModel? _activeFarm;
  List<FarmModel> _farms = <FarmModel>[];
  String _localeCode = 'bn';
  ThemeMode _themeMode = ThemeMode.light;
  bool _useBanglaNumerals = true;
  bool _isLocked = false;
  FarmFeloModule _activeModule = FarmFeloModule.dashboard;
  int _revision = 0;

  UserProfileModel? get currentUser => _currentUser;
  FarmModel? get activeFarm => _activeFarm;
  List<FarmModel> get farms => _farms;
  String get localeCode => _localeCode;
  bool get isBangla => _localeCode == 'bn';
  ThemeMode get themeMode => _themeMode;
  bool get useBanglaNumerals => _useBanglaNumerals;
  bool get isLocked => _isLocked;
  bool get needsOnboarding => _currentUser == null;
  FarmFeloModule get activeModule => _activeModule;
  int get revision => _revision;
  AppStrings get strings => AppStrings(isBangla);

  UserContext get actor {
    final u = _currentUser;
    if (u == null) {
      return const UserContext(userId: 'anonymous', role: FarmRole.readOnlyViewer);
    }
    return UserContext(
      userId: u.id,
      role: u.role,
      activeFarmId: _activeFarm?.id,
    );
  }

  /// Opens the real encrypted database inside OS application support directory (zero hardcoded paths).
  static Future<FarmFeloAppController> bootstrap({
    String? overrideAppDataDir,
    KeyVaultPort? overrideVault,
    PdfBackendPort? overridePdfService,
  }) async {
    final String rootDir;
    if (overrideAppDataDir != null) {
      rootDir = overrideAppDataDir;
    } else {
      final supportDir = await getApplicationSupportDirectory();
      rootDir = p.join(supportDir.path, 'FarmFeloData');
    }
    await Directory(rootDir).create(recursive: true);

    final dbPath = p.join(rootDir, 'farmfelo_encrypted.sqlite');
    final vault = overrideVault ?? SecureStorageKeyVault();
    final db = await FarmFeloDatabase.open(
      dbPath: dbPath,
      vault: vault,
      preMigrationBackupDir: p.join(rootDir, 'pre_migration_snapshots'),
    );

    // Seed foundational reference tables (7 roles, categories, DLS/BLRI/FAO/WOAH starter refs)
    FoundationSeedService.seedReferenceData(db);

    final identityRepo = IdentityRepository(db);
    await identityRepo.registerCurrentDevice(appVersion: kAppVersion);

    final controller = FarmFeloAppController._(
      db: db,
      appDataRootDir: rootDir,
      identityRepo: identityRepo,
      farmRepo: FarmRepository(db),
      animalRepo: AnimalRepository(db),
      opsVetRepo: OperationsAndVetRepository(db),
      financeRepo: InventoryFinanceRepository(db),
      knowledgeRepo: KnowledgeRepository(db, appDataRootDir: rootDir),
      backupService: BackupRestoreService(db: db, appDataRootDir: rootDir),
      pdfService: overridePdfService ?? HarfBuzzBanglaPdfService.fromFlutterAssets(),
    );

    controller.reloadAll(checkLock: true);
    return controller;
  }

  void reloadAll({bool checkLock = false}) {
    final users = identityRepo.listActiveUsers();
    if (users.isEmpty) {
      _currentUser = null;
      _farms = <FarmModel>[];
      _activeFarm = null;
      _isLocked = false;
    } else {
      // Keep selected user if still exists, otherwise pick first
      final keep = _currentUser == null
          ? null
          : users.where((u) => u.id == _currentUser!.id).firstOrNull;
      final lastId = identityRepo.lastUserId();
      _currentUser = keep ?? users.where((u) => u.id == lastId).firstOrNull ?? users.first;

      final prefs = identityRepo.getPreferences(_currentUser!.id);
      _localeCode = prefs.locale;
      _useBanglaNumerals = prefs.useBanglaNumerals;
      _themeMode = switch (prefs.themeMode) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      };
      if (checkLock && _currentUser!.hasPin) {
        _isLocked = true;
      }

      _farms = farmRepo.listFarms();
      if (_farms.isEmpty) {
        _activeFarm = null;
      } else {
        final keepFarm = _activeFarm == null
            ? null
            : _farms.where((f) => f.id == _activeFarm!.id).firstOrNull;
        final prefFarm = prefs.defaultFarmId == null
            ? null
            : _farms.where((f) => f.id == prefs.defaultFarmId).firstOrNull;
        _activeFarm = keepFarm ?? prefFarm ?? _farms.first;
      }
    }
    _revision++;
    notifyListeners();
  }

  /// Rows from another device arrived.
  void _onSynced() {
    final before = _currentUser?.id;
    reloadAll();
    // That device can have removed this profile. Nobody gets into another one without its PIN.
    if (before != null && _currentUser?.id != before && _currentUser?.hasPin == true) lockApp();
  }

  void bumpData() {
    _farms = farmRepo.listFarms();
    if (_activeFarm != null && !_farms.any((f) => f.id == _activeFarm!.id)) {
      _activeFarm = _farms.isNotEmpty ? _farms.first : null;
    } else if (_activeFarm == null && _farms.isNotEmpty) {
      _activeFarm = _farms.first;
    }
    _revision++;
    notifyListeners();
  }

  void selectModule(FarmFeloModule module) {
    if (_activeModule == module) return;
    _activeModule = module;
    notifyListeners();
  }

  void selectFarm(String farmId) {
    final match = _farms.where((f) => f.id == farmId).firstOrNull;
    if (match == null) return;
    _activeFarm = match;
    if (_currentUser != null) {
      identityRepo.updatePreferences(userId: _currentUser!.id, defaultFarmId: match.id);
    }
    _revision++;
    notifyListeners();
  }

  void setLocale(String locale) {
    if (locale != 'bn' && locale != 'en') return;
    _localeCode = locale;
    if (_currentUser != null) {
      identityRepo.updatePreferences(userId: _currentUser!.id, locale: locale);
    }
    notifyListeners();
  }

  void toggleLocale() => setLocale(isBangla ? 'en' : 'bn');

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    if (_currentUser != null) {
      final key = switch (mode) {
        ThemeMode.dark => 'dark',
        ThemeMode.light => 'light',
        ThemeMode.system => 'system',
      };
      identityRepo.updatePreferences(userId: _currentUser!.id, themeMode: key);
    }
    notifyListeners();
  }

  void toggleThemeMode() {
    setThemeMode(_themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }

  void setUseBanglaNumerals(bool enabled) {
    _useBanglaNumerals = enabled;
    if (_currentUser != null) {
      identityRepo.updatePreferences(userId: _currentUser!.id, useBanglaNumerals: enabled);
    }
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required String displayNameBn,
    required FarmRole role,
    required String locale,
    String? phone,
    String? bvcNo,
    String? pin,
    String? initialFarmNameBn,
    String initialFarmType = 'mixed',
    String divisionBn = 'ঢাকা',
    String districtBn = 'ঢাকা',
    bool loadSampleData = false,
  }) async {
    final user = await identityRepo.createUserProfile(
      displayNameBn: displayNameBn,
      role: role,
      phone: phone,
      bvcRegistrationNo: bvcNo,
      pin: pin,
      locale: locale,
      themeMode: 'light',
    );
    _currentUser = user;
    identityRepo.rememberUser(user.id);
    _localeCode = locale;
    _isLocked = false;

    if (loadSampleData) {
      SampleBangladeshDataSeeder.loadSampleData(db, ownerUserId: user.id);
    } else if (initialFarmNameBn != null && initialFarmNameBn.trim().isNotEmpty) {
      final farmOwnerCtx = UserContext(userId: user.id, role: FarmRole.farmOwner);
      farmRepo.createFarm(
        actor: farmOwnerCtx,
        nameBn: initialFarmNameBn.trim(),
        farmType: initialFarmType,
        phone: phone,
        divisionBn: divisionBn,
        districtBn: districtBn,
      );
    }
    reloadAll(checkLock: false);
  }

  void loadSampleBangladeshDataset() {
    final u = _currentUser;
    if (u == null) return;
    SampleBangladeshDataSeeder.loadSampleData(db, ownerUserId: u.id);
    reloadAll(checkLock: false);
  }

  void switchActiveUserProfile(String userId) {
    final users = identityRepo.listActiveUsers();
    final target = users.where((u) => u.id == userId).firstOrNull;
    if (target == null) return;
    _currentUser = target;
    identityRepo.rememberUser(target.id);
    _isLocked = target.hasPin;
    _revision++;
    notifyListeners();
  }

  Future<bool> unlockWithPin(String pin) async {
    final u = _currentUser;
    if (u == null) return true;
    final ok = await identityRepo.verifyUserPin(userId: u.id, pin: pin);
    if (ok) {
      _isLocked = false;
      notifyListeners();
    }
    return ok;
  }

  void lockApp() {
    if (_currentUser?.hasPin == true) {
      _isLocked = true;
      notifyListeners();
    }
  }

  void unlockFromBiometric() {
    _isLocked = false;
    notifyListeners();
  }

  @override
  void dispose() {
    localSync.dispose();
    pdfService.dispose();
    db.close();
    super.dispose();
  }
}
