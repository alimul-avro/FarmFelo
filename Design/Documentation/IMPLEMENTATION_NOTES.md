# FarmFelo (ফার্মফেলো) — Stage 3/4 Design-to-Engineering Implementation Notes

> **Scope Reminder:** Stage 2 does **not** begin Flutter development or database creation. These notes translate the approved Concept 06 UI/UX system cleanly for **Prompt 3 (Architecture & Database)** and **Prompt 4 (Flutter Android & Windows Implementation)**.

---

## 1. Frozen Concept 06 Brand Asset Mapping
Do not regenerate or redraw logo vectors in Flutter. Load directly from `Branding/Concepts/Concept-06/`:
- **Windows App Icon:** `app-icons/farmfelo-concept-06.ico`
- **Android Adaptive Launcher Icons:** `app-icons/app-icon-48..512.png` (foreground safe-zone already padded `~19%`)
- **In-App Vector Logos (`flutter_svg`):**
  - Expanded Sidebar: `svg/lockup-bilingual-horizontal-light.svg` / `-dark.svg`
  - Collapsed Rail & Android Top Bar: `svg/symbol-color.svg` / `svg/symbol-dark-bg.svg`
  - Onboarding & About: `svg/lockup-bilingual-compact-light.svg` / `-dark.svg`
- **Fonts (`pubspec.yaml` + `LicenseRegistry`):** Bundle SIL OFL 1.1 TTFs from `Branding/Fonts/`: `HindSiliguri`, `NotoSansBengali`, `Manrope`, `Inter`, `IBMPlexMono` + verbatim `OFL.txt` attributions.

## 2. Token-to-Theme Mapping (`tokens.json`)
- Map `Design/Design-System/Tokens/tokens.json` directly into Flutter `ThemeData` + custom `ThemeExtension<FarmFeloTokens>` covering `Light`, `Dark`, and `ThemeMode.system`.
- Enforce `letterSpacing: 0` across all `TextStyle` definitions when active locale is `bn`.

## 3. Adaptive Layout Architecture
- Use width-based breakpoints (`LayoutBuilder` / `MediaQuery.sizeOf(context).width`):
  - `< 600px`: Android compact/standard phone (`BottomNavigationBar` / `NavigationBar` + FAB Bottom Sheet + vertical touch lists).
  - `600px – 1023px`: Android tablet / phablet (2-col grids + slide-over detail sheets).
  - `≥ 1024px`: Windows desktop shell (`NavigationRail` / collapsible `256px` sidebar + top toolbar + `410px` side-by-side detail panel avoiding stacked dialogs).

## 4. Non-Negotiable Domain Guardrails for Stage 3/4
1. **Language & Numeric Integrity:** Persist all numeric values (BDT, kg, g, L, ml, FCR) as normalized numeric types (`INTEGER` minor units or `REAL`/decimal); apply Bangla digit rendering (`০১২৩`) and South Asian comma grouping strictly at the presentation layer.
2. **Authorship Separation:** Pet & Veterinary tables must carry an explicit `authored_by_role` column (`owner` vs `veterinarian`) so the UI never blurs owner-reported complaints with clinician-authored diagnoses or prescriptions.
3. **Veterinary Knowledge Library:** Store reference packs locally (offline-first SQLite FTS5) with mandatory attribution metadata (`source_org`, `version`, `pub_date`, `downloaded_at`, `review_status`: `approved | unreviewed | superseded`, `jurisdiction`).
4. **True Financial Accounting:** Separate `operating_revenue`, `operating_expense`, `asset_valuation`, and `loan_liability` at the schema level so borrowed capital can never appear as business profit.
5. **Cross-Platform Backup (`.ffbak`):** Use platform-native pickers (`file_picker` / Windows native Save/Open Dialog & Android SAF `ACTION_CREATE_DOCUMENT` / `ACTION_OPEN_DOCUMENT`), AES-256-GCM authenticated encryption, SHA-256 manifest verification, and atomic temporary-database swap with rollback on restore failure.
