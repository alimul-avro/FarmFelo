# FarmFelo (ফার্মফেলো) — Cross-Platform Backup, Restore & Migration Specification

> **Canonical Portable File Extension:** `.farmfelo`  
> **Portability Guarantee:** Android → Windows, Windows → Android, Android → Android, Windows → Windows — 100% identical binary envelope and logical paths, zero cloud account required.  
> **Architectural Isolation:** Implemented as an independent module (`lib/core/backup/`) with a clean public interface (`BackupService`, `RestoreService`). UI widgets never touch SQLite files, ZIP streams, or encryption keys directly.

---

## 1. Binary Envelope & Logical Archive Structure

### 1.1 Outer Encrypted Binary Envelope (`.farmfelo`)
Every exported `.farmfelo` file wraps a compressed logical ZIP payload inside a chunked, authenticated **Argon2id + AES-256-GCM** stream so even large backups (e.g., 200 MB of animal photos + offline PDFs) encrypt/decrypt smoothly on 3 GB RAM Android phones without OOM:

```text
+-----------------------------------------------------------------------+
|  HEADER (Unencrypted Metadata — Authenticated as AAD on Every Chunk!) |
|  • Magic Bytes (4B):       "FFBK" (0x46 0x46 0x42 0x4B)               |
|  • Format Version (2B):    uint16 big-endian = 1                      |
|  • Flags (2B):             bit0=encrypted (1), bit1=includes_knowledge|
|  • KDF Algo (1B):          0x01 = Argon2id                            |
|  • KDF Memory KiB (4B):    uint32 = 32768 (32 MiB)                    |
|  • KDF Iterations (2B):    uint16 = 3                                 |
|  • KDF Parallelism (1B):   uint8  = 2                                 |
|  • Cipher Algo (1B):       0x01 = AES-256-GCM-Chunked (1 MiB chunks)  |
|  • Salt (16B):             CSPRNG fresh random salt per backup        |
|  • Nonce Prefix (8B):      CSPRNG fresh random prefix per backup      |
|  • Header JSON Len (4B):   Public preview info (formatVer, schemaVer, |
|                            createdUtc, sourcePlatform — NO PII!)      |
+-----------------------------------------------------------------------+
|  CHUNKED AEAD PAYLOAD (Chunk index i = 0, 1, ..., N)                  |
|  • Nonce_i (12B) = NoncePrefix (8B) || uint32_be(i)  [NEVER REUSED!]  |
|  • AAD_i = HeaderBytes || uint32_be(i) || uint8(isFinalChunk)         |
|  • PlaintextLen (4B) || Ciphertext_i || GCM_AuthTag_i (16B)           |
+-----------------------------------------------------------------------+
```

### 1.2 Inner Logical ZIP Package Layout (Normalized Forward-Slash Paths Only)

```text
FarmFelo-Backup/
├── manifest.json                 # Complete archive inventory, counts, schemaVer, platform, compatibility
├── checksums.json                # SHA-256 of farmfelo.sqlite & every file in attachments/documents/knowledge
├── metadata/
│   ├── application.json          # app_version, format_version, created_at_utc, source_platform, locale
│   └── schema.json               # schema_version, applied migration list, PRAGMA integrity_check result
├── database/
│   └── farmfelo.sqlite           # Clean UNENCRYPTED point-in-time SQLite snapshot (via VACUUM INTO)
│                                 # Encrypted globally by the outer AES-256-GCM envelope!
├── attachments/                  # Logical paths matching file_attachments.logical_rel_path
│   └── 2026/11/<uuid>.webp
├── documents/                    # Clinical lab attachments & medical documents
└── knowledge/                    # OPTIONAL user-selected offline veterinary reference PDFs
```

> **Why is `database/farmfelo.sqlite` unencrypted INSIDE the encrypted outer `.farmfelo` envelope?**  
> The active local DB uses a device-bound Keystore/CredMan key (`sqlite3mc`), whereas the portable archive is encrypted as one authenticated unit with the user's **Backup Password** (Argon2id + AES-256-GCM). Using `VACUUM INTO '<staging>/farmfelo.sqlite'` inside a write-consistent SQLite transaction creates a clean, compacted, WAL-free snapshot with zero locked pages, which is immediately encrypted by the outer envelope and deleted from staging in `finally`. On restore, the target device re-encrypts the verified database with its own OS Keystore/CredMan `sqlite3mc` key!

### 1.3 `manifest.json` Schema Example
```json
{
  "format_version": 1,
  "schema_version": 1,
  "app_version": "1.0.0+1",
  "created_at_utc": "2026-11-22T02:45:00Z",
  "source_platform": "android",
  "origin_device_id": "01935a8c-1122-7000-8000-abcdef012345",
  "includes_attachments": true,
  "includes_knowledge": false,
  "record_counts": {
    "farms": 2,
    "animals": 8,
    "poultry_batches": 3,
    "clinical_visits": 12,
    "financial_transactions": 148
  },
  "database_sha256": "9a4f8b...c81e",
  "min_supported_app_version": "1.0.0"
}
```

---

## 2. Native OS File Access (Windows & Android SAF)

- **Windows Desktop:** Calls `FilePicker.platform.saveFile(dialogTitle: ..., fileName: 'FarmFelo_2026-11-22.farmfelo', allowedExtensions: ['farmfelo'])` and `pickFiles()` -> native Win32 File Dialog supporting local drives, USB thumb drives, SD readers, and user-chosen folders.
- **Android Phones/Tablets:** Calls Android **Storage Access Framework (SAF)** via `file_picker` (`ACTION_CREATE_DOCUMENT` / `ACTION_OPEN_DOCUMENT`) streaming encrypted chunks directly to/from the granted `content://` URI—supports Internal Storage, SD cards, USB OTG drives, and user-chosen providers without ever requesting banned `MANAGE_EXTERNAL_STORAGE` or hardcoding `/sdcard/` paths.

---

## 3. Complete 13-Step Safe Restore & Rollback Pipeline

**Golden Rule:** Never modify or overwrite the active `farmfelo.sqlite` until every verification and migration check passes on a staged copy!

1. **File Selection:** User picks `.farmfelo` via native Win32/SAF dialog.
2. **Pre-Auth Header Check:** Parse magic `"FFBK"`, check `format_version <= supportedMaxFormatVersion` (reject unknown future formats cleanly with upgrade prompt), check available free disk space (`>= 3 × archiveSize`).
3. **Password Entry:** User enters Backup Password; derive 32-byte key via Argon2id in a background `Isolate`.
4. **Streaming AEAD Decryption & Integrity Verification:** Decrypt every chunk verifying AES-256-GCM tags + header AAD. If **wrong password** or **1 bit tampered**, fail immediately at Chunk 0 with clear error—active database untouched!
5. **Safe ZIP Extraction (Path-Traversal Guarded):** Extract to isolated `<app_cache>/restore_staging_<uuid>/`, rejecting any ZIP entry containing `..`, leading `/`, drive letters (`C:`), or symlinks.
6. **Checksum Validation:** Recompute SHA-256 for `database/farmfelo.sqlite` and every attachment file against `checksums.json`. Abort on any mismatch or missing referenced file.
7. **Manifest Inspection & Compatibility Check:** Validate `schema_version` (`<= currentAppSchemaVersion` -> migrate forward; `> currentAppSchemaVersion` -> abort & tell user to update FarmFelo first).
8. **Interactive Restore Preview:** Show user source platform (`Android → Windows`), creation date, record counts (farms, animals, batches, vet cases, transactions), and attachment size.
9. **Strategy Selection & Confirmation:** User selects **Replace All Data** (default, requires explicit destructive warning confirmation) or **Merge Compatible Records** (see Section 4).
10. **Pre-Restore Automatic Safety Snapshot:** Create an internal rollback snapshot of the currently active encrypted DB (`<app_private>/rollback_pre_restore.sqlite`) and attachment manifest.
11. **Staged Migration & Integrity Check:** Open staged SQLite DB, run Drift stepwise `MigrationStrategy` from `archive.schema_version → currentSchemaVersion`, execute `PRAGMA integrity_check` and `PRAGMA foreign_key_check`.
12. **Atomic Re-Encryption & Activation:** Close active DB connections cleanly via Riverpod container lock -> encrypt staged SQLite using target device's local `sqlite3mc` Keystore/CredMan key (`VACUUM INTO` encrypted target temp file) -> sync extracted attachments -> atomic file rename (`staging_encrypted.sqlite → farmfelo.sqlite`, deleting stale `.sqlite-wal`/`.sqlite-shm`) -> reopen Drift `AppDatabase`.
13. **Post-Restore Verification & Automatic Rollback:** Run smoke verification query (`SELECT COUNT(*) FROM farms`, `PRAGMA quick_check`) and record `restore_history(status='success')`. **If ANY step 10–13 throws (crash, disk full, I/O error):** automatically rename `rollback_pre_restore.sqlite` back to `farmfelo.sqlite`, reopen DB, log `status='rolled_back'`, and clean up staging in `finally`.

---

## 4. Honest Restore Strategy Specification

| Strategy | Technical Reliability | Exact Conflict & Safety Rules | Release Scope |
|---|---|---|---|
| **1. Replace All Current Data** | **100% Deterministic** | Completely replaces local workspace with verified staged snapshot after automatic rollback snapshot & confirmation dialog. | **Primary v1.0 Default** |
| **2. Safe Merge Compatible Records** | **Deterministic via UUIDv7 + Append-Only Logs** | Merges inside a single SQLite transaction: (a) **New UUIDv7 rows** inserted cleanly; (b) **Append-only tables** (`stock_movements`, `financial_transactions`, `audit_logs`, `animal_weights`, `vaccination_records`, `milk_records`, `egg_records`) deduplicated strictly by UUID—never overwritten; (c) **Mutable entities** (`animal_registry`, `farms`, `poultry_batches`) compare `updated_at_utc` (newer wins, **EXCEPT** `vet_authored` clinical rows are NEVER overwritten by `owner_reported` rows; conflicts logged in a post-merge conflict summary); (d) Recomputes derived `current_count` / `current_qty_base` / `current_balance_poisha` after merge. | **v1.0 Secondary Option (Explicit Conflict Summary Shown)** |
| **3. Selective Category Restore** | High FK-coupling risk | Restoring e.g. only *Sales* without matching *Customers*, *Animals*, or *Accounts* breaks FK integrity. **Allowed ONLY for self-contained Knowledge Library Packs (`knowledge/`).** Other business modules restore holistically via Replace or Merge. | **Knowledge Packs Only** |

---

## 5. Edge-Case & Cross-Platform Failure Test Matrix

- **Android → Windows & Windows → Android:** Create populated backup (Bangla names, COW-001 photo, Milo vet case, BR-2026-01, BDT ledger) on Android → transfer `.farmfelo` to Windows → verify & restore → assert exact row counts, identical *poisha* totals, intact photo SHA-256, and intact Bengali text. Repeat Windows → Android!
- **Wrong Password:** Assert instant clean failure at Chunk 0; active DB byte-identical.
- **Truncated / Corrupted `.farmfelo`:** Truncate file at 50% or flip random byte → assert AEAD authentication failure; zero partial files left behind.
- **Insufficient Storage:** Mock `< 3×` free disk space → fail gracefully before decryption with clear Bangla/English storage-needed message.
- **Interrupted Backup / Restore (Simulated Crash):** Kill process mid-staging → verify next app launch sweeps orphaned staging dir and active DB opens cleanly with zero corruption.
