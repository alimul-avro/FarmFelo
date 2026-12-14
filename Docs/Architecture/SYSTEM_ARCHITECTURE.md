# FarmFelo (ফার্মফেলো) — System Architecture Specification

> **Stage:** Prompt 3 of 4 — Complete Technical Blueprint  
> **Approved Inputs:** Stage 1 Brand Identity (**Concept 06 — Matra Seal / Ink & Harvest**) & Stage 2 UI/UX System (`Design/`)  
> **Target Platforms:** Windows Desktop/Laptop (`x64`) • Android Phones & Tablets (`API 24+` / `Android 7.0+` to `Android 16`)  
> **Development & Verification Host:** Main PC verified (`Flutter 3.50.0` stable, `Dart 3.14.0`, Visual Studio 2022 `17.14.45`, Windows SDK `26100`, Android SDK `36.1.0`, OpenJDK 21 LTS)  
> **Language Model:** **Bangla First (`bn-BD`)**, **English Mandatory Secondary (`en-US`)**  
> **Architecture Pattern:** **Offline-First Modular Monolith** with strict internal domain boundaries

---

## 1. Executive Architectural Overview

FarmFelo is an offline-first, user-owned farm, livestock, poultry, companion-animal, and veterinary clinical information management application built for Bangladesh. Because all core operations execute locally on modest Windows laptops and Android phones without requiring cloud connectivity or paid remote servers, a **feature-first Modular Monolith** compiled to native Windows and Android binaries is strictly superior to client-server or microservice architectures.

### High-Level System Context

```mermaid
flowchart TB
    subgraph UI["Presentation Layer (Flutter — Concept 06 Ink & Harvest)"]
        WinUI["Windows Desktop Shell (>=1024px)\nCollapsible Sidebar • Toolbar • Ctrl+K • Split Detail Drawer"]
        AndUI["Android Touch Shell (360-1023px)\n5-Tab Bottom Nav • One-Hand FAB Sheets • Touch Lists"]
        L10n["Bilingual Engine (bn-BD Primary / en-US Secondary)\nHind Siliguri + Noto Sans Bengali + Manrope + Inter + IBM Plex Mono"]
    end

    subgraph AppLayer["Application & State Layer (Riverpod Controllers + GoRouter)"]
        Guard["Role & Granular Permission Guard\n(Owner / Admin / Manager / Worker / Pet Owner / Vet / Read-Only)"]
        Router["Declarative Adaptive Router (GoRouter)"]
        Flows["Use-Case Orchestrators & Background Isolate Dispatcher"]
    end

    subgraph SevenCores["Seven Core Domain & Data Structures"]
        C1["Core 1: Identity, Access & App Foundation"]
        C2["Core 2: Farms, Locations & Organization"]
        C3["Core 3: Animal, Poultry & Pet Registry"]
        C4["Core 4: Operations, Production & Vet Health"]
        C5["Core 5: Inventory, Sales, Procurement & Finance"]
        C6["Core 6: Veterinary Knowledge & Offline Library"]
        C7["Core 7: Security, Backup (.farmfelo), Restore & Export"]
    end

    subgraph Storage["Local Data & Platform Integration Layer"]
        DB["Encrypted SQLite via Drift + sqlite3 v3 Native Assets\n(SQLite3MultipleCiphers + WAL + FTS5)"]
        FS["App-Private Encrypted/Isolated Media & Reference Vault"]
        OS["Native OS Bridges\nWin32/SAF File Pickers • Keystore/CredMan • Biometrics • Notifications"]
        Net["Optional Explicit Online Bridge ONLY\nPermitted Reference Pack Downloads (DLS/BLRI/FAO/WOAH)"]
    end

    UI --> AppLayer
    AppLayer --> SevenCores
    SevenCores --> DB
    SevenCores --> FS
    C7 --> OS
    C6 -.->|"Explicit User-Initiated Update Only"| Net
```

---

## 2. Architectural Principles & Non-Negotiable Invariants

1. **True Offline-First Ownership:** Every core workflow—registration, daily milking/feeding/egg logging, SOAP clinical notes, offline reference search, financial accounting, Bengali PDF generation, and `.farmfelo` encrypted backup/restore—executes 100% offline. Zero mandatory cloud account, telemetry, or remote auth dependency.
2. **Single Portable Data Model:** Windows and Android share the exact same Drift/SQLite schema, UUIDv7 primary keys, UTC timestamps, and integer minor-unit (*poisha*) currency storage. Zero platform-specific database divergence or absolute file paths persisted in SQL.
3. **Strict Layer & Dependency Direction:**
   `Presentation (Widgets)` → `Application (Riverpod Providers / Controllers)` → `Domain (Pure Dart Models, Calculators, Permission Evaluators, Validators)` ← `Data (Drift DAOs, Repositories, File & Crypto Adapters)`.
   UI widgets never execute SQL, never compute financial/FCR math inline, and never invoke raw encryption or filesystem APIs.
4. **Seven Bounded Core Structures:** Cross-core references pass through stable Domain IDs (UUIDv7) and repository interfaces, eliminating circular dependencies.
5. **Domain Integrity Over Convenience:**
   - **Financial Accuracy:** Monetary figures stored as `INTEGER` minor units (*poisha*: `1 BDT = 100 poisha`). Loans are liabilities, never operating revenue.
   - **Poultry Reconciliation:** Closing flock counts must reconcile against opening count + additions − mortality − sales − removals; negative populations are blocked by domain & DB checks.
   - **Clinical Authorship & Governance:** Owner-reported symptoms, worker observations, veterinarian-authored findings/prescriptions, and imported reference documents are structurally separated and auditable. No automated AI diagnosis is ever treated as clinical authority.
   - **Atomic Backup & Safe Restore:** Active user data is never overwritten until a restored `.farmfelo` archive has been decrypted, checksum-verified, migrated, and integrity-checked in a staging directory.

---

## 3. Existing Project Inspection & Design-to-Architecture Reconciliation

Inspection of `D:\Projects\FarmFelo\Branding\` and `D:\Projects\FarmFelo\Design\` (including the live prototype source in `Design/Prototype/js/*.js`, `css/tokens.css`, `tokens.json`, `SCREEN_INVENTORY.md`, and `UX_FLOWS.md`) surfaced every data and behavioral contract required by the approved UI.

### Key Architectural Reconciliations (Preserving Approved UX Without Compromise)

| Stage 2 Approved UX Feature | Architectural Reconciliation & Decision |
|---|---|
| **Frozen Concept 06 Branding & OFL Fonts** | Reference exact `Branding/Concepts/Concept-06/svg/*`, `app-icons/*`, and `Branding/Fonts/*` directly as bundled Flutter assets (`flutter_svg` + `pubspec.yaml` fonts + `LicenseRegistry`). |
| **Bangla-First UI + Real-Time Language Switch + Configurable Bangla Numerals** | Separate `locale` (`bn` / `en`) and `use_bangla_numerals` (`bool`) in `user_preferences`. Stored database numbers stay normalized; South Asian comma grouping (`১,৪৮,৫০০`) and Bangla digits apply purely in formatting utilities. |
| **Prototype Role Switcher & Permission-Aware UI** | Prototype uses a quick topbar role dropdown for review. Production implements local multi-profile user switching with optional PIN/biometric gate, while preserving multi-role assignments (`user_roles`) and granular RBAC (`role_permissions`). |
| **Printable Receipts & Branded Bangla PDF Reports** | Prototype uses browser `window.print()`. Production uses a dedicated **HarfBuzz-shaped Bengali PDF Engine** (`bangla_pdf_fixer` v3 + `pdf` + `printing` + bundled SIL OFL 1.1 fonts) executing in background Dart Isolates so Bengali conjuncts (`ফার্মফেলো`, `খুরারোগ`, `স্বাস্থ্য`) render identically offline on Windows & Android as selectable text. |
| **Backup File Extension Consistency** | Stage 2 prototype displayed illustrative `.ffbak`; Stage 3 standardizes the canonical portable extension to **`.farmfelo`** (per Section 7.3) with clear format version header (`FFBK` magic + version `1`). |
| **Native OS File Pickers (Zero Fake Storage Browser)** | Windows opens native Win32 Save/Open File Dialogs via `file_picker`; Android uses Storage Access Framework (SAF) document URIs streamed without requesting broad `MANAGE_EXTERNAL_STORAGE`. |
| **Medicine Withdrawal Periods** | Explicit `withdrawal_periods` table added in Core 4 + automatic dashboard/sale/milk/egg warning banner whenever an animal or batch is inside an active withdrawal window. |
| **Dashboard Customization & Offline Airplane Banner** | Persist per-user dashboard widget visibility/order in `user_preferences` JSON; detect connectivity cleanly via `connectivity_plus` plus an explicit user-controlled "Offline Work Mode" toggle for field reliability. |

---

## 4. Platform Architecture Alignment (Windows vs Android)

| Capability | Windows Desktop (`x64`) | Android Phones & Tablets (`API 24+`) | Shared Architecture Layer |
|---|---|---|---|
| **Shell Layout** | Collapsible Sidebar (`256px`/`72px`), Topbar, `Ctrl+K` Command Search, `410px` Right Detail Drawer | 5-Tab Bottom Navigation (`Home / Animals / Ops / Health / More`), FAB Bottom Sheet, Touch Lists (`<768px`) | Single responsive `AdaptiveShell` widget driven by `LayoutBuilder` width breakpoints |
| **SQLite + Encryption + FTS5** | `sqlite3` v3 Native Assets (`sqlite3mc` Windows x64 DLL) | `sqlite3` v3 Native Assets (`sqlite3mc` Android `.so` ABIs) | Identical Drift schema, DAOs, SQL queries & migrations |
| **Secret Key Storage** | Windows Credential Manager (`flutter_secure_storage`) | Android Keystore / EncryptedSharedPreferences (`flutter_secure_storage`) | Unified `SecureKeyVault` interface |
| **Biometric Unlock** | Windows Hello (`local_auth_windows`) with local PIN fallback | Fingerprint / Face (`local_auth_android`) with local PIN fallback | Unified `AppLockService` |
| **Backup / Export Picker** | Native Win32 Save/Open File Dialog (`file_picker`) | Android Storage Access Framework (`file_picker` SAF streams) | Unified `PortableFilePort` |
| **Local Notifications** | Windows Toast Notifications (`flutter_local_notifications_windows`) | Android Notification Channels + exact/inexact alarms | Unified `ReminderScheduler` |
