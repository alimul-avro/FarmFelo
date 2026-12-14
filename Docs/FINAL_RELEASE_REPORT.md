# FarmFelo (ফার্মফেলো) — Stage 4 Final Production Release & Handover Report

**Release Version:** `1.0.0+1`  
**Completion Date:** `2026-11-22`  
**Project Root:** `D:\Projects\FarmFelo\`  
**Approved Identity:** Concept 06 — Matra Seal (`মাত্রা মুদ্রা`) / Ink & Harvest (`কালি ও ফসল`)  
**Platforms Delivered:** **Windows x64 Portable Release** + **Signed Android Release APK (`API 24+`)**

---

## 1. Executive Summary

FarmFelo (`ফার্মফেলো`) v1.0.0 has completed all four project stages (Stage 1 Branding → Stage 2 UI/UX → Stage 3 Technical Blueprint → Stage 4 Production Implementation, Testing, Release Builds & Handover).

The delivered application at `D:\Projects\FarmFelo\farmfelo_app\` is a complete, 100% offline-first, Bangla-first (`bn-BD`) + English (`en-US`) encrypted Flutter platform built directly on this workstation with zero mock data, zero hardcoded machine paths, zero mandatory cloud dependencies, and full fidelity to frozen Concept 06 branding.

---

## 2. Verified Release Deliverables & Cryptographic Checksums

### A. Windows x64 Portable Release (`VERIFIED BUILT & RUNTIME-LAUNCHED`)
- **Distribution Folder:** `D:\Projects\FarmFelo\releases\windows\FarmFelo-1.0.0-win64\`
- **Executable:** `farmfelo.exe` (`81,408 bytes`)
- **Executable SHA-256:** `6A44A101085DB027D4739875043D9D064F33A4C0BC599DBEC330E9BE4049D6B4`
- **Total Self-Contained Package Size:** `45.70 MB` (includes `farmfelo.exe`, `flutter_windows.dll`, `sqlite3mc.dll`, `harfbuzz_ffi.dll`, `pdfium.dll`, `printing_plugin.dll`, `flutter_secure_storage_windows_plugin.dll`, `local_auth_windows_plugin.dll`, `flutter_local_notifications_windows.dll`, `connectivity_plus_plugin.dll`, `data/`, and `README.txt`)
- **Live Runtime Verification Performed (`2026-11-22`):**
  - Executed `farmfelo.exe` directly from the packaged portable folder.
  - Process booted cleanly (`PID=24432`, `129.2 MB` working set) with zero missing-DLL or startup exceptions, then closed cleanly.
  - Confirmed live DPAPI-protected encrypted database creation at `%APPDATA%\FarmFelo\FarmFelo\FarmFeloData\farmfelo_encrypted.sqlite` (`4,096 bytes` main + `1,804,592 bytes` WAL) with **`PlainSqliteHeader=False`** (proven encrypted ciphertext at rest on disk).

### B. Signed Android Release APK (`VERIFIED BUILT & CRYPTOGRAPHICALLY SIGNED`)
- **Release Artifact:** `D:\Projects\FarmFelo\releases\android\farmfelo-1.0.0-release.apk`
- **Package Size:** `83.84 MB` (`87,916,055 bytes`)
- **APK SHA-256:** `620CD84FDE1A3502BB198B6DFF5B144EBAC977CBE2CFC8F7F650ABE70CCE14F8`
- **Application ID / Version:** `com.farmfelo.farmfelo` • `versionCode=1` • `versionName=1.0.0`
- **SDK Levels (`aapt2 dump badging`):** `minSdkVersion='24'` (Android 7.0) • `targetSdkVersion='36'` • `compileSdkVersion='37'`
- **Localized App Labels (`aapt2`):** `FarmFelo` (default/English) • `ফার্মফেলো` (`bn` Bangla)
- **Bundled Native ABIs (`lib/*.so` verified inside APK):** `arm64-v8a`, `armeabi-v7a`, `x86_64` — each containing `libapp.so`, `libflutter.so`, `libsqlite3mc.so`, `libharfbuzz_ffi.so`, and `libdartjni.so`.
- **Signature Verification (`apksigner verify --verbose --print-certs`):**
  - Status: **`Verifies`** (`APK Signature Scheme v2: true`)
  - Signer DN: `CN=FarmFelo Release, OU=Engineering, O=FarmFelo, L=Dhaka, ST=Dhaka, C=BD`
  - Algorithm: **4096-bit RSA**, Certificate SHA-256: `a4ea4086584194bf32d4299786ab3f433c1d50c706b81bb365b11bc67c82d415`
  - Keystore Storage: Local PKCS12 keystore stored strictly outside source control (`%USERPROFILE%\.farmfelo-keys\farmfelo-release.jks`), referenced via gitignored `farmfelo_app/android/key.properties` (zero secrets committed or logged).

> **Honest Android Device Verification Disclosure:** `adb devices -l` reported `0` connected Android devices and no Android emulator binary (`D:\Android\sdk\emulator\emulator.exe`) was installed on this workstation. Therefore, **on-device physical Android installation & touch walkthrough were NOT executed on this PC**. Responsive Android phone layouts (`390×844`, `360×640`), Bangla/English toggles, Light/Dark themes, and cross-device encrypted `.farmfelo` restore were verified via automated Flutter widget & integration tests.

---

## 3. Mandatory Phase 1 Technical Spikes — Verification Results

| Spike | Requirement | Outcome | Evidence |
|---|---|---|---|
| **Spike 1** | Encrypted SQLite (`sqlite3mc` SQLCipher v4) + WAL + FTS5 + Raw Disk Ciphertext Proof | **PASSED** | `test/spikes/phase1_spikes_test.dart` confirmed `PRAGMA cipher` = `sqlcipher`, zero `"SQLite format 3"` header, zero plaintext Bangla/ASCII in DB or WAL, wrong/no-key rejection, FK enforcement, rollback, FTS5 Bangla search, and `v1→v2` alter. |
| **Spike 2** | HarfBuzz Bengali OpenType PDF Shaping (`bangla_pdf_fixer v3`) | **PASSED & VISUALLY INSPECTED** | Generated 2-page A4 Concept 06 PDF (`spike_bengali_report.pdf`) with vector SVG logo, repeating headers, and complex conjuncts (`ফার্মফেলো`, `লক্ষ্মী`, `স্বাস্থ্য`, `চিকিৎসা`, `খুরারোগ`, `রানীক্ষেত`, `জৈব-নিরাপত্তা`, `৳ ১,১৩,৬০০.০০`). Both pages visually inspected — crisp conjunct shaping & selectable Unicode text confirmed. |
| **Spike 3** | `.farmfelo` Chunked Argon2id (`32 MiB`) + AES-256-GCM Crypto | **PASSED** | Streamed `3.5 MiB` multi-chunk payload; verified exact SHA-256 round-trip, unencrypted non-PII header read, wrong-password rejection + partial-file cleanup, 1-bit tamper rejection, truncation rejection, and ZIP-Slip (`../../evil.txt`) block. |
| **Spike 4** | Binary OOXML `.xlsx` + UTF-8 BOM `.csv` | **PASSED** | Verified `PK\x03\x04` binary OOXML ZIP structure (`[Content_Types].xml`, `xl/workbook.xml`, `xl/worksheets/sheet1.xml`) with true numeric BDT cells & Bangla strings + `\xEF\xBB\xBF` UTF-8 BOM CSV. |

---

## 4. Complete Automated Test & Synthetic Performance Benchmark Results

Executed via `flutter test --reporter expanded` on `2026-11-22`:
- **Total Automated Tests Passed:** **`16 / 16` (`00:10 +16: All tests passed!`, Exit Code `0`)**
  1. `test/spikes/phase1_spikes_test.dart` — 4/4 PASSED
  2. `test/unit/domain_and_rbac_test.dart` — 4/4 PASSED (Poisha/BDT formatting, CrashSafeLogger redaction, FCR/Mortality/ADG/Withdrawal math, 7-role RBAC + Vet Provenance, Loans isolated from Revenue + 1:1 Invoice Payments)
  3. `test/database/schema_migration_and_isolation_test.dart` — 3/3 PASSED (All **112 concrete tables + 1 FTS5 = 113 schema objects**, ciphertext & wrong-key rejection, real **v1 → v2 migration** with automatic pre-migration `VACUUM INTO` snapshot, multi-farm isolation & poultry count reconciliation `CHECK`)
  4. `test/integration/end_to_end_workflow_and_failure_test.dart` — 2/2 PASSED (Complete 16-step workflow + Cross-Device Windows Key A → Android Key B `.farmfelo` Replace & Merge Restore + Interrupted Restore Auto-Rollback + Tamper/Wrong-Password/ZIP-Slip/Malicious `.exe` & Spoofed `.pdf` Rejection)
  5. `test/widget/adaptive_ui_and_localization_test.dart` — 1/1 PASSED (Desktop `1366×768`, Android `390×844`, Compact `360×640`, Bangla↔English, Light↔Dark, all modules, zero RenderFlex overflow)
  6. `test/performance/synthetic_benchmark_test.dart` — 1/1 PASSED

### Actual Measured Performance Telemetry (Production-Scale Synthetic Dataset)

| Benchmark Workload | Actual Measured Value |
|---|---:|
| **Synthetic Dataset** | `600` cattle • `50,000` poultry birds (25 batches) • `10,000` vet visits • `506` FTS5 docs |
| **Encrypted SQLite Size (`sqlite3mc` AES-256)** | `11,108.0 KB` (`10.85 MB`) |
| **Compressed Encrypted `.farmfelo` Size** | `892.7 KB` |
| **Encrypted DB Open & Unlock** | `469 ms` |
| **Livestock Search (`600` cattle, paginated 50)** | `9 ms` |
| **Poultry Batch KPI Aggregation (`50,000` birds / `25` batches)** | `2 ms` |
| **Vet Desk Query (Recent `100` / `10,000` visits)** | `40 ms` |
| **Offline Bilingual FTS5 + Synonym Search (`খুরারোগ` / `506` docs)** | `22 ms` |
| **Full `.farmfelo` Encrypted Backup** | `2,660 ms` (`2.66 s`) |
| **Full Verified `.farmfelo` Restore + Re-Encrypt + `integrity_check`** | `3,636 ms` (`3.64 s`) |
| **Peak Process RSS Memory** | `197.1 MB` |

---

## 5. Summary of Engineering Adjustments Documented

1. **Database Reconciliation:** Reconciled Stage 3's table count discrepancy into `Docs/Architecture/AUTHORITATIVE_TABLE_INVENTORY.md` (**112 concrete tables + 1 FTS5 = 113 schema objects**), implemented verbatim and verified by automated tests.
2. **Encrypted SQLite Engine:** Adopted `sqlite3 3.9.1` with Dart Native Assets `sqlite3mc` (`PRAGMA cipher='sqlcipher'; PRAGMA legacy=4;`) replacing EOL `sqlcipher_flutter_libs`.
3. **OOXML `.xlsx` Writer:** Built a pure-Dart standards-compliant OOXML `.xlsx` writer (`lib/core/export/xlsx_writer.dart`) on `archive ^4.7.1` + `xml ^7.0.1` to eliminate `excel ^4.0.6`'s incompatible `xml <7.0.0` constraint against `bangla_pdf_fixer ^3.1.0`.
4. **Offline PDF Previewer:** Replaced `pdfrx 1.3.5` (which failed Dart `3.14.0` null-safety compilation) with `printing ^5.14.2`'s native offline `PdfPreview` across Windows and Android.
5. **Android `compileSdk = 37`:** Upgraded `compileSdk` from `36` to `37` (while preserving `minSdk = 24` and `targetSdk = 36`) as required by `flutter_local_notifications 23.0.3` and AndroidX Core `1.19.0`.

---

## 6. Complete Stage 4 Documentation Index

- `README.md` — Root project overview and quick links
- `CHANGELOG.md` — v1.0.0 release notes
- `Docs/IMPLEMENTATION_STATUS.md` — Complete 7-core & 16-module status matrix
- `Docs/DEVELOPMENT_SETUP.md` — Verified host toolchain & project setup
- `Docs/BUILD_GUIDE.md` — Reproducible Windows x64 & Signed Android APK build instructions
- `Docs/TESTING_GUIDE.md` — Automated test coverage & measured benchmark telemetry
- `Docs/DATABASE_MIGRATIONS.md` — 112-table + FTS5 schema & `v1 → v2` migration protocol
- `Docs/BACKUP_RESTORE_USER_GUIDE.md` — Bilingual `.farmfelo` encrypted backup & safe restore guide
- `Docs/ANDROID_INSTALLATION_GUIDE.md` — Signed APK installation & privacy permissions guide
- `Docs/WINDOWS_DISTRIBUTION_GUIDE.md` — Portable Windows x64 usage & data location guide
- `Docs/KNOWN_LIMITATIONS.md` — Transparent device verification scope & post-v1.0 roadmap
- `Docs/Architecture/AUTHORITATIVE_TABLE_INVENTORY.md` — Authoritative 112-table + FTS5 table register
- `Docs/Architecture/DEPENDENCY_REGISTER.md` — Locked packages & license compliance notices
