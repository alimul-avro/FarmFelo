# Changelog — FarmFelo (ফার্মফেলো)

All notable changes to FarmFelo are documented in this file.

## [1.2.0] - 2027-01-02

### Added
- **Local sync** switch, off at first. Your own PCs and Android phones keep each other up to date over your Wi-Fi or network, encrypted, without internet or an account. You allow each new device on both sides after comparing a 6-digit number.
- Shared: farms, animals, poultry batches, daily work, veterinary records, stock, sales, purchases, the cashbook, imported references and user profiles.
- Stays on each device: language, theme, backups, the audit log and who uses the device.
- Synced devices **stay connected in the background** and reconnect by themselves: on the PC in the tray next to the clock, on the phone with a quiet notification. A small notice shows when changes arrive. You can turn this off, or let FarmFelo start with Windows.
- Automatic updates, when you allow them, also install while FarmFelo stays in the background.
- With a PIN, FarmFelo asks for it again after its window was closed, also when sync goes on.
- Opening FarmFelo again shows the window that is already open instead of a second one.

### Good to know
- The Android app can update a copy that was built on the owner's PC, and keeps its data.
- At least one of the devices must be a Windows PC, and all of them need version 1.2.0 or newer.
- Sync is not a backup. What you delete on one device is deleted on the others too.

### Security
- While the switch is off, FarmFelo opens no port and sends nothing. While it is on, FarmFelo talks only to devices that you allowed, at private network addresses.

## [1.1.0] - 2027-01-01

### Added
- **Internet access** switch. FarmFelo makes no connection until you allow it, and contacts only GitHub, for updates only.
- **Update automatically** switch. FarmFelo looks for a new version once a day and installs it while you aren't using it: on Windows when you close it, on Android in the background, downloading on Wi-Fi only.
- **Check for updates** button that downloads the new version and shows what changed.
- The Android app updates itself too, and is now published as a signed APK.

### Security
- Updates are installed only when they are signed with the project's own key. A failed install leaves the old version in place.
- The Android app now has the `INTERNET` permission, which only the updater uses.

## [1.0.2]

- The updater no longer offers the version that is already installed.
- Windows updates are installed only when they match the SHA-256 published by GitHub.

## [1.0.0] — 2026-11-22 (Stage 4 Production Release)

### Added — Core Platform & Architecture
- **Encrypted Local Database (`sqlite3mc` SQLCipher v4):** Reconciled **112 concrete relational tables + 1 FTS5 virtual table (`knowledge_search_fts`) = 113 SQLite schema objects** across all 7 Core Structures (`PRAGMA foreign_keys = ON`, `WAL` mode, OS keystore 256-bit key management).
- **Schema Migration Engine (`v1 → v2`):** Automatic pre-migration `VACUUM INTO` hot snapshots, atomic transactional DDL, `PRAGMA integrity_check` + `PRAGMA foreign_key_check`, and `schema_migrations` SHA-256 ledger.
- **Identity, RBAC & Local Security (Core 1):** Local user profiles, Argon2id PIN lock + optional biometric unlock (`local_auth`), 7 granular roles (`farm_owner`, `farm_manager`, `farm_worker`, `pet_owner`, `veterinarian`, `clinic_staff`, `read_only_viewer`), strict veterinary provenance enforcement (`vet_authored` vs `owner_reported`), and redacting `CrashSafeLogger`.
- **Multi-Farm & Organization (Core 2):** Isolated multi-farm workspaces, buildings/sheds/pens with live capacity utilization bars, employees, attendance, salaries, customers, and suppliers.
- **Livestock, Batch Poultry & Companion Pets (Core 3):** Individual cattle/buffalo/goat/sheep profiles with QR IDs, weight histories, ADG, and movements; batch poultry (`Broiler`, `Layer`, `Sonali`, `Native`, `Duck`, `Quail`) with strict daily bird count reconciliation (`closing = opening + add - mort - cull - sold >= 0`), mortality %, egg laying %, FCR & batch P&L closure; companion pet health cards with microchips & vaccinations.
- **Daily Operations, Vet SOAP Desk & Withdrawal Engine (Core 4):** Daily milk/feed/water/task/vaccination/breeding logs; full structured S-O-A-P Veterinary Clinical Desk with zero AI diagnosis; automatic Medicine Withdrawal Period alerts surfacing on Dashboard, Vet Desk, and auto-flagging milk during withdrawal as discarded.
- **Inventory, Sales, Purchases & Integer-Poisha Accounting (Core 5):** Auditable `stock_movements` with non-negative stock & low-stock alerts; Sales/Purchases/Invoices with strict 1:1 `payments ↔ financial_transactions` cashbook linking (zero double-counted revenue, bKash/Nagad/Rocket/Bank/Cash support, partial payments & refunds); exact integer *poisha* (`1 BDT = 100 poisha`) multi-account cashbook; **Loans strictly isolated as liabilities (never operating revenue)**.
- **Offline Bilingual Veterinary Knowledge Library (Core 6):** SQLite FTS5 (`unicode61 remove_diacritics 0`) + Bangla↔English↔Scientific synonym expansion (`খুরারোগ ↔ FMD`, `রানীক্ষেত ↔ Newcastle`, `ম্যাস্টাইটিস ↔ Mastitis`, etc.), starter open-access DLS/BLRI/FAO/WOAH/WHO guides with explicit attribution & trust badges, safe local PDF/TXT/MD import (magic-byte validated, malicious extension rejection), in-app offline PDF viewer, and Veterinarian Approval Queue.
- **Portable `.farmfelo` Backup, Safe Restore & Exports (Core 7):** Chunked `1 MiB` Argon2id (`32 MiB`, `3` iters, `2` threads) + AES-256-GCM `.farmfelo` archives with `manifest.json` + SHA-256 `checksums.json`, ZIP-Slip path-traversal guard, Windows↔Android cross-device re-encryption, **Replace All** & **UUIDv7 Safe Merge** (preserving `vet_authored` clinical precedence), and automatic pre-restore rollback snapshots.
- **Concept 06 Branded Reporting:** HarfBuzz-shaped selectable Unicode Bengali PDF reports (`bangla_pdf_fixer v3` + bundled SIL OFL 1.1 fonts + Concept 06 SVG header), pure-Dart binary OOXML `.xlsx` workbooks, and UTF-8 BOM `.csv` exports.
- **Adaptive Concept 06 Bilingual UI:** All 16 interactive modules across collapsible Windows Desktop shell (`Ctrl+K` global search) and Android 5-tab `NavigationBar` + full More Hub, Bangla-first (`bn-BD`) + English (`en-US`), Light/Dark/System themes, and optional Bangladesh sample dataset loader.

### Changed / Engineering Adjustments from Stage 3 Blueprint
- Replaced EOL `sqlcipher_flutter_libs` with `sqlite3 ^3.0.0` (`3.9.1`) Dart Native Assets `sqlite3mc` (`PRAGMA cipher='sqlcipher'; PRAGMA legacy=4;`).
- Replaced `xml <7.0`-conflicting `excel ^4.0.6` with a pure-Dart OOXML `.xlsx` writer (`lib/core/export/xlsx_writer.dart`).
- Replaced Dart 3.14-incompatible `pdfrx 1.3.5` with `printing ^5.14.2`'s native offline `PdfPreview`.
- Reconciled schema count to exact **112 concrete relational tables + 1 FTS5 virtual table = 113 SQLite schema objects**.

### Verified
- 16/16 automated tests passing across spikes, unit, DB/migration, 16-step E2E/failure, adaptive widget UI, and synthetic performance benchmark (`600` cattle, `50,000` poultry birds, `10,000` vet visits, `506` FTS5 docs).
- Windows x64 Release EXE + portable distribution package built and verified locally.
- Signed Android Release APK built with local 4096-bit RSA release keystore (outside source control) and verified via `apksigner` and `aapt2`.
