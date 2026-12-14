# FarmFelo (ফার্মফেলো) — Veterinary Knowledge Governance & Offline Library Architecture

> **Core Clinical Rule:** FarmFelo's Knowledge Library is an **attributed offline clinical reference system**, never an automated diagnostic or prescribing engine. Every document's source, publication date, version, jurisdiction, and review status must remain unmistakably visible.

---

## 1. Credible Source Strategy & Legal/Licensing Boundaries

Official Bangladesh veterinary guidance takes primary priority, complemented by open international authorities and user-imported local documents:

| Priority Tier | Source Organization | Known Publication Areas | Access & Licensing Strategy |
|---|---|---|---|
| **Tier 1: Official Bangladesh (`official_bd`)** | **Department of Livestock Services (DLS)** (`dls.gov.bd`) & **Bangladesh Livestock Research Institute (BLRI)** (`blri.gov.bd`) | Standard Treatment Guidelines (STG) for Large Animals & Poultry; Veterinary Antimicrobial Stewardship Guidelines (BN & EN); Lumpy Skin Disease (LSD) & FMD Clinical Management Guidelines; Food Safety Manuals; BLRI vaccine & husbandry bulletins | Public government extension documents. Download/import only via explicit user-triggered manifest/URL import with full government attribution; verify copyright/distribution notices before bundling any core pack. |
| **Tier 2: International Official (`international_official`)** | **FAO** (Food & Agriculture Organization), **WOAH** (World Organisation for Animal Health — *Terrestrial Manual*), **WHO** (Rabies / One Health) | Transboundary disease control (FMD, Avian Influenza, PPR), antimicrobial resistance (AMR), One Health rabies immunization protocols | Many FAO/WHO/WOAH manuals publish under CC BY-NC-SA / CC BY-SA / Open Access licenses. Verify exact license per document and store verbatim attribution in `knowledge_documents.attribution_text`. |
| **Tier 3: Peer-Reviewed & Academic (`peer_reviewed`)** | Recognized veterinary universities (e.g., BAU Mymensingh, CVASU Chattogram) & Open-Access journals (CC-BY) | Bangladesh-specific breed health, local epidemiology & clinical case studies | Permitted open-access PDFs only (never bypass paywalls or institutional logins). |
| **Tier 4: Copyrighted Reference (`external_link_only`)** | **Merck Veterinary Manual**, commercial textbooks, subscription journals | Deep clinical pathology, differential matrices, pharmacology | **STRICTLY DO NOT SCRAPE OR BUNDLE.** Store only curated citation metadata + external link (`doc_type = 'external_link_only'`) opening in the user's browser when online, or allow the clinician to import a legally licensed personal PDF copy locally (`unreviewed` until verified by user). |
| **Tier 5: Local Clinic Notes (`local_clinic`)** | User/Clinic-authored SOPs & imported PDFs | Clinic hygiene checklists, farm biosecurity protocols | Explicitly badged **"Local Unreviewed Import"** or **"Reviewed Local Note"** — visually distinct from official published guidelines. |

---

## 2. Controlled 18-Step Knowledge Ingestion Pipeline

FarmFelo NEVER scrapes arbitrary web pages. Permitted reference packs or user-chosen local PDFs pass through a deterministic 18-stage local pipeline:

1. **Source Registration:** Match or register publisher in `knowledge_sources` with `source_tier`, `license_type`, and `jurisdiction`.
2. **Acquisition / Import:** Explicit user action — either download a signed manifest pack via `dio` (HTTPS only, user-confirmed) OR select a local `.pdf`/`.txt`/`.md` via native Win32/SAF picker.
3. **Safety Quarantine & MIME Validation:** Verify magic bytes (`%PDF-`, valid UTF-8 text); reject executables, HTML with scripts, macros, or oversized archives (`> 50 MB` warning).
4. **Metadata Extraction:** Parse PDF Info/XMP metadata or pack manifest (`title_bn`, `title_en`, `author_text`, `published_date`, `page_count`).
5. **Document Type Detection:** Classify as `guideline | manual | bulletin | fact_sheet | local_note | external_link_only`.
6. **Text Extraction:** Extract selectable Unicode text page-by-page locally (via PDFium/`pdfrx` text extractor in background Isolate) storing page offsets for `page_references`.
7. **OCR Support (Permitted Scanned Docs):** For image-only scanned Bangladesh circulars (where text extraction yields `< 50 chars/page`), flag `needs_ocr = true`; support optional sidecar text import or user summary annotation without forcing heavy cloud OCR dependencies.
8. **Language Identification:** Detect `bn`, `en`, or `bilingual` by Unicode Bengali block ratio (`U+0980–U+09FF`).
9. **Species Classification:** Tag applicable species (`cattle`, `buffalo`, `goat`, `sheep`, `poultry`, `dog`, `cat`, `multi_species`).
10. **Clinical Topic Classification:** Assign taxonomy (`infectious_disease`, `biosecurity`, `vaccination`, `nutrition`, `antimicrobial_stewardship`, `parasitology`, `reproduction`, `zoonoses`).
11. **Publication Date Extraction:** Normalize `published_date` (`YYYY-MM-DD`); flag missing dates explicitly as *"Date Unknown"*.
12. **Version Identification:** Extract `version_label` (e.g., `v2.4`, `2025 Edition`).
13. **Duplicate Detection:** Compute `content_sha256` over normalized file bytes and check `idx_kver_sha` to prevent duplicate copies.
14. **Content Validation:** Verify non-empty attribution, license status, and valid UTF-8 Bengali Unicode (reject legacy Bijoy/ASCII garbled encodings with user warning).
15. **Review Queue & Approval:** User-imported documents enter `review_status = 'unreviewed'` with a prominent amber warning banner (*"অপর্যালোচিত আমদানি — অনুমোদিত ব্যবস্থাপত্র নয়"*). Only a user with `library.review.approve` permission (e.g., Veterinarian) can transition it to `approved`, writing an immutable `knowledge_reviews` row.
16. **Local Vault Storage:** Store file in app-private `knowledge/<doc_uuid>/<ver_uuid>.pdf` (logical relative path only) and record `sha256`.
17. **FTS5 Bilingual Indexing:** Insert title, species, topic, synonyms (from `knowledge_synonyms`), summary, and extracted body text into `knowledge_search_fts` inside a single SQLite transaction.
18. **Update & Superseding Management:** When a newer version of an existing document is approved, mark the older `knowledge_versions.review_status = 'superseded'`, set `superseded_by_version_id`, retain the old edition read-only for historical audit citations, and surface a clear red *"Superseded Material"* banner on the older version.

---

## 3. Trust Model & Visual Distinction Rules (Non-Negotiable)

| Trust State | Data Flag | UI Treatment & Clinical Guardrail |
|---|---|---|
| **Reviewed & Approved Official** | `source_tier IN ('official_bd','international_official')` & `review_status = 'approved'` | Green shield badge + full org/date/version/jurisdiction card |
| **Imported — Unreviewed** | `review_status = 'unreviewed'` | Amber alert banner: explicitly warns *"Not clinically reviewed — never treat as an approved prescription or directive"* |
| **Superseded Edition** | `review_status = 'superseded'` | Red/muted banner linking directly to newer version; demoted in search ranking |
| **External Link Only** | `doc_type = 'external_link_only'` | Info badge *"Requires Internet — External Source"*; never implies local offline copy |

---

## 4. Bilingual Offline Search Architecture (SQLite FTS5)

- **Tokenizer:** `tokenize='unicode61 remove_diacritics 0'` — critical for Bengali! Default `remove_diacritics 1` strips Indic combining marks (*kar*, *chandrabindu*, *hasanta*), corrupting Bangla searches. Setting `remove_diacritics 0` preserves exact Bengali word matching.
- **Query Expansion Pipeline:**
  1. Normalize Bengali Unicode to NFC (`য`+`়` → `য়`, consistent `০-৯` handling).
  2. Look up user query in `knowledge_synonyms` (e.g., typing `খুরারোগ` automatically expands FTS5 query to `("খুরারোগ" OR "FMD" OR "Foot-and-Mouth" OR "Aphthovirus")`; typing `রানীক্ষেত` expands to `("রানীক্ষেত" OR "Newcastle" OR "NDV")`).
  3. Rank results with `bm25(knowledge_search_fts, 10.0, 10.0, 4.0, 4.0, 6.0, 3.0, 1.0)` (weighting titles & synonyms highest), applying a penalty multiplier to `superseded` editions and filtering by optional species/topic chips.

---

## 5. Safe Optional Update Behavior
- User explicitly clicks **"হালনাগাদ যাচাই করুন / Check Updates"** while online.
- Downloads a small signed JSON pack index, displays a diff preview (New / Updated / Superseded documents + source + size), lets the user cancel anytime, downloads into a temporary staging folder, verifies every file's `SHA-256`, and commits atomically—**if the internet drops mid-download, existing offline references remain 100% intact.**
- **Mandatory Persistent Clinical Disclaimer:** Every Knowledge Library detail view displays: *"তথ্যসূত্র কেবল পেশাগত সহায়তার জন্য; এটি নিবন্ধিত ভেটেরিনারি চিকিৎসকের ক্লিনিক্যাল বিচার ও ব্যবস্থাপত্রের বিকল্প নয়। / Reference material for informational support only; not a substitute for professional veterinary judgment."*
