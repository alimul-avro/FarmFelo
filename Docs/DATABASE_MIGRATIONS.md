# FarmFelo (ফার্মফেলো) — Database Schema & Migrations Guide

## 1. Authoritative Schema Summary

FarmFelo stores all operational, veterinary, financial, and knowledge-library records inside a single locally encrypted SQLite database (`sqlite3mc`, SQLCipher v4 AES-256 compatible profile, `PRAGMA foreign_keys = ON`, `PRAGMA journal_mode = WAL`).

- **Concrete Relational Tables:** **112** (Cores 1–7, verified verbatim against `Docs/Architecture/AUTHORITATIVE_TABLE_INVENTORY.md`)
- **Full-Text Search Index:** **1** FTS5 virtual table (`knowledge_search_fts`, `tokenize='unicode61 remove_diacritics 0'` preserving Bangla kar/diacritics)
- **Total SQLite Schema Objects:** **113**
- **Current Production Schema Version:** **`v2`**

---

## 2. Migration Architecture (`FarmFeloDatabase._runMigrations`)

Implemented in `farmfelo_app/lib/core/database/encrypted_database.dart` and `schema_ddl.dart`:

1. **Version Tracking:** Every applied schema migration is recorded in `schema_migrations (version, name, checksum, applied_at_utc)` with the SHA-256 checksum of its DDL.
2. **Downgrade Protection:** If a database reports a `schema_version` higher than the app's `kCurrentSchemaVersion`, startup fails safely instead of corrupting newer data.
3. **Automatic Pre-Migration Safety Snapshot:** Whenever an existing database (`currentVersion > 0 && currentVersion < targetVersion`) is upgraded, FarmFelo automatically creates an encrypted consistent hot snapshot via SQLite `VACUUM INTO` inside `pre_migration_snapshots/pre_v<old>_to_v<new>_<timestamp>.sqlite` **before executing any DDL**.
4. **Atomic Transactional DDL:** Each migration runs inside `BEGIN IMMEDIATE ... COMMIT` (automatically rolling back on any SQL error).
5. **Post-Migration Verification:** Immediately after migrating, FarmFelo executes both `PRAGMA integrity_check;` and `PRAGMA foreign_key_check;` and records the verification row in `integrity_checks`.

---

## 3. Applied Migration History

| Version | Migration Name | Description |
|---:|---|---|
| **1** | `v1_reconciled_112_tables_and_fts5` | Creates all 112 reconciled concrete tables across Cores 1–7, all foreign-key and `CHECK` constraints (including poultry count reconciliation, strict SOAP provenance checks, non-negative stock, 1:1 `payments ↔ financial_transactions`, isolated `loans`), and `knowledge_search_fts` FTS5. |
| **2** | `v2_farm_registration_and_milk_index` | Adds `registration_no TEXT NOT NULL DEFAULT ''` to `farms` and creates composite descending index `idx_milk_farm_session_date ON milk_records(farm_id, session, record_date DESC)`. |

---

## 4. Adding Future Migrations (v3+)

1. Never modify `kSchemaV1FullDdl` or `kMigrationV1ToV2Ddl` after release.
2. Increment `kCurrentSchemaVersion` in `lib/core/database/schema_ddl.dart`.
3. Add `kMigrationV2ToV3Ddl` and append the stepwise `if (current < 3 && targetVersion >= 3)` block inside `FarmFeloDatabase._runMigrations`.
4. Add a dedicated automated migration test in `test/database/schema_migration_and_isolation_test.dart` verifying upgrade from `v2` → `v3` with pre-populated encrypted data and zero data loss.
