# FarmFelo (ফার্মফেলো) — Entity-Relationship (ER) Diagrams

> **Notation:** Standard Mermaid `erDiagram` cardinality — `||--||` (1:1), `||--o{` (1:N), `}o--o{` (M:N resolved via explicit junction tables). Divided into 5 readable domain sheets so every relationship is clear at a glance.

---

## Sheet 1 — Core 1 & Core 2: Identity, Access, Farms & Organization

```mermaid
erDiagram
    user_profiles ||--o{ user_roles : "assigned (M:N via)"
    roles ||--o{ user_roles : "grants"
    roles ||--o{ role_permissions : "contains (M:N via)"
    permissions ||--o{ role_permissions : "defines"
    user_profiles ||--|| user_preferences : "configures"
    user_profiles ||--o{ notification_settings : "customizes"
    user_profiles ||--o{ audit_logs : "authors"

    farms ||--o{ farm_members : "has members (M:N via)"
    user_profiles ||--o{ farm_members : "belongs to"
    farms ||--o{ farm_locations : "located at"
    farms ||--o{ farm_buildings : "contains"
    farm_buildings ||--o{ farm_sheds : "houses"
    farm_sheds ||--o{ farm_pens : "subdivided into"
    farms ||--o{ employees : "employs"
    employees ||--o{ employee_assignments : "assigned to"
    employees ||--o{ employee_attendance : "logs"
    employees ||--o{ employee_salary_payments : "paid via"
    farms ||--o{ customers : "sells to"
    farms ||--o{ suppliers : "buys from"
```

- **Key Relationships:**
  - `user_profiles ↔ roles` (**M:N** via `user_roles`, scoped optionally by `farm_id` so one user can be `owner` of Farm A and `veterinarian` on Farm B).
  - `farms → farm_buildings → farm_sheds → farm_pens` (**1:N** spatial tree preserving exact capacity and occupancy).

---

## Sheet 2 — Core 3: Animal, Poultry & Pet Registry

```mermaid
erDiagram
    farms ||--o{ animal_registry : "houses (nullable for urban pets)"
    farm_pens ||--o{ animal_registry : "currently holds"
    animal_registry ||--o| livestock_details : "1:1 if livestock"
    animal_registry ||--o| pet_details : "1:1 if pet"
    animal_registry ||--o{ pet_allergies : "has allergies"
    animal_registry ||--o{ animal_identifiers : "ear tags / QR / chip"
    animal_registry ||--o{ animal_photos : "photos"
    animal_registry ||--o{ animal_owners : "ownership history"
    clinical_clients ||--o{ animal_owners : "owns multiple pets/animals"
    animal_registry ||--o{ animal_movements : "shed/farm transfer history"
    animal_registry ||--o{ animal_weights : "weight timeline"
    animal_registry ||--o{ animal_status_history : "status & quarantine log"
    animal_registry ||--o{ animal_parentage : "sire / dam lineage"

    farms ||--o{ poultry_batches : "manages flocks"
    farm_sheds ||--o{ poultry_batches : "housed in"
    suppliers ||--o{ poultry_batches : "chick source"
    poultry_batches ||--o{ poultry_daily_records : "daily feed/mortality/count"
    poultry_batches ||--o{ poultry_weight_samples : "weekly weight samples"
    poultry_batches ||--o{ poultry_production_records : "egg / bird output"
    poultry_batches ||--o| poultry_batch_closures : "final P&L & close"
```

---

## Sheet 3 — Core 4: Operations, Breeding & Veterinary Desk

```mermaid
erDiagram
    farms ||--o{ daily_operations : "logs"
    animal_registry ||--o{ milk_records : "produces milk"
    poultry_batches ||--o{ egg_records : "produces eggs"
    poultry_batches ||--o{ feed_records : "consumes feed"
    animal_registry ||--o{ feed_records : "consumes feed"
    farms ||--o{ water_records : "tracks water"
    farms ||--o{ cleaning_records : "biosecurity logs"
    farms ||--o{ mortality_records : "loss records"
    farms ||--o{ tasks : "schedules"
    tasks ||--o{ task_assignments : "assigned"
    tasks ||--o{ task_completions : "completed"

    animal_registry ||--o{ breeding_records : "heat / AI / mating"
    breeding_records ||--o| pregnancy_records : "pregnancy check"
    pregnancy_records ||--o{ births : "calving / kidding"

    clinical_clients ||--o{ clinical_patients : "brings"
    animal_registry ||--o| clinical_patients : "linked registry ID"
    clinical_patients ||--o{ clinical_visits : "attends SOAP visits"
    clinical_visits ||--o{ clinical_complaints : "S: owner-reported"
    clinical_visits ||--o{ clinical_observations : "O: vet findings"
    clinical_visits ||--o{ clinical_diagnoses : "A: differential & confirmed"
    clinical_visits ||--o{ diagnostic_tests : "orders lab tests"
    diagnostic_tests ||--o{ diagnostic_results : "records results"
    clinical_visits ||--o{ clinical_treatments : "P: vet treatment"
    clinical_visits ||--o{ prescriptions : "issues Rx"
    prescriptions ||--o{ prescription_items : "line entries"
    clinical_visits ||--o{ follow_ups : "schedules follow-up"
    animal_registry ||--o{ vaccination_records : "immunizations"
    poultry_batches ||--o{ vaccination_records : "flock vaccines"
    animal_registry ||--o{ medication_administrations : "administered meds"
    medication_administrations ||--o| withdrawal_periods : "triggers milk/egg/meat hold"
```

---

## Sheet 4 — Core 5: Inventory, Sales, Procurement & Finance

```mermaid
erDiagram
    inventory_categories ||--o{ inventory_items : "classifies"
    farms ||--o{ inventory_items : "tracks stock"
    inventory_items ||--o{ inventory_batches : "lot & expiry"
    inventory_batches ||--o{ stock_movements : "auditable in/out"
    inventory_items ||--o{ stock_adjustments : "audited variance"
    farms ||--o{ feed_formulas : "mix recipes"
    feed_formulas ||--o{ feed_formula_items : "ingredients"
    inventory_items ||--o{ feed_formula_items : "uses"

    customers ||--o{ sales : "buys"
    sales ||--o{ sale_items : "contains"
    suppliers ||--o{ purchases : "supplies"
    purchases ||--o{ purchase_items : "contains"
    sales ||--o| invoices : "billed by"
    purchases ||--o| invoices : "billed by"
    invoices ||--o{ invoice_items : "lines"
    invoices ||--o{ payments : "settled by"

    financial_accounts ||--o{ financial_transactions : "cash/bank/MFS ledger"
    payments ||--o| financial_transactions : "1:1 cash posting (no double count)"
    expense_categories ||--o{ financial_transactions : "categorizes"
    income_categories ||--o{ financial_transactions : "categorizes"
    farms ||--o{ loans : "tracks liabilities separately"
    loans ||--o{ loan_repayments : "repaid via"
    financial_transactions ||--o{ cost_allocations : "allocates to farm/animal/batch"
```

---

## Sheet 5 — Core 6 & Core 7: Knowledge Library, Backups & Attachments

```mermaid
erDiagram
    knowledge_sources ||--o{ knowledge_documents : "publishes"
    knowledge_documents ||--o{ knowledge_versions : "versioned editions"
    knowledge_versions ||--o{ knowledge_files : "local PDF/text vault"
    knowledge_versions ||--o{ knowledge_reviews : "review & approval log"
    knowledge_documents ||--o{ knowledge_document_tags : "tagged (M:N)"
    knowledge_tags ||--o{ knowledge_document_tags : "labels"
    knowledge_documents ||--o{ knowledge_relations : "related refs"
    knowledge_documents ||--o{ knowledge_bookmarks : "user favorites"
    knowledge_sources ||--o{ knowledge_downloads : "update transfer logs"

    backup_history ||--|| backup_manifests : "describes archive"
    backup_history ||--o{ restore_history : "restored into"
    user_profiles ||--o{ export_jobs : "generates PDF/CSV/XLSX"
    user_profiles ||--o{ import_jobs : "bulk imports"
    farms ||--o{ file_attachments : "polymorphic media store"
```
