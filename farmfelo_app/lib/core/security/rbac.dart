/// Granular Role-Based Access Control (RBAC) and Veterinary Provenance Guards.
/// Enforced at BOTH UI navigation AND Repository/Service layers (never UI-only!).
enum FarmRole {
  farmOwner('farm_owner', 'খামার মালিক', 'Farm Owner'),
  farmManager('farm_manager', 'খামার ব্যবস্থাপক', 'Farm Manager'),
  farmWorker('farm_worker', 'খামার কর্মী', 'Farm Worker'),
  petOwner('pet_owner', 'পোষা প্রাণীর মালিক', 'Pet Owner'),
  veterinarian('veterinarian', 'পশু চিকিৎসক', 'Veterinarian'),
  clinicStaff('clinic_staff', 'ক্লিনিক সহকারী', 'Clinic Staff'),
  readOnlyViewer('read_only_viewer', 'পর্যবেক্ষক', 'Read-Only Viewer');

  const FarmRole(this.code, this.labelBn, this.labelEn);
  final String code;
  final String labelBn;
  final String labelEn;

  String get nameBn => labelBn;
  String get nameEn => labelEn;

  static FarmRole fromCode(String code) {
    return FarmRole.values.firstWhere(
      (r) => r.code == code,
      orElse: () => FarmRole.readOnlyViewer,
    );
  }
}

enum ProvenanceKind {
  ownerReported('owner_reported', 'মালিক-প্রদত্ত', 'Owner-Reported'),
  workerObservation('worker_observation', 'কর্মী-পর্যবেক্ষণ', 'Worker Observation'),
  vetAuthored('vet_authored', 'চিকিৎসক-নথিভুক্ত', 'Vet-Authored'),
  importedReference('imported_reference', 'আমদানিকৃত রেফারেন্স', 'Imported Reference'),
  systemCalculated('system_calculated', 'সিস্টেম-গণনাকৃত', 'System Calculated');

  const ProvenanceKind(this.code, this.labelBn, this.labelEn);
  final String code;
  final String labelBn;
  final String labelEn;

  static ProvenanceKind fromCode(String code) {
    return ProvenanceKind.values.firstWhere(
      (p) => p.code == code,
      orElse: () => ProvenanceKind.ownerReported,
    );
  }
}

/// Authenticated local actor passed into every repository mutation.
final class UserContext {
  const UserContext({
    required this.userId,
    required this.role,
    this.activeFarmId,
  });

  final String userId;
  final FarmRole role;
  final String? activeFarmId;
}

final class PermissionKeys {
  static const String farmRead = 'farm.read';
  static const String farmWrite = 'farm.write';
  static const String farmDelete = 'farm.delete';
  static const String animalRead = 'animal.read';
  static const String animalWrite = 'animal.write';
  static const String operationsWrite = 'operations.write';
  static const String healthObservationWrite = 'health.observation.write';
  static const String clinicalExamWrite = 'clinical.exam.write';
  static const String clinicalDiagnosisWrite = 'clinical.diagnosis.write';
  static const String clinicalPrescriptionWrite = 'clinical.prescription.write';
  static const String inventoryRead = 'inventory.read';
  static const String inventoryWrite = 'inventory.write';
  static const String financeRead = 'finance.read';
  static const String financeWrite = 'finance.write';
  static const String knowledgeRead = 'knowledge.read';
  static const String knowledgeImport = 'knowledge.import';
  static const String knowledgeApprove = 'knowledge.approve';
  static const String backupCreate = 'backup.create';
  static const String backupRestore = 'backup.restore';
  static const String exportReports = 'report.export';
  static const String userManage = 'user.manage';
}

final class PermissionDeniedException implements Exception {
  const PermissionDeniedException(this.permission, this.message);
  final String permission;
  final String message;

  @override
  String toString() => 'PermissionDeniedException($permission): $message';
}

/// Evaluates granular permissions & enforces strict veterinary clinical authorship protection.
final class RbacPolicyService {
  static final Map<FarmRole, Set<String>> _roleGrants = <FarmRole, Set<String>>{
    FarmRole.farmOwner: <String>{
      PermissionKeys.farmRead,
      PermissionKeys.farmWrite,
      PermissionKeys.farmDelete,
      PermissionKeys.animalRead,
      PermissionKeys.animalWrite,
      PermissionKeys.operationsWrite,
      PermissionKeys.healthObservationWrite,
      PermissionKeys.inventoryRead,
      PermissionKeys.inventoryWrite,
      PermissionKeys.financeRead,
      PermissionKeys.financeWrite,
      PermissionKeys.knowledgeRead,
      PermissionKeys.knowledgeImport,
      PermissionKeys.backupCreate,
      PermissionKeys.backupRestore,
      PermissionKeys.exportReports,
      PermissionKeys.userManage,
    },
    FarmRole.farmManager: <String>{
      PermissionKeys.farmRead,
      PermissionKeys.farmWrite,
      PermissionKeys.animalRead,
      PermissionKeys.animalWrite,
      PermissionKeys.operationsWrite,
      PermissionKeys.healthObservationWrite,
      PermissionKeys.inventoryRead,
      PermissionKeys.inventoryWrite,
      PermissionKeys.financeRead,
      PermissionKeys.financeWrite,
      PermissionKeys.knowledgeRead,
      PermissionKeys.knowledgeImport,
      PermissionKeys.backupCreate,
      PermissionKeys.exportReports,
    },
    FarmRole.farmWorker: <String>{
      PermissionKeys.farmRead,
      PermissionKeys.animalRead,
      PermissionKeys.operationsWrite,
      PermissionKeys.healthObservationWrite,
      PermissionKeys.inventoryRead,
      PermissionKeys.knowledgeRead,
    },
    FarmRole.petOwner: <String>{
      PermissionKeys.farmRead,
      PermissionKeys.farmWrite,
      PermissionKeys.animalRead,
      PermissionKeys.animalWrite,
      PermissionKeys.operationsWrite,
      PermissionKeys.healthObservationWrite,
      PermissionKeys.knowledgeRead,
      PermissionKeys.knowledgeImport,
      PermissionKeys.backupCreate,
      PermissionKeys.backupRestore,
      PermissionKeys.exportReports,
    },
    FarmRole.veterinarian: <String>{
      PermissionKeys.farmRead,
      PermissionKeys.animalRead,
      PermissionKeys.animalWrite,
      PermissionKeys.operationsWrite,
      PermissionKeys.healthObservationWrite,
      PermissionKeys.clinicalExamWrite,
      PermissionKeys.clinicalDiagnosisWrite,
      PermissionKeys.clinicalPrescriptionWrite,
      PermissionKeys.inventoryRead,
      PermissionKeys.financeRead,
      PermissionKeys.financeWrite,
      PermissionKeys.knowledgeRead,
      PermissionKeys.knowledgeImport,
      PermissionKeys.knowledgeApprove,
      PermissionKeys.backupCreate,
      PermissionKeys.backupRestore,
      PermissionKeys.exportReports,
    },
    FarmRole.clinicStaff: <String>{
      PermissionKeys.farmRead,
      PermissionKeys.animalRead,
      PermissionKeys.animalWrite,
      PermissionKeys.operationsWrite,
      PermissionKeys.healthObservationWrite,
      PermissionKeys.inventoryRead,
      PermissionKeys.inventoryWrite,
      PermissionKeys.financeRead,
      PermissionKeys.financeWrite,
      PermissionKeys.knowledgeRead,
      PermissionKeys.exportReports,
    },
    FarmRole.readOnlyViewer: <String>{
      PermissionKeys.farmRead,
      PermissionKeys.animalRead,
      PermissionKeys.inventoryRead,
      PermissionKeys.financeRead,
      PermissionKeys.knowledgeRead,
      PermissionKeys.exportReports,
    },
  };

  static Set<String> permissionsForRole(FarmRole role) =>
      Set<String>.unmodifiable(_roleGrants[role] ?? const <String>{});

  static bool hasPermission(UserContext actor, String permission) {
    return _roleGrants[actor.role]?.contains(permission) ?? false;
  }

  static void requirePermission(UserContext actor, String permission) {
    if (!hasPermission(actor, permission)) {
      throw PermissionDeniedException(
        permission,
        'Role "${actor.role.code}" does not grant "$permission".',
      );
    }
  }

  /// Enforces strict veterinary provenance separation:
  /// - ONLY `FarmRole.veterinarian` may author or overwrite `vet_authored` clinical records.
  /// - `read_only_viewer` cannot write any health/clinical records at all.
  static void requireClinicalWrite(
    UserContext actor,
    ProvenanceKind requestedProvenance, {
    ProvenanceKind? existingRecordProvenance,
  }) {
    final isVet = actor.role == FarmRole.veterinarian;
    if (existingRecordProvenance == ProvenanceKind.vetAuthored && !isVet) {
      throw const PermissionDeniedException(
        PermissionKeys.clinicalDiagnosisWrite,
        'Non-veterinarian users cannot overwrite veterinarian-authored clinical records.',
      );
    }
    if (requestedProvenance == ProvenanceKind.vetAuthored && !isVet) {
      throw const PermissionDeniedException(
        PermissionKeys.clinicalDiagnosisWrite,
        'Only a registered veterinarian role may author clinical exam findings, diagnoses, or prescriptions.',
      );
    }
    requirePermission(actor, PermissionKeys.healthObservationWrite);
  }
}
