# FarmFelo (ফার্মফেলো) — 9-Phase Implementation Roadmap (Stage 4 Blueprint)

> **Execution Environment:** Main PC verified ready (`Flutter 3.50.0`, `Dart 3.14.0`, Visual Studio 2022 `17.14.45`, Android SDK `36.1.0`, OpenJDK 21 LTS).  
> **Stage Discipline:** Do NOT begin Phase 1 until the user explicitly approves Stage 3 and authorizes Prompt 4.

---

## Dependency-Aware Phase Sequence

```mermaid
flowchart LR
    P1["Phase 1\nFoundation & Technical Spikes"] --> P2["Phase 2\nIdentity, RBAC & Farms"]
    P2 --> P3["Phase 3\nLivestock, Pets & Poultry"]
    P3 --> P4["Phase 4\nDaily Ops, Breeding & Vet Desk"]
    P2 --> P5["Phase 5\nOffline Knowledge Library"]
    P4 --> P6["Phase 6\nInventory, Sales & Finance"]
    P5 --> P7["Phase 7\nBackup, Restore & Bangla Export"]
    P6 --> P7
    P7 --> P8["Phase 8\nReports, Settings, A11y & Perf"]
    P8 --> P9["Phase 9\nIntegration QA & Win/Android Release"]
```

---

### Phase 1 — Foundation, Encrypted DB Core & High-Risk Spikes
- **Objectives:** Scaffold modular Flutter app, freeze Concept 06 theme/fonts/SVGs, stand up encrypted Drift (`sqlite3mc` + FTS5), adaptive Windows/Android shell, and **de-risk Bengali PDF shaping early**.
- **Features:** `pubspec.yaml` + `sqlite3mc` native asset hooks, `Concept06Tokens` (Light/Dark/System), `app_bn.arb` / `app_en.arb` + `BanglaNumberFormatter` / `BdtCurrencyFormatter`, `AdaptiveShell` (`Sidebar` vs `5-Tab BottomNav` + `DetailDrawerHost`), `GoRouter`, `CrashSafeLogger`, `SecureKeyVault`, and **Phase-1 Spike: verify `bangla_pdf_fixer` v3 + `sqlite3mc` FTS5 compile cleanly on BOTH Windows `x64` and Android**.
- **Database:** `schemaVersion = 1` core bootstrap tables (`app_settings`, `devices`, `schema_migrations`, `integrity_checks`, `audit_logs`, `file_attachments`).
- **Tests:** Encrypted DB open/reopen test, plain-sqlite rejection test, `PRAGMA foreign_keys = ON` test, Bengali PDF HarfBuzz shaping golden test (`ফার্মফেলো`, `খুরারোগ`), responsive widget test across `360px` & `1366px`.
- **Definition of Done:** App builds & boots offline on Windows and Android in `< 2s`; `flutter analyze` zero warnings; Concept 06 logo & Bangla shaping verified visually on both platforms.

### Phase 2 — Identity, Granular RBAC, Onboarding & Farm Management (Cores 1 & 2)
- **Objectives:** Deliver local user profiles, multi-role RBAC, App Lock (PIN + Biometrics), adaptive 15-step onboarding (no forced farm for Pet/Vet!), multi-farm spatial hierarchy, and Employees.
- **Features:** Onboarding wizard (Module A), User Profiles & Role Permissions (Core 1), Farm CRUD, Buildings/Sheds/Pens with capacity bars (Module C), Employees/Assignments/Attendance/Salary (Module M), Customers & Suppliers.
- **Database:** Core 1 & Core 2 tables (`user_profiles`, `roles`, `permissions`, `user_roles`, `role_permissions`, `user_preferences`, `notification_settings`, `farms`, `farm_members`, `farm_locations`, `farm_buildings`, `farm_sheds`, `farm_pens`, `employees`, `employee_assignments`, `employee_attendance`, `employee_salary_payments`, `customers`, `suppliers`).
- **Tests:** RBAC permission matrix unit tests (all 7 roles + multi-role union), Argon2id PIN verification & lockout test, multi-farm isolation integration test, Onboarding Pet/Vet flow widget test.
- **Definition of Done:** Switching between Owner, Worker, Pet Owner, and Vet roles dynamically enforces navigation and service-level authorization.

### Phase 3 — Animal, Poultry & Pet Registry (Core 3)
- **Objectives:** Deliver the complete multi-species registry without flattening species into one bloated table.
- **Features:** Livestock Directory & Tabbed Detail Drawer (`Overview`, `Weight` + chart, `Movement/Quarantine`, `QR ID` + Android scanner, `Bulk CSV Import`, Module D), Poultry Batch Manager (`Broiler`, `Layer`, `Sonali`, `Native`, `Duck`, `Quail`, daily count reconciliation, weight sampling, growth chart, FCR, Batch Closure, Module E), Companion Pets & Multi-Pet Owners (`Milo` & `Bruno`, allergies with authorship tags, Pet Health Card, Module F).
- **Database:** All 16 Core 3 tables (`animal_registry`, `livestock_details`, `pet_details`, `pet_allergies`, `animal_identifiers`, `animal_photos`, `animal_owners`, `animal_movements`, `animal_weights`, `animal_status_history`, `animal_parentage`, `poultry_batches`, `poultry_daily_records`, `poultry_weight_samples`, `poultry_production_records`, `poultry_batch_closures`).
- **Tests:** Poultry population reconciliation & negative-count guard unit tests, FCR & ADG formula unit tests against worked examples, ownership & movement history preservation DB tests, photo thumbnail compression Isolate test.
- **Definition of Done:** All 3 animal models support full CRUD, history preservation, mobile touch-list conversion, and pass reconciliation invariants.

### Phase 4 — Daily Operations, Production, Breeding & Veterinary Desk (Core 4)
- **Objectives:** Deliver fast one-handed Android field operations, breeding lifecycle, full SOAP Veterinary Desk, and Medicine Withdrawal Period safety alerts.
- **Features:** Daily Operations one-tap loggers & Tasks (Module I), Milk/Egg/Feed/Water/Cleaning/Mortality logs, Breeding/AI/Pregnancy/Birth tracking, Vaccinations & Reminders, Full Veterinary Desk (SOAP `S/O/A/P` with strict Owner vs Vet authorship locks, Differentials, Lab results, Vet-authored Prescriptions, Follow-ups, Non-AI governance notice, Module G), Medicine Withdrawal Period tracker & active warning banners.
- **Database:** All Core 4 tables (`daily_operations`, `feed_records`, `water_records`, `milk_records`, `egg_records`, `mortality_records`, `cleaning_records`, `tasks`, `task_assignments`, `task_completions`, `reminders`, `breeding_records`, `pregnancy_records`, `births`, `vaccination_records`, `health_events`, `clinical_clients`, `clinical_patients`, `clinical_visits`, `clinical_complaints`, `clinical_observations`, `clinical_diagnoses`, `diagnostic_tests`, `diagnostic_results`, `clinical_treatments`, `prescriptions`, `prescription_items`, `medication_administrations`, `withdrawal_periods`, `follow_ups`, `medical_attachments`).
- **Tests:** Vet-authored record immutability against owner edits, withdrawal clearance boundary unit tests, local notification scheduling integration test, Flow 4 (Vet SOAP) & Flow 7 (Worker Android Ops) widget/integration tests.
- **Definition of Done:** Complete clinical SOAP workflow and Android worker quick-loggers function 100% offline with zero data-provenance leakage.

### Phase 5 — Offline Veterinary Knowledge Library (Core 6)
- **Objectives:** Deliver attributed, versioned, offline-searchable bilingual clinical references respecting copyright and review governance.
- **Features:** Source Registry (DLS, BLRI, FAO, WOAH, WHO, Local), 18-step Controlled Ingestion & Local PDF/Text Import, `pdfrx` offline PDF viewer, Review Queue & Veterinarian Approval workflow, Superseded & External-Link distinction, Bilingual FTS5 + Synonym Search (`খুরারোগ ↔ FMD`), Favorites/Recent, Optional Online Update Checker (`dio` isolated to Core 6 with SHA-256 verification).
- **Database:** All Core 6 tables + `knowledge_search_fts` (`unicode61 remove_diacritics 0`) + seed bilingual synonym table.
- **Tests:** FTS5 Bangla conjunct & synonym search accuracy & latency (`≤ 150ms`), duplicate SHA-256 rejection, malicious non-PDF import rejection, Airplane Mode full read/search E2E test, interrupted update preservation test.
- **Definition of Done:** Knowledge Library searches and reads offline with full 12-field attribution and strict separation of Approved vs Unreviewed vs Superseded content.

### Phase 6 — Inventory, Sales, Procurement & True-Accounting Finance (Core 5)
- **Objectives:** Deliver auditable stock ledgers, invoices/receipts, multi-account finance, loan liability separation, and multi-level profitability.
- **Features:** Inventory Dashboard (Feed/Medicine/Supply batches, FIFO/FEFO expiry alerts, low-stock alerts, auditable `stock_movements`, Feed Formulas, Module J), Sales & Purchases (Customers/Suppliers, Invoices, Partial/Full Payments, Outstanding Balances, Module K), Finance Dashboard (Cash/Bank/MFS Accounts, Operating Revenue vs Expenses vs Net Profit, **Separate Loan Liabilities**, Reversals, Cost Allocation to Animal/Batch, 6-Month P&L Chart, Module L), plus full Dashboard Aggregation (Module B).
- **Database:** All 16 Core 5 tables (`inventory_*`, `stock_*`, `feed_formula*`, `sales*`, `purchases*`, `invoices*`, `payments`, `financial_*`, `loans*`, `cost_allocations`).
- **Tests:** Integer *poisha* math tests, loan-excluded-from-profit assertion, payment↔transaction 1:1 no-double-count test, stock movement reconciliation & negative-stock rejection, batch profitability worked-example test.
- **Definition of Done:** Every financial figure reconciles identically between Dashboard, Finance Ledger, Invoices, and Poultry Batch Profitability with zero floating-point drift.

### Phase 7 — Cross-Platform Backup (`.farmfelo`), Safe Restore & Bengali Export Engine (Core 7)
- **Objectives:** Deliver rock-solid portable encrypted backup/restore between Android & Windows and the complete branded PDF/CSV/XLSX export suite.
- **Features:** Independent `core/backup/` module (`VACUUM INTO` snapshot, ZIP + `manifest.json` + `checksums.json`, chunked Argon2id + AES-256-GCM `.farmfelo` envelope, Win32 & Android SAF native pickers, 13-step Safe Restore with preview, Replace & Safe Merge strategies, automatic rollback on failure, Module O), Common Reporting Engine (Module N: all 8 Concept 06 Bengali/English PDF templates via `bangla_pdf_fixer` v3 in background Isolates, `pdfrx` preview, UTF-8 BOM CSV, numeric XLSX).
- **Database:** `backup_history`, `backup_manifests`, `restore_history`, `import_jobs`, `export_jobs`.
- **Tests:** Full crypto/framing/tamper/wrong-password/path-traversal test suite, simulated crash rollback test, **real Android → Windows and Windows → Android `.farmfelo` transfer & restore test**, visual Bengali PDF QA across all templates.
- **Definition of Done:** Cross-platform encrypted backups transfer and restore losslessly in both directions; zero corrupt Bengali glyphs in any exported PDF or Excel-opened CSV.

### Phase 8 — Analytics, Settings, Accessibility & Modest-Device Performance Polish
- **Objectives:** Complete Module P (Settings, Concept 06 About & Open-Source Licenses screen, Storage Optimizer `VACUUM`, Dashboard customization), accessibility verification, and performance tuning against Synthetic Datasets #1–#5.
- **Tests:** Benchmark runs on Large Farm (600 animals / 15k txns) and Busy Vet Clinic (10k visits / 500 PDFs) verifying every latency & memory budget in `PERFORMANCE_PLAN.md`; WCAG contrast, TalkBack/keyboard tab-order, and font-scaling tests.
- **Definition of Done:** All latency and RAM budgets met on modest target hardware profiles; every license notice (OFL 1.1, SQLCipher/sqlite3mc, MIT/BSD/Apache) displayed cleanly.

### Phase 9 — End-to-End Integration QA & Windows / Android Release Packaging
- **Objectives:** Execute full 7-layer test strategy (`TEST_STRATEGY.md`), verify all 8 E2E user flows on real Windows 11 and Android targets, package signed/clean release builds (`windows/x64` installer/portable bundle + Android `.apk`/`.aab`), and finalize user & handoff docs.
- **Definition of Done:** 100% of `ACCEPTANCE_CRITERIA.md` checkboxes verified with evidence; zero P0/P1 defects; release builds verified offline from fresh install.
