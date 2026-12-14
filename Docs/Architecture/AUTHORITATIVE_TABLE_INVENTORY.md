# FarmFelo (ফার্মফেলো) — Authoritative Reconciled Database Table Inventory

> **Reconciliation Note (Stage 4 Audit):** Stage 3 summary prose erroneously cited "68 tables" while grouped dictionary rows hid multi-table definitions (e.g., `sales & sale_items`, `clinical_treatments, prescriptions, prescription_items`). This document is the **single authoritative SQLite schema inventory** implemented verbatim in Stage 4 Drift/SQLite DDL.  
> **Exact Reconciled Count:** **112 concrete relational tables + 1 FTS5 virtual index = 113 SQLite schema objects** across all 7 Core Structures.

---

## Summary Count by Core Structure

| Core Structure | Concrete Tables | Specialized Index | Classification Breakdown |
|---|---:|---:|---|
| **Core 1 — Identity, Access & Foundation** | **10** | — | 5 Operational • 3 Reference • 1 Audit • 2 System (`app_settings`, `devices`) *(10 total)* |
| **Core 2 — Farms, Locations & Organization** | **12** | — | 12 Operational |
| **Core 3 — Animal, Poultry & Pet Registry** | **16** | — | 14 Operational • 2 Audit/History (`animal_movements`, `animal_status_history`) |
| **Core 4 — Operations, Production & Vet Health** | **31** | — | 30 Operational • 1 Audit (`task_completions`) |
| **Core 5 — Inventory, Sales, Procurement & Finance** | **22** | — | 16 Operational • 3 Reference • 3 Audit/Ledger (`stock_movements`, `stock_adjustments`, `financial_transactions`) |
| **Core 6 — Veterinary Knowledge & Offline Library** | **13** | **1 (`FTS5`)** | 10 Reference • 1 Operational (`knowledge_bookmarks`) • 2 Audit (`knowledge_reviews`, `knowledge_downloads`) + `knowledge_search_fts` |
| **Core 7 — Data Platform, Backup, Export & Files** | **8** | — | 1 Operational/Media • 5 Audit • 2 System Metadata (`backup_manifests`, `schema_migrations`) |
| **TOTAL** | **112** | **1 FTS5** | **113 total SQLite schema objects** |

---

## Complete Authoritative Table Register (1–112 + FTS5)

| # | Core | Table Name | Class | Primary Key | Key Foreign Keys & Constraints | Special Index |
|---:|---|---|---|---|---|---|
| 1 | C1 | `app_settings` | System | `key` | Global config JSON | PK |
| 2 | C1 | `devices` | System | `id` (UUIDv7) | `CHECK(platform IN ('windows','android'))` | `idx_devices_platform` |
| 3 | C1 | `user_profiles` | Operational | `id` (UUIDv7) | `pin_hash` Argon2id, soft-delete `deleted_at_utc` | `idx_users_active` |
| 4 | C1 | `roles` | Reference | `id` (UUIDv7) | `UNIQUE(code)` (7 system roles) | `UNIQUE(code)` |
| 5 | C1 | `permissions` | Reference | `id` (UUIDv7) | `UNIQUE(code)` granular RBAC codes | `UNIQUE(code)` |
| 6 | C1 | `user_roles` | Operational | `id` (UUIDv7) | FK `user_id`, `role_id`, `farm_id?` | `UNIQUE(user_id, role_id, farm_scope)` |
| 7 | C1 | `role_permissions` | Reference | `(role_id, permission_id)` | FK `role_id CASCADE`, `permission_id CASCADE` | Composite PK |
| 8 | C1 | `user_preferences` | Operational | `user_id` | FK `user_profiles`, `CHECK(locale IN ('bn','en'))`, `theme_mode` | PK |
| 9 | C1 | `notification_settings` | Operational | `id` (UUIDv7) | FK `user_id`, `UNIQUE(user_id, category)` | `UNIQUE` |
| 10 | C1 | `audit_logs` | Audit | `id` (UUIDv7) | Append-only JSON before/after audit trail | `idx_audit_entity`, `idx_audit_time` |
| 11 | C2 | `farms` | Operational | `id` (UUIDv7) | FK `owner_user_id`, `farm_type CHECK`, soft-delete | `idx_farms_owner` |
| 12 | C2 | `farm_members` | Operational | `id` (UUIDv7) | FK `farm_id`, `user_id`, `UNIQUE(farm_id, user_id)` | `UNIQUE` |
| 13 | C2 | `farm_locations` | Operational | `id` (UUIDv7) | FK `farm_id CASCADE`, Bangladesh division/district/upazila | `idx_farmloc_farm` |
| 14 | C2 | `farm_buildings` | Operational | `id` (UUIDv7) | FK `farm_id` | `idx_bldg_farm` |
| 15 | C2 | `farm_sheds` | Operational | `id` (UUIDv7) | FK `farm_id`, `building_id?`, `UNIQUE(farm_id, code)`, `capacity >= 0` | `idx_sheds_farm` |
| 16 | C2 | `farm_pens` | Operational | `id` (UUIDv7) | FK `shed_id`, `UNIQUE(shed_id, code)`, `capacity >= 0` | `idx_pens_shed` |
| 17 | C2 | `employees` | Operational | `id` (UUIDv7) | FK `farm_id`, `linked_user_id?`, `monthly_salary_poisha >= 0` | `idx_emp_farm` |
| 18 | C2 | `employee_assignments` | Operational | `id` (UUIDv7) | FK `employee_id`, `shed_id?` | `idx_empassign_emp` |
| 19 | C2 | `employee_attendance` | Operational | `id` (UUIDv7) | FK `farm_id`, `employee_id`, `UNIQUE(employee_id, attendance_date)` | `UNIQUE` |
| 20 | C2 | `employee_salary_payments` | Operational | `id` (UUIDv7) | FK `farm_id`, `employee_id`, `transaction_id?`, `amount_poisha > 0` | `idx_salary_emp_period` |
| 21 | C2 | `customers` | Operational | `id` (UUIDv7) | FK `farm_id?` | `idx_cust_farm` |
| 22 | C2 | `suppliers` | Operational | `id` (UUIDv7) | FK `farm_id?` | `idx_supp_farm` |
| 23 | C3 | `animal_registry` | Operational | `id` (UUIDv7) | FK `farm_id?`, `current_pen_id?`, `registry_kind IN ('livestock','pet')` | `idx_anim_farm_sp` |
| 24 | C3 | `livestock_details` | Operational | `animal_id` | 1:1 FK `animal_registry CASCADE`, `purchase_price_poisha >= 0` | PK |
| 25 | C3 | `pet_details` | Operational | `animal_id` | 1:1 FK `animal_registry CASCADE`, `neutered_status` | `idx_pet_chip` |
| 26 | C3 | `pet_allergies` | Operational | `id` (UUIDv7) | FK `animal_id`, `provenance_kind IN ('owner_reported','vet_authored')` | `idx_allergy_animal` |
| 27 | C3 | `animal_identifiers` | Operational | `id` (UUIDv7) | FK `animal_id`, `UNIQUE(id_type, id_value)` | `idx_ident_animal` |
| 28 | C3 | `animal_photos` | Operational | `id` (UUIDv7) | FK `animal_id`, `attachment_id` | `idx_photo_animal` |
| 29 | C3 | `animal_owners` | Operational | `id` (UUIDv7) | FK `animal_id`, `client_id` (preserves full ownership timeline) | `idx_owner_animal`, `idx_owner_client` |
| 30 | C3 | `animal_movements` | Audit/History | `id` (UUIDv7) | FK `animal_id`, immutable shed/farm/quarantine transfer log | `idx_move_animal_time` |
| 31 | C3 | `animal_weights` | Operational | `id` (UUIDv7) | FK `animal_id`, `weight_grams > 0` | `idx_wt_animal_date` |
| 32 | C3 | `animal_status_history` | Audit/History | `id` (UUIDv7) | FK `animal_id`, immutable status transition log | `idx_stat_animal` |
| 33 | C3 | `animal_parentage` | Operational | `animal_id` | FK `sire_animal_id?`, `dam_animal_id?`, anti-self-ref CHECK | PK |
| 34 | C3 | `poultry_batches` | Operational | `id` (UUIDv7) | FK `farm_id`, `shed_id?`, `initial_count > 0`, `current_count >= 0` | `idx_pb_farm_status` |
| 35 | C3 | `poultry_daily_records` | Operational | `id` (UUIDv7) | FK `batch_id`, `UNIQUE(batch_id, record_date)`, **exact reconciliation CHECK** | `idx_pdr_batch_date` |
| 36 | C3 | `poultry_weight_samples` | Operational | `id` (UUIDv7) | FK `batch_id`, `avg_weight_grams > 0` | `idx_pws_batch_date` |
| 37 | C3 | `poultry_production_records` | Operational | `id` (UUIDv7) | FK `batch_id`, `UNIQUE(batch_id, record_date)`, `eggs >= 0` | `UNIQUE` |
| 38 | C3 | `poultry_batch_closures` | Operational | `batch_id` | 1:1 FK `poultry_batches`, final FCR/cost/profit poisha snapshot | PK |
| 39 | C4 | `daily_operations` | Operational | `id` (UUIDv7) | FK `farm_id`, unified daily op feed | `idx_dops_farm_date` |
| 40 | C4 | `feed_records` | Operational | `id` (UUIDv7) | FK `farm_id`, `animal_id?`, `batch_id?`, `stock_movement_id?`, `qty_grams > 0` | `idx_feed_farm_date` |
| 41 | C4 | `water_records` | Operational | `id` (UUIDv7) | FK `farm_id`, `volume_ml >= 0` | `idx_water_farm_date` |
| 42 | C4 | `milk_records` | Operational | `id` (UUIDv7) | FK `farm_id`, `animal_id`, `volume_ml >= 0`, `discarded_for_withdrawal` | `idx_milk_animal_date`, `idx_milk_farm_date` |
| 43 | C4 | `egg_records` | Operational | `id` (UUIDv7) | FK `farm_id`, `batch_id?`, `total_eggs >= 0`, `discarded_for_withdrawal` | `idx_egg_farm_date` |
| 44 | C4 | `mortality_records` | Operational | `id` (UUIDv7) | FK `farm_id?`, `animal_id?`, `batch_id?`, `count > 0` | `idx_mort_farm_date` |
| 45 | C4 | `cleaning_records` | Operational | `id` (UUIDv7) | FK `farm_id`, `shed_id?` | `idx_clean_farm_date` |
| 46 | C4 | `tasks` | Operational | `id` (UUIDv7) | FK `farm_id?`, status/priority CHECK | `idx_tasks_due` |
| 47 | C4 | `task_assignments` | Operational | `id` (UUIDv7) | FK `task_id CASCADE`, `employee_id?`, `user_id?` | `idx_tassign_task` |
| 48 | C4 | `task_completions` | Audit | `id` (UUIDv7) | FK `task_id`, `completed_by_user_id` | `idx_tcomp_task` |
| 49 | C4 | `reminders` | Operational | `id` (UUIDv7) | FK `user_id?`, `farm_id?`, `remind_at_utc` | `idx_rem_due` |
| 50 | C4 | `breeding_records` | Operational | `id` (UUIDv7) | FK `animal_id`, `event_type IN ('heat','natural_mating','ai')` | `idx_breed_animal` |
| 51 | C4 | `pregnancy_records` | Operational | `id` (UUIDv7) | FK `breeding_id?`, `animal_id`, `result` | `idx_preg_animal` |
| 52 | C4 | `births` | Operational | `id` (UUIDv7) | FK `dam_animal_id`, `pregnancy_id?` | `idx_birth_dam` |
| 53 | C4 | `vaccination_records` | Operational | `id` (UUIDv7) | FK `animal_id?`, `batch_id?`, `provenance_kind` | `idx_vax_animal`, `idx_vax_batch` |
| 54 | C4 | `health_events` | Operational | `id` (UUIDv7) | FK `animal_id?`, `batch_id?`, `provenance_kind` | `idx_hevt_animal` |
| 55 | C4 | `clinical_clients` | Operational | `id` (UUIDv7) | FK `farm_id?`, `client_type IN ('pet_owner','farm_client')` | `idx_cclient_phone` |
| 56 | C4 | `clinical_patients` | Operational | `id` (UUIDv7) | FK `client_id`, `animal_id?`, `batch_id?`, `UNIQUE(patient_code)` | `idx_cpat_client`, `idx_cpat_animal` |
| 57 | C4 | `clinical_visits` | Operational | `id` (UUIDv7) | FK `patient_id`, `client_id`, `attending_vet_user_id`, `UNIQUE(case_code)` | `idx_cvisit_patient`, `idx_cvisit_status` |
| 58 | C4 | `clinical_complaints` | Operational | `id` (UUIDv7) | FK `visit_id`, `CHECK(provenance_kind='owner_reported')` | `idx_ccomp_visit` |
| 59 | C4 | `clinical_observations` | Operational | `id` (UUIDv7) | FK `visit_id`, `CHECK(provenance_kind='vet_authored')` | `idx_cobs_visit` |
| 60 | C4 | `clinical_diagnoses` | Operational | `id` (UUIDv7) | FK `visit_id`, `linked_knowledge_doc_id?`, `authored_by_user_id` | `idx_cdiag_visit` |
| 61 | C4 | `diagnostic_tests` | Operational | `id` (UUIDv7) | FK `visit_id` | `idx_dtest_visit` |
| 62 | C4 | `diagnostic_results` | Operational | `id` (UUIDv7) | FK `test_id`, `attachment_id?` | `idx_dres_test` |
| 63 | C4 | `clinical_treatments` | Operational | `id` (UUIDv7) | FK `visit_id`, `authored_by_user_id` | `idx_ctreat_visit` |
| 64 | C4 | `prescriptions` | Operational | `id` (UUIDv7) | FK `visit_id`, `vet_user_id`, `UNIQUE(rx_code)` | `idx_rx_visit` |
| 65 | C4 | `prescription_items` | Operational | `id` (UUIDv7) | FK `prescription_id`, entered medicine/dose/withdrawal days | `idx_rxi_rx` |
| 66 | C4 | `medication_administrations` | Operational | `id` (UUIDv7) | FK `animal_id?`, `batch_id?`, `prescription_item_id?` | `idx_medadmin_target` |
| 67 | C4 | `withdrawal_periods` | Operational | `id` (UUIDv7) | FK `administration_id`, `animal_id?`, `batch_id?`, `clearance_at_utc` | `idx_wp_active`, `idx_wp_animal`, `idx_wp_batch` |
| 68 | C4 | `follow_ups` | Operational | `id` (UUIDv7) | FK `visit_id`, `reminder_id?`, `due_date` | `idx_fup_due` |
| 69 | C4 | `medical_attachments` | Operational | `id` (UUIDv7) | FK `visit_id?`, `animal_id?`, `attachment_id` | `idx_medatt_visit` |
| 70 | C5 | `inventory_categories` | Reference | `id` (UUIDv7) | `UNIQUE(code)` | `UNIQUE` |
| 71 | C5 | `inventory_items` | Operational | `id` (UUIDv7) | FK `farm_id`, `category_id`, `current_qty_base >= 0` | `idx_inv_farm_cat` |
| 72 | C5 | `inventory_batches` | Operational | `id` (UUIDv7) | FK `item_id`, `remaining_qty_base >= 0`, `unit_cost_poisha >= 0` | `idx_ibatch_item_exp` |
| 73 | C5 | `stock_movements` | Audit/Ledger | `id` (UUIDv7) | FK `farm_id`, `item_id`, `inventory_batch_id?`, `qty_delta_base != 0` | `idx_smov_item_time` |
| 74 | C5 | `stock_adjustments` | Audit | `id` (UUIDv7) | FK `stock_movement_id` | `idx_sadj_mov` |
| 75 | C5 | `feed_formulas` | Operational | `id` (UUIDv7) | FK `farm_id` | `idx_ff_farm` |
| 76 | C5 | `feed_formula_items` | Operational | `id` (UUIDv7) | FK `formula_id CASCADE`, `inventory_item_id`, `ratio_pct > 0` | `idx_ffi_formula` |
| 77 | C5 | `sales` | Operational | `id` (UUIDv7) | FK `farm_id`, `customer_id?`, `UNIQUE(sale_code)`, `total_poisha >= 0` | `idx_sales_farm_date` |
| 78 | C5 | `sale_items` | Operational | `id` (UUIDv7) | FK `sale_id CASCADE`, `line_total_poisha >= 0` | `idx_sitem_sale` |
| 79 | C5 | `purchases` | Operational | `id` (UUIDv7) | FK `farm_id`, `supplier_id?`, `UNIQUE(purchase_code)`, `total_poisha >= 0` | `idx_purch_farm_date` |
| 80 | C5 | `purchase_items` | Operational | `id` (UUIDv7) | FK `purchase_id CASCADE`, `inventory_item_id?` | `idx_pitem_purch` |
| 81 | C5 | `invoices` | Operational | `id` (UUIDv7) | FK `farm_id`, `sale_id?`, `purchase_id?`, `UNIQUE(invoice_no)` | `idx_inv_status_due` |
| 82 | C5 | `invoice_items` | Operational | `id` (UUIDv7) | FK `invoice_id CASCADE` | `idx_invi_inv` |
| 83 | C5 | `payments` | Operational | `id` (UUIDv7) | FK `invoice_id`, `account_id`, `UNIQUE(transaction_id)` (1:1 cash lock!) | `idx_pay_inv` |
| 84 | C5 | `financial_accounts` | Operational | `id` (UUIDv7) | FK `farm_id`, `account_type IN ('cash','bank','mfs')` | `idx_facc_farm` |
| 85 | C5 | `expense_categories` | Reference | `id` (UUIDv7) | `UNIQUE(code)` | `UNIQUE` |
| 86 | C5 | `income_categories` | Reference | `id` (UUIDv7) | `UNIQUE(code)` | `UNIQUE` |
| 87 | C5 | `financial_transactions` | Audit/Ledger | `id` (UUIDv7) | FK `farm_id`, `account_id`, `reversal_of_id?`, `amount_poisha > 0`, `transaction_type CHECK` | `idx_ftx_farm_date` |
| 88 | C5 | `loans` | Operational | `id` (UUIDv7) | FK `farm_id`, `principal_poisha > 0`, `outstanding_poisha >= 0` (isolated liability!) | `idx_loans_farm_status` |
| 89 | C5 | `loan_repayments` | Operational | `id` (UUIDv7) | FK `loan_id`, `transaction_id` | `idx_lrep_loan` |
| 90 | C5 | `cost_allocations` | Operational | `id` (UUIDv7) | FK `transaction_id`, `target_type IN ('farm','animal','poultry_batch')` | `idx_calloc_target` |
| 91 | C5 | `financial_periods` | Operational | `id` (UUIDv7) | FK `farm_id`, `UNIQUE(farm_id, period_key)` | `UNIQUE` |
| 92 | C6 | `knowledge_sources` | Reference | `id` (UUIDv7) | `UNIQUE(code)`, `source_tier CHECK` | `idx_ks_tier` |
| 93 | C6 | `knowledge_documents` | Reference | `id` (UUIDv7) | FK `source_id`, `doc_type`, `language_code`, `attribution_text` | `idx_kdoc_sp_topic` |
| 94 | C6 | `knowledge_versions` | Reference | `id` (UUIDv7) | FK `document_id`, `UNIQUE(document_id, version_label)`, `review_status` | `idx_kver_sha` |
| 95 | C6 | `knowledge_files` | Reference | `id` (UUIDv7) | FK `version_id`, `mime_type IN ('application/pdf','text/plain','text/markdown')` | `idx_kfile_ver` |
| 96 | C6 | `knowledge_reviews` | Audit | `id` (UUIDv7) | FK `version_id`, `reviewer_user_id`, `decision` | `idx_krev_ver` |
| 97 | C6 | `knowledge_topics` | Reference | `id` (UUIDv7) | `UNIQUE(code)` | `UNIQUE` |
| 98 | C6 | `knowledge_species` | Reference | `id` (UUIDv7) | `UNIQUE(code)` | `UNIQUE` |
| 99 | C6 | `knowledge_tags` | Reference | `id` (UUIDv7) | `UNIQUE(slug)` | `UNIQUE` |
| 100 | C6 | `knowledge_document_tags` | Reference | `(document_id, tag_id)` | FK `document_id CASCADE`, `tag_id CASCADE` | Composite PK |
| 101 | C6 | `knowledge_relations` | Reference | `(document_id, related_document_id)` | FK both -> `knowledge_documents CASCADE` | Composite PK |
| 102 | C6 | `knowledge_bookmarks` | Operational | `(user_id, document_id)` | FK `user_id CASCADE`, `document_id CASCADE` | `idx_kbm_user` |
| 103 | C6 | `knowledge_downloads` | Audit | `id` (UUIDv7) | FK `source_id`, bytes, checksum, status | `idx_kdl_time` |
| 104 | C6 | `knowledge_synonyms` | Reference | `id` (UUIDv7) | `term_a`, `term_b` (Bangla ↔ English ↔ Scientific) | `idx_ksyn_a` |
| 105 | C7 | `file_attachments` | Operational | `id` (UUIDv7) | Logical relative path ONLY (zero absolute OS paths!), `sha256` | `idx_att_entity`, `idx_att_sha` |
| 106 | C7 | `backup_history` | Audit | `id` (UUIDv7) | Format/schema version, KDF/cipher metadata, `package_sha256` | `idx_bk_time` |
| 107 | C7 | `backup_manifests` | System | `backup_id` | 1:1 FK `backup_history CASCADE`, full JSON manifest | PK |
| 108 | C7 | `restore_history` | Audit | `id` (UUIDv7) | Strategy (`replace`/`merge`/`selective`), rollback status | `idx_rest_time` |
| 109 | C7 | `import_jobs` | Audit | `id` (UUIDv7) | Bulk import log | `idx_imp_time` |
| 110 | C7 | `export_jobs` | Audit | `id` (UUIDv7) | PDF/CSV/XLSX export audit log | `idx_exp_time` |
| 111 | C7 | `schema_migrations` | System | `version` (INT) | Applied version ledger, checksum, `applied_at_utc` | PK |
| 112 | C7 | `integrity_checks` | Audit | `id` (UUIDv7) | `PRAGMA integrity_check` & reconciliation run log | `idx_ic_time` |
| **FTS** | **C6** | **`knowledge_search_fts`** | **Virtual Index** | FTS5 `rowid` | `USING fts5(..., tokenize='unicode61 remove_diacritics 0')` | **FTS5 Full-Text** |
