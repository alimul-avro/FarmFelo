/// FarmFelo (ফার্মফেলো) — Reconciled SQLite DDL (Part 1: Cores 1–4, Tables 1–69).
/// Matches Docs/Architecture/AUTHORITATIVE_TABLE_INVENTORY.md verbatim.
const String kSchemaDdlCores1To4 = r'''
-- ============================================================================
-- CORE 1: IDENTITY, ACCESS & FOUNDATION (10 Concrete Tables: #1 - #10)
-- ============================================================================

CREATE TABLE IF NOT EXISTS app_settings (
  key TEXT PRIMARY KEY,
  value_json TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS devices (
  id TEXT PRIMARY KEY,
  platform TEXT NOT NULL CHECK(platform IN ('windows', 'android')),
  device_label TEXT NOT NULL,
  app_version TEXT NOT NULL,
  created_at_utc TEXT NOT NULL,
  last_seen_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_devices_platform ON devices(platform);

CREATE TABLE IF NOT EXISTS user_profiles (
  id TEXT PRIMARY KEY,
  display_name_bn TEXT NOT NULL,
  display_name_en TEXT NOT NULL,
  phone TEXT,
  email TEXT,
  bvc_registration_no TEXT,
  pin_hash TEXT,
  pin_salt TEXT,
  biometric_enabled INTEGER NOT NULL DEFAULT 0 CHECK(biometric_enabled IN (0, 1)),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT
);
CREATE INDEX IF NOT EXISTS idx_users_active ON user_profiles(is_active, deleted_at_utc);

CREATE TABLE IF NOT EXISTS roles (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL,
  description_bn TEXT NOT NULL,
  description_en TEXT NOT NULL,
  is_system INTEGER NOT NULL DEFAULT 1 CHECK(is_system IN (0, 1))
);

CREATE TABLE IF NOT EXISTS permissions (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  module_code TEXT NOT NULL,
  description_en TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS user_roles (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE CASCADE,
  role_id TEXT NOT NULL REFERENCES roles(id) ON DELETE RESTRICT,
  farm_id TEXT,
  farm_scope TEXT NOT NULL DEFAULT '__global__',
  assigned_at_utc TEXT NOT NULL,
  UNIQUE(user_id, role_id, farm_scope)
);
CREATE INDEX IF NOT EXISTS idx_user_roles_user ON user_roles(user_id);

CREATE TABLE IF NOT EXISTS role_permissions (
  role_id TEXT NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
  permission_id TEXT NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
  PRIMARY KEY (role_id, permission_id)
);

CREATE TABLE IF NOT EXISTS user_preferences (
  user_id TEXT PRIMARY KEY REFERENCES user_profiles(id) ON DELETE CASCADE,
  locale TEXT NOT NULL DEFAULT 'bn' CHECK(locale IN ('bn', 'en')),
  theme_mode TEXT NOT NULL DEFAULT 'system' CHECK(theme_mode IN ('light', 'dark', 'system')),
  use_bangla_numerals INTEGER NOT NULL DEFAULT 1 CHECK(use_bangla_numerals IN (0, 1)),
  default_farm_id TEXT,
  dashboard_layout_json TEXT NOT NULL DEFAULT '{}',
  auto_lock_minutes INTEGER NOT NULL DEFAULT 5 CHECK(auto_lock_minutes >= 0),
  updated_at_utc TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS notification_settings (
  id TEXT PRIMARY KEY,
  user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE CASCADE,
  category TEXT NOT NULL,
  enabled INTEGER NOT NULL DEFAULT 1 CHECK(enabled IN (0, 1)),
  lead_hours INTEGER NOT NULL DEFAULT 24 CHECK(lead_hours >= 0),
  quiet_start_hhmm TEXT,
  quiet_end_hhmm TEXT,
  UNIQUE(user_id, category)
);

CREATE TABLE IF NOT EXISTS audit_logs (
  id TEXT PRIMARY KEY,
  actor_user_id TEXT,
  farm_id TEXT,
  entity_type TEXT NOT NULL,
  entity_id TEXT NOT NULL,
  action TEXT NOT NULL CHECK(action IN ('create', 'update', 'delete', 'restore', 'approve', 'reject', 'login', 'backup', 'export')),
  before_json TEXT,
  after_json TEXT,
  reason TEXT,
  device_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_audit_entity ON audit_logs(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_time ON audit_logs(created_at_utc DESC);

-- ============================================================================
-- CORE 2: FARMS, LOCATIONS & ORGANIZATION (12 Concrete Tables: #11 - #22)
-- ============================================================================

CREATE TABLE IF NOT EXISTS farms (
  id TEXT PRIMARY KEY,
  owner_user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE RESTRICT,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL,
  farm_type TEXT NOT NULL CHECK(farm_type IN ('dairy', 'beef', 'goat_sheep', 'poultry', 'mixed', 'pet_household', 'vet_clinic')),
  phone TEXT,
  notes TEXT,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT
);
CREATE INDEX IF NOT EXISTS idx_farms_owner ON farms(owner_user_id, deleted_at_utc);

CREATE TABLE IF NOT EXISTS farm_members (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE CASCADE,
  role_code TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
  joined_at_utc TEXT NOT NULL,
  UNIQUE(farm_id, user_id)
);

CREATE TABLE IF NOT EXISTS farm_locations (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  division_bn TEXT NOT NULL DEFAULT '',
  district_bn TEXT NOT NULL DEFAULT '',
  upazila_bn TEXT NOT NULL DEFAULT '',
  union_or_ward TEXT NOT NULL DEFAULT '',
  address_line TEXT NOT NULL DEFAULT '',
  latitude REAL,
  longitude REAL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_farmloc_farm ON farm_locations(farm_id);

CREATE TABLE IF NOT EXISTS farm_buildings (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  code TEXT NOT NULL,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL,
  building_type TEXT NOT NULL DEFAULT 'barn',
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT
);
CREATE INDEX IF NOT EXISTS idx_bldg_farm ON farm_buildings(farm_id);

CREATE TABLE IF NOT EXISTS farm_sheds (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  building_id TEXT REFERENCES farm_buildings(id) ON DELETE SET NULL,
  code TEXT NOT NULL,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL,
  shed_kind TEXT NOT NULL CHECK(shed_kind IN ('cattle', 'goat_sheep', 'poultry', 'quarantine', 'calving', 'kennel', 'mixed')),
  capacity INTEGER NOT NULL DEFAULT 0 CHECK(capacity >= 0),
  biosecurity_notes TEXT,
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT,
  UNIQUE(farm_id, code)
);
CREATE INDEX IF NOT EXISTS idx_sheds_farm ON farm_sheds(farm_id);

CREATE TABLE IF NOT EXISTS farm_pens (
  id TEXT PRIMARY KEY,
  shed_id TEXT NOT NULL REFERENCES farm_sheds(id) ON DELETE CASCADE,
  code TEXT NOT NULL,
  name_bn TEXT NOT NULL,
  capacity INTEGER NOT NULL DEFAULT 0 CHECK(capacity >= 0),
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT,
  UNIQUE(shed_id, code)
);
CREATE INDEX IF NOT EXISTS idx_pens_shed ON farm_pens(shed_id);

CREATE TABLE IF NOT EXISTS employees (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  linked_user_id TEXT REFERENCES user_profiles(id) ON DELETE SET NULL,
  full_name_bn TEXT NOT NULL,
  full_name_en TEXT NOT NULL DEFAULT '',
  designation TEXT NOT NULL DEFAULT 'Worker',
  phone TEXT,
  nid_masked TEXT,
  monthly_salary_poisha INTEGER NOT NULL DEFAULT 0 CHECK(monthly_salary_poisha >= 0),
  join_date TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT
);
CREATE INDEX IF NOT EXISTS idx_emp_farm ON employees(farm_id);

CREATE TABLE IF NOT EXISTS employee_assignments (
  id TEXT PRIMARY KEY,
  employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
  shed_id TEXT REFERENCES farm_sheds(id) ON DELETE SET NULL,
  shift_label TEXT NOT NULL DEFAULT 'day',
  effective_from TEXT NOT NULL,
  effective_to TEXT
);
CREATE INDEX IF NOT EXISTS idx_empassign_emp ON employee_assignments(employee_id);

CREATE TABLE IF NOT EXISTS employee_attendance (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
  attendance_date TEXT NOT NULL,
  status TEXT NOT NULL CHECK(status IN ('present', 'absent', 'half_day', 'leave')),
  notes TEXT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL,
  UNIQUE(employee_id, attendance_date)
);

CREATE TABLE IF NOT EXISTS employee_salary_payments (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  employee_id TEXT NOT NULL REFERENCES employees(id) ON DELETE RESTRICT,
  period_ym TEXT NOT NULL,
  amount_poisha INTEGER NOT NULL CHECK(amount_poisha > 0),
  paid_date TEXT NOT NULL,
  transaction_id TEXT,
  notes TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_salary_emp_period ON employee_salary_payments(employee_id, period_ym);

CREATE TABLE IF NOT EXISTS customers (
  id TEXT PRIMARY KEY,
  farm_id TEXT REFERENCES farms(id) ON DELETE SET NULL,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL DEFAULT '',
  phone TEXT,
  address TEXT,
  customer_type TEXT NOT NULL DEFAULT 'retail' CHECK(customer_type IN ('retail', 'wholesale', 'dairy_collector', 'butcher', 'pet_owner', 'other')),
  notes TEXT,
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT
);
CREATE INDEX IF NOT EXISTS idx_cust_farm ON customers(farm_id);

CREATE TABLE IF NOT EXISTS suppliers (
  id TEXT PRIMARY KEY,
  farm_id TEXT REFERENCES farms(id) ON DELETE SET NULL,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL DEFAULT '',
  phone TEXT,
  address TEXT,
  supplier_type TEXT NOT NULL DEFAULT 'feed' CHECK(supplier_type IN ('feed', 'medicine', 'hatchery', 'livestock', 'equipment', 'other')),
  notes TEXT,
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT
);
CREATE INDEX IF NOT EXISTS idx_supp_farm ON suppliers(farm_id);

-- ============================================================================
-- CORE 3: ANIMAL, POULTRY & PET REGISTRY (16 Concrete Tables: #23 - #38)
-- ============================================================================

CREATE TABLE IF NOT EXISTS animal_registry (
  id TEXT PRIMARY KEY,
  farm_id TEXT REFERENCES farms(id) ON DELETE RESTRICT,
  registry_kind TEXT NOT NULL CHECK(registry_kind IN ('livestock', 'pet')),
  species_code TEXT NOT NULL CHECK(species_code IN ('cattle', 'buffalo', 'goat', 'sheep', 'dog', 'cat', 'bird_pet', 'rabbit', 'other')),
  tag_code TEXT NOT NULL,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL DEFAULT '',
  breed TEXT NOT NULL DEFAULT '',
  sex TEXT NOT NULL CHECK(sex IN ('male', 'female', 'unknown')),
  date_of_birth TEXT,
  dob_estimated INTEGER NOT NULL DEFAULT 0 CHECK(dob_estimated IN (0, 1)),
  color_markings TEXT NOT NULL DEFAULT '',
  current_shed_id TEXT REFERENCES farm_sheds(id) ON DELETE SET NULL,
  current_pen_id TEXT REFERENCES farm_pens(id) ON DELETE SET NULL,
  status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('active', 'quarantine', 'sold', 'deceased', 'transferred', 'archived')),
  current_weight_grams INTEGER CHECK(current_weight_grams IS NULL OR current_weight_grams > 0),
  notes TEXT,
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT
);
CREATE INDEX IF NOT EXISTS idx_anim_farm_sp ON animal_registry(farm_id, species_code, status);

CREATE TABLE IF NOT EXISTS livestock_details (
  animal_id TEXT PRIMARY KEY REFERENCES animal_registry(id) ON DELETE CASCADE,
  purpose TEXT NOT NULL DEFAULT 'dairy' CHECK(purpose IN ('dairy', 'beef', 'breeding', 'dual', 'fattening')),
  lactation_stage TEXT NOT NULL DEFAULT 'none' CHECK(lactation_stage IN ('none', 'lactating', 'dry', 'pregnant', 'heifer', 'calf')),
  parity_count INTEGER NOT NULL DEFAULT 0 CHECK(parity_count >= 0),
  acquisition_type TEXT NOT NULL DEFAULT 'born' CHECK(acquisition_type IN ('born', 'purchased', 'gifted', 'transferred')),
  acquisition_date TEXT,
  purchase_price_poisha INTEGER NOT NULL DEFAULT 0 CHECK(purchase_price_poisha >= 0),
  source_supplier_id TEXT REFERENCES suppliers(id) ON DELETE SET NULL
);

CREATE TABLE IF NOT EXISTS pet_details (
  animal_id TEXT PRIMARY KEY REFERENCES animal_registry(id) ON DELETE CASCADE,
  microchip_no TEXT,
  neutered_status TEXT NOT NULL DEFAULT 'unknown' CHECK(neutered_status IN ('intact', 'neutered', 'spayed', 'unknown')),
  diet_notes TEXT NOT NULL DEFAULT '',
  temperament TEXT NOT NULL DEFAULT 'calm',
  owner_name_bn TEXT NOT NULL DEFAULT '',
  owner_phone TEXT NOT NULL DEFAULT '',
  emergency_contact TEXT NOT NULL DEFAULT ''
);
CREATE INDEX IF NOT EXISTS idx_pet_chip ON pet_details(microchip_no);

CREATE TABLE IF NOT EXISTS pet_allergies (
  id TEXT PRIMARY KEY,
  animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  allergen_name TEXT NOT NULL,
  reaction_notes TEXT NOT NULL DEFAULT '',
  severity TEXT NOT NULL DEFAULT 'moderate' CHECK(severity IN ('mild', 'moderate', 'severe')),
  provenance_kind TEXT NOT NULL DEFAULT 'owner_reported' CHECK(provenance_kind IN ('owner_reported', 'vet_authored')),
  authored_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_allergy_animal ON pet_allergies(animal_id);

CREATE TABLE IF NOT EXISTS animal_identifiers (
  id TEXT PRIMARY KEY,
  animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  id_type TEXT NOT NULL CHECK(id_type IN ('ear_tag', 'rfid', 'microchip', 'qr_code', 'tattoo', 'govt_reg')),
  id_value TEXT NOT NULL,
  issued_at_utc TEXT NOT NULL,
  UNIQUE(id_type, id_value)
);
CREATE INDEX IF NOT EXISTS idx_ident_animal ON animal_identifiers(animal_id);

CREATE TABLE IF NOT EXISTS animal_photos (
  id TEXT PRIMARY KEY,
  animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  attachment_id TEXT NOT NULL,
  is_primary INTEGER NOT NULL DEFAULT 0 CHECK(is_primary IN (0, 1)),
  caption TEXT NOT NULL DEFAULT '',
  captured_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_photo_animal ON animal_photos(animal_id);

CREATE TABLE IF NOT EXISTS animal_owners (
  id TEXT PRIMARY KEY,
  animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  client_id TEXT,
  owner_name TEXT NOT NULL,
  owner_phone TEXT,
  effective_from TEXT NOT NULL,
  effective_to TEXT,
  is_current INTEGER NOT NULL DEFAULT 1 CHECK(is_current IN (0, 1)),
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_owner_animal ON animal_owners(animal_id);
CREATE INDEX IF NOT EXISTS idx_owner_client ON animal_owners(client_id);

CREATE TABLE IF NOT EXISTS animal_movements (
  id TEXT PRIMARY KEY,
  animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  from_shed_id TEXT REFERENCES farm_sheds(id) ON DELETE SET NULL,
  to_shed_id TEXT REFERENCES farm_sheds(id) ON DELETE SET NULL,
  from_pen_id TEXT REFERENCES farm_pens(id) ON DELETE SET NULL,
  to_pen_id TEXT REFERENCES farm_pens(id) ON DELETE SET NULL,
  movement_kind TEXT NOT NULL CHECK(movement_kind IN ('shed_transfer', 'quarantine_in', 'quarantine_out', 'farm_transfer', 'sale_out')),
  reason TEXT NOT NULL DEFAULT '',
  moved_by_user_id TEXT,
  moved_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_move_animal_time ON animal_movements(animal_id, moved_at_utc DESC);

CREATE TABLE IF NOT EXISTS animal_weights (
  id TEXT PRIMARY KEY,
  animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  weight_grams INTEGER NOT NULL CHECK(weight_grams > 0),
  recorded_date TEXT NOT NULL,
  method TEXT NOT NULL DEFAULT 'scale' CHECK(method IN ('scale', 'tape', 'estimated')),
  notes TEXT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_wt_animal_date ON animal_weights(animal_id, recorded_date DESC);

CREATE TABLE IF NOT EXISTS animal_status_history (
  id TEXT PRIMARY KEY,
  animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  from_status TEXT,
  to_status TEXT NOT NULL,
  reason TEXT NOT NULL DEFAULT '',
  changed_by_user_id TEXT,
  changed_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_stat_animal ON animal_status_history(animal_id, changed_at_utc DESC);

CREATE TABLE IF NOT EXISTS animal_parentage (
  animal_id TEXT PRIMARY KEY REFERENCES animal_registry(id) ON DELETE CASCADE,
  sire_animal_id TEXT REFERENCES animal_registry(id) ON DELETE SET NULL,
  dam_animal_id TEXT REFERENCES animal_registry(id) ON DELETE SET NULL,
  external_sire_ref TEXT,
  external_dam_ref TEXT,
  CHECK(sire_animal_id IS NULL OR sire_animal_id != animal_id),
  CHECK(dam_animal_id IS NULL OR dam_animal_id != animal_id)
);

CREATE TABLE IF NOT EXISTS poultry_batches (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE RESTRICT,
  shed_id TEXT REFERENCES farm_sheds(id) ON DELETE SET NULL,
  batch_code TEXT NOT NULL UNIQUE,
  name_bn TEXT NOT NULL,
  poultry_type TEXT NOT NULL CHECK(poultry_type IN ('broiler', 'layer', 'sonali', 'native', 'duck', 'quail', 'turkey', 'other')),
  breed_strain TEXT NOT NULL DEFAULT '',
  hatchery_supplier_id TEXT REFERENCES suppliers(id) ON DELETE SET NULL,
  placement_date TEXT NOT NULL,
  initial_count INTEGER NOT NULL CHECK(initial_count > 0),
  current_count INTEGER NOT NULL CHECK(current_count >= 0),
  chick_unit_cost_poisha INTEGER NOT NULL DEFAULT 0 CHECK(chick_unit_cost_poisha >= 0),
  status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('active', 'closed', 'archived')),
  notes TEXT,
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT
);
CREATE INDEX IF NOT EXISTS idx_pb_farm_status ON poultry_batches(farm_id, status);

CREATE TABLE IF NOT EXISTS poultry_daily_records (
  id TEXT PRIMARY KEY,
  batch_id TEXT NOT NULL REFERENCES poultry_batches(id) ON DELETE CASCADE,
  record_date TEXT NOT NULL,
  age_days INTEGER NOT NULL DEFAULT 0 CHECK(age_days >= 0),
  opening_count INTEGER NOT NULL CHECK(opening_count >= 0),
  added_count INTEGER NOT NULL DEFAULT 0 CHECK(added_count >= 0),
  mortality_count INTEGER NOT NULL DEFAULT 0 CHECK(mortality_count >= 0),
  cull_count INTEGER NOT NULL DEFAULT 0 CHECK(cull_count >= 0),
  sold_count INTEGER NOT NULL DEFAULT 0 CHECK(sold_count >= 0),
  closing_count INTEGER NOT NULL CHECK(closing_count >= 0),
  feed_grams INTEGER NOT NULL DEFAULT 0 CHECK(feed_grams >= 0),
  water_ml INTEGER NOT NULL DEFAULT 0 CHECK(water_ml >= 0),
  avg_weight_grams INTEGER CHECK(avg_weight_grams IS NULL OR avg_weight_grams > 0),
  notes TEXT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL,
  UNIQUE(batch_id, record_date),
  CHECK(closing_count = opening_count + added_count - mortality_count - cull_count - sold_count)
);
CREATE INDEX IF NOT EXISTS idx_pdr_batch_date ON poultry_daily_records(batch_id, record_date DESC);

CREATE TABLE IF NOT EXISTS poultry_weight_samples (
  id TEXT PRIMARY KEY,
  batch_id TEXT NOT NULL REFERENCES poultry_batches(id) ON DELETE CASCADE,
  sample_date TEXT NOT NULL,
  sample_bird_count INTEGER NOT NULL CHECK(sample_bird_count > 0),
  avg_weight_grams INTEGER NOT NULL CHECK(avg_weight_grams > 0),
  uniformity_pct REAL,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_pws_batch_date ON poultry_weight_samples(batch_id, sample_date DESC);

CREATE TABLE IF NOT EXISTS poultry_production_records (
  id TEXT PRIMARY KEY,
  batch_id TEXT NOT NULL REFERENCES poultry_batches(id) ON DELETE CASCADE,
  record_date TEXT NOT NULL,
  total_eggs INTEGER NOT NULL DEFAULT 0 CHECK(total_eggs >= 0),
  cracked_eggs INTEGER NOT NULL DEFAULT 0 CHECK(cracked_eggs >= 0),
  discarded_eggs INTEGER NOT NULL DEFAULT 0 CHECK(discarded_eggs >= 0),
  laying_hens_count INTEGER NOT NULL DEFAULT 0 CHECK(laying_hens_count >= 0),
  created_at_utc TEXT NOT NULL,
  UNIQUE(batch_id, record_date)
);

CREATE TABLE IF NOT EXISTS poultry_batch_closures (
  batch_id TEXT PRIMARY KEY REFERENCES poultry_batches(id) ON DELETE CASCADE,
  closed_date TEXT NOT NULL,
  total_birds_sold INTEGER NOT NULL DEFAULT 0 CHECK(total_birds_sold >= 0),
  total_mortality INTEGER NOT NULL DEFAULT 0 CHECK(total_mortality >= 0),
  total_feed_grams INTEGER NOT NULL DEFAULT 0 CHECK(total_feed_grams >= 0),
  total_live_weight_grams INTEGER NOT NULL DEFAULT 0 CHECK(total_live_weight_grams >= 0),
  final_fcr REAL,
  mortality_pct REAL,
  total_cost_poisha INTEGER NOT NULL DEFAULT 0,
  total_revenue_poisha INTEGER NOT NULL DEFAULT 0,
  net_profit_poisha INTEGER NOT NULL DEFAULT 0,
  closed_by_user_id TEXT,
  closed_at_utc TEXT NOT NULL
);

-- ============================================================================
-- CORE 4: OPERATIONS, PRODUCTION & VET HEALTH (31 Concrete Tables: #39 - #69)
-- ============================================================================

CREATE TABLE IF NOT EXISTS daily_operations (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  op_date TEXT NOT NULL,
  op_type TEXT NOT NULL CHECK(op_type IN ('feed', 'water', 'milk', 'egg', 'mortality', 'weight', 'cleaning', 'note')),
  summary_bn TEXT NOT NULL,
  reference_entity_id TEXT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_dops_farm_date ON daily_operations(farm_id, op_date DESC);

CREATE TABLE IF NOT EXISTS feed_records (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  animal_id TEXT REFERENCES animal_registry(id) ON DELETE SET NULL,
  batch_id TEXT REFERENCES poultry_batches(id) ON DELETE SET NULL,
  shed_id TEXT REFERENCES farm_sheds(id) ON DELETE SET NULL,
  inventory_item_id TEXT,
  stock_movement_id TEXT,
  feed_name TEXT NOT NULL,
  qty_grams INTEGER NOT NULL CHECK(qty_grams > 0),
  record_date TEXT NOT NULL,
  notes TEXT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_feed_farm_date ON feed_records(farm_id, record_date DESC);

CREATE TABLE IF NOT EXISTS water_records (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  shed_id TEXT REFERENCES farm_sheds(id) ON DELETE SET NULL,
  batch_id TEXT REFERENCES poultry_batches(id) ON DELETE SET NULL,
  volume_ml INTEGER NOT NULL CHECK(volume_ml >= 0),
  record_date TEXT NOT NULL,
  notes TEXT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_water_farm_date ON water_records(farm_id, record_date DESC);

CREATE TABLE IF NOT EXISTS milk_records (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  record_date TEXT NOT NULL,
  session TEXT NOT NULL CHECK(session IN ('morning', 'afternoon', 'evening', 'daily_total')),
  volume_ml INTEGER NOT NULL CHECK(volume_ml >= 0),
  fat_pct REAL,
  snf_pct REAL,
  discarded_for_withdrawal INTEGER NOT NULL DEFAULT 0 CHECK(discarded_for_withdrawal IN (0, 1)),
  notes TEXT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_milk_animal_date ON milk_records(animal_id, record_date DESC);
CREATE INDEX IF NOT EXISTS idx_milk_farm_date ON milk_records(farm_id, record_date DESC);

CREATE TABLE IF NOT EXISTS egg_records (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  batch_id TEXT REFERENCES poultry_batches(id) ON DELETE SET NULL,
  record_date TEXT NOT NULL,
  total_eggs INTEGER NOT NULL CHECK(total_eggs >= 0),
  cracked_eggs INTEGER NOT NULL DEFAULT 0 CHECK(cracked_eggs >= 0),
  discarded_for_withdrawal INTEGER NOT NULL DEFAULT 0 CHECK(discarded_for_withdrawal IN (0, 1)),
  notes TEXT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_egg_farm_date ON egg_records(farm_id, record_date DESC);

CREATE TABLE IF NOT EXISTS mortality_records (
  id TEXT PRIMARY KEY,
  farm_id TEXT REFERENCES farms(id) ON DELETE SET NULL,
  animal_id TEXT REFERENCES animal_registry(id) ON DELETE SET NULL,
  batch_id TEXT REFERENCES poultry_batches(id) ON DELETE SET NULL,
  record_date TEXT NOT NULL,
  count INTEGER NOT NULL CHECK(count > 0),
  suspected_cause TEXT NOT NULL DEFAULT '',
  disposal_method TEXT NOT NULL DEFAULT '',
  vet_notified INTEGER NOT NULL DEFAULT 0 CHECK(vet_notified IN (0, 1)),
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_mort_farm_date ON mortality_records(farm_id, record_date DESC);

CREATE TABLE IF NOT EXISTS cleaning_records (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  shed_id TEXT REFERENCES farm_sheds(id) ON DELETE SET NULL,
  record_date TEXT NOT NULL,
  disinfectant_used TEXT NOT NULL DEFAULT '',
  biosecurity_ok INTEGER NOT NULL DEFAULT 1 CHECK(biosecurity_ok IN (0, 1)),
  notes TEXT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_clean_farm_date ON cleaning_records(farm_id, record_date DESC);

CREATE TABLE IF NOT EXISTS tasks (
  id TEXT PRIMARY KEY,
  farm_id TEXT REFERENCES farms(id) ON DELETE CASCADE,
  title_bn TEXT NOT NULL,
  title_en TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL DEFAULT 'general',
  priority TEXT NOT NULL DEFAULT 'medium' CHECK(priority IN ('low', 'medium', 'high', 'urgent')),
  status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending', 'in_progress', 'completed', 'cancelled')),
  due_date TEXT NOT NULL,
  linked_entity_type TEXT,
  linked_entity_id TEXT,
  notes TEXT,
  created_by_user_id TEXT,
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_tasks_due ON tasks(farm_id, status, due_date);

CREATE TABLE IF NOT EXISTS task_assignments (
  id TEXT PRIMARY KEY,
  task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  employee_id TEXT REFERENCES employees(id) ON DELETE SET NULL,
  user_id TEXT REFERENCES user_profiles(id) ON DELETE SET NULL,
  assigned_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_tassign_task ON task_assignments(task_id);

CREATE TABLE IF NOT EXISTS task_completions (
  id TEXT PRIMARY KEY,
  task_id TEXT NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  completed_by_user_id TEXT NOT NULL,
  completion_notes TEXT NOT NULL DEFAULT '',
  completed_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_tcomp_task ON task_completions(task_id);

CREATE TABLE IF NOT EXISTS reminders (
  id TEXT PRIMARY KEY,
  user_id TEXT REFERENCES user_profiles(id) ON DELETE CASCADE,
  farm_id TEXT REFERENCES farms(id) ON DELETE CASCADE,
  title_bn TEXT NOT NULL,
  body_bn TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL CHECK(category IN ('vaccination', 'withdrawal', 'followup', 'task', 'breeding', 'inventory', 'loan')),
  remind_at_utc TEXT NOT NULL,
  is_dismissed INTEGER NOT NULL DEFAULT 0 CHECK(is_dismissed IN (0, 1)),
  linked_entity_type TEXT,
  linked_entity_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_rem_due ON reminders(is_dismissed, remind_at_utc);

CREATE TABLE IF NOT EXISTS breeding_records (
  id TEXT PRIMARY KEY,
  animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  event_type TEXT NOT NULL CHECK(event_type IN ('heat', 'natural_mating', 'ai')),
  event_date TEXT NOT NULL,
  sire_animal_id TEXT REFERENCES animal_registry(id) ON DELETE SET NULL,
  semen_straw_code TEXT,
  technician_name TEXT,
  expected_calving_date TEXT,
  notes TEXT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_breed_animal ON breeding_records(animal_id, event_date DESC);

CREATE TABLE IF NOT EXISTS pregnancy_records (
  id TEXT PRIMARY KEY,
  breeding_id TEXT REFERENCES breeding_records(id) ON DELETE SET NULL,
  animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  check_date TEXT NOT NULL,
  result TEXT NOT NULL CHECK(result IN ('positive', 'negative', 'uncertain', 'aborted')),
  method TEXT NOT NULL DEFAULT 'palpation',
  checked_by_user_id TEXT,
  expected_due_date TEXT,
  notes TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_preg_animal ON pregnancy_records(animal_id, check_date DESC);

CREATE TABLE IF NOT EXISTS births (
  id TEXT PRIMARY KEY,
  dam_animal_id TEXT NOT NULL REFERENCES animal_registry(id) ON DELETE CASCADE,
  pregnancy_id TEXT REFERENCES pregnancy_records(id) ON DELETE SET NULL,
  birth_date TEXT NOT NULL,
  offspring_count INTEGER NOT NULL DEFAULT 1 CHECK(offspring_count >= 1),
  live_births INTEGER NOT NULL DEFAULT 1 CHECK(live_births >= 0),
  birth_weight_grams INTEGER,
  assisted_delivery INTEGER NOT NULL DEFAULT 0 CHECK(assisted_delivery IN (0, 1)),
  notes TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_birth_dam ON births(dam_animal_id, birth_date DESC);

CREATE TABLE IF NOT EXISTS vaccination_records (
  id TEXT PRIMARY KEY,
  farm_id TEXT REFERENCES farms(id) ON DELETE SET NULL,
  animal_id TEXT REFERENCES animal_registry(id) ON DELETE CASCADE,
  batch_id TEXT REFERENCES poultry_batches(id) ON DELETE CASCADE,
  vaccine_name TEXT NOT NULL,
  disease_target TEXT NOT NULL DEFAULT '',
  dose_text TEXT NOT NULL DEFAULT '',
  route TEXT NOT NULL DEFAULT 'SC',
  batch_lot_no TEXT NOT NULL DEFAULT '',
  administered_date TEXT NOT NULL,
  next_due_date TEXT,
  provenance_kind TEXT NOT NULL DEFAULT 'owner_reported' CHECK(provenance_kind IN ('owner_reported', 'vet_authored')),
  administered_by_user_id TEXT,
  notes TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_vax_animal ON vaccination_records(animal_id, administered_date DESC);
CREATE INDEX IF NOT EXISTS idx_vax_batch ON vaccination_records(batch_id, administered_date DESC);

CREATE TABLE IF NOT EXISTS health_events (
  id TEXT PRIMARY KEY,
  farm_id TEXT REFERENCES farms(id) ON DELETE SET NULL,
  animal_id TEXT REFERENCES animal_registry(id) ON DELETE CASCADE,
  batch_id TEXT REFERENCES poultry_batches(id) ON DELETE CASCADE,
  event_date TEXT NOT NULL,
  event_type TEXT NOT NULL CHECK(event_type IN ('observation', 'deworming', 'injury', 'isolation', 'recovery', 'checkup')),
  title_bn TEXT NOT NULL,
  details TEXT NOT NULL DEFAULT '',
  provenance_kind TEXT NOT NULL DEFAULT 'owner_reported' CHECK(provenance_kind IN ('owner_reported', 'vet_authored')),
  authored_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_hevt_animal ON health_events(animal_id, event_date DESC);

CREATE TABLE IF NOT EXISTS clinical_clients (
  id TEXT PRIMARY KEY,
  farm_id TEXT REFERENCES farms(id) ON DELETE SET NULL,
  client_type TEXT NOT NULL CHECK(client_type IN ('pet_owner', 'farm_client')),
  full_name_bn TEXT NOT NULL,
  full_name_en TEXT NOT NULL DEFAULT '',
  phone TEXT NOT NULL DEFAULT '',
  address TEXT NOT NULL DEFAULT '',
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_cclient_phone ON clinical_clients(phone);

CREATE TABLE IF NOT EXISTS clinical_patients (
  id TEXT PRIMARY KEY,
  client_id TEXT NOT NULL REFERENCES clinical_clients(id) ON DELETE RESTRICT,
  animal_id TEXT REFERENCES animal_registry(id) ON DELETE SET NULL,
  batch_id TEXT REFERENCES poultry_batches(id) ON DELETE SET NULL,
  patient_code TEXT NOT NULL UNIQUE,
  species_label TEXT NOT NULL,
  display_name_bn TEXT NOT NULL,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_cpat_client ON clinical_patients(client_id);
CREATE INDEX IF NOT EXISTS idx_cpat_animal ON clinical_patients(animal_id);

CREATE TABLE IF NOT EXISTS clinical_visits (
  id TEXT PRIMARY KEY,
  farm_id TEXT REFERENCES farms(id) ON DELETE SET NULL,
  patient_id TEXT NOT NULL REFERENCES clinical_patients(id) ON DELETE RESTRICT,
  client_id TEXT NOT NULL REFERENCES clinical_clients(id) ON DELETE RESTRICT,
  attending_vet_user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE RESTRICT,
  case_code TEXT NOT NULL UNIQUE,
  visit_date TEXT NOT NULL,
  visit_type TEXT NOT NULL DEFAULT 'clinic' CHECK(visit_type IN ('clinic', 'farm_call', 'emergency', 'followup')),
  status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open', 'monitoring', 'closed', 'referred')),
  consultation_fee_poisha INTEGER NOT NULL DEFAULT 0 CHECK(consultation_fee_poisha >= 0),
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_cvisit_patient ON clinical_visits(patient_id, visit_date DESC);
CREATE INDEX IF NOT EXISTS idx_cvisit_status ON clinical_visits(status, visit_date DESC);

-- SOAP S (Subjective): Strictly owner/farm-worker reported
CREATE TABLE IF NOT EXISTS clinical_complaints (
  id TEXT PRIMARY KEY,
  visit_id TEXT NOT NULL REFERENCES clinical_visits(id) ON DELETE CASCADE,
  chief_complaint_bn TEXT NOT NULL,
  history_notes TEXT NOT NULL DEFAULT '',
  onset_date TEXT,
  provenance_kind TEXT NOT NULL DEFAULT 'owner_reported' CHECK(provenance_kind = 'owner_reported'),
  reported_by_name TEXT NOT NULL DEFAULT '',
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_ccomp_visit ON clinical_complaints(visit_id);

-- SOAP O (Objective): Strictly veterinarian authored
CREATE TABLE IF NOT EXISTS clinical_observations (
  id TEXT PRIMARY KEY,
  visit_id TEXT NOT NULL REFERENCES clinical_visits(id) ON DELETE CASCADE,
  temp_celsius REAL,
  heart_rate_bpm INTEGER,
  resp_rate_rpm INTEGER,
  body_weight_grams INTEGER,
  exam_findings TEXT NOT NULL,
  provenance_kind TEXT NOT NULL DEFAULT 'vet_authored' CHECK(provenance_kind = 'vet_authored'),
  authored_by_user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE RESTRICT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_cobs_visit ON clinical_observations(visit_id);

-- SOAP A (Assessment): Strictly veterinarian authored, zero automated AI diagnosis
CREATE TABLE IF NOT EXISTS clinical_diagnoses (
  id TEXT PRIMARY KEY,
  visit_id TEXT NOT NULL REFERENCES clinical_visits(id) ON DELETE CASCADE,
  diagnosis_type TEXT NOT NULL CHECK(diagnosis_type IN ('differential', 'working', 'confirmed')),
  diagnosis_name_bn TEXT NOT NULL,
  diagnosis_name_en TEXT NOT NULL DEFAULT '',
  clinical_rationale TEXT NOT NULL DEFAULT '',
  linked_knowledge_doc_id TEXT,
  provenance_kind TEXT NOT NULL DEFAULT 'vet_authored' CHECK(provenance_kind = 'vet_authored'),
  authored_by_user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE RESTRICT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_cdiag_visit ON clinical_diagnoses(visit_id);

CREATE TABLE IF NOT EXISTS diagnostic_tests (
  id TEXT PRIMARY KEY,
  visit_id TEXT NOT NULL REFERENCES clinical_visits(id) ON DELETE CASCADE,
  test_name TEXT NOT NULL,
  sample_type TEXT NOT NULL DEFAULT '',
  ordered_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'ordered' CHECK(status IN ('ordered', 'completed', 'cancelled')),
  ordered_by_user_id TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_dtest_visit ON diagnostic_tests(visit_id);

CREATE TABLE IF NOT EXISTS diagnostic_results (
  id TEXT PRIMARY KEY,
  test_id TEXT NOT NULL REFERENCES diagnostic_tests(id) ON DELETE CASCADE,
  result_summary TEXT NOT NULL,
  is_abnormal INTEGER NOT NULL DEFAULT 0 CHECK(is_abnormal IN (0, 1)),
  attachment_id TEXT,
  recorded_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_dres_test ON diagnostic_results(test_id);

-- SOAP P (Plan / Treatment): Strictly veterinarian authored
CREATE TABLE IF NOT EXISTS clinical_treatments (
  id TEXT PRIMARY KEY,
  visit_id TEXT NOT NULL REFERENCES clinical_visits(id) ON DELETE CASCADE,
  procedure_or_plan_bn TEXT NOT NULL,
  supportive_care TEXT NOT NULL DEFAULT '',
  provenance_kind TEXT NOT NULL DEFAULT 'vet_authored' CHECK(provenance_kind = 'vet_authored'),
  authored_by_user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE RESTRICT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_ctreat_visit ON clinical_treatments(visit_id);

CREATE TABLE IF NOT EXISTS prescriptions (
  id TEXT PRIMARY KEY,
  visit_id TEXT NOT NULL REFERENCES clinical_visits(id) ON DELETE CASCADE,
  vet_user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE RESTRICT,
  rx_code TEXT NOT NULL UNIQUE,
  issued_date TEXT NOT NULL,
  general_advice_bn TEXT NOT NULL DEFAULT '',
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_rx_visit ON prescriptions(visit_id);

CREATE TABLE IF NOT EXISTS prescription_items (
  id TEXT PRIMARY KEY,
  prescription_id TEXT NOT NULL REFERENCES prescriptions(id) ON DELETE CASCADE,
  medicine_name TEXT NOT NULL,
  dosage_instruction TEXT NOT NULL,
  route TEXT NOT NULL DEFAULT 'Oral',
  frequency TEXT NOT NULL DEFAULT 'BD',
  duration_days INTEGER NOT NULL DEFAULT 1 CHECK(duration_days > 0),
  milk_withdrawal_days INTEGER NOT NULL DEFAULT 0 CHECK(milk_withdrawal_days >= 0),
  meat_withdrawal_days INTEGER NOT NULL DEFAULT 0 CHECK(meat_withdrawal_days >= 0),
  egg_withdrawal_days INTEGER NOT NULL DEFAULT 0 CHECK(egg_withdrawal_days >= 0),
  notes TEXT NOT NULL DEFAULT ''
);
CREATE INDEX IF NOT EXISTS idx_rxi_rx ON prescription_items(prescription_id);

CREATE TABLE IF NOT EXISTS medication_administrations (
  id TEXT PRIMARY KEY,
  farm_id TEXT REFERENCES farms(id) ON DELETE SET NULL,
  animal_id TEXT REFERENCES animal_registry(id) ON DELETE CASCADE,
  batch_id TEXT REFERENCES poultry_batches(id) ON DELETE CASCADE,
  prescription_item_id TEXT REFERENCES prescription_items(id) ON DELETE SET NULL,
  medicine_name TEXT NOT NULL,
  dose_given TEXT NOT NULL,
  administered_at_utc TEXT NOT NULL,
  administered_by_user_id TEXT,
  notes TEXT NOT NULL DEFAULT ''
);
CREATE INDEX IF NOT EXISTS idx_medadmin_target ON medication_administrations(animal_id, batch_id);

CREATE TABLE IF NOT EXISTS withdrawal_periods (
  id TEXT PRIMARY KEY,
  administration_id TEXT NOT NULL REFERENCES medication_administrations(id) ON DELETE CASCADE,
  farm_id TEXT REFERENCES farms(id) ON DELETE SET NULL,
  animal_id TEXT REFERENCES animal_registry(id) ON DELETE CASCADE,
  batch_id TEXT REFERENCES poultry_batches(id) ON DELETE CASCADE,
  product_type TEXT NOT NULL CHECK(product_type IN ('milk', 'meat', 'egg')),
  medicine_name TEXT NOT NULL,
  started_at_utc TEXT NOT NULL,
  withdrawal_days INTEGER NOT NULL CHECK(withdrawal_days > 0),
  clearance_at_utc TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1))
);
CREATE INDEX IF NOT EXISTS idx_wp_active ON withdrawal_periods(is_active, clearance_at_utc);
CREATE INDEX IF NOT EXISTS idx_wp_animal ON withdrawal_periods(animal_id, is_active);
CREATE INDEX IF NOT EXISTS idx_wp_batch ON withdrawal_periods(batch_id, is_active);

CREATE TABLE IF NOT EXISTS follow_ups (
  id TEXT PRIMARY KEY,
  visit_id TEXT NOT NULL REFERENCES clinical_visits(id) ON DELETE CASCADE,
  reminder_id TEXT REFERENCES reminders(id) ON DELETE SET NULL,
  due_date TEXT NOT NULL,
  instructions_bn TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'scheduled' CHECK(status IN ('scheduled', 'completed', 'missed', 'cancelled')),
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_fup_due ON follow_ups(status, due_date);

CREATE TABLE IF NOT EXISTS medical_attachments (
  id TEXT PRIMARY KEY,
  visit_id TEXT REFERENCES clinical_visits(id) ON DELETE CASCADE,
  animal_id TEXT REFERENCES animal_registry(id) ON DELETE CASCADE,
  attachment_id TEXT NOT NULL,
  label TEXT NOT NULL DEFAULT '',
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_medatt_visit ON medical_attachments(visit_id);
''';
