# FarmFelo (ফার্মফেলো) — Reporting, Bengali PDF & Data Export Specification

> **Core Requirement:** Every report must look like an authentic **Concept 06 (Matra Seal / Ink & Harvest)** document and render **100% accurate Unicode Bengali** (`ফার্মফেলো`, `খুরারোগ`, `স্বাস্থ্য`, `৳ ১,৪৮,৫০০`) offline on both Windows and Android.

---

## 1. Common Reporting Engine Architecture (`lib/core/export/`)

All 12 report types share a single pipeline—no duplicated PDF/CSV layout code inside UI screens:

```mermaid
flowchart LR
    UI["Report Request (Type + DateRange + FarmId + Locale + Format)"]
    Data["ReportDataAssembler (Reads Repositories -> Pure Immutable DTO)"]
    Iso["Isolate.run() Background Worker (Never blocks UI!)"]
    PDF["BanglaPdfRenderer (bangla_pdf_fixer v3 + HarfBuzz + OFL Fonts)"]
    XLS["XlsxExporter (excel_plus Multi-Sheet)"]
    CSV["CsvExporter (UTF-8 with BOM \\uFEFF)"]
    Out["Preview (pdfrx / printing) OR Native Save Dialog (Win32 / Android SAF)"]

    UI --> Data --> Iso
    Iso --> PDF --> Out
    Iso --> XLS --> Out
    Iso --> CSV --> Out
```

---

## 2. Solving Bengali OpenType PDF Shaping Honestly (Zero Broken Conjuncts)

### Why Raw `package:pdf` Fails Bengali
Standard Dart `package:pdf` maps Unicode codepoints sequentially without Indic `GSUB`/`GPOS` OpenType layout tables—causing broken *reph* (`র্ম` detached behind `ম`), misordered pre-base *e-kar*/*i-kar* (`ে`, `ি`), and split *o-kar* (`ো`).

### Selected Architecture: **`bangla_pdf_fixer` v3+ (HarfBuzz `pdf_text_shaper`) + `pdf` + `printing`**
1. **Genuine HarfBuzz Shaping:** Uses native HarfBuzz OpenType layout shaping across **Windows (`x64`)** and **Android (`arm64`/`v7a`)** with our Dart `3.14.0` toolchain (`bangla_pdf_fixer` v3 requires Dart `^3.13`).
2. **Exact Bundled SIL OFL 1.1 Fonts Embedded:**
   - Bangla Headings & Brand Title: `assets/fonts/HindSiliguri-Bold.ttf` & `HindSiliguri-SemiBold.ttf`
   - Bangla Body & Tables: `assets/fonts/NotoSansBengali-Regular.ttf` & `NotoSansBengali-SemiBold.ttf` *(note: extract static instances from variable TTFs using `fontTools` if needed by PDF subsetter, keeping SIL OFL 1.1 attribution intact!)*
   - English Display & Body: `Manrope-Bold.ttf`, `Inter-Regular.ttf`, `IBM Plex Mono` for codes/aligned amounts.
3. **Concept 06 Header Vector Embedding:** Embed the frozen outlined SVG (`Branding/Concepts/Concept-06/svg/lockup-bilingual-horizontal-light.svg` — already pure `<path>` vectors with zero external font dependency!) cleanly in the top-left header of every PDF template!
4. **Selectable Unicode Text:** Output PDFs preserve real selectable, searchable Unicode text—never flat blurry screenshots!
5. **Phase 1 Spike Gate & Contingency:** In Stage 4 Phase 1, run an automated golden visual test rendering `ফার্মফেলো — খুরারোগ, স্বাস্থ্য, চিকিৎসা, প্রতিবেদন, ৳ ১,৪৮,৫০০.৫০` to PDF and rasterizing it via `pdfrx` on both Windows and Android. If any platform-specific FFI edge case arises on older Android 7 devices, our clean `PdfBackendPort` abstraction allows plugging in a native Android `PdfDocument`/Canvas HarfBuzz fallback without changing a single report template DTO.

---

## 3. Reusable Concept 06 Report Templates

| Template | Scope | Formats | Key Domain Rules Included |
|---|---|---|---|
| **Animal Profile & Health Report** | Individual cow/goat/buffalo/sheep | PDF, CSV | Ear tag, QR code, weight trend table, vaccines, breeding, active withdrawal alert |
| **Poultry Batch Performance & P&L** | Broiler, Layer, Sonali batch | PDF, XLSX, CSV | Population reconciliation, mortality %, FCR, egg rate, itemized cost breakdown, net profit |
| **Digital Pet Health Card** | Companion dog/cat | PDF | Owner details, allergy alert box, **Owner-Reported vs Vet-Authored** tags, vaccine due dates |
| **Veterinary Consultation Report** | Clinical visit (`SOAP`) | PDF | Clinic header, Vet BVC Reg #, S/O/A/P blocks, lab summary, follow-up date, clinical footer |
| **Printable Sales Invoice / Receipt** | Customer sale or purchase | PDF (A4 & 80mm thermal option) | Concept 06 mono/color header, itemized BDT totals, paid vs due balance |
| **Financial P&L & Cash Flow** | Date range / Monthly | PDF, XLSX, CSV | Operating Revenue, Expenses, Net Profit, Cash/Bank/MFS, **separate Loan Liability section**, management-accounting disclosure |
| **Inventory & Expiry Audit** | Farm stock & batches | PDF, XLSX, CSV | Units, reorder thresholds, low-stock flags, batch expiry dates, weighted valuation |
| **Production & Employee Summaries** | Milk/Egg logs & Staff payroll | PDF, XLSX, CSV | Daily/monthly totals, attendance & salary disbursement logs |

---

## 4. CSV & XLSX Export Engineering Rules
- **Bangla Excel Compatibility (CSV):** Always prepend UTF-8 Byte Order Mark (`\uFEFF`) to every `.csv` file so double-clicking in Microsoft Excel on Windows displays Bangla (`রহমান ডেইরি`, `লক্ষ্মী`) cleanly instead of mojibake (`à¦°à¦¹à¦®à¦¾à¦¨`).
- **Numeric Cells in XLSX:** Store monetary and weight columns in `.xlsx` as **true numeric values** (`148500.50`, not formatted text strings) with Excel number formats (`#,##0.00`) so accountants can immediately run `=SUM()` formulas!
- **Background Execution & Errors:** Reports exceeding 200 rows execute in `Isolate.run()` with a cancelable progress indicator; disk-full or permission-denied write errors surface clean localized recovery dialogs without losing screen state.

---

## 5. Mandatory Visual PDF Verification Checklist (Stage 4 Phase 7)
Every PDF template must be visually rendered via `pdfrx` and verified for:
1. Complex Bengali conjuncts (`ফার্মফেলো`, `স্বাস্থ্য`, `চিকিৎসা`, `উৎপাদন`, `দায়িত্বশীল`, `প্রতিবেদন`).
2. Mixed Bangla + English inline lines (`খুরারোগ (FMD) বুস্টার — COW-001`).
3. Multi-page tables with repeating headers and clean page breaks (no sliced rows across pages).
4. Long Bengali paragraphs with proper `1.55` line height and zero margin clipping.
5. BDT currency (`৳ ১,৪৮,৫০০.৫০`) and toggleable Bangla vs English numerals.
6. Future RTL readiness (clean text-direction parameter plumbed into `PdfTheme`).
