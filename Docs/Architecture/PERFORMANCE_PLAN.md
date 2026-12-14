# FarmFelo (ফার্মফেলো) — Performance & Modest-Device Optimization Plan

> **Target Hardware Reality in Bangladesh:** Must remain smooth, responsive (`≥ 60 fps` scrolling), and crash-free on entry-level Android phones (`3–4 GB RAM`, mid/low-tier Snapdragon/MediaTek SoCs, 32–64 GB eMMC storage) AND ordinary Windows 10/11 laptops (`8 GB RAM`, Intel i3/i5, HDD or SATA SSD).

---

## 1. Measurable Performance Budgets (Release Acceptance Targets)

| Operation | Modest Android Target | Ordinary Windows Target | Measurement Condition |
|---|---:|---:|---|
| **Cold App Start to First Interactive Dashboard** | `≤ 2.0 s` | `≤ 1.5 s` | Offline, encrypted SQLite open + initial KPI query |
| **Navigation Switch Between Primary Modules** | `≤ 120 ms` | `≤ 80 ms` | Cached shell + indexed Drift query |
| **Paginated List / Table Scroll (1,000+ rows)** | `≥ 55–60 fps` (0 jank frames > 32ms) | `60 fps` | Keyset pagination (`50 rows/page`) + `ListView.builder` |
| **Offline FTS5 Knowledge Library Search** | `≤ 150 ms` | `≤ 80 ms` | 500+ indexed bilingual documents + synonyms |
| **Global Search (`Ctrl+K`) Across All Modules** | `≤ 200 ms` | `≤ 100 ms` | Debounced `200ms` + indexed `LIMIT 25` union |
| **Dashboard Aggregation & Charts Load** | `≤ 250 ms` | `≤ 150 ms` | Pre-indexed date-range SQL `SUM`/`COUNT` queries |
| **Bengali PDF Generation (10-page report)** | `≤ 2.5 s` (non-blocking) | `≤ 1.2 s` (non-blocking) | Executed inside `Isolate.run()` |
| **Encrypted `.farmfelo` Backup (50 MB w/ photos)** | `≤ 12 s` (streaming) | `≤ 5 s` (streaming) | Chunked 1 MiB AES-256-GCM; peak RAM delta `≤ 64 MiB` |
| **Peak Steady-State Memory Usage** | `≤ 180 MB` | `≤ 260 MB` | Under Synthetic Dataset #5 (Large Clinic/Farm) |

---

## 2. Core Engineering Optimization Strategies

1. **Composite Database Indexing:** Every filtered/sorted query uses an explicit composite index defined in `ENTITY_DATA_DICTIONARY.md` (e.g., `idx_anim_farm_sp(farm_id, species_code, status)`, `idx_ftx_farm_date(farm_id, txn_date DESC, transaction_type)`, `idx_wp_active(clearance_status, clearance_at_utc)`). Stage 4 runs `EXPLAIN QUERY PLAN` tests verifying zero unintended full table scans (`SCAN TABLE`) on tables exceeding 500 rows.
2. **Pagination & Virtual Scrolling:** Never `SELECT *` unbounded lists into RAM! Desktop tables and Android lists load pages of `50` records using keyset pagination (`WHERE (created_at_utc, id) < (?, ?) LIMIT 50`) paired with `ListView.builder` / `SliverList`.
3. **Attachment Compression & Two-Tier Thumbnails:**
   - On animal/clinical photo capture, an Isolate resizes originals to max `1600px` long edge (JPEG/WebP quality `82%`, typically `120–250 KB` instead of 8 MB raw phone camera files) AND generates a crisp `240px` thumbnail (`~12 KB`) for fast list scrolling.
   - Images use `ResizeImage` / bounded Flutter `ImageCache` (`maximumSizeBytes = 50 MB` on Android) to prevent OOM crashes on 3 GB RAM phones.
4. **Strict Background Isolate Offloading:** Argon2id key derivation, AES-256-GCM chunk encryption/decryption, ZIP archiving, image compression, Bengali PDF shaping/rendering, XLSX building, and PDF text extraction for Knowledge Library ALL run in background Dart `Isolate`s—the main UI isolate stays dedicated to 60 fps touch & animations.
5. **SQLite Maintenance & WAL Hygiene:**
   - Run `PRAGMA optimize;` on clean app close / weekly idle check.
   - Trigger passive WAL checkpoint (`PRAGMA wal_checkpoint(TRUNCATE);`) before backups and when WAL exceeds `8 MB`.
   - Provide a user-triggered **"স্টোরেজ অপ্টিমাইজ / Optimize Database (`VACUUM`)"** action inside Settings → Storage Management.
6. **Chart Downsampling:** For 1+ year financial or milk production ranges, aggregate SQL queries directly by week/month (`GROUP BY strftime('%Y-%m', txn_date)`) so `fl_chart` renders at most `12–31` clean points rather than 1,000 raw daily vertices.

---

## 3. Five Mandatory Synthetic Benchmark Datasets (Stage 4 QA Fixtures)

Stage 4 includes a deterministic Dart seed generator (`tool/synthetic_bench_seeder.dart` — test-only!) validating performance across **five realistic Bangladesh scales**:

| # | Synthetic Profile | Scale & Record Counts | Primary Stress Focus |
|---|---|---|---|
| **1** | **Smallholder Rural Farm** | 1 farm, 6 cattle/goats, 1 backyard poultry flock, 200 daily logs, 150 transactions | Fast Android entry-level cold start & low storage footprint |
| **2** | **Medium Mixed Farm** | 2 farms, 45 livestock, 4 active poultry batches, 3 pets, 3,500 daily logs, 2,500 transactions | Multi-farm switching & mixed dashboard aggregation |
| **3** | **Large Commercial Dairy & Fattening Farm** | 3 farms, **600 individual cattle/goats**, 12,000 weight/milk logs, 15,000 financial transactions, 400 photos | Paginated tables, photo thumbnail memory ceiling, financial P&L speed |
| **4** | **Commercial Poultry Operation** | 2 farms, **25 historical + active batches (50,000+ birds total)**, 1,500 daily batch records, 4,000 feed movements | FCR/reconciliation speed, batch profitability reports, XLSX export |
| **5** | **Busy Veterinary Clinic** | **2,500 pet/farm patients, 10,000 clinical SOAP visits**, 25,000 prescriptions/vaccines, **500 offline knowledge documents (200 MB PDFs)** | FTS5 bilingual search latency, `pdfrx` rendering, large `.farmfelo` backup/restore streaming |
