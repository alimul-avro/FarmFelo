# FarmFelo (ফার্মফেলো) — Design System Specification (Concept 06)

> **Stage:** Prompt 2 of 4 — UI/UX Design System  
> **Frozen Brand Foundation:** **Concept 06 — Matra Seal (`মাত্রা মুদ্রা`)** | **Ink & Harvest (`কালি ও ফসল`)**  
> **Language Priority:** **Bangla First (`ফার্মফেলো`)**, **English Secondary (Mandatory — `FarmFelo`)**  
> **Machine-Readable Tokens:** [tokens.json](./Design-System/Tokens/tokens.json) • [tokens.css](./Prototype/css/tokens.css)  
> **Live Interactive Theme Preview:** Open [Prototype/index.html](./Prototype/index.html) → **ডিজাইন সিস্টেম / Design System**

---

## 1. Concept 06 Brand Extension Philosophy

FarmFelo's UI is a direct, faithful extension of the approved **Concept 06 — Matra Seal** identity:
- **Editorial Ledger Warmth (`#FAF7F2`):** Warm book-cream paper canvas inspired by Bengal printed notebooks (*khata*), reducing harsh outdoor glare on Android phones in Bangladesh sunlight.
- **Quiet Ink Authority (`#1C252C`):** Crisp primary actions, strong typography, and structured 1px boundaries—credible on a Dhaka veterinary clinic monitor and commercial poultry dashboard alike.
- **Grounded Botanical Olive (`#3D6B52`):** Living nature, active navigation, positive biological health, and save confirmations—avoiding generic lime-green agricultural templates.
- **Poramati Terracotta (`#C85D3B`):** Warm Bengal clay focal signal for urgent indicators, mobile Quick-Action FAB, and the signature living dot inside the Matra Seal.
- **Frozen Logo Assets Referenced Directly:** Zero copies or AI approximations—the prototype directly loads the verified XML SVGs from `Branding/Concepts/Concept-06/svg/`:
  - Sidebar expanded: `lockup-bilingual-horizontal-light.svg` / `lockup-bilingual-horizontal-dark.svg`
  - Sidebar collapsed & Android app bar: `symbol-color.svg` / `symbol-dark-bg.svg`
  - Splash & Onboarding: `lockup-bilingual-compact-light.svg` / `lockup-bilingual-compact-dark.svg`
  - App Icon & Favicon: `app-icon-full.svg` / `app-icon-small-32.svg`

---

## 2. Color System & Intentional Light / Dark Modes

Dark Mode (`#11161A`) is engineered independently—never a naive CSS inversion—with lifted contrast values (`#6AB88D` Olive, `#EA8260` Terracotta, `#E6ECEF` Ink) and layered slate elevations (`#11161A` → `#151C21` → `#1A2228` → `#212B33`).

| Semantic Role | Light Mode (`#FAF7F2` Canvas) | Dark Mode (`#11161A` Canvas) | Contrast Target |
|---|---|---|---|
| **Primary Brand / CTA** | `#1C252C` (text `#FAF7F2`) | `#E6ECEF` (text `#11161A`) | `> 14:1` (AAA) |
| **Secondary Brand (Olive)** | `#3D6B52` (soft `#E9F2EC`) | `#6AB88D` (soft `14% alpha`) | `≥ 5.7:1` (AA+) |
| **Focal Accent (Terracotta)** | `#C85D3B` (soft `#FAECE7`) | `#EA8260` (soft `15% alpha`) | Focal / FAB / Badges |
| **Main Background** | `#FAF7F2` | `#11161A` | — |
| **Secondary Rail / Sidebar** | `#F2EDE4` | `#151C21` | Clear spatial boundary |
| **Card / Table / Input Surface** | `#FFFFFF` | `#1A2228` | Crisp 1px border separation |
| **Modal / Drawer / Sheet** | `#FFFFFF` + `--shadow-lg` | `#212B33` + `--shadow-lg` | Distinct elevated layer |
| **Primary Text** | `#1A2227` | `#F3F0EA` | `15.1:1` Light / `16.0:1` Dark (AAA) |
| **Secondary Text** | `#535E65` | `#A4AEB5` | `6.2:1` Light / `7.8:1` Dark (AA+/AAA) |
| **Positive Status** | `#266E49` / `#E7F4EC` | `#63C28E` / `14% alpha` | Paired with check icon + text |
| **Warning Status** | `#A26210` / `#FDF3E2` | `#ECB152` / `14% alpha` | Paired with alert icon + text |
| **Error / Critical Status** | `#B23D31` / `#FCEBE9` | `#EE7C70` / `14% alpha` | Paired with alert icon + text |
| **Info / Clinical Status** | `#245D70` / `#E6F2F6` | `#6DB8CE` / `14% alpha` | Paired with info/vet icon + text |
| **Chart Series (1–6)** | `#3D6B52`, `#C85D3B`, `#1C252C`, `#C98223`, `#28667A`, `#7B6656` | `#6AB88D`, `#EA8260`, `#CBD6DD`, `#ECB152`, `#6DB8CE`, `#B8A392` | Distinct in both themes |

---

## 3. Bilingual Typography Scale (SIL OFL 1.1)

Directly loaded from `Branding/Fonts/`:
- **Bangla Display:** `Hind Siliguri` (600, 700)
- **Bangla Body & Dense UI:** `Noto Sans Bengali` (400, 500, 600, 700)
- **English Display:** `Manrope` (600, 700)
- **English Body & UI:** `Inter` (400, 500, 600) with `tabular-nums`
- **Clinical IDs, Ear Tags, Dosages & Ledger Numerals:** `IBM Plex Mono` (400, 500, 600)

| Token | Bangla Size / Line Height | English Size / Line Height | Rules |
|---|---|---|---|
| `display` | `28px / 1.32` | `26px / 1.22` | `letter-spacing: 0` in Bangla always |
| `h1` (Page Title) | `23px / 1.38` | `21px / 1.28` | Wraps cleanly without clipping on 360px |
| `h2` (Section / Panel) | `18.5px / 1.44` | `17px / 1.35` | Bold `700` |
| `body` (Default UI) | `15px / 1.62` | `14px / 1.52` | +8% optical sizing for Bengali *matra* clarity |
| `bodySm` (Table / Meta) | `13.5px / 1.56` | `12.5px / 1.48` | Minimum table row height `48px` |
| `caption` | `12px / 1.45` | `11.5px / 1.40` | Never below `11.5px` for Bangla conjuncts |
| `monoData` | `13px / 1.40` | `13px / 1.40` | Tabular numerals; supports configurable Bangla digits (`০১২৩`) |

---

## 4. Spacing, Radii, Elevation & Breakpoints

- **Base Spacing Grid:** `4px` increments (`4, 8, 12, 16, 20, 24, 32, 40, 48px`).
- **Corner Radii:** Disciplined, non-bubbly hierarchy — `xs: 4px`, `sm: 6px`, `md: 10px` (inputs, buttons, table wrap), `lg: 14px` (panels, modals), `xl: 20px` (FAB, onboarding card), `pill: 9999px` (badges, chips).
- **Platform Sizing:**
  - **Windows Desktop (`≥ 1024px`):** `40px` button/input height, `256px` collapsible sidebar (`72px` collapsed), `60px` toolbar, optional `410px` right contextual detail panel.
  - **Android Touch (`< 1024px`):** `46–48px` minimum tap targets, `66px` 5-tab bottom navigation, `52–54px` Quick-Action FAB opening bottom sheets, zero tiny table columns (automatic card-list conversion `< 768px`).
- **Motion:** Fast micro-states `120ms ease`, layout transitions `180ms cubic-bezier(0.2,0,0,1)`, sheets/progress `260ms`. Respects reduced-motion preferences.

---

## 5. Complete Reusable Component Library (35 Components & State Matrix)

| Category | Components Included | Defined States & Accessibility Rules |
|---|---|---|
| **Buttons** | Primary (`Ink`), Olive Action, Accent (`Terracotta`), Secondary Outline, Ghost/Text, Danger, Icon Button, Mobile FAB | Default, Hover, Active/Pressed, Focus-Visible (`2.5px` olive ring), Disabled (`45%`), Loading |
| **Inputs & Forms** | Text Input, Numeric Input (`mono`), Global Search (`Ctrl+K`), Date Picker, Date-Range Selector, Dropdown Select, Multi-Select Chips, Textarea, Checkbox, Radio, Toggle Switch, File Picker Handoff (OS Native), Image Attachment | Empty, Focused (soft olive halo), Entered, Valid (positive border), Invalid (error border + text message), Disabled, Submitting |
| **Navigation** | Collapsible Desktop Sidebar, Top Application Toolbar, Android 5-Tab Bottom Nav, Tabs, Segmented Controls, Breadcrumb/Back Header, Role Switcher | Active (olive fill + bold + border), Inactive, Badge Counter, Permission-Hidden |
| **Data Display** | Sortable Desktop Data Table, Responsive Mobile Record List, KPI Summary Tile, Contextual Right Detail Drawer, Timeline View, Progress Bar, SVG Bar & Line Charts, Paper Print/Receipt Preview, QR ID Card | Populated, Filtered, Selected Row, Empty State (actionable CTA), Loading Skeleton, Error State (safe retry), Offline State |
| **Overlays & Feedback** | Confirmation Dialog (destructive double-check), Bottom Sheet (mobile forms/quick actions), Status Badges (Positive/Warning/Error/Info + **Vet-Authored** vs **Owner-Reported**), Callout Banners, Offline Airplane Banner, Tooltips, Notification Drawer, Toast Stack | Always icon + text label (never color alone); `Escape` key & backdrop close |
