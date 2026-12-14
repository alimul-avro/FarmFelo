/// FarmFelo (ফার্মফেলো) — Reconciled SQLite DDL (Part 2: Cores 5–7, Tables 70–112 + FTS5).
/// Matches Docs/Architecture/AUTHORITATIVE_TABLE_INVENTORY.md verbatim.
const String kSchemaDdlCores5To7 = r'''
-- ============================================================================
-- CORE 5: INVENTORY, SALES, PROCUREMENT & FINANCE (22 Concrete Tables: #70 - #91)
-- ============================================================================

CREATE TABLE IF NOT EXISTS inventory_categories (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS inventory_items (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  category_id TEXT NOT NULL REFERENCES inventory_categories(id) ON DELETE RESTRICT,
  sku TEXT NOT NULL DEFAULT '',
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL DEFAULT '',
  base_unit TEXT NOT NULL CHECK(base_unit IN ('grams', 'ml', 'units', 'bags', 'doses')),
  current_qty_base INTEGER NOT NULL DEFAULT 0 CHECK(current_qty_base >= 0),
  reorder_level_base INTEGER NOT NULL DEFAULT 0 CHECK(reorder_level_base >= 0),
  default_unit_cost_poisha INTEGER NOT NULL DEFAULT 0 CHECK(default_unit_cost_poisha >= 0),
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL,
  deleted_at_utc TEXT
);
CREATE INDEX IF NOT EXISTS idx_inv_farm_cat ON inventory_items(farm_id, category_id);

CREATE TABLE IF NOT EXISTS inventory_batches (
  id TEXT PRIMARY KEY,
  item_id TEXT NOT NULL REFERENCES inventory_items(id) ON DELETE CASCADE,
  lot_no TEXT NOT NULL DEFAULT '',
  received_date TEXT NOT NULL,
  expiry_date TEXT,
  initial_qty_base INTEGER NOT NULL CHECK(initial_qty_base > 0),
  remaining_qty_base INTEGER NOT NULL CHECK(remaining_qty_base >= 0),
  unit_cost_poisha INTEGER NOT NULL DEFAULT 0 CHECK(unit_cost_poisha >= 0),
  supplier_id TEXT REFERENCES suppliers(id) ON DELETE SET NULL,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_ibatch_item_exp ON inventory_batches(item_id, expiry_date);

CREATE TABLE IF NOT EXISTS stock_movements (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  item_id TEXT NOT NULL REFERENCES inventory_items(id) ON DELETE RESTRICT,
  inventory_batch_id TEXT REFERENCES inventory_batches(id) ON DELETE SET NULL,
  movement_type TEXT NOT NULL CHECK(movement_type IN ('purchase_in', 'usage_out', 'sale_out', 'adjustment', 'spoilage', 'return_in')),
  qty_delta_base INTEGER NOT NULL CHECK(qty_delta_base != 0),
  unit_cost_poisha INTEGER NOT NULL DEFAULT 0 CHECK(unit_cost_poisha >= 0),
  reference_type TEXT,
  reference_id TEXT,
  notes TEXT NOT NULL DEFAULT '',
  recorded_by_user_id TEXT,
  occurred_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_smov_item_time ON stock_movements(item_id, occurred_at_utc DESC);

CREATE TABLE IF NOT EXISTS stock_adjustments (
  id TEXT PRIMARY KEY,
  stock_movement_id TEXT NOT NULL REFERENCES stock_movements(id) ON DELETE CASCADE,
  reason_code TEXT NOT NULL CHECK(reason_code IN ('audit_count', 'damage', 'expired', 'leakage', 'correction')),
  approved_by_user_id TEXT,
  notes TEXT NOT NULL DEFAULT '',
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_sadj_mov ON stock_adjustments(stock_movement_id);

CREATE TABLE IF NOT EXISTS feed_formulas (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  name_bn TEXT NOT NULL,
  target_species TEXT NOT NULL,
  notes TEXT NOT NULL DEFAULT '',
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_ff_farm ON feed_formulas(farm_id);

CREATE TABLE IF NOT EXISTS feed_formula_items (
  id TEXT PRIMARY KEY,
  formula_id TEXT NOT NULL REFERENCES feed_formulas(id) ON DELETE CASCADE,
  inventory_item_id TEXT NOT NULL REFERENCES inventory_items(id) ON DELETE RESTRICT,
  ratio_pct REAL NOT NULL CHECK(ratio_pct > 0 AND ratio_pct <= 100)
);
CREATE INDEX IF NOT EXISTS idx_ffi_formula ON feed_formula_items(formula_id);

CREATE TABLE IF NOT EXISTS sales (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE RESTRICT,
  customer_id TEXT REFERENCES customers(id) ON DELETE SET NULL,
  sale_code TEXT NOT NULL UNIQUE,
  sale_date TEXT NOT NULL,
  subtotal_poisha INTEGER NOT NULL DEFAULT 0 CHECK(subtotal_poisha >= 0),
  discount_poisha INTEGER NOT NULL DEFAULT 0 CHECK(discount_poisha >= 0),
  total_poisha INTEGER NOT NULL DEFAULT 0 CHECK(total_poisha >= 0),
  status TEXT NOT NULL DEFAULT 'confirmed' CHECK(status IN ('draft', 'confirmed', 'cancelled', 'refunded')),
  notes TEXT NOT NULL DEFAULT '',
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_sales_farm_date ON sales(farm_id, sale_date DESC);

CREATE TABLE IF NOT EXISTS sale_items (
  id TEXT PRIMARY KEY,
  sale_id TEXT NOT NULL REFERENCES sales(id) ON DELETE CASCADE,
  item_kind TEXT NOT NULL CHECK(item_kind IN ('milk', 'eggs', 'live_animal', 'poultry_birds', 'inventory', 'service', 'manure', 'other')),
  description_bn TEXT NOT NULL,
  animal_id TEXT REFERENCES animal_registry(id) ON DELETE SET NULL,
  batch_id TEXT REFERENCES poultry_batches(id) ON DELETE SET NULL,
  inventory_item_id TEXT REFERENCES inventory_items(id) ON DELETE SET NULL,
  quantity REAL NOT NULL CHECK(quantity > 0),
  unit_label TEXT NOT NULL DEFAULT 'unit',
  unit_price_poisha INTEGER NOT NULL CHECK(unit_price_poisha >= 0),
  line_total_poisha INTEGER NOT NULL CHECK(line_total_poisha >= 0)
);
CREATE INDEX IF NOT EXISTS idx_sitem_sale ON sale_items(sale_id);

CREATE TABLE IF NOT EXISTS purchases (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE RESTRICT,
  supplier_id TEXT REFERENCES suppliers(id) ON DELETE SET NULL,
  purchase_code TEXT NOT NULL UNIQUE,
  purchase_date TEXT NOT NULL,
  subtotal_poisha INTEGER NOT NULL DEFAULT 0 CHECK(subtotal_poisha >= 0),
  discount_poisha INTEGER NOT NULL DEFAULT 0 CHECK(discount_poisha >= 0),
  total_poisha INTEGER NOT NULL DEFAULT 0 CHECK(total_poisha >= 0),
  status TEXT NOT NULL DEFAULT 'confirmed' CHECK(status IN ('draft', 'confirmed', 'cancelled', 'returned')),
  notes TEXT NOT NULL DEFAULT '',
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_purch_farm_date ON purchases(farm_id, purchase_date DESC);

CREATE TABLE IF NOT EXISTS purchase_items (
  id TEXT PRIMARY KEY,
  purchase_id TEXT NOT NULL REFERENCES purchases(id) ON DELETE CASCADE,
  inventory_item_id TEXT REFERENCES inventory_items(id) ON DELETE SET NULL,
  description_bn TEXT NOT NULL,
  quantity REAL NOT NULL CHECK(quantity > 0),
  unit_label TEXT NOT NULL DEFAULT 'unit',
  unit_price_poisha INTEGER NOT NULL CHECK(unit_price_poisha >= 0),
  line_total_poisha INTEGER NOT NULL CHECK(line_total_poisha >= 0)
);
CREATE INDEX IF NOT EXISTS idx_pitem_purch ON purchase_items(purchase_id);

CREATE TABLE IF NOT EXISTS financial_accounts (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL DEFAULT '',
  account_type TEXT NOT NULL CHECK(account_type IN ('cash', 'bank', 'mfs')),
  provider_name TEXT NOT NULL DEFAULT '',
  account_no_masked TEXT NOT NULL DEFAULT '',
  opening_balance_poisha INTEGER NOT NULL DEFAULT 0,
  current_balance_poisha INTEGER NOT NULL DEFAULT 0,
  is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_facc_farm ON financial_accounts(farm_id);

CREATE TABLE IF NOT EXISTS expense_categories (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS income_categories (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS invoices (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE RESTRICT,
  invoice_no TEXT NOT NULL UNIQUE,
  invoice_kind TEXT NOT NULL CHECK(invoice_kind IN ('receivable', 'payable')),
  sale_id TEXT REFERENCES sales(id) ON DELETE SET NULL,
  purchase_id TEXT REFERENCES purchases(id) ON DELETE SET NULL,
  party_name_bn TEXT NOT NULL,
  issue_date TEXT NOT NULL,
  due_date TEXT,
  total_poisha INTEGER NOT NULL CHECK(total_poisha >= 0),
  paid_poisha INTEGER NOT NULL DEFAULT 0 CHECK(paid_poisha >= 0),
  status TEXT NOT NULL DEFAULT 'unpaid' CHECK(status IN ('unpaid', 'partial', 'paid', 'void', 'refunded')),
  notes TEXT NOT NULL DEFAULT '',
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_inv_status_due ON invoices(farm_id, status, due_date);

CREATE TABLE IF NOT EXISTS invoice_items (
  id TEXT PRIMARY KEY,
  invoice_id TEXT NOT NULL REFERENCES invoices(id) ON DELETE CASCADE,
  description_bn TEXT NOT NULL,
  quantity REAL NOT NULL CHECK(quantity > 0),
  unit_price_poisha INTEGER NOT NULL CHECK(unit_price_poisha >= 0),
  line_total_poisha INTEGER NOT NULL CHECK(line_total_poisha >= 0)
);
CREATE INDEX IF NOT EXISTS idx_invi_inv ON invoice_items(invoice_id);

-- Immutable cashbook ledger in integer poisha (1 BDT = 100 poisha).
-- Note: loan_disbursement & loan_repayment are balance-sheet liability flows, NEVER operating income/expense!
CREATE TABLE IF NOT EXISTS financial_transactions (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE RESTRICT,
  account_id TEXT NOT NULL REFERENCES financial_accounts(id) ON DELETE RESTRICT,
  transaction_type TEXT NOT NULL CHECK(transaction_type IN (
    'income', 'expense', 'transfer_in', 'transfer_out',
    'loan_disbursement', 'loan_repayment', 'owner_equity', 'refund'
  )),
  income_category_id TEXT REFERENCES income_categories(id) ON DELETE SET NULL,
  expense_category_id TEXT REFERENCES expense_categories(id) ON DELETE SET NULL,
  amount_poisha INTEGER NOT NULL CHECK(amount_poisha > 0),
  tx_date TEXT NOT NULL,
  description_bn TEXT NOT NULL,
  reference_type TEXT,
  reference_id TEXT,
  reversal_of_id TEXT REFERENCES financial_transactions(id) ON DELETE RESTRICT,
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_ftx_farm_date ON financial_transactions(farm_id, tx_date DESC);

-- Strict 1:1 lock between payment and cashbook transaction prevents double-counted revenue!
CREATE TABLE IF NOT EXISTS payments (
  id TEXT PRIMARY KEY,
  invoice_id TEXT NOT NULL REFERENCES invoices(id) ON DELETE RESTRICT,
  account_id TEXT NOT NULL REFERENCES financial_accounts(id) ON DELETE RESTRICT,
  transaction_id TEXT NOT NULL UNIQUE REFERENCES financial_transactions(id) ON DELETE RESTRICT,
  amount_poisha INTEGER NOT NULL CHECK(amount_poisha > 0),
  payment_method TEXT NOT NULL CHECK(payment_method IN ('cash', 'bkash', 'nagad', 'rocket', 'bank_transfer', 'cheque')),
  payment_date TEXT NOT NULL,
  reference_no TEXT NOT NULL DEFAULT '',
  is_refund INTEGER NOT NULL DEFAULT 0 CHECK(is_refund IN (0, 1)),
  recorded_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_pay_inv ON payments(invoice_id);

-- Loans are strictly isolated liabilities — NEVER included in operating revenue!
CREATE TABLE IF NOT EXISTS loans (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE RESTRICT,
  lender_name_bn TEXT NOT NULL,
  lender_type TEXT NOT NULL DEFAULT 'bank' CHECK(lender_type IN ('bank', 'ngo', 'cooperative', 'personal', 'supplier_credit')),
  principal_poisha INTEGER NOT NULL CHECK(principal_poisha > 0),
  interest_rate_bps INTEGER NOT NULL DEFAULT 0 CHECK(interest_rate_bps >= 0),
  outstanding_poisha INTEGER NOT NULL CHECK(outstanding_poisha >= 0),
  disbursement_date TEXT NOT NULL,
  maturity_date TEXT,
  disbursement_tx_id TEXT REFERENCES financial_transactions(id) ON DELETE SET NULL,
  status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('active', 'repaid', 'defaulted')),
  notes TEXT NOT NULL DEFAULT '',
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_loans_farm_status ON loans(farm_id, status);

CREATE TABLE IF NOT EXISTS loan_repayments (
  id TEXT PRIMARY KEY,
  loan_id TEXT NOT NULL REFERENCES loans(id) ON DELETE RESTRICT,
  transaction_id TEXT NOT NULL UNIQUE REFERENCES financial_transactions(id) ON DELETE RESTRICT,
  principal_paid_poisha INTEGER NOT NULL CHECK(principal_paid_poisha >= 0),
  interest_paid_poisha INTEGER NOT NULL DEFAULT 0 CHECK(interest_paid_poisha >= 0),
  repayment_date TEXT NOT NULL,
  notes TEXT NOT NULL DEFAULT '',
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_lrep_loan ON loan_repayments(loan_id);

CREATE TABLE IF NOT EXISTS cost_allocations (
  id TEXT PRIMARY KEY,
  transaction_id TEXT NOT NULL REFERENCES financial_transactions(id) ON DELETE CASCADE,
  target_type TEXT NOT NULL CHECK(target_type IN ('farm', 'animal', 'poultry_batch')),
  target_id TEXT NOT NULL,
  allocated_poisha INTEGER NOT NULL CHECK(allocated_poisha > 0),
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_calloc_target ON cost_allocations(target_type, target_id);

CREATE TABLE IF NOT EXISTS financial_periods (
  id TEXT PRIMARY KEY,
  farm_id TEXT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,
  period_key TEXT NOT NULL,
  start_date TEXT NOT NULL,
  end_date TEXT NOT NULL,
  is_closed INTEGER NOT NULL DEFAULT 0 CHECK(is_closed IN (0, 1)),
  closed_at_utc TEXT,
  UNIQUE(farm_id, period_key)
);

-- ============================================================================
-- CORE 6: VETERINARY KNOWLEDGE & OFFLINE LIBRARY (13 Tables + FTS5: #92 - #104)
-- ============================================================================

CREATE TABLE IF NOT EXISTS knowledge_sources (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL,
  source_tier TEXT NOT NULL CHECK(source_tier IN ('official_govt', 'international_body', 'academic', 'local_clinic', 'user_import')),
  website_url TEXT NOT NULL DEFAULT '',
  license_summary TEXT NOT NULL DEFAULT '',
  trust_note TEXT NOT NULL DEFAULT ''
);
CREATE INDEX IF NOT EXISTS idx_ks_tier ON knowledge_sources(source_tier);

CREATE TABLE IF NOT EXISTS knowledge_topics (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS knowledge_species (
  id TEXT PRIMARY KEY,
  code TEXT NOT NULL UNIQUE,
  name_bn TEXT NOT NULL,
  name_en TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS knowledge_documents (
  id TEXT PRIMARY KEY,
  source_id TEXT NOT NULL REFERENCES knowledge_sources(id) ON DELETE RESTRICT,
  topic_code TEXT NOT NULL,
  species_code TEXT NOT NULL,
  doc_type TEXT NOT NULL CHECK(doc_type IN ('guideline', 'disease_sheet', 'vaccine_schedule', 'biosecurity', 'nutrition', 'external_reference', 'local_pdf')),
  language_code TEXT NOT NULL DEFAULT 'bn' CHECK(language_code IN ('bn', 'en', 'bilingual')),
  title_bn TEXT NOT NULL,
  title_en TEXT NOT NULL DEFAULT '',
  summary_bn TEXT NOT NULL DEFAULT '',
  body_text TEXT NOT NULL DEFAULT '',
  attribution_text TEXT NOT NULL,
  external_url TEXT NOT NULL DEFAULT '',
  license_notice TEXT NOT NULL DEFAULT '',
  published_date TEXT,
  trust_status TEXT NOT NULL DEFAULT 'unreviewed_import' CHECK(trust_status IN ('approved', 'unreviewed_import', 'superseded', 'external_link')),
  is_offline_available INTEGER NOT NULL DEFAULT 1 CHECK(is_offline_available IN (0, 1)),
  created_at_utc TEXT NOT NULL,
  updated_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_kdoc_sp_topic ON knowledge_documents(species_code, topic_code, trust_status);

CREATE TABLE IF NOT EXISTS knowledge_versions (
  id TEXT PRIMARY KEY,
  document_id TEXT NOT NULL REFERENCES knowledge_documents(id) ON DELETE CASCADE,
  version_label TEXT NOT NULL,
  sha256_hash TEXT NOT NULL,
  review_status TEXT NOT NULL DEFAULT 'unreviewed_import' CHECK(review_status IN ('approved', 'unreviewed_import', 'superseded', 'rejected')),
  change_notes TEXT NOT NULL DEFAULT '',
  created_at_utc TEXT NOT NULL,
  UNIQUE(document_id, version_label)
);
CREATE INDEX IF NOT EXISTS idx_kver_sha ON knowledge_versions(sha256_hash);

CREATE TABLE IF NOT EXISTS knowledge_files (
  id TEXT PRIMARY KEY,
  version_id TEXT NOT NULL REFERENCES knowledge_versions(id) ON DELETE CASCADE,
  relative_path TEXT NOT NULL,
  original_filename TEXT NOT NULL,
  mime_type TEXT NOT NULL CHECK(mime_type IN ('application/pdf', 'text/plain', 'text/markdown')),
  byte_size INTEGER NOT NULL CHECK(byte_size >= 0),
  sha256_hash TEXT NOT NULL,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_kfile_ver ON knowledge_files(version_id);

CREATE TABLE IF NOT EXISTS knowledge_reviews (
  id TEXT PRIMARY KEY,
  version_id TEXT NOT NULL REFERENCES knowledge_versions(id) ON DELETE CASCADE,
  reviewer_user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE RESTRICT,
  decision TEXT NOT NULL CHECK(decision IN ('approved', 'rejected', 'superseded')),
  notes TEXT NOT NULL DEFAULT '',
  reviewed_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_krev_ver ON knowledge_reviews(version_id);

CREATE TABLE IF NOT EXISTS knowledge_tags (
  id TEXT PRIMARY KEY,
  slug TEXT NOT NULL UNIQUE,
  label_bn TEXT NOT NULL,
  label_en TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS knowledge_document_tags (
  document_id TEXT NOT NULL REFERENCES knowledge_documents(id) ON DELETE CASCADE,
  tag_id TEXT NOT NULL REFERENCES knowledge_tags(id) ON DELETE CASCADE,
  PRIMARY KEY (document_id, tag_id)
);

CREATE TABLE IF NOT EXISTS knowledge_relations (
  document_id TEXT NOT NULL REFERENCES knowledge_documents(id) ON DELETE CASCADE,
  related_document_id TEXT NOT NULL REFERENCES knowledge_documents(id) ON DELETE CASCADE,
  relation_type TEXT NOT NULL DEFAULT 'related',
  PRIMARY KEY (document_id, related_document_id)
);

CREATE TABLE IF NOT EXISTS knowledge_bookmarks (
  user_id TEXT NOT NULL REFERENCES user_profiles(id) ON DELETE CASCADE,
  document_id TEXT NOT NULL REFERENCES knowledge_documents(id) ON DELETE CASCADE,
  created_at_utc TEXT NOT NULL,
  PRIMARY KEY (user_id, document_id)
);
CREATE INDEX IF NOT EXISTS idx_kbm_user ON knowledge_bookmarks(user_id);

CREATE TABLE IF NOT EXISTS knowledge_downloads (
  id TEXT PRIMARY KEY,
  source_id TEXT NOT NULL REFERENCES knowledge_sources(id) ON DELETE RESTRICT,
  remote_url TEXT NOT NULL,
  byte_size INTEGER NOT NULL DEFAULT 0,
  sha256_hash TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL CHECK(status IN ('checked', 'downloaded', 'failed', 'skipped')),
  checked_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_kdl_time ON knowledge_downloads(checked_at_utc DESC);

CREATE TABLE IF NOT EXISTS knowledge_synonyms (
  id TEXT PRIMARY KEY,
  term_a TEXT NOT NULL,
  term_b TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_ksyn_a ON knowledge_synonyms(term_a);
CREATE INDEX IF NOT EXISTS idx_ksyn_b ON knowledge_synonyms(term_b);

-- FTS5 Virtual Index for Offline Bilingual Search (preserving Bangla vowel signs & conjuncts)
CREATE VIRTUAL TABLE IF NOT EXISTS knowledge_search_fts USING fts5(
  doc_id UNINDEXED,
  title_bn,
  title_en,
  summary_bn,
  body_text,
  tags_text,
  tokenize='unicode61 remove_diacritics 0'
);

-- ============================================================================
-- CORE 7: DATA PLATFORM, BACKUP, EXPORT & FILES (8 Concrete Tables: #105 - #112)
-- ============================================================================

CREATE TABLE IF NOT EXISTS file_attachments (
  id TEXT PRIMARY KEY,
  entity_type TEXT NOT NULL,
  entity_id TEXT NOT NULL,
  relative_path TEXT NOT NULL CHECK(relative_path NOT LIKE '/%' AND relative_path NOT LIKE '%:%' AND relative_path NOT LIKE '%..%'),
  thumbnail_relative_path TEXT,
  original_filename TEXT NOT NULL,
  mime_type TEXT NOT NULL,
  byte_size INTEGER NOT NULL CHECK(byte_size >= 0),
  sha256_hash TEXT NOT NULL,
  created_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_att_entity ON file_attachments(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_att_sha ON file_attachments(sha256_hash);

CREATE TABLE IF NOT EXISTS backup_history (
  id TEXT PRIMARY KEY,
  format_version INTEGER NOT NULL,
  schema_version INTEGER NOT NULL,
  source_platform TEXT NOT NULL,
  is_encrypted INTEGER NOT NULL DEFAULT 1 CHECK(is_encrypted IN (0, 1)),
  kdf_name TEXT NOT NULL DEFAULT 'argon2id',
  cipher_name TEXT NOT NULL DEFAULT 'aes-256-gcm',
  file_name TEXT NOT NULL,
  byte_size INTEGER NOT NULL DEFAULT 0,
  package_sha256 TEXT NOT NULL,
  created_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_bk_time ON backup_history(created_at_utc DESC);

CREATE TABLE IF NOT EXISTS backup_manifests (
  backup_id TEXT PRIMARY KEY REFERENCES backup_history(id) ON DELETE CASCADE,
  manifest_json TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS restore_history (
  id TEXT PRIMARY KEY,
  backup_file_name TEXT NOT NULL,
  source_platform TEXT NOT NULL,
  source_schema_version INTEGER NOT NULL,
  strategy TEXT NOT NULL CHECK(strategy IN ('replace', 'merge', 'selective')),
  status TEXT NOT NULL CHECK(status IN ('completed', 'rolled_back', 'failed')),
  records_imported INTEGER NOT NULL DEFAULT 0,
  conflicts_resolved INTEGER NOT NULL DEFAULT 0,
  rollback_snapshot_used INTEGER NOT NULL DEFAULT 0 CHECK(rollback_snapshot_used IN (0, 1)),
  notes TEXT NOT NULL DEFAULT '',
  restored_by_user_id TEXT,
  restored_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_rest_time ON restore_history(restored_at_utc DESC);

CREATE TABLE IF NOT EXISTS import_jobs (
  id TEXT PRIMARY KEY,
  job_type TEXT NOT NULL,
  source_filename TEXT NOT NULL,
  rows_total INTEGER NOT NULL DEFAULT 0,
  rows_succeeded INTEGER NOT NULL DEFAULT 0,
  rows_failed INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL CHECK(status IN ('completed', 'partial', 'failed')),
  summary_json TEXT NOT NULL DEFAULT '{}',
  created_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_imp_time ON import_jobs(created_at_utc DESC);

CREATE TABLE IF NOT EXISTS export_jobs (
  id TEXT PRIMARY KEY,
  export_type TEXT NOT NULL CHECK(export_type IN ('pdf', 'csv', 'xlsx', 'backup')),
  report_code TEXT NOT NULL,
  output_filename TEXT NOT NULL,
  byte_size INTEGER NOT NULL DEFAULT 0,
  locale TEXT NOT NULL DEFAULT 'bn',
  created_by_user_id TEXT,
  created_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_exp_time ON export_jobs(created_at_utc DESC);

CREATE TABLE IF NOT EXISTS schema_migrations (
  version INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  checksum TEXT NOT NULL,
  applied_at_utc TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS integrity_checks (
  id TEXT PRIMARY KEY,
  sqlite_integrity_ok INTEGER NOT NULL CHECK(sqlite_integrity_ok IN (0, 1)),
  foreign_keys_ok INTEGER NOT NULL CHECK(foreign_keys_ok IN (0, 1)),
  reconciliation_notes TEXT NOT NULL DEFAULT '',
  checked_at_utc TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS idx_ic_time ON integrity_checks(checked_at_utc DESC);
''';
