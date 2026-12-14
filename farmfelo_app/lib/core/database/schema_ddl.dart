import 'schema_ddl_part1.dart';
import 'schema_ddl_part2.dart';

export 'schema_ddl_part1.dart';
export 'schema_ddl_part2.dart';

/// Current production schema version.
/// v1 = Complete reconciled 112 concrete tables + 1 FTS5 virtual index (113 objects).
/// v2 = Adds farm registration number + descending dairy yield index (verified forward migration).
const int kCurrentSchemaVersion = 2;

/// Combined v1 baseline SQL DDL (all 112 concrete tables + knowledge_search_fts).
const String kSchemaV1FullDdl = '$kSchemaDdlCores1To4\n$kSchemaDdlCores5To7';

/// Forward migration v1 -> v2 SQL DDL.
const String kMigrationV1ToV2Ddl = r'''
ALTER TABLE farms ADD COLUMN registration_no TEXT NOT NULL DEFAULT '';
CREATE INDEX IF NOT EXISTS idx_milk_farm_session_date ON milk_records(farm_id, session, record_date DESC);
''';

/// Exact reconciled inventory of all 112 concrete relational tables across Cores 1–7.
/// Matches Docs/Architecture/AUTHORITATIVE_TABLE_INVENTORY.md 1-for-1.
const List<String> kAuthoritativeConcreteTables = <String>[
  // Core 1 (10)
  'app_settings',
  'devices',
  'user_profiles',
  'roles',
  'permissions',
  'user_roles',
  'role_permissions',
  'user_preferences',
  'notification_settings',
  'audit_logs',
  // Core 2 (12)
  'farms',
  'farm_members',
  'farm_locations',
  'farm_buildings',
  'farm_sheds',
  'farm_pens',
  'employees',
  'employee_assignments',
  'employee_attendance',
  'employee_salary_payments',
  'customers',
  'suppliers',
  // Core 3 (16)
  'animal_registry',
  'livestock_details',
  'pet_details',
  'pet_allergies',
  'animal_identifiers',
  'animal_photos',
  'animal_owners',
  'animal_movements',
  'animal_weights',
  'animal_status_history',
  'animal_parentage',
  'poultry_batches',
  'poultry_daily_records',
  'poultry_weight_samples',
  'poultry_production_records',
  'poultry_batch_closures',
  // Core 4 (31)
  'daily_operations',
  'feed_records',
  'water_records',
  'milk_records',
  'egg_records',
  'mortality_records',
  'cleaning_records',
  'tasks',
  'task_assignments',
  'task_completions',
  'reminders',
  'breeding_records',
  'pregnancy_records',
  'births',
  'vaccination_records',
  'health_events',
  'clinical_clients',
  'clinical_patients',
  'clinical_visits',
  'clinical_complaints',
  'clinical_observations',
  'clinical_diagnoses',
  'diagnostic_tests',
  'diagnostic_results',
  'clinical_treatments',
  'prescriptions',
  'prescription_items',
  'medication_administrations',
  'withdrawal_periods',
  'follow_ups',
  'medical_attachments',
  // Core 5 (22)
  'inventory_categories',
  'inventory_items',
  'inventory_batches',
  'stock_movements',
  'stock_adjustments',
  'feed_formulas',
  'feed_formula_items',
  'sales',
  'sale_items',
  'purchases',
  'purchase_items',
  'invoices',
  'invoice_items',
  'payments',
  'financial_accounts',
  'expense_categories',
  'income_categories',
  'financial_transactions',
  'loans',
  'loan_repayments',
  'cost_allocations',
  'financial_periods',
  // Core 6 (13)
  'knowledge_sources',
  'knowledge_documents',
  'knowledge_versions',
  'knowledge_files',
  'knowledge_reviews',
  'knowledge_topics',
  'knowledge_species',
  'knowledge_tags',
  'knowledge_document_tags',
  'knowledge_relations',
  'knowledge_bookmarks',
  'knowledge_downloads',
  'knowledge_synonyms',
  // Core 7 (8)
  'file_attachments',
  'backup_history',
  'backup_manifests',
  'restore_history',
  'import_jobs',
  'export_jobs',
  'schema_migrations',
  'integrity_checks',
];

/// Authoritative FTS5 virtual table name.
const String kKnowledgeFtsTableName = 'knowledge_search_fts';
