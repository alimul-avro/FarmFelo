# FarmFelo (ফার্মফেলো) — Measurable Product Acceptance Criteria

> **Release Gate Standard:** Stage 4 implementation is complete **only when every single criterion below is objectively verified with automated or reproducible test evidence.**

---

## 1. Functional & Brand Fidelity Criteria
- [ ] **AC-01 (Frozen Brand Identity):** Exact Concept 06 (*Matra Seal / Ink & Harvest*) SVGs, Windows `.ico`, Android adaptive icons, and SIL OFL 1.1 fonts are embedded with zero redesign or visual distortion.
- [ ] **AC-02 (Complete 16-Module Coverage):** Every approved module (A through P) and all **8 End-to-End User Flows** execute end-to-end with real persisted SQLite data—zero dead buttons or placeholder "coming soon" core screens.
- [ ] **AC-03 (Bilingual Excellence):** Switching between **বাংলা (primary)** and **English (mandatory)** updates all UI copy, dates, and optional Bangla numerals (`০১২৩`) instantaneously without altering stored numeric records or breaking *matra*/*juktakkhor*.
- [ ] **AC-04 (Intentional Light/Dark/System Themes):** Light (`#FAF7F2`), Dark (`#11161A`), and System themes maintain `≥ 14:1` primary text contrast and swap light/dark Concept 06 logo variants automatically.
- [ ] **AC-05 (10-Breakpoint Responsiveness):** Zero `RenderFlex` or horizontal overflow across all 10 verified viewports (`360×640` through `1920×1080`) in both Bangla and English.

## 2. Offline-First & Persistence Criteria
- [ ] **AC-06 (Airplane Mode Autonomy):** With Wi-Fi and cellular disabled, cold launch, registration, daily logs, SOAP clinical notes, offline Knowledge Library search/PDF reading, Bengali PDF export, and `.farmfelo` backup/restore all succeed cleanly.
- [ ] **AC-07 (Restart & Migration Durability):** Data survives normal and abrupt application restarts; stepwise migrations upgrade populated databases from every prior schema version with `PRAGMA integrity_check = ok` and `PRAGMA foreign_key_check = empty`.

## 3. Domain Accuracy & Clinical Governance Criteria
- [ ] **AC-08 (Poultry & Livestock Formulas):** Automated tests verify exact poultry reconciliation (`Closing = Opening + Add - Mort - Sale - Other >= 0`), Mortality %, FCR, ADG, and Layer hen-day % against worked examples.
- [ ] **AC-09 (Monetary & Accounting Precision):** Zero floating-point currency columns; integer *poisha* math matches exact ledger totals; loan disbursements increase Cash and Loan Liability ONLY and contribute exactly `৳0` to Operating Revenue and Net Profit; settling invoices never double-counts income.
- [ ] **AC-10 (Clinical Authorship & Withdrawal Safety):** Owner-reported notes cannot overwrite veterinarian-authored clinical records; active medicine withdrawal periods display unmistakable warnings on Dashboard, Milking/Egg logging, and Sales screens; zero AI-generated diagnoses or invented dosage schedules exist.
- [ ] **AC-11 (Knowledge Library Attribution):** Every offline reference displays source organization, publication date, version, download date, jurisdiction, attribution, and explicit review status (`Approved / Unreviewed / Superseded / External Link`); unreviewed imports never visually resemble approved prescriptions.

## 4. Security, Cross-Platform Backup & Bengali Export Criteria
- [ ] **AC-12 (Encryption at Rest & Local Security):** Local `farmfelo.sqlite` cannot be opened by standard unencrypted SQLite tools; keys live exclusively in Android Keystore / Windows Credential Manager; zero secrets appear in logs.
- [ ] **AC-13 (Cross-Platform `.farmfelo` Portability):** An encrypted `.farmfelo` archive created on Android restores losslessly on Windows (including photos, clinical records, and Bangla text), and a Windows backup restores losslessly on Android, using native Win32 & Android SAF pickers.
- [ ] **AC-14 (Safe Restore & Rollback):** Wrong passwords, corrupted/truncated archives, and mid-restore I/O failures abort cleanly and leave the user's active local database 100% intact.
- [ ] **AC-15 (Accurate Bengali PDF & Spreadsheet Export):** All core PDF templates render selectable Unicode Bengali (`ফার্মফেলো`, `খুরারোগ`, `স্বাস্থ্য`, `৳ ১,৪৮,৫০০`) with correct HarfBuzz conjunct shaping on Windows & Android; CSV files include UTF-8 BOM for clean Windows Excel opening; XLSX files store numeric amounts as true numbers.

## 5. Performance Benchmarks
- [ ] **AC-16 (Modest Hardware Budgets):** Meets all targets in `PERFORMANCE_PLAN.md` across Synthetic Datasets #1–#5 (Cold start `≤ 2.0s` Android / `≤ 1.5s` Windows; FTS5 search `≤ 150ms`; 10-page Bengali PDF `≤ 2.5s` non-blocking; 50 MB backup streaming `≤ 64 MiB` peak RAM delta; `≥ 55–60 fps` paginated scrolling).
