# FarmFelo (ফার্মফেলো) — Navigation Architecture & End-to-End User Flows

> **Stage:** Prompt 2 of 4 — Information Architecture & UX Journeys  
> **Live Interactive Flow Walkthrough:** Open [Prototype/index.html](./Prototype/index.html) → click **৮টি মূল ব্যবহারপ্রবাহ / 8 Guided UX Flows** in the Dashboard header.

---

## 1. Unified Cross-Platform Navigation Map

### 1.1 Windows Desktop Primary Navigation (15 Grouped Destinations + Design System)

```mermaid
flowchart LR
    Top["Windows Shell: Collapsible Sidebar + Top Toolbar (Farm Selector, Ctrl+K Search, Offline Indicator, Role, BN/EN, Theme, Alerts)"]
    Top --> G1["Core: Dashboard • Farms • Daily Operations"]
    Top --> G2["Animals & Care: Livestock • Poultry • Pets"]
    Top --> G3["Clinical & Reference: Veterinary Desk • Knowledge Library"]
    Top --> G4["Farm Business: Feed & Inventory • Sales & Purchases • Finance • Employees • Reports"]
    Top --> G5["System & Data: Backup & Data Management • Settings"]
    G2 --> DP["Contextual Right Detail Drawer (No stacked modals!)"]
    G3 --> DP
```

### 1.2 Android Navigation Structure (5 Primary Bottom Tabs + One-Hand FAB)

```mermaid
flowchart TD
    Nav["Android 5-Tab Bottom Navigation + Quick-Add FAB Bottom Sheet"]
    Nav --> T1["1. Home (হোম) — Compact Dashboard & Alerts"]
    Nav --> T2["2. Animals (প্রাণী) — Livestock + Quick Switch to Poultry & Pets"]
    Nav --> T3["3. Operations (কাজ) — One-Hand Daily Loggers & Assigned Tasks"]
    Nav --> T4["4. Health (স্বাস্থ্য) — Veterinary Desk & Offline Knowledge Library"]
    Nav --> T5["5. More (আরও) — Poultry, Pets, Farms, Inventory, Sales, Finance, Employees, Reports, Backup, Settings"]
```

### 1.3 Role-Based Permission-Aware Navigation Matrix

| Role | Visible Primary Areas | Intentionally Hidden / Restricted |
|---|---|---|
| **Farm Owner (`খামার মালিক`)** | All 15 destinations | None (full authority) |
| **Farm Manager (`খামার ম্যানেজার`)** | Operations, Farms, Livestock, Poultry, Pets, Vet, Inventory, Sales, Employees, Reports, Library, Backup | Owner-level Finance P&L / Loan controls |
| **Farm Worker (`খামার কর্মী`)** | Home, Daily Operations, Livestock/Poultry view, Inventory stock checks, Library | Finance, Sales, Employees, Backup/Restore, Admin Settings |
| **Pet Owner (`পোষা প্রাণীর মালিক`)** | Home, Companion Pets & Health Cards, Knowledge Library, Backup, Settings | Farms, Livestock, Poultry, Commercial Sales/Finance/Employees |
| **Veterinary Doctor (`ভেটেরিনারি চিকিৎসক`)** | Home, Veterinary Desk (SOAP/Cases/Rx), Authorized Patients (Pets & Livestock), Knowledge Library, Clinical Reports, Backup, Settings | Farm payroll, feed purchasing, general business accounting |
| **Read-Only Viewer** | View-only Dashboards, Animals, Reports, Knowledge Library | All create/edit/delete/restore mutations |

---

## 2. Eight End-to-End User Journey Diagrams

### Flow 1 — Farmer Creates and Manages a Cow
```mermaid
flowchart LR
    A["1. Open FarmFelo"] --> B["2. Select বাংলা"]
    B --> C["3. Create Farm (Savar)"]
    C --> D["4. Open Livestock"]
    D --> E["5. Register Cow + Ear Tag"]
    E --> F["6. Record Weight (438 kg)"]
    F --> G["7. Record FMD Vaccine + Reminder"]
    G --> H["8. Open COW-001 Profile & Complete History + QR"]
```

### Flow 2 — Poultry Broiler Batch Management
```mermaid
flowchart LR
    A["1. Open Poultry"] --> B["2. Create Broiler Batch (BR-2026-01)"]
    B --> C["3. Starting Count (1,200 birds)"]
    C --> D["4. Daily Feed & Mortality Log"]
    D --> E["5. Weekly Weight Samples & Growth Chart"]
    E --> F["6. Review FCR (1.68) & Cost Breakdown"]
    F --> G["7. Batch Profitability -> Close Batch & Report"]
```

### Flow 3 — Pet Owner Multi-Pet Care
```mermaid
flowchart LR
    A["1. Register Owner (Tanvir Ahmed)"] --> B["2. Add Cat (Milo) & Dog (Bruno)"]
    B --> C["3. Record Vet Vaccination (Vet Badge)"]
    C --> D["4. Record Allergy (Owner-Reported Badge)"]
    D --> E["5. Log Vet Visit & Schedule Follow-Up"]
    E --> F["6. View / Export Pet Health Card PDF"]
```

### Flow 4 — Veterinary Clinical Workflow (Non-AI, Vet-Authored)
```mermaid
flowchart LR
    A["1. Open Veterinary Desk"] --> B["2. Search Patient (Milo / COW-001)"]
    B --> C["3. Create Clinical Case (VC-2026-019)"]
    C --> D["4. Record Owner Complaint (S) + Clinical Findings (O)"]
    D --> E["5. Differentials + Lab Result + Confirmed Diagnosis (A)"]
    E --> F["6. Vet-Authored Plan (P) + Follow-Up Date"]
    F --> G["7. Generate Printable Consultation Report"]
```

### Flow 5 — Offline Veterinary Knowledge Search
```mermaid
flowchart LR
    A["1. Open Knowledge Library (Airplane Mode ON)"] --> B["2. Search in বাংলা or English (খুরারোগ / FMD)"]
    B --> C["3. Filter by Species & Topic"]
    C --> D["4. Inspect Review Badge (Approved vs Unreviewed vs Superseded)"]
    D --> E["5. Read Offline Summary + Full Source Attribution"]
    E --> F["6. View Related Local References Without Internet"]
```

### Flow 6 — Cross-Platform Encrypted Backup & Safe Recovery (Android ↔ Windows)
```mermaid
flowchart LR
    A["1. Open Data & Backup"] --> B["2. Create Encrypted Backup (.ffbak)"]
    B --> C["3. Native OS Picker (Windows Dialog / Android SAF)"]
    C --> D["4. Set Encryption Password (Lost-Password Warning)"]
    D --> E["5. SHA-256 Checksum Verified & Logged"]
    E --> F["6. Transfer .ffbak to Other Platform"]
    F --> G["7. Choose File -> Password -> Restore Preview"]
    G --> H["8. Replace vs Merge Confirmation -> Atomic Rollback Safety"]
```

### Flow 7 — Daily Farm Worker Operations on Android
```mermaid
flowchart LR
    A["1. Open Android (Worker Role)"] --> B["2. View Today's Assigned Tasks"]
    B --> C["3. One-Tap Log Feed / Milk / Eggs / Mortality"]
    C --> D["4. Check Off Completed Tasks"]
    D --> E["5. Instant Local Save Confirmation Toast"]
```

### Flow 8 — True-Accounting Financial Overview
```mermaid
flowchart LR
    A["1. Open Finance"] --> B["2. Review Operating Revenue vs Expenses & Net Profit"]
    B --> C["3. Verify Loans Tracked Strictly as Liabilities (Never Income)"]
    C --> D["4. Add Expense / Income Entry"]
    D --> E["5. Inspect Poultry Batch & Inventory Cost Drivers"]
    E --> F["6. Preview / Export Monthly Financial Report"]
```
