# FarmFelo (ফার্মফেলো) — Development Setup Guide

This guide documents how to set up and run the **FarmFelo (`farmfelo_app/`)** production Flutter codebase locally on Windows for both **Windows x64** and **Android (API 24+)** targets.

---

## 1. Verified Host Toolchain Baseline

FarmFelo v1.0.0 was implemented, tested, and built on Windows x64 with:

| Component | Verified Version |
|---|---|
| **Flutter SDK** | `3.50.0` (channel `stable`, `enable-native-assets: true`) |
| **Dart SDK** | `3.14.0` (`windows_x64`) |
| **Visual Studio** | Visual Studio Community 2022 (`17.14.45`) with *Desktop development with C++* + Windows 10/11 SDK (`10.0.26100.0`) |
| **Android SDK** | Platform `37` (`compileSdk 37`, `targetSdk 36`, `minSdk 24`), Build-Tools `36.1.0`, NDK & CMake |
| **Java JDK** | OpenJDK 21 LTS (`keytool` & Gradle JVM 17/21 target) |

Verify your environment with:

```powershell
flutter doctor -v
```

All required checks for **Windows** and **Android toolchain** must pass with zero errors.

---

## 2. Project Directory Layout

```text
FarmFelo/
├── Branding/                   # Frozen Stage 1 Concept 06 (Matra Seal / Ink & Harvest) brand assets
├── Design/                     # Approved Stage 2 UI/UX tokens, screens, prototype & specs
├── Docs/                       # Stage 3 architecture + Stage 4 build, testing & release docs
├── farmfelo_app/               # Production Flutter application (Windows x64 + Android)
│   ├── assets/branding/        # Frozen Concept 06 SVG lockups & icons
│   ├── assets/fonts/           # Bundled SIL OFL 1.1 static TTF weights (Hind Siliguri, Noto Sans Bengali, Manrope, Inter, IBM Plex Mono)
│   ├── assets/licenses/        # SIL OFL 1.1 license files
│   ├── lib/
│   │   ├── app/                # App controller, adaptive desktop/Android shell & Concept 06 UI kit
│   │   ├── core/               # Encrypted SQLite3MC DB, 112-table DDL, Argon2id/AES-GCM backup, HarfBuzz PDF, OOXML XLSX, CSV, RBAC, Theme, Formatters
│   │   └── features/           # Modular repositories & 16 screens (Onboarding, Dashboard, Farms, Livestock, Poultry, Pets, Ops, Vet SOAP, Inventory, Sales, Finance/Loans, Knowledge, Reports, Backup, Settings)
│   └── test/                   # Spikes, unit, DB/migration, E2E/failure, widget & synthetic benchmark tests
└── releases/                   # Packaged Windows portable release & signed Android release APK
```

---

## 3. Installing Dependencies & Native Assets

```powershell
cd D:\Projects\FarmFelo\farmfelo_app
flutter pub get
```

Two native C/C++ libraries are resolved automatically via Dart Native Assets hooks during build/test:
1. **`sqlite3` (`3.9.1`) with `source: sqlite3mc`** — SQLite3MultipleCiphers (SQLCipher v4 AES-256 encryption + FTS5 + WAL) configured in `pubspec.yaml` under `hooks.user_defines.sqlite3.source: sqlite3mc`.
2. **`harfbuzz_ffi` (via `bangla_pdf_fixer 3.1.1`)** — Native HarfBuzz OpenType Bengali conjunct shaping engine for selectable Unicode Bengali PDF reports.

---

## 4. Running Locally in Development

- **Windows Desktop:**
  ```powershell
  flutter run -d windows
  ```
- **Connected Android Device (USB Debugging enabled):**
  ```powershell
  flutter devices
  flutter run -d <android-device-id>
  ```

---

## 5. Runtime Storage & Security Rules

- **Zero machine-specific paths:** All runtime data resolves dynamically via `path_provider` (`getApplicationSupportDirectory()/FarmFeloData/`).
- **Database Encryption Key:** Generated locally (`256-bit` CSPRNG) and stored in OS-protected storage (`Windows Credential Manager / DPAPI` on Windows; `EncryptedSharedPreferences / Android Keystore` on Android).
- **Android Release Signing Secrets:** Kept strictly outside source control (`android/key.properties` is gitignored). Never commit `.jks`, `.keystore`, or `key.properties` files.
