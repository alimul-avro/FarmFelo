# FarmFelo (ফার্মফেলো)

> **Official Brand Name:** **ফার্মফেলো** *(Primary — Bangla First)* / **FarmFelo** *(Secondary — English Mandatory)*  
> **Tagline:** `প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব।` / `Care for every animal. Clarity for every farm.`  
> **Approved Identity:** **Concept 06 — Matra Seal (`মাত্রা মুদ্রা`) / Ink & Harvest (`কালি ও ফসল`)** *(Frozen)*  
> **Release Status:** **v1.0.0+1 — Stage 4 Production Implementation, Testing, Windows x64 Portable Release & Signed Android APK COMPLETE**

---

## Release Deliverables Ready to Use

| Deliverable | Path | Verification |
|---|---|---|
| **Windows x64 Portable Release** | [`releases/windows/FarmFelo-1.0.0-win64/`](./releases/windows/FarmFelo-1.0.0-win64/) (`45.70 MB`) | Built via MSVC 2022 Release (`farmfelo.exe` + all DLLs + `data/`), live-launched, verified DPAPI-encrypted SQLite ciphertext on disk (`PlainSqliteHeader=False`). |
| **Signed Android Release APK (`API 24+`)** | [`releases/android/farmfelo-1.0.0-release.apk`](./releases/android/farmfelo-1.0.0-release.apk) (`83.84 MB`) | Built via Gradle/SDK 37, signed with 4096-bit RSA release keystore (outside repo), verified via `apksigner` (`Verifies`, v2) & `aapt2` (`arm64-v8a`, `armeabi-v7a`, `x86_64`). *Physical device install pending connected Android hardware.* |
| **Production Flutter Codebase** | [`farmfelo_app/`](./farmfelo_app/) | 112 concrete SQLite tables + FTS5 (`113` schema objects), all 7 Core Structures, all 16 interactive modules, **16/16 automated tests & synthetic benchmark passing**. |

---

## Four-Stage Project Completion Ledger

| Stage | Scope | Status | Primary Reference |
|---|---|---|---|
| **Stage 1 (Prompt 1 of 4)** | Logo Design, Brand Identity, Color Palette, SIL OFL 1.1 Typography & Brand Guide | **APPROVED & FROZEN — Concept 06** | [`Branding/Concepts/Concept-06/`](./Branding/Concepts/Concept-06/) |
| **Stage 2 (Prompt 2 of 4)** | Complete UI/UX Design System, 10-Viewport Responsive Layouts & Interactive Prototype | **APPROVED** | [`Design/DESIGN_APPROVAL_REPORT.md`](./Design/DESIGN_APPROVAL_REPORT.md) |
| **Stage 3 (Prompt 3 of 4)** | Technical Blueprint, System Architecture & Database Design | **APPROVED & RECONCILED** | [`Docs/Architecture/AUTHORITATIVE_TABLE_INVENTORY.md`](./Docs/Architecture/AUTHORITATIVE_TABLE_INVENTORY.md) |
| **Stage 4 (Prompt 4 of 4)** | Production Flutter App, Encrypted DB, Testing, Benchmarks, Packaging & Handover | **COMPLETE (v1.0.0+1)** | [`Docs/FINAL_RELEASE_REPORT.md`](./Docs/FINAL_RELEASE_REPORT.md) |

---

## Essential Documentation

- **[`Docs/FINAL_RELEASE_REPORT.md`](./Docs/FINAL_RELEASE_REPORT.md)** — Complete Stage 4 handover report, SHA-256 hashes, test & benchmark telemetry
- **[`Docs/IMPLEMENTATION_STATUS.md`](./Docs/IMPLEMENTATION_STATUS.md)** — Matrix of all 7 Core Structures, 112 tables + FTS5, and 16 UI modules
- **[`Docs/WINDOWS_DISTRIBUTION_GUIDE.md`](./Docs/WINDOWS_DISTRIBUTION_GUIDE.md)** — Running the portable Windows x64 application
- **[`Docs/ANDROID_INSTALLATION_GUIDE.md`](./Docs/ANDROID_INSTALLATION_GUIDE.md)** — Installing the signed Android APK (`API 24+`)
- **[`Docs/BACKUP_RESTORE_USER_GUIDE.md`](./Docs/BACKUP_RESTORE_USER_GUIDE.md)** — Portable encrypted `.farmfelo` backup & safe restore guide (Windows ↔ Android)
- **[`Docs/DEVELOPMENT_SETUP.md`](./Docs/DEVELOPMENT_SETUP.md)** & **[`Docs/BUILD_GUIDE.md`](./Docs/BUILD_GUIDE.md)** — Reproducible local builds & release signing
- **[`Docs/TESTING_GUIDE.md`](./Docs/TESTING_GUIDE.md)** — Running all 16 automated tests & synthetic performance benchmark
- **[`Docs/DATABASE_MIGRATIONS.md`](./Docs/DATABASE_MIGRATIONS.md)** — Encrypted SQLite schema (`v1 → v2`) & pre-migration snapshot protocol
- **[`Docs/KNOWN_LIMITATIONS.md`](./Docs/KNOWN_LIMITATIONS.md)** — Transparent verification scope, engineering adjustments & v1.1 roadmap
- **[`CHANGELOG.md`](./CHANGELOG.md)** — v1.0.0 release notes
