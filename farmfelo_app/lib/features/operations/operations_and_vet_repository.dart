import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/utilities/formatters.dart';

class WithdrawalAlertModel {
  const WithdrawalAlertModel({
    required this.id,
    required this.productType,
    required this.medicineName,
    required this.clearanceAtUtc,
    required this.withdrawalDays,
    this.animalId,
    this.animalLabel,
    this.batchId,
    this.batchCode,
  });

  final String id;
  final String productType; // 'milk' | 'meat' | 'egg'
  final String medicineName;
  final String clearanceAtUtc;
  final int withdrawalDays;
  final String? animalId;
  final String? animalLabel;
  final String? batchId;
  final String? batchCode;

  int remainingHours(DateTime nowUtc) {
    final clear = DateTime.tryParse(clearanceAtUtc)?.toUtc();
    if (clear == null) return 0;
    final diff = clear.difference(nowUtc).inHours;
    return diff < 0 ? 0 : diff;
  }
}

class ClinicalVisitSummary {
  const ClinicalVisitSummary({
    required this.id,
    required this.caseCode,
    required this.visitDate,
    required this.visitType,
    required this.status,
    required this.patientCode,
    required this.patientNameBn,
    required this.speciesLabel,
    required this.clientNameBn,
    required this.vetNameBn,
    required this.consultationFeePoisha,
    this.animalId,
    this.chiefComplaintBn,
    this.latestDiagnosisBn,
  });

  final String id;
  final String caseCode;
  final String visitDate;
  final String visitType;
  final String status;
  final String patientCode;
  final String patientNameBn;
  final String speciesLabel;
  final String clientNameBn;
  final String vetNameBn;
  final int consultationFeePoisha;
  final String? animalId;
  final String? chiefComplaintBn;
  final String? latestDiagnosisBn;
}

class ClinicalSoapDetail {
  const ClinicalSoapDetail({
    required this.visit,
    required this.complaints,
    required this.observations,
    required this.diagnoses,
    required this.treatments,
    required this.prescriptions,
    required this.withdrawals,
  });

  final ClinicalVisitSummary visit;
  final List<Map<String, Object?>> complaints;
  final List<Map<String, Object?>> observations;
  final List<Map<String, Object?>> diagnoses;
  final List<Map<String, Object?>> treatments;
  final List<Map<String, Object?>> prescriptions;
  final List<WithdrawalAlertModel> withdrawals;
}

/// Core 4 Repository — Daily Operations, Tasks, Breeding, Vaccinations,
/// Veterinary SOAP Clinical Desk (zero AI diagnosis, strict provenance) & Withdrawal Periods.
class OperationsAndVetRepository {
  OperationsAndVetRepository(this.db);

  final FarmFeloDatabase db;

  /// Pure domain helper calculating withdrawal clearance UTC timestamp.
  static DateTime calculateWithdrawalClearance({
    required DateTime administeredAtUtc,
    required int withdrawalDays,
  }) {
    if (withdrawalDays <= 0) return administeredAtUtc.toUtc();
    return administeredAtUtc.toUtc().add(Duration(days: withdrawalDays));
  }

  /// Returns all currently active medicine withdrawal warnings for a farm (or animal/batch).
  List<WithdrawalAlertModel> listActiveWithdrawals({
    String? farmId,
    String? animalId,
    String? batchId,
    String? productType,
    DateTime? atUtc,
  }) {
    final nowIso = (atUtc ?? DateTime.now().toUtc()).toIso8601String();
    final where = <String>['wp.is_active = 1', 'wp.clearance_at_utc > ?'];
    final args = <Object?>[nowIso];
    if (farmId != null) {
      where.add('wp.farm_id = ?');
      args.add(farmId);
    }
    if (animalId != null) {
      where.add('wp.animal_id = ?');
      args.add(animalId);
    }
    if (batchId != null) {
      where.add('wp.batch_id = ?');
      args.add(batchId);
    }
    if (productType != null) {
      where.add('wp.product_type = ?');
      args.add(productType);
    }

    final rows = db.select('''
      SELECT wp.*, a.name_bn AS animal_name_bn, a.tag_code AS animal_tag,
             pb.batch_code
      FROM withdrawal_periods wp
      LEFT JOIN animal_registry a ON a.id = wp.animal_id
      LEFT JOIN poultry_batches pb ON pb.id = wp.batch_id
      WHERE ${where.join(' AND ')}
      ORDER BY wp.clearance_at_utc ASC;
    ''', args);

    return rows.map((r) {
      final tag = r['animal_tag'] as String?;
      final name = r['animal_name_bn'] as String?;
      return WithdrawalAlertModel(
        id: r['id'] as String,
        productType: r['product_type'] as String,
        medicineName: r['medicine_name'] as String,
        clearanceAtUtc: r['clearance_at_utc'] as String,
        withdrawalDays: r['withdrawal_days'] as int,
        animalId: r['animal_id'] as String?,
        animalLabel: name == null ? null : '$name${tag != null ? ' ($tag)' : ''}',
        batchId: r['batch_id'] as String?,
        batchCode: r['batch_code'] as String?,
      );
    }).toList();
  }

  /// Logs a milk record. Automatically flags `discarded_for_withdrawal = 1` if the animal
  /// has an active milk withdrawal period unless caller explicitly handles it, and returns
  /// whether a withdrawal warning was active!
  ({String recordId, bool activeWithdrawalWarning}) logMilkProduction({
    required UserContext actor,
    required String farmId,
    required String animalId,
    required String recordDate,
    required String session, // morning | afternoon | evening | daily_total
    required int volumeMl,
    double? fatPct,
    bool forceDiscard = false,
    String? notes,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.operationsWrite);
    if (volumeMl < 0) throw ArgumentError('Milk volume cannot be negative.');
    final activeMilkWp = listActiveWithdrawals(animalId: animalId, productType: 'milk');
    final mustDiscard = forceDiscard || activeMilkWp.isNotEmpty;
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();

    db.transaction(() {
      db.execute(
        'INSERT INTO milk_records '
        '(id, farm_id, animal_id, record_date, session, volume_ml, fat_pct, discarded_for_withdrawal, notes, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[id, farmId, animalId, recordDate, session, volumeMl, fatPct, mustDiscard ? 1 : 0, notes, actor.userId, now],
      );
      db.execute(
        'INSERT INTO daily_operations (id, farm_id, op_date, op_type, summary_bn, reference_entity_id, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          FarmFeloFormatters.newId(),
          farmId,
          recordDate,
          'milk',
          'দুধ দোহন: ${(volumeMl / 1000).toStringAsFixed(1)} লি.${mustDiscard ? ' (প্রত্যাহার সতর্কতা — বাতিল)' : ''}',
          id,
          actor.userId,
          now,
        ],
      );
    });
    return (recordId: id, activeWithdrawalWarning: activeMilkWp.isNotEmpty);
  }

  List<Map<String, Object?>> listMilkRecords(String farmId, {int limit = 100}) {
    return db.select('''
      SELECT m.*, a.name_bn AS animal_name_bn, a.tag_code
      FROM milk_records m
      JOIN animal_registry a ON a.id = m.animal_id
      WHERE m.farm_id = ?
      ORDER BY m.record_date DESC, m.created_at_utc DESC
      LIMIT ?;
    ''', <Object?>[farmId, limit]).map((r) => Map<String, Object?>.from(r)).toList();
  }

  String logFeedRecord({
    required UserContext actor,
    required String farmId,
    required String feedName,
    required int qtyGrams,
    String? animalId,
    String? batchId,
    String? shedId,
    String? recordDate,
    String? notes,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.operationsWrite);
    if (qtyGrams <= 0) throw ArgumentError('Feed quantity must be positive.');
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    final dt = recordDate ?? FarmFeloFormatters.todayIsoDate();
    db.transaction(() {
      db.execute(
        'INSERT INTO feed_records (id, farm_id, animal_id, batch_id, shed_id, feed_name, qty_grams, record_date, notes, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[id, farmId, animalId, batchId, shedId, feedName.trim(), qtyGrams, dt, notes, actor.userId, now],
      );
      db.execute(
        'INSERT INTO daily_operations (id, farm_id, op_date, op_type, summary_bn, reference_entity_id, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), farmId, dt, 'feed', 'খাদ্য প্রদান: $feedName (${(qtyGrams / 1000).toStringAsFixed(1)} কেজি)', id, actor.userId, now],
      );
    });
    return id;
  }

  String createTask({
    required UserContext actor,
    required String farmId,
    required String titleBn,
    String? titleEn,
    String category = 'general',
    String priority = 'medium',
    required String dueDate,
    String? notes,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.operationsWrite);
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    db.execute(
      'INSERT INTO tasks (id, farm_id, title_bn, title_en, category, priority, status, due_date, notes, created_by_user_id, created_at_utc, updated_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
      <Object?>[
        id,
        farmId,
        titleBn.trim(),
        titleEn?.trim() ?? titleBn.trim(),
        category,
        priority,
        'pending',
        dueDate,
        notes,
        actor.userId,
        now,
        now,
      ],
    );
    return id;
  }

  void completeTask({
    required UserContext actor,
    required String taskId,
    String completionNotes = '',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.operationsWrite);
    final now = FarmFeloFormatters.nowUtcIso();
    db.transaction(() {
      db.execute(
        "UPDATE tasks SET status = 'completed', updated_at_utc = ? WHERE id = ?;",
        <Object?>[now, taskId],
      );
      db.execute(
        'INSERT INTO task_completions (id, task_id, completed_by_user_id, completion_notes, completed_at_utc) '
        'VALUES (?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), taskId, actor.userId, completionNotes, now],
      );
    });
  }

  List<Map<String, Object?>> listTasks(String farmId, {String? status}) {
    final where = <String>['farm_id = ?'];
    final args = <Object?>[farmId];
    if (status != null && status != 'all') {
      where.add('status = ?');
      args.add(status);
    }
    return db
        .select('SELECT * FROM tasks WHERE ${where.join(' AND ')} ORDER BY CASE status WHEN \'pending\' THEN 0 WHEN \'in_progress\' THEN 1 ELSE 2 END, due_date ASC;', args)
        .map((r) => Map<String, Object?>.from(r))
        .toList();
  }

  String recordVaccination({
    required UserContext actor,
    required String farmId,
    String? animalId,
    String? batchId,
    required String vaccineName,
    String diseaseTarget = '',
    String doseText = '',
    String route = 'SC',
    required String administeredDate,
    String? nextDueDate,
    String? notes,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.healthObservationWrite);
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    final provenance = actor.role == FarmRole.veterinarian
        ? ProvenanceKind.vetAuthored.code
        : ProvenanceKind.ownerReported.code;

    db.transaction(() {
      db.execute(
        'INSERT INTO vaccination_records '
        '(id, farm_id, animal_id, batch_id, vaccine_name, disease_target, dose_text, route, administered_date, next_due_date, provenance_kind, administered_by_user_id, notes, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          id,
          farmId,
          animalId,
          batchId,
          vaccineName.trim(),
          diseaseTarget.trim(),
          doseText.trim(),
          route,
          administeredDate,
          nextDueDate,
          provenance,
          actor.userId,
          notes,
          now,
        ],
      );
      if (nextDueDate != null && nextDueDate.isNotEmpty) {
        db.execute(
          'INSERT INTO reminders (id, user_id, farm_id, title_bn, body_bn, category, remind_at_utc, linked_entity_type, linked_entity_id, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
          <Object?>[
            FarmFeloFormatters.newId(),
            actor.userId,
            farmId,
            'টিকার পরবর্তী তারিখ: $vaccineName',
            diseaseTarget,
            'vaccination',
            '${nextDueDate}T03:00:00Z',
            'vaccination_record',
            id,
            now,
          ],
        );
      }
    });
    return id;
  }

  List<Map<String, Object?>> listVaccinations({required String farmId, String? animalId}) {
    final where = <String>['v.farm_id = ?'];
    final args = <Object?>[farmId];
    if (animalId != null) {
      where.add('v.animal_id = ?');
      args.add(animalId);
    }
    return db.select('''
      SELECT v.*, a.name_bn AS animal_name_bn, a.tag_code, pb.batch_code
      FROM vaccination_records v
      LEFT JOIN animal_registry a ON a.id = v.animal_id
      LEFT JOIN poultry_batches pb ON pb.id = v.batch_id
      WHERE ${where.join(' AND ')}
      ORDER BY v.administered_date DESC;
    ''', args).map((r) => Map<String, Object?>.from(r)).toList();
  }

  String recordBreedingEvent({
    required UserContext actor,
    required String animalId,
    required String eventType, // heat | natural_mating | ai
    required String eventDate,
    String? semenStrawCode,
    String? technicianName,
    String? expectedCalvingDate,
    String? notes,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.operationsWrite);
    final id = FarmFeloFormatters.newId();
    db.execute(
      'INSERT INTO breeding_records (id, animal_id, event_type, event_date, semen_straw_code, technician_name, expected_calving_date, notes, recorded_by_user_id, created_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
      <Object?>[
        id,
        animalId,
        eventType,
        eventDate,
        semenStrawCode,
        technicianName,
        expectedCalvingDate,
        notes,
        actor.userId,
        FarmFeloFormatters.nowUtcIso(),
      ],
    );
    return id;
  }

  // ==================== VETERINARY CLINICAL DESK (SOAP) ====================

  List<ClinicalVisitSummary> listClinicalVisits({String? farmId, int limit = 100}) {
    final where = farmId != null ? 'WHERE v.farm_id = ?' : '';
    final args = <Object?>[if (farmId != null) farmId, limit];

    final rows = db.select('''
      SELECT v.id, v.case_code, v.visit_date, v.visit_type, v.status, v.consultation_fee_poisha,
             p.patient_code, p.display_name_bn AS patient_name_bn, p.species_label, p.animal_id,
             c.full_name_bn AS client_name_bn,
             u.display_name_bn AS vet_name_bn,
             (SELECT cc.chief_complaint_bn FROM clinical_complaints cc WHERE cc.visit_id = v.id ORDER BY cc.created_at_utc DESC LIMIT 1) AS complaint_bn,
             (SELECT cd.diagnosis_name_bn FROM clinical_diagnoses cd WHERE cd.visit_id = v.id ORDER BY cd.created_at_utc DESC LIMIT 1) AS diag_bn
      FROM clinical_visits v
      JOIN clinical_patients p ON p.id = v.patient_id
      JOIN clinical_clients c ON c.id = v.client_id
      JOIN user_profiles u ON u.id = v.attending_vet_user_id
      $where
      ORDER BY v.visit_date DESC, v.created_at_utc DESC
      LIMIT ?;
    ''', args);

    return rows.map((r) {
      return ClinicalVisitSummary(
        id: r['id'] as String,
        caseCode: r['case_code'] as String,
        visitDate: r['visit_date'] as String,
        visitType: r['visit_type'] as String,
        status: r['status'] as String,
        patientCode: r['patient_code'] as String,
        patientNameBn: r['patient_name_bn'] as String,
        speciesLabel: r['species_label'] as String,
        clientNameBn: r['client_name_bn'] as String,
        vetNameBn: r['vet_name_bn'] as String,
        consultationFeePoisha: r['consultation_fee_poisha'] as int,
        animalId: r['animal_id'] as String?,
        chiefComplaintBn: r['complaint_bn'] as String?,
        latestDiagnosisBn: r['diag_bn'] as String?,
      );
    }).toList();
  }

  /// Opens a complete SOAP clinical visit with strict separation:
  /// - S (Subjective complaint): owner-reported (`owner_reported`)
  /// - O (Objective exam), A (Assessment/Diagnosis), P (Treatment + Prescription + Withdrawal):
  ///   STRICTLY requires `FarmRole.veterinarian` via `RbacPolicyService.requireClinicalWrite`!
  String createFullVetSoapVisit({
    required UserContext vetActor,
    required String farmId,
    required String clientNameBn,
    String clientPhone = '',
    String clientType = 'farm_client',
    String? animalId,
    String? batchId,
    required String patientNameBn,
    required String speciesLabel,
    required String visitType,
    required String chiefComplaintBn,
    required String reportedByName,
    double? tempCelsius,
    int? heartRateBpm,
    int? respRateRpm,
    required String examFindings,
    required String diagnosisType, // differential | working | confirmed
    required String diagnosisNameBn,
    String diagnosisNameEn = '',
    String clinicalRationale = '',
    String? linkedKnowledgeDocId,
    required String treatmentPlanBn,
    String? medicineName,
    String? dosageInstruction,
    int durationDays = 3,
    int milkWithdrawalDays = 0,
    int meatWithdrawalDays = 0,
    int eggWithdrawalDays = 0,
    int consultationFeePoisha = 0,
  }) {
    // STRICT CLINICAL PROVENANCE & RBAC GATE — non-vets CANNOT author clinical findings/diagnoses/Rx!
    RbacPolicyService.requireClinicalWrite(vetActor, ProvenanceKind.vetAuthored);
    RbacPolicyService.requirePermission(vetActor, PermissionKeys.clinicalDiagnosisWrite);
    RbacPolicyService.requirePermission(vetActor, PermissionKeys.clinicalPrescriptionWrite);

    final now = FarmFeloFormatters.nowUtcIso();
    final today = FarmFeloFormatters.todayIsoDate();
    final visitId = FarmFeloFormatters.newId();
    final suffix = visitId.substring(visitId.length - 6).toUpperCase();

    db.transaction(() {
      final clientId = FarmFeloFormatters.newId();
      db.execute(
        'INSERT INTO clinical_clients (id, farm_id, client_type, full_name_bn, full_name_en, phone, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[clientId, farmId, clientType, clientNameBn.trim(), clientNameBn.trim(), clientPhone.trim(), now, now],
      );

      final patientId = FarmFeloFormatters.newId();
      db.execute(
        'INSERT INTO clinical_patients (id, client_id, animal_id, batch_id, patient_code, species_label, display_name_bn, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[patientId, clientId, animalId, batchId, 'PAT-$suffix', speciesLabel, patientNameBn.trim(), now],
      );

      db.execute(
        'INSERT INTO clinical_visits '
        '(id, farm_id, patient_id, client_id, attending_vet_user_id, case_code, visit_date, visit_type, status, consultation_fee_poisha, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[visitId, farmId, patientId, clientId, vetActor.userId, 'VET-$suffix', today, visitType, 'open', consultationFeePoisha, now, now],
      );

      // S — Owner reported complaint
      db.execute(
        'INSERT INTO clinical_complaints (id, visit_id, chief_complaint_bn, provenance_kind, reported_by_name, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), visitId, chiefComplaintBn.trim(), ProvenanceKind.ownerReported.code, reportedByName.trim(), now],
      );

      // O — Vet objective exam
      db.execute(
        'INSERT INTO clinical_observations (id, visit_id, temp_celsius, heart_rate_bpm, resp_rate_rpm, exam_findings, provenance_kind, authored_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), visitId, tempCelsius, heartRateBpm, respRateRpm, examFindings.trim(), ProvenanceKind.vetAuthored.code, vetActor.userId, now],
      );

      // A — Vet diagnosis (ZERO AI diagnosis!)
      db.execute(
        'INSERT INTO clinical_diagnoses (id, visit_id, diagnosis_type, diagnosis_name_bn, diagnosis_name_en, clinical_rationale, linked_knowledge_doc_id, provenance_kind, authored_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          FarmFeloFormatters.newId(),
          visitId,
          diagnosisType,
          diagnosisNameBn.trim(),
          diagnosisNameEn.trim(),
          clinicalRationale.trim(),
          linkedKnowledgeDocId,
          ProvenanceKind.vetAuthored.code,
          vetActor.userId,
          now,
        ],
      );

      // P — Vet treatment plan
      db.execute(
        'INSERT INTO clinical_treatments (id, visit_id, procedure_or_plan_bn, provenance_kind, authored_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), visitId, treatmentPlanBn.trim(), ProvenanceKind.vetAuthored.code, vetActor.userId, now],
      );

      // Optional Prescription + Medication Administration + Automatic Withdrawal Periods!
      if (medicineName != null && medicineName.trim().isNotEmpty) {
        final rxId = FarmFeloFormatters.newId();
        final rxiId = FarmFeloFormatters.newId();
        db.execute(
          'INSERT INTO prescriptions (id, visit_id, vet_user_id, rx_code, issued_date, general_advice_bn, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?);',
          <Object?>[rxId, visitId, vetActor.userId, 'RX-$suffix', today, treatmentPlanBn.trim(), now],
        );
        db.execute(
          'INSERT INTO prescription_items '
          '(id, prescription_id, medicine_name, dosage_instruction, duration_days, milk_withdrawal_days, meat_withdrawal_days, egg_withdrawal_days) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
          <Object?>[
            rxiId,
            rxId,
            medicineName.trim(),
            (dosageInstruction?.trim().isNotEmpty == true) ? dosageInstruction!.trim() : 'As directed by vet',
            durationDays < 1 ? 1 : durationDays,
            milkWithdrawalDays,
            meatWithdrawalDays,
            eggWithdrawalDays,
          ],
        );

        final adminId = FarmFeloFormatters.newId();
        final adminUtc = DateTime.now().toUtc();
        db.execute(
          'INSERT INTO medication_administrations (id, farm_id, animal_id, batch_id, prescription_item_id, medicine_name, dose_given, administered_at_utc, administered_by_user_id) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);',
          <Object?>[adminId, farmId, animalId, batchId, rxiId, medicineName.trim(), dosageInstruction ?? '1 dose', adminUtc.toIso8601String(), vetActor.userId],
        );

        void addWp(String productType, int days) {
          if (days <= 0) return;
          final clearance = calculateWithdrawalClearance(administeredAtUtc: adminUtc, withdrawalDays: days);
          db.execute(
            'INSERT INTO withdrawal_periods '
            '(id, administration_id, farm_id, animal_id, batch_id, product_type, medicine_name, started_at_utc, withdrawal_days, clearance_at_utc, is_active) '
            'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1);',
            <Object?>[
              FarmFeloFormatters.newId(),
              adminId,
              farmId,
              animalId,
              batchId,
              productType,
              medicineName.trim(),
              adminUtc.toIso8601String(),
              days,
              clearance.toIso8601String(),
            ],
          );
        }

        addWp('milk', milkWithdrawalDays);
        addWp('meat', meatWithdrawalDays);
        addWp('egg', eggWithdrawalDays);
      }
    });

    return visitId;
  }

  /// Owner/Worker health observation (strictly `owner_reported`, NEVER overwrites vet clinical data).
  String logOwnerHealthObservation({
    required UserContext actor,
    required String farmId,
    String? animalId,
    String? batchId,
    required String titleBn,
    required String details,
  }) {
    RbacPolicyService.requireClinicalWrite(actor, ProvenanceKind.ownerReported);
    final id = FarmFeloFormatters.newId();
    db.execute(
      'INSERT INTO health_events (id, farm_id, animal_id, batch_id, event_date, event_type, title_bn, details, provenance_kind, authored_by_user_id, created_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
      <Object?>[
        id,
        farmId,
        animalId,
        batchId,
        FarmFeloFormatters.todayIsoDate(),
        'observation',
        titleBn.trim(),
        details.trim(),
        ProvenanceKind.ownerReported.code,
        actor.userId,
        FarmFeloFormatters.nowUtcIso(),
      ],
    );
    return id;
  }

  ClinicalSoapDetail? getClinicalVisitDetail(String visitId) {
    final visits = listClinicalVisits(limit: 500).where((v) => v.id == visitId).toList();
    if (visits.isEmpty) return null;
    final v = visits.first;
    final complaints = db.select('SELECT * FROM clinical_complaints WHERE visit_id = ?;', <Object?>[visitId]).map((r) => Map<String, Object?>.from(r)).toList();
    final obs = db.select('SELECT * FROM clinical_observations WHERE visit_id = ?;', <Object?>[visitId]).map((r) => Map<String, Object?>.from(r)).toList();
    final diags = db.select('SELECT * FROM clinical_diagnoses WHERE visit_id = ?;', <Object?>[visitId]).map((r) => Map<String, Object?>.from(r)).toList();
    final treats = db.select('SELECT * FROM clinical_treatments WHERE visit_id = ?;', <Object?>[visitId]).map((r) => Map<String, Object?>.from(r)).toList();
    final rxs = db.select('''
      SELECT p.rx_code, p.issued_date, p.general_advice_bn, i.*
      FROM prescriptions p
      LEFT JOIN prescription_items i ON i.prescription_id = p.id
      WHERE p.visit_id = ?;
    ''', <Object?>[visitId]).map((r) => Map<String, Object?>.from(r)).toList();
    final wps = v.animalId != null ? listActiveWithdrawals(animalId: v.animalId) : const <WithdrawalAlertModel>[];

    return ClinicalSoapDetail(
      visit: v,
      complaints: complaints,
      observations: obs,
      diagnoses: diags,
      treatments: treats,
      prescriptions: rxs,
      withdrawals: wps,
    );
  }
}
