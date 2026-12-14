# FarmFelo (ফার্মফেলো) — Living Project Handbook & Agent Continuity Guide

> **Purpose:** Keep complete, unambiguous, start-to-finish project documentation so any human contributor or AI agent can resume work at any stage in under two minutes without losing design rationale, language rules, licensing guarantees, or stage boundaries.  
> **Last Updated:** 2026-11-22 (Stage 1 Draft Complete — Awaiting User Approval)

---

## 1. Product Vision & Scope

**FarmFelo (ফার্মফেলো)** is a comprehensive Bangladesh-focused farm, animal-care, and veterinary information management platform targeting **Android** (farmers, managers, pet owners, field vets) and **Windows Desktop** (commercial farms, veterinary clinics, accounting & reporting).

### Target User Personas
1. Cattle, buffalo, goat, and sheep farmers (smallholder to commercial dairy/fattening)
2. Poultry farm owners (broiler, layer, Sonali, deshi/native chicken, duck, quail)
3. Mixed livestock farm operators & employed farm managers/workers
4. Companion-animal (pet) owners (dogs, cats)
5. Veterinary doctors and veterinary clinic operators
6. Animal-health & production professionals

### Core Functional Pillars (Future Stages 2–4)
1. **Farm & Livestock Management:** Individual animal profiles, breeding/AI cycles, weight history, milk yields, health & vaccination logs.
2. **Poultry Management:** Batch-based flock lifecycle tracking (broilers, layers, Sonali, native, ducks, quail), mortality, FCR, egg production.
3. **Companion Animals (Pets):** Pet health cards, vaccination/deworming schedules, treatment histories, vet appointment records.
4. **Veterinary Information & Clinical Reference:** Disease/diagnostic references, veterinary clinical records, professional knowledge resources, **offline-first access** to permitted reference materials.
5. **Farm Business Management:** Feed & medicine inventory, purchases & sales, daily production, farm accounting (Taka `৳`), profitability, and exportable reports.

---

## 2. Non-Negotiable Language & Cultural Standards

### Language Hierarchy
- **Primary Language:** **Bangla (বাংলা)** — FarmFelo is **Bangla-first**. All branding lockups, UX defaults, onboarding flows, alerts, receipts, and copywriting must feel naturally authored in contemporary, educated Bangladeshi Bengali.
- **Secondary Language (Mandatory):** **English** — Full, idiomatic English support is mandatory across branding, UI toggle, clinical/veterinary reference terms, and reports.
- **No Mechanical Translation:** Never translate English marketing slogans word-for-word into awkward Bengali. Draft each language to sound natural when spoken aloud.

### Official Brand Name & Unicode Integrity
- **Bangla:** `ফার্মফেলো` — exact Unicode sequence:
  `ফ (U+09AB) + া (U+09BE) + র (U+09B0) + ্ (U+09CD) + ম (U+09AE) + ফ (U+09AB) + ে (U+09C7) + ল (U+09B2) + ো (U+09CB)`
- **English:** `FarmFelo` (exact CamelCase).
- **Bengali Typography Rule:** Always verify OpenType shaping (*যুক্তাক্ষর*, *রেফ* on `র্ম`, *আ-কার*, *এ-কার*, *ও-কার*). Never use positive CSS `letter-spacing` on Bengali text, and never manually rearrange glyphs.

### Cultural & Tone Guardrails
- Friendly without childishness; professional without coldness; knowledgeable without academic arrogance; rooted in Bangladesh without rural stereotypes or national-flag red-and-green shortcuts.
- Avoid generic AI hype phrases in both languages (*"Empowering tomorrow"*, *"Revolutionizing agriculture"*, *"স্মার্ট ডিজিটাল পার্টনার"*).

---

## 3. Four-Stage Delivery Architecture & Gate Rules

| Stage | Deliverable | Entry Prerequisite | Exit / Approval Gate |
|---|---|---|---|
| **Stage 1 (Current)** | Brand research, 6 distinct logo concepts (vector-first SVG/PDF/PNG/ICO), 3 color directions, OFL typography system, 8 tagline pairs, presentation boards, comparison sheet, draft brand guide | Project brief (Prompt 1) | User selects 1 logo concept (plus any revision requests), 1 color palette direction, 1 typography pairing, and 1 primary tagline. |
| **Stage 2 (Next)** | Complete UI/UX Design System (design tokens locked to approved Stage 1 brand, Bangla-first + English layouts for Android & Windows, multi-species flows) | Explicit Stage 1 approval + Prompt 2 | User approves UI/UX design system and screen flows. |
| **Stage 3** | Technical Architecture, Offline-First Local/Sync Database Schema, Domain Models, Localization (`l10n` Bangla/English) Architecture | Explicit Stage 2 approval + Prompt 3 | User approves architecture & schema. |
| **Stage 4** | Flutter Application Implementation (Android & Windows), OFL font bundling, tests, packaging | Explicit Stage 3 approval + Prompt 4 | Working, tested cross-platform release. |

---

## 4. Stage 1 Brand System Decisions & Current State

### 4.1 Competitive Research Completed (Separate from FarmFelo Designs)
- Live browser visual study completed on **AgriWebb**, **Farmbrite**, **Herdwatch**, **FarmMate (`খামার বন্ধু`)**, and **Khamar (`খামার`)**.
- Stored in `Branding/Research/Research-Notes.md` and `Branding/Research/Reference-Board/`.
- Key insight: Global benchmarks use lime-green leaves/chevrons or cattle cues; Bangladesh local apps use plain text-in-green-box icons (`KhB`, `খ`) that blur at 32–48px. FarmFelo's white space is a **species-agnostic, icon-only, culturally dignified vector mark** paired with **Bangla-first editorial craft**.

### 4.2 Candidate Concepts Prepared (6 Substantially Different Silhouettes)
1. **Concept 01 — The Guiding F (`পথপ্রদর্শক এফ`)** | Direction A | Palette 1 (Mati & Shobuj) | Hind Siliguri + Plus Jakarta Sans | Score: `87.0/100`
2. **Concept 02 — Warm Embrace (`স্নেহবন্ধন`)** | Direction B | Palette 2 (River & Leaf) | Anek Bangla + Plus Jakarta Sans | Score: `83.5/100`
3. **Concept 03 — Living Plots (`সম্মিলিত ক্ষেত্র`)** | Direction C | Palette 1 (Mati & Shobuj) | Anek Bangla + Manrope | Score: `92.0/100` *(Recommended #2)*
4. **Concept 04 — Steadfast Companion (`সঙ্গী চিহ্ন`)** | Direction D | Palette 2 (River & Leaf) | Hind Siliguri + Plus Jakarta Sans | Score: `83.5/100`
5. **Concept 05 — The Field Folio (`ক্ষেত্রলিপি`)** | Direction E | Palette 3 (Ink & Harvest) | Noto Serif Bengali + Source Serif 4 | Score: `83.5/100`
6. **Concept 06 — Matra Seal (`মাত্রা মুদ্রা`)** | Direction F *(Unexpected)* | Palette 3 (Ink & Harvest) | Hind Siliguri + Manrope | Score: `96.5/100` *(Recommended #1)*

> **Note on Mix-and-Match Revisions:** The build pipeline (`Branding/scripts/brand_data.py` + `build_brand_assets.py`) cleanly decouples **symbol geometry**, **color palette**, and **typeface pairing**. If the user approves e.g. *Concept 06 (Matra Seal)* with *Palette 1 (Mati & Shobuj)* or *Palette 2 (River & Leaf)*, updating one key in `brand_data.py` regenerates every SVG, transparent PNG, Vector PDF, Android/Windows icon, `.ico`, and board in ~20 seconds.

### 4.3 Color Directions (All WCAG 2.1 Verified)
- **Direction 1 — Mati & Shobuj (`মাটি ও সবুজ`):** `#1B4D3E` primary, `#3A7D5C` secondary, `#7A5638` earth, `#D48A29` ochre accent, `#F7F5F0` light bg, `#0E1A16` dark bg.
- **Direction 2 — River & Leaf (`নদী ও পাতা`):** `#0F4C5C` primary, `#3A7D5C` secondary, `#D99B26` lantern amber accent, `#F6F8F7` light bg, `#0B181C` dark bg.
- **Direction 3 — Ink & Harvest (`কালি ও ফসল`):** `#1C252C` primary ink, `#3D6B52` botanical olive, `#C85D3B` poramati terracotta accent, `#FAF7F2` warm cream bg, `#11161A` dark bg.

### 4.4 Commercial-Safe Typography Stack (100% SIL OFL 1.1)
- **Bangla Display:** `Hind Siliguri` (SemiBold/Bold) *(Alt: `Anek Bangla`, `Noto Serif Bengali`)*
- **Bangla Body / UI:** `Noto Sans Bengali` (Regular/Medium/SemiBold/Bold)
- **English Display:** `Plus Jakarta Sans` (SemiBold/Bold) *(Alt: `Manrope`, `Source Serif 4`)*
- **English Body / UI:** `Inter` (Regular/Medium/SemiBold) with tabular numerals (`tnum`)
- **Data / Clinical / Ledger:** `IBM Plex Mono` (Regular/Medium/SemiBold)
- All font binaries + `OFL.txt` licenses are bundled locally in `Branding/Fonts/`.

### 4.5 Recommended Tagline Pair (Pending Approval)
- **Bangla Primary:** `প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব।`
- **English Mandatory:** `Care for every animal. Clarity for every farm.`

---

## 5. Technical Asset Pipeline (How Future Agents Revise & Rebuild Assets)

All Stage 1 vector assets are generated reproducibly via Python scripts in `Branding/scripts/`:

- **`brand_data.py`** — Single source of truth for palettes, 100×100 SVG symbol geometry, and concept specs.
- **`build_brand_assets.py`** — Uses `uharfbuzz` + `fontTools` to OpenType-shape `ফার্মফেলো` and `FarmFelo` into **font-independent vector `<path>` master SVGs**, validates XML via `xml.etree.ElementTree`, writes editable live-text SVGs, exports 32-bit RGBA transparent PNGs & Vector PDFs via headless Chrome CDP (`cdp_renderer.py`), compiles multi-resolution Windows `.ico` files via `Pillow`, and performs cross-viewer verification in **Microsoft Edge**.
- **`build_brand_guide_visual.py`** — Regenerates the Visual Brand Guide (`PNG` / `PDF` / `HTML`) and refreshes the Comparison Sheet.

### Required Local Dependencies (Already Installed in Environment)
- Python 3.x with `fonttools`, `uharfbuzz`, `pillow`, `brotli`, `websockets`
- Google Chrome (`chrome.exe`) + Microsoft Edge (`msedge.exe`) for headless CDP vector/raster export & dual-viewer QA.

---

## 6. Handoff Instructions When Stage 1 Is Approved

Once the user explicitly approves a concept (and after applying any requested revisions):
1. Update `Docs/STAGE-LOG.md` with the approved **Concept ID**, **Palette Direction**, **Typography Pairing**, and **Tagline Pair**.
2. Lock `Branding/Brand-Guide/FarmFelo-Brand-Guide-Draft.md` → `FarmFelo-Brand-Guide-Final.md` and export a clean `Branding/Final-Approved/` folder containing ONLY the approved production assets.
3. Proceed to **Prompt 2: Complete FarmFelo UI/UX Design**, importing the approved color HEX tokens, OFL font files, Bangla-first copy voice, and approved SVG/PNG logos directly—never re-inventing tokens.
