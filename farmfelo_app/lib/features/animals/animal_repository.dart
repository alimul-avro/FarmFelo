import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/security/rbac.dart';
import 'package:farmfelo/core/utilities/formatters.dart';

class AnimalModel {
  const AnimalModel({
    required this.id,
    required this.farmId,
    required this.registryKind,
    required this.speciesCode,
    required this.tagCode,
    required this.nameBn,
    required this.nameEn,
    required this.breed,
    required this.sex,
    required this.status,
    this.dateOfBirth,
    this.currentShedId,
    this.currentShedNameBn,
    this.currentWeightGrams,
    this.hasActiveWithdrawal = false,
    this.microchipNo,
    this.ownerNameBn,
    this.ownerPhone,
  });

  final String id;
  final String? farmId;
  final String registryKind; // 'livestock' | 'pet'
  final String speciesCode;
  final String tagCode;
  final String nameBn;
  final String nameEn;
  final String breed;
  final String sex;
  final String status;
  final String? dateOfBirth;
  final String? currentShedId;
  final String? currentShedNameBn;
  final int? currentWeightGrams;
  final bool hasActiveWithdrawal;
  final String? microchipNo;
  final String? ownerNameBn;
  final String? ownerPhone;
}

class PoultryBatchModel {
  const PoultryBatchModel({
    required this.id,
    required this.farmId,
    required this.batchCode,
    required this.nameBn,
    required this.poultryType,
    required this.breedStrain,
    required this.placementDate,
    required this.initialCount,
    required this.currentCount,
    required this.chickUnitCostPoisha,
    required this.status,
    this.shedId,
    this.shedNameBn,
    required this.totalMortality,
    required this.totalFeedGrams,
    this.latestAvgWeightGrams,
    required this.totalEggs,
  });

  final String id;
  final String farmId;
  final String batchCode;
  final String nameBn;
  final String poultryType;
  final String breedStrain;
  final String placementDate;
  final int initialCount;
  final int currentCount;
  final int chickUnitCostPoisha;
  final String status;
  final String? shedId;
  final String? shedNameBn;
  final int totalMortality;
  final int totalFeedGrams;
  final int? latestAvgWeightGrams;
  final int totalEggs;

  double get mortalityPct => initialCount <= 0 ? 0 : (totalMortality / initialCount) * 100.0;

  /// Feed Conversion Ratio (FCR) = Total Feed Consumed (kg) / Total Live Biomass (kg).
  double? get estimatedFcr {
    if (latestAvgWeightGrams == null || latestAvgWeightGrams! <= 0 || currentCount <= 0) {
      return null;
    }
    final liveBiomassGrams = currentCount * latestAvgWeightGrams!;
    if (liveBiomassGrams <= 0 || totalFeedGrams <= 0) return null;
    return totalFeedGrams / liveBiomassGrams;
  }

  /// Egg laying % for layer/duck batches.
  double? eggLayingPctForDay(int eggsToday) {
    if (currentCount <= 0) return null;
    return (eggsToday / currentCount) * 100.0;
  }
}

/// Core 3 Domain Calculators & Repository — Livestock, Pets & Batch Poultry.
class AnimalRepository {
  AnimalRepository(this.db);

  final FarmFeloDatabase db;

  /// Computes Average Daily Gain (ADG in grams/day) between two weight records.
  static double? computeAdgGramsPerDay({
    required int earlierWeightGrams,
    required DateTime earlierDate,
    required int laterWeightGrams,
    required DateTime laterDate,
  }) {
    final days = laterDate.difference(earlierDate).inDays;
    if (days <= 0) return null;
    return (laterWeightGrams - earlierWeightGrams) / days;
  }

  /// Computes poultry FCR = totalFeedGrams / totalLiveWeightGrams.
  static double? computeFcr({
    required int totalFeedGrams,
    required int totalLiveWeightGrams,
  }) {
    if (totalFeedGrams <= 0 || totalLiveWeightGrams <= 0) return null;
    return totalFeedGrams / totalLiveWeightGrams;
  }

  /// Computes mortality percentage = (totalMortality / initialCount) * 100.
  static double computeMortalityPct({
    required int initialCount,
    required int totalMortality,
  }) {
    if (initialCount <= 0) return 0;
    return (totalMortality / initialCount) * 100.0;
  }

  List<AnimalModel> listAnimals({
    required String farmId,
    String? registryKind,
    String? speciesCode,
    String? searchQuery,
    int limit = 200,
    int offset = 0,
  }) {
    final where = <String>['a.farm_id = ?', 'a.deleted_at_utc IS NULL'];
    final whereArgs = <Object?>[farmId];
    if (registryKind != null) {
      where.add('a.registry_kind = ?');
      whereArgs.add(registryKind);
    }
    if (speciesCode != null && speciesCode.isNotEmpty && speciesCode != 'all') {
      where.add('a.species_code = ?');
      whereArgs.add(speciesCode);
    }
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = '%${searchQuery.trim()}%';
      where.add('(a.tag_code LIKE ? OR a.name_bn LIKE ? OR a.name_en LIKE ? OR a.breed LIKE ?)');
      whereArgs.addAll(<Object?>[q, q, q, q]);
    }
    final nowUtc = FarmFeloFormatters.nowUtcIso();
    // Placeholder order: SELECT EXISTS(?), then WHERE clauses, then LIMIT ? OFFSET ?
    final args = <Object?>[nowUtc, ...whereArgs, limit, offset];

    final rows = db.select('''
      SELECT a.*, s.name_bn AS shed_name_bn,
             pd.microchip_no, pd.owner_name_bn, pd.owner_phone,
             EXISTS(
               SELECT 1 FROM withdrawal_periods wp
               WHERE wp.animal_id = a.id AND wp.is_active = 1 AND wp.clearance_at_utc > ?
             ) AS has_withdrawal
      FROM animal_registry a
      LEFT JOIN farm_sheds s ON s.id = a.current_shed_id
      LEFT JOIN pet_details pd ON pd.animal_id = a.id
      WHERE ${where.join(' AND ')}
      ORDER BY a.created_at_utc DESC
      LIMIT ? OFFSET ?;
    ''', args);

    return rows.map((r) {
      return AnimalModel(
        id: r['id'] as String,
        farmId: r['farm_id'] as String?,
        registryKind: r['registry_kind'] as String,
        speciesCode: r['species_code'] as String,
        tagCode: r['tag_code'] as String,
        nameBn: r['name_bn'] as String,
        nameEn: r['name_en'] as String,
        breed: r['breed'] as String,
        sex: r['sex'] as String,
        status: r['status'] as String,
        dateOfBirth: r['date_of_birth'] as String?,
        currentShedId: r['current_shed_id'] as String?,
        currentShedNameBn: r['shed_name_bn'] as String?,
        currentWeightGrams: r['current_weight_grams'] as int?,
        hasActiveWithdrawal: (r['has_withdrawal'] as int? ?? 0) == 1,
        microchipNo: r['microchip_no'] as String?,
        ownerNameBn: r['owner_name_bn'] as String?,
        ownerPhone: r['owner_phone'] as String?,
      );
    }).toList();
  }

  String createAnimal({
    required UserContext actor,
    required String farmId,
    required String registryKind, // 'livestock' | 'pet'
    required String speciesCode,
    required String tagCode,
    required String nameBn,
    String? nameEn,
    String breed = '',
    String sex = 'female',
    String? dateOfBirth,
    String? shedId,
    int? initialWeightGrams,
    String purpose = 'dairy',
    int purchasePricePoisha = 0,
    String? microchipNo,
    String? petOwnerNameBn,
    String? petOwnerPhone,
    String? notes,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.animalWrite);
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    final today = FarmFeloFormatters.todayIsoDate();

    db.transaction(() {
      db.execute(
        'INSERT INTO animal_registry '
        '(id, farm_id, registry_kind, species_code, tag_code, name_bn, name_en, breed, sex, date_of_birth, current_shed_id, status, current_weight_grams, notes, created_at_utc, updated_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          id,
          farmId,
          registryKind,
          speciesCode,
          tagCode.trim().toUpperCase(),
          nameBn.trim(),
          (nameEn?.trim().isNotEmpty == true) ? nameEn!.trim() : nameBn.trim(),
          breed.trim(),
          sex,
          dateOfBirth,
          shedId,
          'active',
          initialWeightGrams,
          notes?.trim(),
          now,
          now,
        ],
      );

      if (registryKind == 'livestock') {
        db.execute(
          'INSERT INTO livestock_details (animal_id, purpose, purchase_price_poisha) VALUES (?, ?, ?);',
          <Object?>[id, purpose, purchasePricePoisha],
        );
      } else {
        db.execute(
          'INSERT INTO pet_details (animal_id, microchip_no, owner_name_bn, owner_phone) VALUES (?, ?, ?, ?);',
          <Object?>[id, microchipNo?.trim(), petOwnerNameBn?.trim() ?? '', petOwnerPhone?.trim() ?? ''],
        );
      }

      db.execute(
        'INSERT INTO animal_status_history (id, animal_id, from_status, to_status, reason, changed_by_user_id, changed_at_utc) '
        'VALUES (?, ?, NULL, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), id, 'active', 'Initial registration', actor.userId, now],
      );

      if (initialWeightGrams != null && initialWeightGrams > 0) {
        db.execute(
          'INSERT INTO animal_weights (id, animal_id, weight_grams, recorded_date, method, recorded_by_user_id, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?);',
          <Object?>[FarmFeloFormatters.newId(), id, initialWeightGrams, today, 'scale', actor.userId, now],
        );
      }
    });
    return id;
  }

  void recordAnimalWeight({
    required UserContext actor,
    required String animalId,
    required int weightGrams,
    String? dateIso,
    String method = 'scale',
    String? notes,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.operationsWrite);
    if (weightGrams <= 0) throw ArgumentError('Weight must be positive grams.');
    final now = FarmFeloFormatters.nowUtcIso();
    db.transaction(() {
      db.execute(
        'INSERT INTO animal_weights (id, animal_id, weight_grams, recorded_date, method, notes, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          FarmFeloFormatters.newId(),
          animalId,
          weightGrams,
          dateIso ?? FarmFeloFormatters.todayIsoDate(),
          method,
          notes,
          actor.userId,
          now,
        ],
      );
      db.execute(
        'UPDATE animal_registry SET current_weight_grams = ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[weightGrams, now, animalId],
      );
    });
  }

  void moveAnimalToShed({
    required UserContext actor,
    required String animalId,
    required String? toShedId,
    required String movementKind,
    String reason = '',
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.animalWrite);
    final now = FarmFeloFormatters.nowUtcIso();
    db.transaction(() {
      final cur = db.select('SELECT current_shed_id, status FROM animal_registry WHERE id = ?;', <Object?>[animalId]);
      if (cur.isEmpty) throw StateError('Animal not found: $animalId');
      final fromShed = cur.first['current_shed_id'] as String?;
      final fromStatus = cur.first['status'] as String;
      final newStatus = movementKind == 'quarantine_in'
          ? 'quarantine'
          : (movementKind == 'quarantine_out' ? 'active' : fromStatus);

      db.execute(
        'INSERT INTO animal_movements (id, animal_id, from_shed_id, to_shed_id, movement_kind, reason, moved_by_user_id, moved_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[FarmFeloFormatters.newId(), animalId, fromShed, toShedId, movementKind, reason, actor.userId, now],
      );
      db.execute(
        'UPDATE animal_registry SET current_shed_id = ?, status = ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[toShedId, newStatus, now, animalId],
      );
      if (newStatus != fromStatus) {
        db.execute(
          'INSERT INTO animal_status_history (id, animal_id, from_status, to_status, reason, changed_by_user_id, changed_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?);',
          <Object?>[FarmFeloFormatters.newId(), animalId, fromStatus, newStatus, reason, actor.userId, now],
        );
      }
    });
  }

  List<Map<String, Object?>> listWeightHistory(String animalId) {
    return db
        .select('SELECT * FROM animal_weights WHERE animal_id = ? ORDER BY recorded_date DESC;', <Object?>[animalId])
        .map((r) => Map<String, Object?>.from(r))
        .toList();
  }

  // ==================== POULTRY BATCH OPERATIONS ====================

  List<PoultryBatchModel> listPoultryBatches({required String farmId, String? status}) {
    final where = <String>['pb.farm_id = ?', 'pb.deleted_at_utc IS NULL'];
    final args = <Object?>[farmId];
    if (status != null && status != 'all') {
      where.add('pb.status = ?');
      args.add(status);
    }

    final rows = db.select('''
      SELECT pb.*, s.name_bn AS shed_name_bn,
             COALESCE((SELECT SUM(d.mortality_count) FROM poultry_daily_records d WHERE d.batch_id = pb.id), 0) AS sum_mort,
             COALESCE((SELECT SUM(d.feed_grams) FROM poultry_daily_records d WHERE d.batch_id = pb.id), 0) AS sum_feed,
             (SELECT d.avg_weight_grams FROM poultry_daily_records d WHERE d.batch_id = pb.id AND d.avg_weight_grams IS NOT NULL ORDER BY d.record_date DESC LIMIT 1) AS latest_wt,
             COALESCE((SELECT SUM(e.total_eggs) FROM poultry_production_records e WHERE e.batch_id = pb.id), 0) AS sum_eggs
      FROM poultry_batches pb
      LEFT JOIN farm_sheds s ON s.id = pb.shed_id
      WHERE ${where.join(' AND ')}
      ORDER BY pb.placement_date DESC;
    ''', args);

    return rows.map((r) {
      return PoultryBatchModel(
        id: r['id'] as String,
        farmId: r['farm_id'] as String,
        batchCode: r['batch_code'] as String,
        nameBn: r['name_bn'] as String,
        poultryType: r['poultry_type'] as String,
        breedStrain: r['breed_strain'] as String,
        placementDate: r['placement_date'] as String,
        initialCount: r['initial_count'] as int,
        currentCount: r['current_count'] as int,
        chickUnitCostPoisha: r['chick_unit_cost_poisha'] as int,
        status: r['status'] as String,
        shedId: r['shed_id'] as String?,
        shedNameBn: r['shed_name_bn'] as String?,
        totalMortality: (r['sum_mort'] as num).toInt(),
        totalFeedGrams: (r['sum_feed'] as num).toInt(),
        latestAvgWeightGrams: r['latest_wt'] as int?,
        totalEggs: (r['sum_eggs'] as num).toInt(),
      );
    }).toList();
  }

  String createPoultryBatch({
    required UserContext actor,
    required String farmId,
    required String batchCode,
    required String nameBn,
    required String poultryType,
    String breedStrain = '',
    String? shedId,
    required int initialCount,
    int chickUnitCostPoisha = 0,
    String? placementDate,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.animalWrite);
    if (initialCount <= 0) throw ArgumentError('Initial bird count must be > 0.');
    final id = FarmFeloFormatters.newId();
    final now = FarmFeloFormatters.nowUtcIso();
    db.execute(
      'INSERT INTO poultry_batches '
      '(id, farm_id, shed_id, batch_code, name_bn, poultry_type, breed_strain, placement_date, initial_count, current_count, chick_unit_cost_poisha, status, created_at_utc, updated_at_utc) '
      'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
      <Object?>[
        id,
        farmId,
        shedId,
        batchCode.trim().toUpperCase(),
        nameBn.trim(),
        poultryType,
        breedStrain.trim(),
        placementDate ?? FarmFeloFormatters.todayIsoDate(),
        initialCount,
        initialCount,
        chickUnitCostPoisha,
        'active',
        now,
        now,
      ],
    );
    return id;
  }

  /// Logs a strictly reconciled daily poultry record (`closing = opening + add - mort - cull - sold >= 0`)
  /// and atomically updates `poultry_batches.current_count`.
  void logPoultryDailyRecord({
    required UserContext actor,
    required String batchId,
    required String recordDate,
    int addedCount = 0,
    int mortalityCount = 0,
    int cullCount = 0,
    int soldCount = 0,
    int feedGrams = 0,
    int waterMl = 0,
    int? avgWeightGrams,
    int? eggsCollected,
    String? notes,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.operationsWrite);
    final now = FarmFeloFormatters.nowUtcIso();

    db.transaction(() {
      final batchRows = db.select(
        'SELECT farm_id, current_count, placement_date, status FROM poultry_batches WHERE id = ?;',
        <Object?>[batchId],
      );
      if (batchRows.isEmpty) throw StateError('Poultry batch not found.');
      if (batchRows.first['status'] != 'active') {
        throw StateError('Cannot log daily records on a closed poultry batch.');
      }
      final farmId = batchRows.first['farm_id'] as String;
      final opening = batchRows.first['current_count'] as int;
      final closing = opening + addedCount - mortalityCount - cullCount - soldCount;
      if (closing < 0) {
        throw ArgumentError(
          'Reconciliation error: closing count ($closing) cannot be negative (opening $opening).',
        );
      }

      final placed = DateTime.tryParse(batchRows.first['placement_date'] as String) ?? DateTime.now();
      final recDt = DateTime.tryParse(recordDate) ?? DateTime.now();
      final ageDays = recDt.difference(placed).inDays.clamp(0, 10000);

      db.execute(
        'INSERT INTO poultry_daily_records '
        '(id, batch_id, record_date, age_days, opening_count, added_count, mortality_count, cull_count, sold_count, closing_count, feed_grams, water_ml, avg_weight_grams, notes, recorded_by_user_id, created_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          FarmFeloFormatters.newId(),
          batchId,
          recordDate,
          ageDays,
          opening,
          addedCount,
          mortalityCount,
          cullCount,
          soldCount,
          closing,
          feedGrams,
          waterMl,
          avgWeightGrams,
          notes,
          actor.userId,
          now,
        ],
      );

      db.execute(
        'UPDATE poultry_batches SET current_count = ?, updated_at_utc = ? WHERE id = ?;',
        <Object?>[closing, now, batchId],
      );

      if (mortalityCount > 0) {
        db.execute(
          'INSERT INTO mortality_records (id, farm_id, batch_id, record_date, count, suspected_cause, recorded_by_user_id, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?);',
          <Object?>[FarmFeloFormatters.newId(), farmId, batchId, recordDate, mortalityCount, notes ?? '', actor.userId, now],
        );
      }

      if (eggsCollected != null && eggsCollected > 0) {
        db.execute(
          'INSERT OR REPLACE INTO poultry_production_records (id, batch_id, record_date, total_eggs, laying_hens_count, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?);',
          <Object?>[FarmFeloFormatters.newId(), batchId, recordDate, eggsCollected, closing, now],
        );
        db.execute(
          'INSERT INTO egg_records (id, farm_id, batch_id, record_date, total_eggs, recorded_by_user_id, created_at_utc) '
          'VALUES (?, ?, ?, ?, ?, ?, ?);',
          <Object?>[FarmFeloFormatters.newId(), farmId, batchId, recordDate, eggsCollected, actor.userId, now],
        );
      }
    });
  }

  /// Closes a poultry batch and stores a permanent financial/FCR closure snapshot.
  void closePoultryBatch({
    required UserContext actor,
    required String batchId,
    required int totalBirdsSold,
    required int totalLiveWeightGrams,
    required int totalRevenuePoisha,
    required int additionalDirectCostPoisha,
  }) {
    RbacPolicyService.requirePermission(actor, PermissionKeys.animalWrite);
    final now = FarmFeloFormatters.nowUtcIso();
    final today = FarmFeloFormatters.todayIsoDate();
    db.transaction(() {
      final batch = db.select('SELECT * FROM poultry_batches WHERE id = ?;', <Object?>[batchId]);
      if (batch.isEmpty) throw StateError('Batch not found');
      final initial = batch.first['initial_count'] as int;
      final chickCost = initial * (batch.first['chick_unit_cost_poisha'] as int);
      final agg = db.select(
        'SELECT COALESCE(SUM(mortality_count), 0) AS m, COALESCE(SUM(feed_grams), 0) AS f '
        'FROM poultry_daily_records WHERE batch_id = ?;',
        <Object?>[batchId],
      ).first;
      final mort = (agg['m'] as num).toInt();
      final feed = (agg['f'] as num).toInt();
      final allocCost = (db.select(
        "SELECT COALESCE(SUM(allocated_poisha), 0) AS c FROM cost_allocations WHERE target_type='poultry_batch' AND target_id=?;",
        <Object?>[batchId],
      ).first['c'] as num).toInt();

      final totalCost = chickCost + allocCost + additionalDirectCostPoisha;
      final netProfit = totalRevenuePoisha - totalCost;
      final fcr = computeFcr(totalFeedGrams: feed, totalLiveWeightGrams: totalLiveWeightGrams);
      final mortPct = computeMortalityPct(initialCount: initial, totalMortality: mort);

      db.execute(
        'INSERT OR REPLACE INTO poultry_batch_closures '
        '(batch_id, closed_date, total_birds_sold, total_mortality, total_feed_grams, total_live_weight_grams, final_fcr, mortality_pct, total_cost_poisha, total_revenue_poisha, net_profit_poisha, closed_by_user_id, closed_at_utc) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);',
        <Object?>[
          batchId,
          today,
          totalBirdsSold,
          mort,
          feed,
          totalLiveWeightGrams,
          fcr,
          mortPct,
          totalCost,
          totalRevenuePoisha,
          netProfit,
          actor.userId,
          now,
        ],
      );
      db.execute(
        "UPDATE poultry_batches SET status = 'closed', current_count = 0, updated_at_utc = ? WHERE id = ?;",
        <Object?>[now, batchId],
      );
    });
  }
}
