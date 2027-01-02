import 'dart:io';

import 'package:farmfelo/core/database/encrypted_database.dart';
import 'package:farmfelo/core/database/schema_ddl.dart';
import 'package:farmfelo/core/local_sync/db_sync.dart';
import 'package:farmfelo/core/local_sync/lan_transport.dart';
import 'package:farmfelo/core/local_sync/local_sync.dart';
import 'package:path/path.dart' as p;

/// Tables that stay on each device: how the app looks there, its own history and its log.
const Set<String> farmFeloLocalTables = <String>{
  'app_settings',
  'devices',
  'user_preferences',
  'notification_settings',
  'audit_logs',
  'knowledge_downloads',
  'backup_history',
  'backup_manifests',
  'restore_history',
  'import_jobs',
  'export_jobs',
  'schema_migrations',
  'integrity_checks',
};

/// What FarmFelo shares between the devices of one person or farm, parents before children.
/// Nearly all ids are the same on every device already. Codes that two devices used for
/// different things get an ending on one of them.
const List<SyncTable> farmFeloSyncTables = <SyncTable>[
  // Core 1
  SyncTable('user_profiles', local: <String>{'biometric_enabled'}),
  SyncTable('roles', hubWins: true),
  SyncTable('permissions', hubWins: true),
  SyncTable('user_roles'),
  SyncTable('role_permissions', hubWins: true),
  // Core 2
  SyncTable('farms'),
  SyncTable('farm_members'),
  SyncTable('farm_locations'),
  SyncTable('farm_buildings'),
  SyncTable('farm_sheds', numbers: <String>{'code'}),
  SyncTable('farm_pens', numbers: <String>{'code'}),
  SyncTable('employees'),
  SyncTable('employee_assignments'),
  SyncTable('employee_attendance'),
  SyncTable('employee_salary_payments'),
  SyncTable('customers'),
  SyncTable('suppliers'),
  // Core 3
  SyncTable('animal_registry'),
  SyncTable('livestock_details'),
  SyncTable('pet_details'),
  SyncTable('pet_allergies'),
  SyncTable('animal_identifiers'),
  SyncTable('animal_photos'),
  SyncTable('animal_owners'),
  SyncTable('animal_movements'),
  SyncTable('animal_weights'),
  SyncTable('animal_status_history'),
  SyncTable('animal_parentage'),
  SyncTable('poultry_batches', numbers: <String>{'batch_code'}),
  SyncTable('poultry_daily_records'),
  SyncTable('poultry_weight_samples'),
  SyncTable('poultry_production_records'),
  SyncTable('poultry_batch_closures'),
  // Core 4
  SyncTable('daily_operations'),
  SyncTable('feed_records'),
  SyncTable('water_records'),
  SyncTable('milk_records'),
  SyncTable('egg_records'),
  SyncTable('mortality_records'),
  SyncTable('cleaning_records'),
  SyncTable('tasks'),
  SyncTable('task_assignments'),
  SyncTable('task_completions'),
  SyncTable('reminders'),
  SyncTable('breeding_records'),
  SyncTable('pregnancy_records'),
  SyncTable('births'),
  SyncTable('vaccination_records'),
  SyncTable('health_events'),
  SyncTable('clinical_clients'),
  SyncTable('clinical_patients', numbers: <String>{'patient_code'}),
  SyncTable('clinical_visits', numbers: <String>{'case_code'}),
  SyncTable('clinical_complaints'),
  SyncTable('clinical_observations'),
  SyncTable('clinical_diagnoses'),
  SyncTable('diagnostic_tests'),
  SyncTable('diagnostic_results'),
  SyncTable('clinical_treatments'),
  SyncTable('prescriptions', numbers: <String>{'rx_code'}),
  SyncTable('prescription_items'),
  SyncTable('medication_administrations'),
  SyncTable('withdrawal_periods'),
  SyncTable('follow_ups'),
  SyncTable('medical_attachments'),
  // Core 5
  SyncTable('inventory_categories', hubWins: true),
  SyncTable('inventory_items'),
  SyncTable('inventory_batches'),
  SyncTable('stock_movements'),
  SyncTable('stock_adjustments'),
  SyncTable('feed_formulas'),
  SyncTable('feed_formula_items'),
  SyncTable('sales', numbers: <String>{'sale_code'}),
  SyncTable('sale_items'),
  SyncTable('purchases', numbers: <String>{'purchase_code'}),
  SyncTable('purchase_items'),
  SyncTable('financial_accounts'),
  SyncTable('expense_categories', hubWins: true),
  SyncTable('income_categories', hubWins: true),
  SyncTable('invoices', numbers: <String>{'invoice_no'}),
  SyncTable('invoice_items'),
  SyncTable('financial_transactions'),
  SyncTable('payments'),
  SyncTable('loans'),
  SyncTable('loan_repayments'),
  SyncTable('cost_allocations'),
  SyncTable('financial_periods'),
  // Core 6
  SyncTable('knowledge_sources', hubWins: true),
  SyncTable('knowledge_topics', hubWins: true),
  SyncTable('knowledge_species', hubWins: true),
  SyncTable('knowledge_documents'),
  SyncTable('knowledge_versions'),
  SyncTable('knowledge_files', files: <String>{'relative_path'}),
  SyncTable('knowledge_reviews'),
  SyncTable('knowledge_tags'),
  SyncTable('knowledge_document_tags'),
  SyncTable('knowledge_relations'),
  SyncTable('knowledge_bookmarks'),
  SyncTable('knowledge_synonyms', hubWins: true),
  // Core 7
  SyncTable('file_attachments', files: <String>{'relative_path', 'thumbnail_relative_path'}),
];

const LanApp farmFeloLanApp = LanApp(
  id: 'farmfelo',
  name: 'FarmFelo',
  port: 47834,
  schema: kCurrentSchemaVersion,
);

/// The sample farm has figures that don't follow from its entries. This is the difference.
String _sample(String id, Map<String, int> off) =>
    '(CASE $id ${off.entries.map((e) => "WHEN '${e.key}' THEN ${e.value}").join(' ')} ELSE 0 END)';

/// Two devices can each sell, pay, weigh or count while they are apart. The newer row of an
/// account or a flock then knows only one of them, so figures that follow from entries are
/// worked out again. It writes only what differs.
Future<void> correctFarmFeloRows(SyncDb tx, Set<String> tables) async {
  bool any(Set<String> of) => of.any(tables.contains);
  Future<void> set(String table, String column, String value, {String also = '', String where = '1'}) => tx.execute(
    'UPDATE $table SET $column = $value$also WHERE ($where) AND $column IS NOT $value',
  );

  if (any(const <String>{'stock_movements', 'inventory_items'})) {
    final off = _sample('inventory_items.id', const <String, int>{'sample_inv_feed1': 450000, 'sample_inv_feed2': 80000});
    await set(
      'inventory_items',
      'current_qty_base',
      '(SELECT MAX(0, COALESCE(SUM(m.qty_delta_base), 0) + $off) FROM stock_movements m WHERE m.item_id = inventory_items.id)',
    );
  }
  if (any(const <String>{'financial_transactions', 'financial_accounts'})) {
    final off = _sample('financial_accounts.id', const <String, int>{
      'sample_acc_cash': 9650000 - (5000000 + 3700000 - 1500000 + 20000000),
      'sample_acc_bkash': 6200000 - (2500000 + 6150000 - 3700000),
    });
    await set(
      'financial_accounts',
      'current_balance_poisha',
      '(SELECT financial_accounts.opening_balance_poisha + $off + COALESCE(SUM(CASE '
          "WHEN t.transaction_type IN ('income', 'transfer_in', 'loan_disbursement', 'owner_equity') "
          'THEN t.amount_poisha ELSE -t.amount_poisha END), 0) '
          'FROM financial_transactions t WHERE t.account_id = financial_accounts.id)',
    );
  }
  if (any(const <String>{'payments', 'invoices'})) {
    const paid =
        '(SELECT MAX(0, COALESCE(SUM(CASE WHEN y.is_refund = 1 THEN -y.amount_poisha ELSE y.amount_poisha END), 0)) '
        'FROM payments y WHERE y.invoice_id = invoices.id)';
    await set(
      'invoices',
      'paid_poisha',
      paid,
      also:
          ", status = CASE WHEN status IN ('void', 'refunded') THEN status WHEN $paid <= 0 THEN 'unpaid' "
          "WHEN $paid >= total_poisha THEN 'paid' ELSE 'partial' END",
    );
  }
  if (any(const <String>{'loan_repayments', 'loans'})) {
    final off = _sample('loans.id', const <String, int>{'sample_loan_01': 18500000 - 20000000});
    final left =
        '(SELECT MAX(0, loans.principal_poisha + $off - COALESCE(SUM(r.principal_paid_poisha), 0)) '
        'FROM loan_repayments r WHERE r.loan_id = loans.id)';
    await set(
      'loans',
      'outstanding_poisha',
      left,
      also: ", status = CASE WHEN $left = 0 THEN 'repaid' WHEN status = 'defaulted' THEN status ELSE 'active' END",
    );
  }
  if (any(const <String>{'poultry_batches', 'poultry_daily_records', 'poultry_batch_closures'})) {
    const closed = 'EXISTS (SELECT 1 FROM poultry_batch_closures c WHERE c.batch_id = poultry_batches.id)';
    await set('poultry_batches', 'status', "'closed'", where: "$closed AND status = 'active'");
    final off = _sample('poultry_batches.id', const <String, int>{'sample_pb_broiler_01': -18, 'sample_pb_sonali_02': -15});
    await set(
      'poultry_batches',
      'current_count',
      '(SELECT CASE WHEN $closed THEN 0 ELSE MAX(0, poultry_batches.initial_count + $off '
          '+ COALESCE(SUM(d.added_count - d.mortality_count - d.cull_count - d.sold_count), 0)) END '
          'FROM poultry_daily_records d WHERE d.batch_id = poultry_batches.id)',
    );
  }
  for (final (String table, String column, String entry, String time) in const <(String, String, String, String)>[
    ('animal_weights', 'current_weight_grams', 'weight_grams', 'created_at_utc'),
    ('animal_movements', 'current_shed_id', 'to_shed_id', 'moved_at_utc'),
    ('animal_status_history', 'status', 'to_status', 'changed_at_utc'),
  ]) {
    if (!any(<String>{table, 'animal_registry'})) continue;
    await set(
      'animal_registry',
      column,
      '(SELECT e.$entry FROM $table e WHERE e.animal_id = animal_registry.id ORDER BY e.$time DESC, e.id DESC LIMIT 1)',
      where: 'EXISTS (SELECT 1 FROM $table e WHERE e.animal_id = animal_registry.id)',
    );
  }
  if (any(const <String>{'user_roles'})) {
    // A new role replaces the one before. Two devices can each have given one.
    await tx.execute(
      'DELETE FROM user_roles WHERE EXISTS (SELECT 1 FROM user_roles n WHERE n.user_id = user_roles.user_id '
      'AND n.farm_scope = user_roles.farm_scope AND (n.assigned_at_utc, n.id) > (user_roles.assigned_at_utc, user_roles.id))',
    );
  }
  if (any(const <String>{'knowledge_documents'})) {
    await tx.execute('DELETE FROM knowledge_search_fts WHERE doc_id NOT IN (SELECT id FROM knowledge_documents)');
    await tx.execute(
      'INSERT INTO knowledge_search_fts (doc_id, title_bn, title_en, summary_bn, body_text, tags_text) '
      "SELECT id, title_bn, title_en, summary_bn, body_text, species_code || ' ' || topic_code FROM knowledge_documents "
      'WHERE id NOT IN (SELECT doc_id FROM knowledge_search_fts)',
    );
  }
}

LocalSync farmFeloSync(
  FarmFeloDatabase database,
  String appDataRootDir, {
  void Function()? onApplied,
  bool testNetwork = false,
  bool? isPhone,
  int? port,
}) {
  final db = FarmFeloSyncDb(database);
  return LocalSync(
    app: farmFeloLanApp,
    tables: farmFeloSyncTables,
    db: () async => db,
    directory: () async => Directory(p.join(appDataRootDir, 'local_sync')),
    // Inside "media", so that backups contain these files too.
    files: (root: Directory(appDataRootDir), folder: Directory(p.join(appDataRootDir, 'media', 'synced'))),
    afterApply: correctFarmFeloRows,
    onApplied: onApplied,
    testNetwork: testNetwork,
    isPhone: isPhone,
    port: port,
  );
}

/// Lets sync use the app's own connection. One transaction of sync runs at a time.
class FarmFeloSyncDb implements SyncDb {
  FarmFeloSyncDb(this._db);
  final FarmFeloDatabase _db;
  Future<void> _last = Future<void>.value();

  @override
  Future<List<Row>> select(String sql, [List<Object?> args = const <Object?>[]]) async =>
      <Row>[for (final r in _db.select(sql, args)) Row.of(r)];

  @override
  Future<void> execute(String sql, [List<Object?> args = const <Object?>[]]) async => _db.execute(sql, args);

  @override
  Future<T> transaction<T>(Future<T> Function(SyncDb tx) work) {
    final result = _last.then((_) => _db.transactionInSteps(() => work(this)));
    _last = result.then((_) {}, onError: (Object _) {});
    return result;
  }
}
