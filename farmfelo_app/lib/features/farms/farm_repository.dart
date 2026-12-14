import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/utilities/formatters.dart';

class FarmModel {
  const FarmModel({
    required this.id,
    required this.ownerUserId,
    required this.nameBn,
    required this.nameEn,
    required this.farmType,
    this.phone,
    this.registrationNo = '',
    this.divisionBn = '',
    this.districtBn = '',
    this.upazilaBn = '',
    this.addressLine = '',
    this.notes,
  });

  final String id;
  final String ownerUserId;
  final String nameBn;
  final String nameEn;
  final String farmType;
  final String? phone;
  final String registrationNo;
  final String divisionBn;
  final String districtBn;
  final String upazilaBn;
  final String addressLine;
  final String? notes;
}

class ShedModel {
  const ShedModel({
    required this.id,
    required this.farmId,
    required this.code,
    required this.nameBn,
    required this.nameEn,
    required this.shedKind,
    required this.capacity,
    required this.currentOccupancy,
  });

  final String id;
  final String farmId;
  final String code;
  final String nameBn;
  final String nameEn;
  final String shedKind;
  final int capacity;
  final int currentOccupancy;

  double get utilizationPct => capacity <= 0 ? 0 : (currentOccupancy / capacity) * 100.0;
}

class EmployeeModel {
  const EmployeeModel({
    required this.id,
    required this.farmId,
    required this.fullNameBn,
    required this.designation,
    this.phone,
    required this.monthlySalaryPoisha,
    required this.joinDate,
    required this.isActive,
  });

  final String id;
  final String farmId;
  final String fullNameBn;
  final String designation;
  final String? phone;
  final int monthlySalaryPoisha;
  final String joinDate;
  final bool isActive;
}

/// Core 2 Repository — Multi-Farm Management, Sheds/Pens, Employees, Customers & Suppliers.
class FarmRepository {
  FarmRepository(this.db);

  final FarmFeloDatabase db;

  List<FarmModel> listFarms() {
    final rows = db.select('''
      SELECT f.id, f.owner_user_id, f.name_bn, f.name_en, f.farm_type,
             f.phone, f.registration_no, f.notes,
             COALESCE(l.division_bn, '') AS division_bn,
             COALESCE(l.district_bn, '') AS district_bn,
             COALESCE(l.upazila_bn, '') AS upazila_bn,
             COALESCE(l.address_line, '') AS address_line
      FROM farms f
      LEFT JOIN farm_locations l ON l.farm_id = f.id
      WHERE f.is_active = 1 AND f.deleted_at_utc IS NULL
      GROUP BY f.id
      ORDER BY f.created_at_utc ASC;
    ''');
    return rows.map((r) {
      return FarmModel(
        id: r['id'] as String,
        ownerUserId: r['owner_user_id'] as String,
        nameBn: r['name_bn'] as String,
        nameEn: r['name_en'] as String,
        farmType: r['farm_type'] as String,
        phone: r['phone'] as String?,
        registrationNo: (r['registration_no'] as String?) ?? '',
        divisionBn: r['division_bn'] as String,
        districtBn: r['district_bn'] as String,
        upazilaBn: r['upazila_bn'] as String,
        addressLine: r['address_line'] as String,
        notes: r['notes'] as String?,
      );
    }).toList();
  }

  FarmModel createFarm({
    required UserContext actor,
    required String nameBn,
    String? nameEn,
    required String farmType,
    String? phone,
    String registrationNo = '',
    String divisionBn = '',
    String districtBn = '',
    String upazilaBn = '',
    String addressLine = '',
    String? notes,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.farmWrite);
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    final resolvedEn = (nameEn?.trim().isNotEmpty == true) ? nameEn!.trim() : nameBn.trim();

    db.transaction(() {
      db.execute(
        'INSERT INTO farms '
        '(id, owner_user_id, name_bn, name_en, farm_type, phone, registration_no, notes, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
        <Object?>[
          id,
          actor.userId,
          nameBn.trim(),
          resolvedEn,
          farmType,
          phone?.trim(),
          registrationNo.trim(),
          notes?.trim(),
          now,
          now,
        ],
      );
      db.execute(
        'INSERT INTO farm_locations (id, farm_id, division_bn, district_bn, upazila_bn, address_line, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          FarmFeloFormatters.newId(),
          id,
          divisionBn.trim(),
          districtBn.trim(),
          upazilaBn.trim(),
          addressLine.trim(),
          now,
        ],
      );
      db.execute(
        'INSERT INTO farm_members (id, farm_id, user_id, role_code, is_active, joined_at_utc) '
        'VALUES (?, ?, ?, ?, 1, ?);',
        <Object?>[FarmFeloFormatters.newId(), id, actor.userId, actor.role.code, now],
      );
      // Every new farm gets a default Cash Drawer account so cashbook is immediately ready
      db.execute(
        'INSERT INTO financial_accounts '
        '(id, farm_id, name_bn, name_en, account_type, provider_name, opening_balance_poisha, current_balance_poisha, is_active, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, 0, 0, 1, ?, ?);',
        <Object?>[
          FarmFeloFormatters.newId(),
          id,
          'খামার নগদ ক্যাশ',
          'Farm Cash Drawer',
          'cash',
          'Cash',
          now,
          now,
        ],
      );
    });

    return FarmModel(
      id: id,
      ownerUserId: actor.userId,
      nameBn: nameBn.trim(),
      nameEn: resolvedEn,
      farmType: farmType,
      phone: phone?.trim(),
      registrationNo: registrationNo.trim(),
      divisionBn: divisionBn.trim(),
      districtBn: districtBn.trim(),
      upazilaBn: upazilaBn.trim(),
      addressLine: addressLine.trim(),
      notes: notes?.trim(),
    );
  }

  List<ShedModel> listSheds(String farmId) {
    final rows = db.select('''
      SELECT s.id, s.farm_id, s.code, s.name_bn, s.name_en, s.shed_kind, s.capacity,
             (SELECT COUNT(*) FROM animal_registry a
              WHERE a.current_shed_id = s.id AND a.status IN ('active', 'quarantine') AND a.deleted_at_utc IS NULL)
             + COALESCE((SELECT SUM(pb.current_count) FROM poultry_batches pb
              WHERE pb.shed_id = s.id AND pb.status = 'active' AND pb.deleted_at_utc IS NULL), 0) AS occupancy
      FROM farm_sheds s
      WHERE s.farm_id = ? AND s.deleted_at_utc IS NULL
      ORDER BY s.code ASC;
    ''', <Object?>[farmId]);
    return rows.map((r) {
      return ShedModel(
        id: r['id'] as String,
        farmId: r['farm_id'] as String,
        code: r['code'] as String,
        nameBn: r['name_bn'] as String,
        nameEn: r['name_en'] as String,
        shedKind: r['shed_kind'] as String,
        capacity: r['capacity'] as int,
        currentOccupancy: (r['occupancy'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  String createShed({
    required UserContext actor,
    required String farmId,
    required String code,
    required String nameBn,
    String? nameEn,
    required String shedKind,
    required int capacity,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.farmWrite);
    if (capacity < 0) throw ArgumentError('Shed capacity cannot be negative.');
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    db.execute(
      'INSERT INTO farm_sheds (id, farm_id, code, name_bn, name_en, shed_kind, capacity, created_at_utc, updated_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
      <Object?>[
        id,
        farmId,
        code.trim().toUpperCase(),
        nameBn.trim(),
        (nameEn?.trim().isNotEmpty == true) ? nameEn!.trim() : nameBn.trim(),
        shedKind,
        capacity,
        now,
        now,
      ],
    );
    return id;
  }

  List<EmployeeModel> listEmployees(String farmId) {
    final rows = db.select(
      'SELECT * FROM employees WHERE farm_id = ? AND deleted_at_utc IS NULL ORDER BY full_name_bn ASC;',
      <Object?>[farmId],
    );
    return rows.map((r) {
      return EmployeeModel(
        id: r['id'] as String,
        farmId: r['farm_id'] as String,
        fullNameBn: r['full_name_bn'] as String,
        designation: r['designation'] as String,
        phone: r['phone'] as String?,
        monthlySalaryPoisha: r['monthly_salary_poisha'] as int,
        joinDate: r['join_date'] as String,
        isActive: (r['is_active'] as int) == 1,
      );
    }).toList();
  }

  String createEmployee({
    required UserContext actor,
    required String farmId,
    required String fullNameBn,
    required String designation,
    String? phone,
    required int monthlySalaryPoisha,
    String? joinDate,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.farmWrite);
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    db.execute(
      'INSERT INTO employees (id, farm_id, full_name_bn, full_name_en, designation, phone, monthly_salary_poisha, join_date, is_active, created_at_utc, updated_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?);',
      <Object?>[
        id,
        farmId,
        fullNameBn.trim(),
        fullNameBn.trim(),
        designation.trim(),
        phone?.trim(),
        monthlySalaryPoisha,
        joinDate ?? FarmFeloFormatters.todayIsoDate(),
        now,
        now,
      ],
    );
    return id;
  }

  void markAttendance({
    required UserContext actor,
    required String farmId,
    required String employeeId,
    required String dateIso,
    required String status,
    String? notes,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.operationsWrite);
    db.execute(
      'INSERT OR REPLACE INTO employee_attendance '
      '(id, farm_id, employee_id, attendance_date, status, notes, recorded_by_user_id, created_at_utc) '
      'VALUES (COALESCE((SELECT id FROM employee_attendance WHERE employee_id=? AND attendance_date=?), ?), ?, ?, ?, ?, ?, ?, ?);',
      <Object?>[
        employeeId,
        dateIso,
        FarmFeloFormatters.newId(),
        farmId,
        employeeId,
        dateIso,
        status,
        notes,
        actor.userId,
        FarmFeloFormatters.nowUtcIso(),
      ],
    );
  }

  List<Map<String, Object?>> listCustomers(String farmId) {
    return db
        .select('SELECT * FROM customers WHERE farm_id = ? AND deleted_at_utc IS NULL ORDER BY name_bn ASC;', <Object?>[farmId])
        .map((r) => Map<String, Object?>.from(r))
        .toList();
  }

  String createCustomer({
    required UserContext actor,
    required String farmId,
    required String nameBn,
    String? phone,
    String customerType = 'retail',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.farmWrite);
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    db.execute(
      'INSERT INTO customers (id, farm_id, name_bn, name_en, phone, customer_type, created_at_utc, updated_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
      <Object?>[id, farmId, nameBn.trim(), nameBn.trim(), phone?.trim(), customerType, now, now],
    );
    return id;
  }

  List<Map<String, Object?>> listSuppliers(String farmId) {
    return db
        .select('SELECT * FROM suppliers WHERE farm_id = ? AND deleted_at_utc IS NULL ORDER BY name_bn ASC;', <Object?>[farmId])
        .map((r) => Map<String, Object?>.from(r))
        .toList();
  }

  String createSupplier({
    required UserContext actor,
    required String farmId,
    required String nameBn,
    String? phone,
    String supplierType = 'feed',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.farmWrite);
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    db.execute(
      'INSERT INTO suppliers (id, farm_id, name_bn, name_en, phone, supplier_type, created_at_utc, updated_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
      <Object?>[id, farmId, nameBn.trim(), nameBn.trim(), phone?.trim(), supplierType, now, now],
    );
    return id;
  }
}
