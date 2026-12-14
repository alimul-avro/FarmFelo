# FarmFelo (ফার্মফেলো) — Known Limitations, Engineering Adjustments & Verification Scope

This document transparently discloses all current technical limitations, engineering adjustments made during Stage 4 implementation, and honest device-testing boundaries.

---

## 1. Transparent Verification Scope (Android Physical Device / Emulator)

- **Windows x64 Release Build:** Compiled natively via MSVC 2022 (`flutter build windows --release`), packaged into a self-contained portable distribution folder, and verified on this host Windows x64 PC.
- **Signed Android Release APK:** Compiled cleanly with Gradle + Android SDK 36 (`flutter build apk --release`), signed with a local 4096-bit RSA PKCS12 release keystore stored outside source control, and cryptographically verified via Android SDK `apksigner verify` and `aapt2 dump badging`.
- **Android Physical Device / Emulator Runtime Testing — NOT EXECUTED ON THIS PC:** During Stage 4 audit and pre-release checks, `adb devices -l` reported **0 attached Android devices** and `D:\Android\sdk\emulator\emulator.exe` was **not installed** on this workstation. Consequently:
  - Responsive Android layouts (`390×844` and `360×640`), Bangla/English toggles, Light/Dark modes, and cross-device encrypted `.farmfelo` key-A → key-B restore were verified via automated Flutter widget & integration tests.
  - Real-device Android touch/biometric/SAF-file-picker walkthroughs must be executed when installing `releases\android\farmfelo-1.0.0-release.apk` onto a physical Android phone or tablet (see `Docs/ANDROID_INSTALLATION_GUIDE.md`).

---

## 2. Documented Stage 4 Engineering Adjustments (vs. Stage 3 Blueprint)

All adjustments preserved 100% of product requirements while resolving real Dart `3.14` / Flutter `3.50` ecosystem constraints:

| Area | Stage 3 Proposal | Stage 4 Implemented Resolution | Reason & Impact |
|---|---|---|---|
| **Encrypted SQLite Native Engine** | `sqlcipher_flutter_libs` + `sqlite3` | `sqlite3: ^3.0.0` (`3.9.1`) with Dart Native Assets `hooks.user_defines.sqlite3.source: sqlite3mc` (`PRAGMA cipher='sqlcipher'; PRAGMA legacy=4;`) | `sqlcipher_flutter_libs` is officially EOL in `sqlite3` v3.x. `sqlite3mc` delivers verified AES-256 SQLCipher v4 encryption, FTS5, and WAL across both Windows x64 and Android with MIT/Public-Domain licensing and zero manual DLL wrangling. |
| **Excel `.xlsx` Exporter** | `excel ^4.0.6` | Pure-Dart standards-compliant OOXML writer (`lib/core/export/xlsx_writer.dart`) on `archive ^4.7.1` + `xml ^7.0.1` | `excel ^4.0.6` pins `xml <7.0.0` and `archive ^3.6.1`, which conflicts directly with `bangla_pdf_fixer ^3.1.0` (`pdf ^3.13.0` → `xml ^7.0.1`). Our pure-Dart OOXML writer produces true binary `.xlsx` workbooks with native numeric/currency types (`t="n"`, `#,##0.00`) and full UTF-8 Bangla support with zero dependency conflict. |
| **In-App Offline PDF Viewer** | `pdfrx` | `printing ^5.14.2` (`PdfPreview` widget) | `pdfrx 1.3.5` fails Dart `3.14.0` compilation in `pdf_file_cache.dart` (nullable `PdfFileCache?` dereference). Using `printing`'s native `PdfPreview` gives offline interactive PDF viewing + printing/sharing on both Windows and Android while saving ~20 MB of duplicate native binaries. |
| **Schema Reconciliation** | Prose cited "68 tables" while grouped dictionary summed to 93 | Reconciled explicitly in `AUTHORITATIVE_TABLE_INVENTORY.md` to **112 concrete relational tables + 1 FTS5 virtual table = 113 schema objects** | Eliminated ambiguity; every single concrete table is implemented verbatim in `lib/core/database/schema_ddl.dart` and verified by automated schema tests. |

---

## 3. Current Functional Scope & Planned Post-v1.0 Enhancements

1. **Offline Knowledge Library Online Sync Endpoint:** The `knowledge_downloads` audit schema and `dio` client are prepared, while bundled v1.0 ships with verified open-access DLS/BLRI/FAO/WOAH/WHO starter guidance summaries and full offline local PDF/TXT/MD import + Vet Approval workflow. A future official hosted FarmFelo catalog JSON endpoint can plug directly into `KnowledgeRepository` without schema changes.
2. **Android Foreground Notification Scheduling Across Reboot:** Local `reminders` are stored in SQLite and surfaced live across the Dashboard and Operations modules; background OS alarm rescheduling across Android device reboots (`RECEIVE_BOOT_COMPLETED` receiver) is planned for v1.1 after physical-device testing.
3. **Photo Compression Vault & Camera Capture:** `file_attachments`, `animal_photos`, and `medical_attachments` tables and relative-path security constraints are fully implemented and backed up inside `.farmfelo` archives; direct mobile camera capture UI can be layered onto the existing attachment repository in v1.1.
4. **Windows Installer (MSIX / Inno Setup):** v1.0 delivers a verified, zero-admin-privilege **portable Windows x64 release folder** (`releases/windows/FarmFelo-1.0.0-win64/`). Signed MSIX or Inno Setup installers can wrap this exact folder if enterprise desktop deployment is later desired.
