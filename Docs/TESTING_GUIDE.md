# FarmFelo (ফার্মফেলো) — Testing & Performance Verification Guide

## 1. Automated Test Suite Architecture

All automated tests live under `D:\Projects\FarmFelo\farmfelo_app\test\` and execute directly against the real encrypted `sqlite3mc` native engine and real `harfbuzz_ffi` Bengali PDF shaper:

| Test File | Scope & Verified Guarantees |
|---|---|
| `test/spikes/phase1_spikes_test.dart` | **4 Mandatory Phase 1 Technical Spikes:** (1) `sqlite3mc` SQLCipher v4 raw-disk ciphertext proof, wrong/no-key rejection, WAL, FK enforcement, rollback, Bangla FTS5 & v1→v2 alter; (2) Multi-page HarfBuzz Bengali PDF export with Concept 06 SVG header & repeating headers (visually verified page 1 & page 2); (3) 3.5 MiB chunked Argon2id (32 MiB) + AES-256-GCM `.farmfelo` crypto + wrong-password/tamper/truncation/ZIP-Slip rejection; (4) Binary OOXML `.xlsx` + UTF-8 BOM `.csv`. |
| `test/unit/domain_and_rbac_test.dart` | **Unit & Accounting Invariants:** Integer *poisha* math, South Asian BDT grouping (`৳ ১,৪৮,৫০০.৫০`), `CrashSafeLogger` PII/key/PIN/phone redaction, FCR/mortality/ADG/withdrawal calculators, 7-role RBAC & strict `vet_authored` provenance blocks, Loans strictly excluded from operating revenue, and 1:1 `payments ↔ financial_transactions` preventing double-counted revenue & overpayments. |
| `test/database/schema_migration_and_isolation_test.dart` | **Database & Migrations:** Verifies ALL **112 concrete tables + `knowledge_search_fts` FTS5 = 113 schema objects** exist verbatim, raw disk ciphertext proof, wrong-key rejection, real **v1 → v2 forward migration** with automatic pre-migration `VACUUM INTO` snapshot & zero data loss, multi-farm isolation, and poultry daily count reconciliation `CHECK`. |
| `test/integration/end_to_end_workflow_and_failure_test.dart` | **16-Step Production E2E + Failure/Recovery:** Farm → Shed → Cow → Milk → Vet SOAP + Prescription → Active Withdrawal Alert + Auto-Discarded Milk → Purchase + Stock-In → Sale + Invoice + 1:1 Payment → Isolated Loan → FTS5 Bilingual Synonym Search (`FMD` ↔ `খুরারোগ`) → Local PDF Import + Vet Approval → HarfBuzz PDF + XLSX + CSV → Encrypted `.farmfelo` Backup (Device Key A) → Cross-Device Restore onto Device Key B (Replace All & Safe UUIDv7 Merge) + Interrupted-Restore Auto-Rollback + Malicious `.exe`/spoofed-`.pdf` rejection + ZIP-Slip rejection. |
| `test/widget/adaptive_ui_and_localization_test.dart` | **Adaptive Concept 06 UI & Localization:** Renders Onboarding → Dashboard → all core modules across **Windows Desktop (`1366×768`)**, **Android Phone (`390×844`)**, and **Compact Android (`360×640`)**, toggling Bangla ↔ English and Light ↔ Dark themes with zero RenderFlex overflow exceptions. |
| `test/performance/synthetic_benchmark_test.dart` | **Production-Scale Synthetic Benchmark:** Seeds and benchmarks **600 cattle**, **50,000 poultry birds** (25 batches × 2,000 birds + 10 daily reconciled logs each), **10,000 veterinary visits**, and **506 FTS5 offline knowledge documents**. |

---

## 2. Running the Complete Suite

```powershell
cd D:\Projects\FarmFelo\farmfelo_app
flutter test --reporter expanded
```

**Latest Verified Result (`2026-11-22`):**
`00:10 +16: All tests passed!` (Exit code `0`, 16/16 test cases passing across all 6 files.)

---

## 3. Actual Measured Performance Benchmark Telemetry (Host PC)

Recorded from actual execution of `test/performance/synthetic_benchmark_test.dart` on the host Windows x64 PC (`sqlite3mc` AES-256 encrypted WAL DB):

| Metric | Actual Measured Result |
|---|---:|
| **Synthetic Dataset Size** | `600` cattle • `50,000` poultry birds (25 batches) • `10,000` vet visits • `506` FTS5 docs |
| **Encrypted SQLite DB Size on Disk** | `11,108.0 KB` (`10.85 MB`) |
| **Compressed & Encrypted `.farmfelo` Size** | `892.7 KB` (`0.87 MB`) |
| **Encrypted DB Open & Unlock** | `469 ms` |
| **Bulk Transaction Seeding (All Entities)** | `964 ms` |
| **Livestock Filtered Search (600 Cattle)** | `9 ms` (`50` paginated hits) |
| **Poultry KPI Aggregation (50,000 Birds / 25 Batches)** | `2 ms` |
| **Veterinary Desk Recent 100 / 10,000 Visits** | `40 ms` |
| **Offline Bilingual FTS5 + Synonym Search (`খুরারোগ` / 506 Docs)** | `22 ms` (`50` hits) |
| **Full `.farmfelo` Backup (`VACUUM INTO` + ZIP + 32 MiB Argon2id + AES-256-GCM)** | `2,660 ms` (`2.66 s`) |
| **Full Verified `.farmfelo` Restore (Argon2id + Decrypt + SHA-256 + Re-encrypt + `integrity_check`)** | `3,636 ms` (`3.64 s`) |
| **Peak Process RSS Memory** | `197.1 MB` |
