# FarmFelo (ফার্মফেলো) — The Seven Core Architectural Structures

> **Architectural Model:** Seven bounded domain cores inside one offline-first Modular Monolith. Each core defines clear ownership, database tables, repositories, services, dependency rules, and verification tests—preventing circular dependencies while keeping all five product pillars unified.

---

## Core Dependency Graph (Strictly Acyclic)

```mermaid
flowchart BT
    C1["Core 1: Identity, Access & Foundation"]
    C2["Core 2: Farms, Locations & Organization"]
    C3["Core 3: Animal, Poultry & Pet Registry"]
    C4["Core 4: Operations, Production & Vet Health"]
    C5["Core 5: Inventory, Sales, Procurement & Finance"]
    C6["Core 6: Veterinary Knowledge & Offline Library"]
    C7["Core 7: Data Platform, Security, Backup & Export"]

    C2 --> C1
    C3 --> C2
    C3 --> C1
    C4 --> C3
    C4 --> C2
    C4 --> C1
    C5 --> C4
    C5 --> C3
    C5 --> C2
    C5 --> C1
    C6 --> C1
    C7 --> C1
    C7 -.->|"Read-Only Schema / Archive Port"| C2
    C7 -.->|"Read-Only Schema / Archive Port"| C3
    C7 -.->|"Read-Only Schema / Archive Port"| C4
    C7 -.->|"Read-Only Schema / Archive Port"| C5
    C7 -.->|"Optional Knowledge Bundle Port"| C6
```

---

## CORE 1 — Identity, Access & Application Foundation

- **Responsibilities:** Local user profiles, multi-role assignment, granular RBAC permissions, app lock (local PIN + optional Windows Hello / Android Biometrics), bilingual language & numeral preferences, Light/Dark/System themes, device metadata, audit trail, and schema/app versioning.
- **Honest Local Authentication Boundary:** FarmFelo is offline-first and has **no remote identity server**. Local authentication provides *device-level workspace isolation, profile switching, and casual physical-access protection (PIN + OS biometrics)*—not remote cryptographic identity verification.
  - **Authentication:** Local PIN hash (Argon2id + per-user random salt) or OS biometric confirmation via `local_auth`.
  - **Authorization:** Evaluated locally via `RbacPolicyService.can(userId, farmId, permissionKey)` against `user_roles` → `role_permissions`.
  - **Data Ownership:** All local database files belong solely to the device owner; backup portability uses an explicit backup encryption password independent of device biometrics.
- **Granular Permission Examples:**
  - `worker`: `ops.feed.create`, `ops.milk.create`, `ops.egg.create`, `ops.mortality.create`, `animal.read`; denied `finance.*`, `backup.restore`, `employee.manage`.
  - `manager`: `animal.*`, `poultry.*`, `inventory.*`, `ops.*`, `employee.assign`; denied `farm.owner.remove`, `loan.delete`.
  - `veterinarian`: `clinical.visit.*`, `clinical.diagnosis.write`, `clinical.prescription.write`, `library.review.approve` within authorized patient/client scope.
  - `pet_owner`: `pet.profile.write`, `pet.owner_note.create`; explicitly denied `clinical.vet_record.modify`.
- **Entities:** `app_settings`, `user_profiles`, `roles`, `permissions`, `user_roles`, `role_permissions`, `user_preferences`, `devices`, `notification_settings`, `audit_logs`.
- **Tests Required:** Multi-role union resolution, owner-cannot-be-deleted guard, vet-record immutability against owner edits, Argon2id PIN verification & lockout backoff.

---

## CORE 2 — Farm, Location & Organization Management

- **Responsibilities:** Multi-farm management, farm profiles/types/locations, physical hierarchy (`farms` → `farm_buildings` → `farm_sheds` → `farm_pens`), storage rooms, employees, farm memberships, task assignments, customers, and suppliers.
- **Isolation Rule:** Operational tables (`animal_registry`, `poultry_batches`, `inventory_items`, `financial_transactions`, `employees`) carry `farm_id` (nullable ONLY for standalone urban pets or independent vet clinic clients who do not belong to a farm!). Global lookups (`roles`, `permissions`, `knowledge_sources`) remain farm-agnostic to avoid duplication.
- **Entities:** `farms`, `farm_members`, `farm_locations`, `farm_buildings`, `farm_sheds`, `farm_pens`, `employees`, `employee_assignments`, `employee_attendance`, `employee_salary_payments`, `customers`, `suppliers`.
- **Tests Required:** Multi-farm query isolation, shed capacity calculation, cascading protection when deleting occupied sheds.

---

## CORE 3 — Animal, Poultry & Pet Registry

- **Three Distinct Management Models (Clean Class-Table Inheritance — No 90-Column Monster Table):**
  1. **Common Registry (`animal_registry`):** Shared portable UUIDv7, `registry_kind` (`livestock | pet`), `species_code`, display name, breed, sex, DOB/estimated age, current farm/location, current status (`active | quarantine | sold | deceased | archived`).
  2. **Livestock Extension (`livestock_details`):** 1:1 with `animal_registry` for cattle, buffalo, goats, sheep — ear tag, QR token, coat/color marks, dairy/fattening purpose, purchase cost (*poisha*), parentage links (`animal_parentage`), weight/movement/status histories.
  3. **Companion Pet Extension (`pet_details` + `pet_allergies`):** 1:1 with `animal_registry` for dogs, cats, etc. — neutered/spayed status, microchip/tag, indoor/outdoor note, multi-pet owner links (`animal_owners`), distinct allergies with `authored_by_role`.
  4. **Batch-Based Poultry (`poultry_batches`):** Separate aggregate entity (`broiler | layer | sonali | native | duck | quail | other`) — never generates 10,000 individual bird rows! Tracks starting count, reconciled current count, hatch date, shed, daily records, weight samples, egg production, and batch closure.
- **History Preservation on Transfer/Sale:** Moving an animal to another shed/farm appends to `animal_movements` (with `moved_at`, `from_pen_id`, `to_pen_id`) and updates current pointers; changing ownership ends the prior `animal_owners` row (`ended_at`) and inserts a new active owner row—historical health and clinical records stay permanently intact.
- **Entities:** `animal_registry`, `livestock_details`, `pet_details`, `pet_allergies`, `animal_identifiers`, `animal_photos`, `animal_owners`, `animal_movements`, `animal_weights`, `animal_status_history`, `animal_parentage`, `poultry_batches`, `poultry_daily_records`, `poultry_weight_samples`, `poultry_production_records`, `poultry_batch_closures`.

---

## CORE 4 — Operations, Production & Veterinary Health

- **Responsibilities:** Daily farm operations (feed, water, milk, eggs, weights, cleaning, mortality, tasks, reminders), breeding lifecycle (heat, AI/mating, pregnancy check, expected delivery, birth, offspring link), animal health (vaccinations, deworming, quarantine), **Veterinary Desk (SOAP clinical workspace)**, and **Medicine Withdrawal Period tracking**.
- **Strict 5-Layer Information Provenance Separation:**
  Every clinical/health record carries `provenance_kind` (`owner_reported | worker_observation | vet_authored | imported_reference | system_calculated`) plus `authored_by_user_id` and `authored_by_role`.
  - Owner edits may append `owner_reported` notes but **cannot overwrite** `vet_authored` diagnoses, findings, or prescriptions.
  - Imported Knowledge Library entries can be linked as reference citations only—never auto-converted into diagnoses or prescriptions.
- **Medicine Withdrawal Period Engine (`withdrawal_periods`):**
  - Captures medicine/active ingredient, target (`animal_id` OR `poultry_batch_id`), administration timestamp, professional-entered route/dose, withdrawal duration (days) & computed `clearance_at_utc`, product restriction (`milk | eggs | meat | all`), source instruction, responsible professional, and clearance status (`active | cleared | overridden_by_vet`).
  - **Active Safety Guard:** Whenever `now_utc < clearance_at_utc`, Dashboard alerts, Milk/Egg collection forms, and Live Animal/Poultry Sale screens display an explicit non-color-only withdrawal warning banner showing remaining hours/days. FarmFelo never invents dosage tables; values come strictly from the authorized professional's entry.
- **Entities:** `daily_operations`, `feed_records`, `water_records`, `milk_records`, `egg_records`, `mortality_records`, `cleaning_records`, `tasks`, `task_assignments`, `task_completions`, `reminders`, `vaccination_records`, `health_events`, `breeding_records`, `pregnancy_records`, `births`, `clinical_clients`, `clinical_patients`, `clinical_visits`, `clinical_complaints`, `clinical_observations`, `clinical_diagnoses`, `diagnostic_tests`, `diagnostic_results`, `clinical_treatments`, `prescriptions`, `prescription_items`, `medication_administrations`, `withdrawal_periods`, `follow_ups`, `medical_attachments`.

---

## CORE 5 — Inventory, Sales, Procurement & Finance

- **Responsibilities:** Auditable inventory ledger (feed, medicines, vaccines, supplies, batch expiry, reorder thresholds, feed formulas), sales & purchases (customers, suppliers, invoices, line items, partial/full payments, receivables/payables), multi-account finance (cash, bank, MFS like bKash/Nagad records, transfers, loans & repayments), cost allocation, and multi-level profitability.
- **Accounting Basis & Honest Scope:** FarmFelo implements **Operational Management Accounting with Auditable Cash & Receivable/Payable Separation** (not full double-entry statutory IFRS tax accounting—clearly disclosed in reports).
  - Invoices create receivables/payables; settling an invoice records a `payments` row linked to a single `financial_transactions` cash inflow/outflow—preventing double-counting!
  - Loans are recorded in `loans` (`transaction_type = 'loan_disbursement'` / `'loan_repayment'`) which adjust `financial_accounts` cash balance and `loans.outstanding_poisha` liability—**strictly excluded from Operating Revenue and Net Profit**.
  - Reversals append a negative/counter-entry referencing `reversal_of_id` instead of silently deleting historical rows.

### Verified Core Domain Formulas & Worked Examples

All monetary values are computed in integer **poisha** (`1 BDT = 100 poisha`) and formatted at display time.

#### 1. Poultry Population Reconciliation
$$\text{Closing Birds} = \text{Opening Birds} + \text{Additions} - \text{Mortality} - \text{Sales} - \text{Other Removals}$$
- *Constraint:* `Closing Birds >= 0` enforced in domain validator & SQL CHECK.
- *Worked Example (`BR-2026-01`):* Opening `1,200` + Additions `0` − Mortality `16` − Sales `0` − Removals `0` = **`1,184` live birds**.

#### 2. Poultry Cumulative Mortality Rate (%)
$$\text{Mortality Rate (\%)} = \left(\frac{\text{Cumulative Mortality}}{\text{Initial Placed Birds} + \text{Additions}}\right) \times 100$$
- *Worked Example (`BR-2026-01`):* `(16 / 1,200) × 100` = **`1.33%`**.

#### 3. Feed Conversion Ratio (FCR)
$$\text{FCR} = \frac{\text{Total Feed Consumed (kg)}}{\text{Total Live Weight Produced (kg)}}$$
Where $\text{Total Live Weight Produced (kg)} = \left(\text{Current Live Birds} \times \frac{\text{Avg Sample Weight (g)}}{1000}\right) + \text{Sold Bird Total Weight (kg)}$.
- *Worked Example (`BR-2026-01`, Day 28):* `1,184 birds × 1.580 kg = 1,870.72 kg` live weight. Feed consumed = `3,142 kg`. `FCR = 3,142 / 1,870.72` = **`1.68`**.

#### 4. Average Daily Gain (ADG — Livestock / Cattle)
$$\text{ADG (kg/day)} = \frac{\text{Latest Weight (kg)} - \text{Earlier Weight (kg)}}{\text{Elapsed Days}}$$
- *Worked Example (`COW-004` Badsha):* `342 kg` on `2026-08-10` → `385 kg` on `2026-11-18` (`100 days`). `ADG = (385 − 342) / 100` = **`0.43 kg/day`** (`430 g/day`).

#### 5. Layer Egg Production Rate (%)
$$\text{Hen-Day Laying Rate (\%)} = \left(\frac{\text{Eggs Collected Today}}{\text{Active Hens Today}}\right) \times 100$$
- *Worked Example (`LY-2026-02`):* `(684 / 792) × 100` = **`86.36%`**.

#### 6. Inventory Stock Balance & Moving Weighted Average Valuation
$$\text{Current Stock Qty} = \sum \text{Receipts} - \sum \text{Issues/Consumption} \pm \sum \text{Audited Adjustments}$$
$$\text{Batch Valuation (poisha)} = \sum_{b \in \text{Active Batches}} (\text{Remaining Qty}_b \times \text{Unit Cost Poisha}_b)$$
- *Worked Example (Broiler Grower Feed):* Batch 1 remaining `200 kg × ৳68/kg (6,800 poisha)` + Batch 2 remaining `220 kg × ৳69/kg (6,900 poisha)` = `1,360,000 + 1,518,000 = 2,878,000 poisha` = **`৳ 28,780.00`**.

#### 7. Poultry Batch Cost & Net Profitability
$$\text{Batch Total Cost} = \text{Chicks Cost} + \text{Allocated Feed Cost} + \text{Medicine/Vaccine Cost} + \text{Litter/Utility/Labor Allocations}$$
$$\text{Batch Net Profit} = \text{Batch Sales Revenue} - \text{Batch Total Cost}$$
- *Worked Example (`BR-2026-01`):*
  - Costs: Chicks `৳69,600` + Feed `৳2,13,656` + Med `৳16,800` + Litter/Utility `৳14,500` = **`৳3,14,556`** (`31,455,600 poisha`).
  - Revenue (Projected/Closed Sale): **`৳3,68,400`** (`36,840,000 poisha`).
  - Batch Net Profit: `36,840,000 − 31,455,600 = 5,384,400 poisha` = **`৳53,844.00`** (`14.62%` net margin).

#### 8. Farm Monthly Operating Profit vs Cash Flow vs Loan Liability
- **Operating Revenue:** Sum of `operating_income` (`৳3,42,500`).
- **Operating Expenses:** Sum of `operating_expense` (`৳2,28,900`).
- **Net Operating Profit:** `৳3,42,500 − ৳2,28,900` = **`৳1,13,600`**.
- **Bank Loan Received (`৳1,00,000`):** Increases `Cash/Bank Balance` by `+৳1,00,000` AND increases `Loan Liability` by `+৳1,00,000`; **Operating Profit impact = `৳0`**.

---

## CORE 6 — Veterinary Knowledge & Offline Reference Library

- **Responsibilities:** Credible source registry (DLS, BLRI, FAO, WOAH, WHO, local university/clinic notes), controlled 18-step ingestion & import review pipeline, local file vault (isolated PDF/text), bilingual FTS5 + synonym search (`খুরারোগ` ↔ `FMD`, `রানীক্ষেত` ↔ `Newcastle`), trust/review/superseded badges, bookmarks, and explicit optional online pack update checking.
- **Strict Governance Rule:** Reference material is **informational only**—never generates automated diagnoses or prescriptions, never scrapes paywalled sites, and always displays full source, publication date, version, review status, and jurisdiction. (Detailed in `VETERINARY_KNOWLEDGE_GOVERNANCE.md`.)

---

## CORE 7 — Data Platform, Security, Backup, Restore & Export

- **Responsibilities:** Encrypted SQLite connection management (`sqlite3mc`), OS secure key vault, `.farmfelo` portable cross-platform encrypted backup archive engine (Argon2id + AES-256-GCM + SHA-256), 13-step safe restore orchestrator with atomic swap & rollback, native Windows/Android file-picker abstraction, Bengali HarfBuzz PDF reporting engine, and CSV/XLSX export. (Detailed in `BACKUP_RESTORE_SPECIFICATION.md`, `SECURITY_THREAT_MODEL.md`, and `REPORTING_AND_EXPORT_SPECIFICATION.md`.)
