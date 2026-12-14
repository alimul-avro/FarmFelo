# FarmFelo (ফার্মফেলো) — Flutter Application Architecture & Codebase Structure

> **Pattern:** Feature-First Modular Monolith with Clean Layered Boundaries inside each feature  
> **Scope Notice:** Stage 3 Blueprint ONLY — zero Flutter source files are generated in this stage.

---

## 1. Complete Folder Architecture

```text
farmfelo_app/                       # Initialized ONLY in Stage 4 Phase 1
├── pubspec.yaml                    # Flutter 3.50 / Dart 3.14 + sqlite3mc native asset hooks + OFL fonts
├── l10n.yaml                       # Localization generator (app_bn.arb primary, app_en.arb mandatory)
├── assets/
│   ├── branding/                   # Copied/referenced strictly from Branding/Concepts/Concept-06/
│   ├── fonts/                      # SIL OFL 1.1 TTFs + OFL.txt from Branding/Fonts/
│   └── seed/                       # Initial roles, permissions, categories, Bangla/EN synonyms
│
├── lib/
│   ├── main.dart                   # Ultra-thin entrypoint (< 25 lines): calls bootstrap()
│   ├── app/
│   │   ├── app.dart                # MaterialApp.router wired to ThemeMode, Locale & Concept 06 theme
│   │   ├── bootstrap.dart          # Error handlers, SecureKeyVault, encrypted DB open, migrations, TZ init
│   │   ├── configuration/          # AppConfig, BuildFlavor, AppVersion, PlatformCapabilities
│   │   └── router/                 # GoRouter tree, AdaptiveShell, RBAC/AppLock/Onboarding redirects
│   │
│   ├── core/
│   │   ├── database/               # Drift AppDatabase, connection_native.dart (sqlite3mc), migrations/, daos/
│   │   ├── security/               # SecureKeyVault, Argon2idService, AesGcmService, AppLockService, RbacGuard
│   │   ├── backup/                 # Independent BackupModule: .farmfelo archive builder, verifier, restore/rollback
│   │   ├── export/                 # ReportingEngine, BanglaPdfRenderer (bangla_pdf_fixer v3), CsvExporter, XlsxExporter
│   │   ├── files/                  # PortableFilePort (Win32 / Android SAF), MediaVault, ThumbnailIsolate
│   │   ├── localization/           # Generated l10n/, BanglaNumberFormatter, BdtCurrencyFormatter, BanglaDateFormatter
│   │   ├── theme/                  # Concept06Tokens (generated/mapped from Design/.../tokens.json), Light & Dark ThemeData
│   │   ├── notifications/          # ReminderScheduler (Android channels + Windows Toasts)
│   │   ├── search/                 # GlobalSearchEngine & SQLite FTS5 QueryBuilder + Bangla normalization
│   │   ├── responsive/             # Breakpoints (360..1920), AdaptiveShell (Sidebar vs BottomNav), DetailDrawerHost
│   │   ├── errors/                 # Sealed AppFailure hierarchy, Result<T>, CrashSafeLogger (zero secret logging!)
│   │   └── utilities/              # UuidV7Generator, Clock (injectable for deterministic tests!), IsolateRunner
│   │
│   ├── shared/
│   │   ├── widgets/                # 35+ Concept 06 reusable widgets (Buttons, StatusBadges, ResponsiveTable, PaperPreview, States)
│   │   ├── models/                 # MoneyPoisha value object, MassGrams, VolumeMl, DateRange, PaginationCursor
│   │   ├── extensions/             # BuildContext theme/l10n helpers
│   │   └── services/               # AuditLogWriter, WithdrawalBannerChecker
│   │
│   └── features/                   # 16 Self-Contained Feature Modules (Maps 1:1 to Stage 2 Modules A–P)
│       ├── onboarding/             # Module A
│       ├── dashboard/              # Module B
│       ├── farms/                  # Module C
│       ├── livestock/              # Module D
│       ├── poultry/                # Module E
│       ├── pets/                   # Module F
│       ├── veterinary/             # Module G (Veterinary Desk + SOAP + Withdrawal)
│       ├── knowledge_library/      # Module H (Offline Library + Ingestion + Optional Updater)
│       ├── operations/             # Module I (Daily Ops + Tasks + Android Quick Loggers)
│       ├── inventory/              # Module J (Feed, Medicine, Batches, Stock Movements, Formulas)
│       ├── sales/                  # Module K (Sales, Purchases, Invoices, Payments, Receipts)
│       ├── finance/                # Module L (Accounts, Ledger, Loans, P&L, Profitability)
│       ├── employees/              # Module M (Staff, RBAC Roles, Attendance, Salary)
│       ├── reports/                # Module N (Report Hub + PDF Preview + CSV/XLSX)
│       ├── data_management/        # Module O (Backup/Restore UI calling core/backup/)
│       └── settings/               # Module P (Settings, Theme, Language, Concept 06 About, Licenses)
│
├── test/                           # Pure Dart unit, domain formula, DB migration, crypto & widget tests
└── integration_test/               # Real Windows & Android end-to-end 8-Flow & cross-platform restore tests
```

---

## 2. Internal Feature Module Anatomy (Strict Dependency Direction)

Every folder under `lib/features/<feature>/` follows four strictly separated internal layers:

```text
features/poultry/
├── presentation/         # Screens, Widgets, Dialogs/Sheets (ZERO SQL, ZERO business formulas!)
├── application/          # Riverpod Notifiers / AsyncNotifiers & StreamProviders
├── domain/               # Pure Dart entities, FCR/Mortality/Reconciliation calculators, validators, Repo interfaces
└── data/                 # Drift Repository implementations mapping Drift rows <-> Domain models
```

### Dependency & Anti-Circular-Dependency Rules
1. **`presentation` → `application` → `domain` ← `data`** (Inward dependency only!).
2. **Feature-to-Feature Rule:** Feature A's `presentation` or `data` MUST NEVER import Feature B's `data` or Drift DAOs directly! Cross-feature coordination occurs **exclusively** through:
   - Domain interfaces exposed by lower-layer cores (following the Acyclic 7-Core DAG in `SEVEN_CORE_STRUCTURES.md`), OR
   - Riverpod providers in `application/` (e.g., `Dashboard` watches read-only summary providers from `livestock`, `poultry`, `pets`, `finance`, and `operations`), OR
   - Shared pure value objects in `lib/shared/models/` (`MoneyPoisha`, `TargetRef`).
3. **Independent Testability:** All business calculators (`PoultryReconciler`, `FcrCalculator`, `WithdrawalEvaluator`, `ProfitabilityCalculator`, `RbacPolicyService`, `BackupCryptoEnvelope`) live in pure Dart with zero `flutter/material.dart` imports so `dart test` runs hundreds of unit assertions in milliseconds without booting a widget tree.
4. **Enforced Static Analysis:** Stage 4 configures `analysis_options.yaml` + custom import lints (or `custom_lint` / CI grep test) ensuring `features/*/presentation/` never imports `package:drift` or `core/database/`.
