# FarmFelo (ফার্মফেলো) — Security Architecture & Realistic Threat Model

> **Honest Security Posture:** FarmFelo applies vetted, industry-standard cryptography (`SQLite3MultipleCiphers`, `Argon2id`, `AES-256-GCM`, `SHA-256`, OS Keystore/Credential Manager) to protect local farm, financial, and veterinary records. No client-side software is "unhackable" against a fully compromised/rooted host OS; our goal is strong defense-in-depth, zero plaintext leaks, and safe failure modes.

---

## 1. Cryptographic Design & Key Lifecycle (Zero Custom Crypto)

### 1.1 Database Encryption at Rest (`farmfelo.sqlite`)
- **Engine:** `sqlite3` v3 Native Assets compiled with `sqlite3mc` (`PRAGMA cipher = 'sqlcipher'; PRAGMA legacy = 4;` — AES-256-CBC + HMAC-SHA512 per 4 KiB SQLite page with PBKDF2-HMAC-SHA512 key derivation).
- **Master Database Key (DEK):** A 256-bit cryptographically random key (`Random.secure()`, 32 bytes) generated once on initial app bootstrap.
- **Storage:** Stored exclusively inside **`flutter_secure_storage`**:
  - **Android:** Android Keystore hardware-backed AES key wrapping `EncryptedSharedPreferences`.
  - **Windows:** Windows Credential Manager (DPAPI-protected per Windows user profile).
  - Never written to `SharedPreferences`, logs, temp files, or plaintext config files.
- **Unlock & App Lock:** If the user enables App Lock (local PIN + optional `local_auth` biometrics), FarmFelo wraps/gates database session unlock until the PIN (verified via **Argon2id** against stored per-user salt + hash) or biometric prompt succeeds, with automatic idle timeout locking (configurable: 5 / 15 / 30 min) and exponential retry backoff after 5 wrong PIN attempts.
- **Key Rotation & Destruction:** Supports `PRAGMA rekey` rotation when changing master security state; account/workspace wipe overwrites/deletes the secure-storage key entry and unlinks SQLite/WAL/SHM files.

### 1.2 Portable Backup Encryption (`.farmfelo`)
- **Independent of Device Key:** Because Android Keystore keys cannot move to Windows, backups are encrypted with a **user-supplied Backup Password** via:
  - **KDF:** **Argon2id** (`memory = 32768 KiB` [32 MiB], `iterations = 3`, `parallelism = 2`, `hashLength = 32 bytes`) + fresh 16-byte cryptographically random `salt` per backup! *(Tuned to run in ~0.4–1.0s on modest Android phones without triggering OOM, while remaining strongly GPU-resistant.)*
  - **Cipher:** **AES-256-GCM** (chunked 1 MiB AEAD frames). Each archive generates a random 8-byte base nonce prefix combined with a monotonic 4-byte chunk counter (`12-byte` unique nonce per chunk — **guaranteed never reused!**) plus Associated Authenticated Data (AAD = format magic + version + chunk index + final-chunk flag) to prevent chunk reordering, truncation, or splicing attacks!

### 1.3 Attachment & Temp File Hygiene
- Animal photos and veterinary PDFs live in app-private storage (`getApplicationSupportDirectory()`), isolated from public gallery indexing (`.nomedia` on Android).
- Temporary staging folders used during backup/restore are created inside app-private cache and **deleted in a `finally` block** immediately after completion or error—plus swept on next startup if power was lost mid-operation.

---

## 2. Comprehensive Threat Model (12 Realistic Threats)

| # | Threat Vector | Impact | Likelihood | Concrete Mitigation | Residual Risk | Verification Test Case |
|---|---|---|---|---|---|---|
| **T1** | **Lost or stolen Android phone / Windows laptop** | High | Medium | Database encrypted at rest (`sqlite3mc`); DEK protected in Keystore/CredMan; optional App Lock PIN + Biometrics + idle timeout. | Device unlocked by OS passcode/Windows account if App Lock disabled. | Extract `farmfelo.sqlite` from disk and attempt open in plain `sqlite3` CLI → must fail with `file is not a database`. |
| **T2** | **Unauthorized physical access to unlocked shared farm phone** | High | High | Granular RBAC (`worker` cannot view Finance/Backup/Settings); quick user switch; auto-lock idle timer. | Shared PIN if owner gives their own PIN to workers. | Switch to `worker` role → verify direct route navigation to `/finance` or `/backup` is blocked by GoRouter & RBAC service. |
| **T3** | **Tampered or malicious `.farmfelo` backup file** | High | Medium | AES-256-GCM AEAD tag authenticates every chunk + header AAD; inner `checksums.json` SHA-256 checked for DB & every file; path-traversal (`../`) rejected during ZIP extraction! | Compromised device before backup creation. | Flip 1 bit in encrypted `.farmfelo` or inject `../../evil.txt` ZIP entry → restore aborts before touching active DB. |
| **T4** | **Weak user backup passwords** | High | High | UI password-strength meter encouraging `≥ 10` chars; Argon2id memory-hard KDF slows offline brute force; explicit lost-password warning. | User still chooses `"123456"` if allowed without minimum length (enforce `≥ 8` chars minimum). | Attempt backup with `< 8` char password → validation rejects with clear Bangla/English guidance. |
| **T5** | **SQLite database corruption (battery drop / power cut)** | High | Medium | WAL mode + `synchronous=NORMAL`; pre-migration auto-snapshot; periodic `PRAGMA quick_check`; atomic swap on restore. | Catastrophic flash/SSD hardware failure without external backup. | Simulate truncated WAL/corrupt page test → startup integrity check detects corruption and prompts restore from snapshot/backup. |
| **T6** | **Malicious imported document in Knowledge Library** | High | Medium | Strict MIME/magic-byte whitelist (`PDF`, `TXT`, `MD` only); zero HTML/JS/WebView execution of imported docs; rendered solely inside PDFium (`pdfrx`) with JavaScript disabled; files never marked executable. | Zero-day vulnerability in upstream PDFium binary (mitigated by keeping `pdfrx` updated). | Attempt importing `.exe`, `.apk`, `.html` with `<script>`, or renamed `.pdf` → rejected by magic-byte validator. |
| **T7** | **Unauthorized edit of veterinarian-authored clinical records** | High | Medium | Role & provenance check in `ClinicalCaseRepository`: `pet_owner`/`worker` cannot mutate rows where `provenance_kind = 'vet_authored'`; all edits append before/after snapshots to `audit_logs`. | Local device owner with full admin role intentionally editing own local DB (logged in audit trail). | Unit/integration test: `pet_owner` attempts to update `clinical_diagnoses` or `prescriptions` → throws `PermissionDeniedFailure`. |
| **T8** | **Accidental deletion of farm, animal, or financial history** | High | High | Soft delete (`deleted_at_utc`), `ON DELETE RESTRICT` on historical parents, financial reversals instead of hard deletes, confirmation dialogs on destructive actions. | Intentional factory wipe without backup. | Attempt hard-deleting farm with invoices or animal with clinical visits → blocked by FK & domain guard. |
| **T9** | **Compromised third-party pub.dev dependency** | High | Low | Minimal vetted dependency list (`DEPENDENCY_REGISTER.md`), committed `pubspec.lock`, zero ad/analytics SDKs, offline-first firewall (only Core 6 updater uses `dio`). | Supply-chain compromise in an upstream transitive package. | Automated `flutter pub deps` audit + static scan verifying `dio` is imported nowhere outside `features/knowledge_library/data/`. |
| **T10** | **Plaintext secrets or PII leaked in app logs** | Medium | Medium | Centralized `CrashSafeLogger` scrubs passwords, PINs, keys, `PRAGMA key`, and clinical/phone fields; debug SQL logging disabled in release builds. | Developer bypassing logger via raw `print()` (blocked by `avoid_print` lint rule). | Run backup/unlock/login in test harness and assert log output contains zero PIN/password/key substrings. |
| **T11** | **Insecure temp file remnants after crash** | Medium | Medium | Staging directory inside app-private cache; wiped in `finally` AND swept on next `bootstrap.dart` launch. | Brief window during active unencrypted extraction in app-private staging dir. | Simulate thrown exception mid-restore → verify staging directory is empty after catch/finally. |
| **T12** | **Insecure file sharing (unencrypted exports left in Downloads)** | Medium | Medium | Clearly inform user when exporting unencrypted PDF/CSV/XLSX reports vs encrypted `.farmfelo` backups; never auto-upload or auto-share without explicit OS share sheet. | User manually forwarding an exported PDF receipt over messaging apps. | Verify export dialog displays clear unencrypted export notice vs encrypted backup badge. |
