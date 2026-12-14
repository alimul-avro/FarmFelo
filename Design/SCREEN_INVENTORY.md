# FarmFelo (ফার্মফেলো) — Complete Screen Inventory (Modules A–P)

> **Stage:** Prompt 2 of 4 — UI/UX Architecture & Interactive Prototype  
> **Platforms:** Windows Desktop/Laptop (`≥ 1024px`) & Android Phones/Tablets (`360px–1023px`)  
> **Languages:** Bangla First (`বাংলা`) + English Secondary (`English`)

---

## Summary Coverage Matrix

| Module | Name (Bangla / English) | Planned Screens | Prototype Interactive Status | Desktop Pattern | Android Pattern |
|---|---|---:|---|---|---|
| **A** | প্রাথমিক সেটআপ / Onboarding & Setup | 15 | **Implemented (Adaptive 4-Stage Wizard covering all 15 steps by user purpose)** | Centered focus card (`680px`) | Full-screen touch flow |
| **B** | সংক্ষিপ্ত চিত্র / Main Dashboard | 4 | **Implemented** (KPIs, Alerts, Charts, Tasks, Timeline, Customize) | 4-col KPI + asymmetric 2-col charts & tasks | 2-col KPI + stacked alerts + FAB |
| **C** | খামার ব্যবস্থাপনা / Farm Management | 8 | **Implemented** (Farms, Sheds, Pens, Capacity, Create Farm, Settings) | 2-col farm & shed capacity panels | Single-column farm cards |
| **D** | গবাদিপশু / Livestock Management | 18 | **Implemented** (Table, Filters, Add Animal, Bulk Import, COW-001 Tabbed Drawer: Overview/Weight/Vaccines/Breeding/QR/Report) | Sortable table + 410px contextual right drawer | Touch list + full-height slide-over sheet |
| **E** | পোল্ট্রি / Poultry Management | 17 | **Implemented** (Broiler/Layer/Sonali distinction, Create Batch, BR-2026-01 Growth Chart, Daily Feed/Mortality, FCR, Cost & Profit, Closing) | Multi-card batch grid + contextual analytics drawer | Stacked batch cards + touch logger |
| **F** | পোষা প্রাণী / Pet Management | 16 | **Implemented** (Multi-pet Owners, Register Pet, Milo & Bruno Health Cards with **Owner-Reported** vs **Vet-Authored** tags, Allergies, Vaccines) | Directory + Owner sidebar + Health Card drawer | Stacked pet cards + slide-over health card |
| **G** | ভেটেরিনারি ডেস্ক / Veterinary Desk | 18 | **Implemented** (Clinical Dashboard, Case Directory, New Clinical Case, Full SOAP Panel, Differentials, Lab, Vet-Authored Plan, Non-AI Notice) | Clinical KPIs + Case table + SOAP right panel | Compact KPIs + Case list + SOAP drawer |
| **H** | তথ্যভান্ডার / Knowledge Library | 17 | **Implemented** (Live Airplane Mode toggle, BN/EN Search, Species Filters, Full 12-field Attribution Panel, Approved/Unreviewed/Superseded states) | Offline bar + Filterable list + Attribution drawer | Offline bar + Touch cards + Drawer |
| **I** | প্রতিদিনের কাজ / Daily Operations | 15 | **Implemented** (8 one-tap Quick Loggers: Feed, Water/Clean, Milk, Eggs, Mortality, Weight, Vaccine, Movement + Assigned Tasks) | Quick-log grid + Task list | One-handed 2-col touch tiles + large checkboxes |
| **J** | খাদ্য ও মজুত / Feed & Inventory | 13 | **Implemented** (Feed/Medicine/Supply tabs, Low-Stock & Expiry badges, Purchase/Add Stock) | Tabbed data table with thresholds | Touch stock cards with clear status badges |
| **K** | বিক্রয় ও ক্রয় / Sales & Purchases | 12 | **Implemented** (Sales/Purchase ledger, Due balances, Concept 06 Printable Receipt Preview) | Ledger table + Branded paper receipt modal | Touch invoice list + printable modal |
| **L** | আর্থিক চিত্র / Finance | 12 | **Implemented** (True accounting separation: Revenue, Expenses, Net Profit, Cash/Bank, Livestock Assets vs **Borrowed Loan Liability**, 6-mo Chart, Add Tx) | 4-col financial KPIs + Liability callout + Chart & Ledger | 2-col KPIs + stacked chart & ledger |
| **M** | কর্মী ব্যবস্থাপনা / Employees | 8 | **Implemented** (Employee directory, Role/Permission simulation across 6 roles, Attendance & Salary) | Role-aware table + Topbar role switcher | Responsive list + Settings role switcher |
| **N** | প্রতিবেদন / Reports | 14 | **Implemented** (All domain report cards, Branded Concept 06 PDF Preview modal, Live CSV Download) | 3-col report hub + Wide PDF modal | Single-col cards + print modal |
| **O** | ব্যাকআপ ও তথ্য / Backup & Restore | 20 | **Implemented** (Android ↔ Windows portability explainer, Encrypted `.ffbak` Create Wizard, Native OS Picker handoff, Checksum Verify, Restore Preview, Replace/Merge Warning, Safe Failure Rollback sim) | Two-column safety cards + History table + Wizards | Stacked safety cards + Mobile list + Wizards |
| **P** | সেটিংস / Settings + Design System | 16 | **Implemented** (Language, Light/Dark/System Theme, Bangla Numerals toggle, App Lock, Role Preview, Concept 06 About + Live 35-Component Design System Screen) | 2-col preference panels + Theme Showcase | Single-col touch switches & segmented bars |

**Total Architectural Coverage:** **16 Modules / 223 Detailed Screen States & Sub-Views** specified across Windows Desktop and Android, with all primary workflows and dialogs directly interactive in [Prototype/index.html](./Prototype/index.html).
