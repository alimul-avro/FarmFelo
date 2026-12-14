# FarmFelo (ফার্মফেলো) — Relational Database Design & Integrity Architecture

> **Engine:** SQLite 3 (via Drift + `sqlite3` v3 Native Assets with **SQLite3MultipleCiphers (`sqlite3mc`)** & **FTS5**)  
> **File:** App-private encrypted `farmfelo.sqlite` (WAL mode enabled)  
> **Portability:** 100% identical binary schema on Windows `x64` and Android `API 24+`

---

## 1. Core Database Engineering Decisions

### 1.1 Stable Cross-Platform Primary Keys — **UUIDv7 (`TEXT`)**
- Every portable business entity uses a 36-character **RFC-9562 UUIDv7** string (e.g., `01935a8c-7f12-7b40-9c21-8e0a1234abcd`).
- **Why UUIDv7 over `AUTOINCREMENT INTEGER`?**
  - Time-ordered prefix keeps SQLite B-tree index inserts sequential (high write speed, low fragmentation).
  - Globally collision-free when merging or transferring records across Android phones and Windows desktops—zero ID renumbering needed!
  - Ready for optional future multi-device sync without primary-key refactoring.
- *Exception:* Internal SQLite FTS5 `rowid` and `schema_migrations` version numbers use integers as required by SQLite.

### 1.2 Exact Monetary Precision — **Integer Minor Units (*Poisha*)**
- **NEVER use `REAL` / `DOUBLE` for BDT amounts.**
- All monetary columns end in `_poisha` (`INTEGER NOT NULL`, where `৳ 1.00 = 100 poisha`). Example: `৳ 1,48,500.50` is stored as `14850050`.
- SQLite `INTEGER` supports signed 64-bit values up to `±9.22 × 10^18` poisha (`±৳ 92 trillion`), guaranteeing exact addition, subtraction, tax, and profit aggregation with zero IEEE-754 rounding drift.
- Physical measurements (`weight_grams`, `milk_ml`, `feed_grams`) also prefer integer base units (`grams`, `milliliters`) or explicitly documented high-precision scaled integers (`1000` scale) to prevent rounding loss during daily summation.

### 1.3 Normalized Date, Time & Timezone Representation
- **Timestamps (`*_at_utc`):** Stored as UTC ISO-8601 strings (`YYYY-MM-DDTHH:MM:SSZ`, e.g., `2026-11-22T02:30:00Z`)—lexicographically sortable in SQLite and timezone-unambiguous across devices.
- **Calendar Business Dates (`*_date`):** Stored as `YYYY-MM-DD` (`TEXT`) for date-only domain concepts (DOB, hatch date, invoice date, vaccine due date, follow-up date) so timezone shifts never move a cow's calving date by ±1 day.
- **Display Layer:** Formats UTC timestamps into local device timezone (default `Asia/Dhaka`, UTC+06:00) using Bangla or English month names and optional Bangla digits (`০১২৩`).

### 1.4 Normalization Trade-Offs (Avoiding Both Extremes)
- **Registry Subtyping (`animal_registry` + `livestock_details` + `pet_details`):** Avoids a 90-column nullable monolith while keeping cross-species queries (Dashboard counts, Veterinary patients, Global Search, Attachments) fast via a single `animal_registry` join.
- **Poultry Batch Aggregation (`poultry_batches`):** Models commercial flocks as batches rather than per-bird rows—handling 50,000 broilers in ~35 daily rows instead of 50,000 rows.
- **Cached Materialized Totals With Auditable Reconciliation:** `poultry_batches.current_count` and `inventory_batches.remaining_qty_base` are maintained atomically inside the same SQLite transaction as their immutable movement rows (`poultry_daily_records`, `stock_movements`), AND an integrity verifier (`PRAGMA integrity_check` + ledger reconciliation query) can re-derive them anytime to guarantee zero drift.

---

## 2. Database Integrity & Transaction Rules

### Mandatory Connection Pragmas (Executed on Every Open)
```sql
PRAGMA cipher = 'sqlcipher';
PRAGMA legacy = 4;
PRAGMA key = '<32-byte-hex-wrapped-key>';
PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = NORMAL;
PRAGMA busy_timeout = 5000;
PRAGMA temp_store = MEMORY;
```

### Deletion Policy (Protecting Historical Clinical & Financial Truth)
- **NEVER `ON DELETE CASCADE`** on financial transactions, invoices, payments, clinical visits, prescriptions, vaccinations, withdrawal periods, or audit logs!
- **Foreign Key Defaults:** `ON DELETE RESTRICT` for all historical/ledger/clinical parents; `ON DELETE CASCADE` allowed **only** for owned child detail rows inside an atomic draft or mapping tags (`role_permissions`, `knowledge_document_tags`, `feed_formula_items`).
- **Soft Deletion (`deleted_at_utc`):** Primary domain entities (`farms`, `animal_registry`, `poultry_batches`, `inventory_items`, `employees`, `customers`, `suppliers`) use `deleted_at_utc TEXT NULL` (archived/soft-deleted) so historical reports, past invoices, and clinical case histories remain intact forever.
- **Financial & Clinical Corrections:** Financial reversals insert an explicit `reversal` transaction pointing to `reversal_of_id`; clinical edits preserve `updated_at_utc` and write full before/after JSON snapshots to `audit_logs` (`entity_type`, `entity_id`, `action`, `actor_user_id`, `actor_role`, `before_json`, `after_json`).

---

## 3. Forward-Safe Migration Strategy

1. **Drift `schemaVersion` + Stepwise Migration Registry:** Every schema change increments `schemaVersion` (`1 → 2 → 3...`) and appends a recorded row in `schema_migrations(version, applied_at_utc, app_version, checksum)`.
2. **Mandatory Pre-Migration Auto-Snapshot:** Before running any `onUpgrade(m, from, to)` migration on an existing database, `MigrationGuard` copies the active SQLite database to `<app_private>/pre_migration_v{from}.sqlite` (using `VACUUM INTO`).
3. **Transactional Upgrade + Rollback:** Each version step runs inside a SQLite transaction (`PRAGMA foreign_keys = OFF` only when SQLite table rebuilds are needed, followed immediately by `PRAGMA foreign_key_check` + `PRAGMA quick_check`). If any check fails, the app automatically restores the pre-migration snapshot and surfaces a clear Bangla/English recovery dialog.
4. **Backup Cross-Version Migration:** Restoring an older `.farmfelo` archive (e.g., `schema_version = 1` into an app running `schema_version = 4`) executes the exact same Drift `MigrationStrategy` on the staged temporary database **before** atomic activation.

---

## 4. Future Sync-Readiness (Without Over-Engineering v1)
While v1 is strictly offline-first with manual `.farmfelo` transfer, every major user-data table includes four lightweight standard columns:
- `id TEXT PRIMARY KEY` (UUIDv7)
- `created_at_utc TEXT NOT NULL`
- `updated_at_utc TEXT NOT NULL`
- `deleted_at_utc TEXT NULL` (where soft-deletable)
- `origin_device_id TEXT NOT NULL`

This guarantees that if optional cloud or LAN sync is ever added in a future v2 release, **zero primary key migrations or schema rewrites** will be required.
