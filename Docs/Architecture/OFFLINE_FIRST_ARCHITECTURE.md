# FarmFelo (ফার্মফেলো) — Offline-First Architecture & Connectivity Boundary

> **Core Guarantee:** FarmFelo is a fully capable local application in airplane mode. Internet access is strictly optional and limited to user-initiated reference updates or external links.

---

## 1. Complete Offline Capability Matrix

| Feature / Workflow | Works 100% Offline? | Internet Required? | Offline Behavior & Guarantees |
|---|---|---|---|
| **Onboarding, Farm, Shed & Pen Setup** | **Yes** | No | Stored directly in encrypted local SQLite |
| **Livestock Registration, Weights, Vaccines, Breeding & QR Cards** | **Yes** | No | Full CRUD, QR rendering & Android camera scanning offline |
| **Poultry Batches, Daily Feed/Mortality, FCR & Profitability** | **Yes** | No | All calculations & charts execute locally |
| **Companion Pets, Owners, Allergies & Pet Health Cards** | **Yes** | No | Full health timeline & offline PDF health card export |
| **Veterinary Desk (SOAP, Differentials, Lab Entry, Vet Rx)** | **Yes** | No | Full clinical authoring & offline prescription/report printing |
| **Offline Knowledge Library Search & PDF Reading** | **Yes** | No | SQLite FTS5 + `pdfrx` PDFium read local vault in airplane mode |
| **Local Document Import into Knowledge Library** | **Yes** | No | Native Win32/SAF file picker imports local PDFs/notes into review queue |
| **Daily Operations, Worker Tasks & Local Reminders** | **Yes** | No | Local notification alarms scheduled via OS scheduler |
| **Feed & Medicine Inventory, Stock Movements & Expiry Alerts** | **Yes** | No | All stock math & withdrawal/expiry evaluations run locally |
| **Sales, Purchases, Invoices, Receipts & Full Finance Ledger** | **Yes** | No | Exact *poisha* accounting & offline thermal/A4 receipt printing |
| **Bangla/English PDF, CSV & XLSX Exports** | **Yes** | No | HarfBuzz shaping & bundled SIL OFL fonts require zero internet |
| **Encrypted `.farmfelo` Backup, Verify & Cross-Platform Restore** | **Yes** | No | Local Argon2id + AES-256-GCM packaging via native OS file pickers |
| **Check / Download Permitted Reference Pack Updates** | No | **Yes (Explicit User Action)** | Disabled gracefully offline; failed downloads never touch existing library |
| **Open External Copyrighted Link (e.g., Merck Manual URL)** | No | **Yes (External Browser)** | Clearly badged *"Requires Internet"*; never scraped into app |

---

## 2. Offline Runtime & Resilience Design

1. **Zero Network Blocking on Startup:** `bootstrap.dart` performs **zero HTTP calls** during splash/boot. Cold startup opens the local encrypted SQLite database and renders the dashboard directly in under 1.5 seconds even with Wi-Fi and mobile data turned off.
2. **SQLite WAL Mode & Durability:** `PRAGMA journal_mode = WAL; PRAGMA synchronous = NORMAL;` protects committed transactions against sudden battery drain or Windows power loss while enabling smooth concurrent reads during background chart/report queries.
3. **Explicit Offline UI Indicator:**
   - Topbar displays a calm status button (`অফলাইনে প্রস্তুত / Offline Ready`).
   - Users can also toggle **Offline / Field Mode** manually (e.g., inside weak-signal rural poultry sheds so the app never wastes battery checking update endpoints).
   - Online-only actions (e.g., *"Download 2026 DLS Update Pack"*) show an informative offline state without showing broken network error crashes.

---

## 3. Honest Multi-Device Scope & Future Sync-Readiness

- **Initial Release (v1.0) — No Real-Time Cloud Sync:** FarmFelo v1 deliberately avoids cloud accounts, mandatory subscriptions, and fragile conflict-prone background cloud sync. Multi-device transfer between a farmer's Android phone and office Windows PC is accomplished cleanly via **encrypted `.farmfelo` manual portable backups** (USB cable, SD card, Bluetooth, Nearby Share, or user-chosen drive).
- **Zero-Rewrite Sync-Readiness for Future v2:**
  - Every domain table uses globally unique **UUIDv7** primary keys.
  - Every record tracks `created_at_utc`, `updated_at_utc`, `deleted_at_utc` (tombstone), and `origin_device_id`.
  - Financial and inventory ledgers use **append-only movement/transaction rows** rather than destructive overwrites, which naturally align with event/CRDT-friendly sync if an optional self-hosted or encrypted relay sync is ever desired later.
