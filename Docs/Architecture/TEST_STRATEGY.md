# FarmFelo (ফার্মফেলো) — Comprehensive Multi-Layer Test Strategy

> **Testing Philosophy:** Every architectural invariant—monetary *poisha* precision, poultry count reconciliation, veterinary authorship protection, offline autonomy, Bengali PDF shaping, and lossless cross-platform `.farmfelo` restore—must be proven by automated tests before Stage 4 release sign-off.

---

## 1. Seven Testing Layers

### Layer 1 — Pure Dart Unit Tests (`test/unit/`)
Runs in milliseconds on `flutter test` with injected fake `Clock` and zero UI boot:
- **Poultry Math:** Opening + Additions − Mortality − Sales − Removals = Closing; negative population rejection; Mortality %; FCR calculation (including partial sales live weight); Layer hen-day egg %.
- **Livestock Math:** ADG (kg/day), milk total summaries, expected calving date calculations.
- **Finance & Accounting:** `MoneyPoisha` exact integer math; South Asian comma formatting (`৳ ১,৪৮,৫০০.৫০`); loan disbursement/repayment excluded from operating revenue & net profit; invoice payment 1:1 linkage preventing double-counted revenue; reversal ledger balance checks.
- **Withdrawal Periods:** Active vs cleared status boundary checks (exact UTC clock edge tests), warning triggers on milk/egg/sale actions.
- **RBAC Permissions:** Every role (`owner`, `admin`, `manager`, `worker`, `pet_owner`, `veterinarian`, `readonly`) + multi-role union + immutable vet-authored record protection against owner edits.
- **Cryptography & Backup Framing:** Argon2id derivation determinism, AES-256-GCM chunk encrypt/decrypt round-trip, nonce uniqueness across 100+ chunks, AAD header tamper detection, ZIP path-traversal (`../`) rejection.
- **Bangla Localization & Formatting:** Unicode NFC normalization, Bangla numeral toggling (`০১২৩` ↔ `0123`), synonym query expansion (`খুরারোগ` → `FMD`).

### Layer 2 — Database & Migration Tests (`test/database/`)
Uses real in-memory / temp-file `sqlite3mc` encrypted SQLite connections via Drift:
- **Foreign Keys & Constraints:** Verify `PRAGMA foreign_keys = ON` blocks orphan rows, `ON DELETE RESTRICT` blocks accidental clinical/financial history deletion, `CHECK` constraints reject negative stock/population/money.
- **Stepwise Migrations:** Golden schema snapshots (`v1 → v2 → ... → vN`) tested forward on populated databases + `PRAGMA foreign_key_check` & `PRAGMA integrity_check` + automatic pre-migration snapshot rollback on injected migration failure.
- **Audit Trail & Soft Deletes:** Confirm soft-deleted animals/farms remain resolvable in historical invoices and clinical records.
- **FTS5 Bilingual Search:** Verify Bangla conjunct queries (`খুরারোগ`, `রানীক্ষেত`, `স্বাস্থ্য`), English queries, and mixed synonym matches return ranked results with `superseded` editions demoted.

### Layer 3 — Integration Tests (`test/integration/`)
- Repository ↔ Encrypted Drift DB transactions (atomic stock deduction + feed record + batch cost allocation).
- Full `.farmfelo` Backup → Decrypt → Checksum → Stage → Migrate → Atomic Swap → Reopen round-trip including attachments.
- Bengali PDF generation (`bangla_pdf_fixer` v3 + Concept 06 SVG header) → verify valid non-empty PDF output + extractable Unicode text + visual golden snapshot inspection via `pdfrx`.
- CSV (verify UTF-8 BOM `\uFEFF` present) & XLSX (verify true numeric Excel cells) round-trip parsing.
- Local notification scheduling & reminder generation.

### Layer 4 — Widget & UI Tests (`test/widget/`)
- Responsive shell switching (`360×640`, `390×844`, `800×1280`, `1024×768`, `1366×768`, `1920×1080`) asserting zero `RenderFlex overflow` errors!
- Live `বাংলা ↔ English` switching & `Light / Dark / System` theme switching verifying exact Concept 06 `Ink & Harvest` tokens and logo SVG variant swaps.
- Form validation (empty, invalid negative numbers, valid submit), destructive confirmation dialogs, empty/loading/error states, and non-color status badges.

### Layer 5 — End-to-End 8 User Flow Tests (`integration_test/`)
Automated E2E suite executing all **8 Stage 2 Flows**:
1. Farmer Bangla onboarding → Create farm → Register cow → Weight → Vaccine → Profile history.
2. Broiler batch creation → Feed/Mortality → Weight sample → FCR & Profitability → Batch close & report.
3. Pet owner multi-pet (`Milo` & `Bruno`) → Allergy (Owner badge) → Vaccine (Vet badge) → Health Card PDF.
4. Veterinary Desk → Clinical Case → SOAP entry → Vet-authored treatment → Consultation Report PDF.
5. Knowledge Library in Airplane Mode → Bangla & English search → Attribution & Unreviewed warning verification.
6. Encrypted `.farmfelo` backup creation → Integrity verify → Restore preview & atomic recovery.
7. Android Worker role → Verify Finance/Backup hidden → One-handed Feed/Milk/Task completion.
8. Finance → Add Expense + Add Bank Loan → Confirm Loan does NOT inflate Revenue or Net Profit → Report export.

### Layer 6 — Platform & Hardware Tests (Main PC Windows + Android Device/Emulator)
- **Windows x64:** Resizable window (`1024×768` to `1920×1080`), keyboard shortcuts (`Ctrl+K`, `Escape`), Win32 Save/Open dialogs, Windows Hello fallback, Windows Toast notifications, `.ico` taskbar rendering.
- **Android Phone & Tablet:** Touch targets `≥ 48dp`, Android SAF document picker (`Internal` / `Downloads` / `SD`), biometric fallback, Android adaptive icon mask check, airplane-mode field run.
- **Real Cross-Platform Backup Transfer:** Export `.farmfelo` on Android emulator/device → copy to Windows → restore on Windows desktop → verify 100% data & attachment fidelity. Reverse Windows → Android!

### Layer 7 — Failure & Chaos Tests (Mandatory Before Release)
- **Wrong Backup Password:** Instant rejection; active DB untouched.
- **Corrupted / Truncated `.farmfelo`:** AEAD tag failure; zero partial staging debris.
- **Interrupted Restore Mid-Swap:** Simulated exception triggers automatic `rollback_pre_restore.sqlite` recovery.
- **Low Disk Space (`< 3×` archive):** Clean localized pre-flight refusal.
- **Missing Attachment Inside Archive:** Caught by `checksums.json` validation before restore activation.
- **Malicious Knowledge Import (`.html`/`.exe` renamed `.pdf`):** Rejected by magic-byte validator.
- **Migration Failure Injection:** Automatic restore of pre-migration snapshot with clear recovery banner.

---

## 2. Release-Blocking Quality Gate
No Stage 4 build is considered release-ready until:
- `100%` of Unit, Database, Migration, Crypto, and Failure tests pass.
- `0` analyzer errors/warnings (`flutter analyze --fatal-infos` clean).
- `8/8` End-to-End flows pass on both Windows and Android.
- Real **Android ↔ Windows** cross-platform `.farmfelo` restore verified manually & automatically.
- Visual Bengali PDF inspection passed on Windows and Android for all core report templates.
- Performance budgets met on Synthetic Dataset #3 (Large Farm) and #5 (Busy Vet Clinic).
