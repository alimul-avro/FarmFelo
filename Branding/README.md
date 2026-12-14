# FarmFelo (ফার্মফেলো) — Branding Deliverables Index (Stage 1)

> **Language Priority:** **Bangla-First (`ফার্মফেলো`)**, **English Mandatory Secondary (`FarmFelo`)**  
> **Master Format:** Vector-First (Font-Independent HarfBuzz-Outlined SVG + Editable Live-Text SVG + Vector PDF + 32-bit RGBA Transparent PNG + Android/Windows App Icons & `.ico`)

---

## Directory & Deliverable Map

### 1. Competitive Visual Research *(Kept Separate from Proposed Designs)*
- [`Research/Research-Notes.md`](./Research/Research-Notes.md) — Detailed analysis of AgriWebb, Farmbrite, Herdwatch, FarmMate, and Khamar, with originality guardrails.
- [`Research/Reference-Board/FarmFelo-Reference-Board.png`](./Research/Reference-Board/FarmFelo-Reference-Board.png) *(also `.pdf` & `.html`)* — Visual benchmark board with live browser screenshots.
- [`Research/Reference-Board/screenshots/`](./Research/Reference-Board/screenshots/) — Raw verified browser captures (`agriwebb.png`, `farmbrite.png`, `herdwatch.png`, `farmmate.png`, `khamar.png`).

### 2. Full 6-Concept Visual Comparison & Dual-Viewer QA
- [`Comparison/FarmFelo-Concepts-Comparison-Sheet.png`](./Comparison/FarmFelo-Concepts-Comparison-Sheet.png) *(also `.pdf` & `.html`)* — Single-glance comparison of all 6 concepts across Light, Dark, Monochrome, 32–54px App Icons, Palettes, Typography, and 10-Criteria Evaluation Matrix.
- [`Comparison/Cross-Viewer-SVG-Verification-Edge.png`](./Comparison/Cross-Viewer-SVG-Verification-Edge.png) — Independent Microsoft Edge render confirming cross-viewer SVG & Bengali shaping parity.

### 3. Individual 10-Panel Concept Presentation Boards
- [`Presentations/Concept-01-Presentation-Board.png`](./Presentations/Concept-01-Presentation-Board.png) *(+ `.pdf`, `.html`)* — **The Guiding F (`পথপ্রদর্শক এফ`)**
- [`Presentations/Concept-02-Presentation-Board.png`](./Presentations/Concept-02-Presentation-Board.png) *(+ `.pdf`, `.html`)* — **Warm Embrace (`স্নেহবন্ধন`)**
- [`Presentations/Concept-03-Presentation-Board.png`](./Presentations/Concept-03-Presentation-Board.png) *(+ `.pdf`, `.html`)* — **Living Plots (`সম্মিলিত ক্ষেত্র`)** *(Recommended #2)*
- [`Presentations/Concept-04-Presentation-Board.png`](./Presentations/Concept-04-Presentation-Board.png) *(+ `.pdf`, `.html`)* — **Steadfast Companion (`সঙ্গী চিহ্ন`)**
- [`Presentations/Concept-05-Presentation-Board.png`](./Presentations/Concept-05-Presentation-Board.png) *(+ `.pdf`, `.html`)* — **The Field Folio (`ক্ষেত্রলিপি`)**
- [`Presentations/Concept-06-Presentation-Board.png`](./Presentations/Concept-06-Presentation-Board.png) *(+ `.pdf`, `.html`)* — **Matra Seal (`মাত্রা মুদ্রা`)** *(Recommended #1)*

### 4. Production Vector & Raster Assets per Concept (`Concepts/Concept-01` .. `Concept-06`)
Each `Concept-XX/` folder contains identical standardized subdirectories:
- `Concept-XX-Brief.md` — Rationale, multi-species fit, WCAG contrast table, strengths & honest weaknesses.
- `svg/` — **22 font-independent, XML-validated outlined vector SVGs** covering all 14 required variations:
  - `symbol-color.svg`, `symbol-dark-bg.svg`, `symbol-onecolor.svg`, `symbol-mono-black.svg`, `symbol-mono-white.svg`
  - `wordmark-bn-light.svg`, `wordmark-bn-dark.svg`, `wordmark-en-light.svg`, `wordmark-en-dark.svg`
  - `lockup-bilingual-horizontal-light.svg`, `lockup-bilingual-horizontal-dark.svg` *(Primary Bangla-First)*
  - `lockup-bilingual-compact-light.svg`, `lockup-bilingual-compact-dark.svg`
  - `lockup-bn-horizontal-light.svg`, `lockup-bn-horizontal-dark.svg`
  - `lockup-en-horizontal-light.svg`, `lockup-en-horizontal-dark.svg`
  - `lockup-onecolor-primary.svg`, `lockup-mono-black.svg`, `lockup-mono-white.svg`
  - `app-icon-full.svg`, `app-icon-small-32.svg`
- `editable-svg/` — `lockup-bilingual-editable.svg` (live Unicode `<text>` source for Inkscape/Figma/Illustrator).
- `png/` — 17 true 32-bit RGBA transparent PNGs (`2048w` marketing, `1024w` docs, `512px`/`1024px` symbols).
- `app-icons/` — Android & Windows PNGs (`1024, 512, 192, 144, 96, 72, 48, 32, 16px`) + multi-size Windows `farmfelo-concept-XX.ico`.
- `pdf/` — 5 infinitely scalable Vector PDF exports (`bilingual-horizontal-light.pdf`, `bilingual-horizontal-dark.pdf`, `bilingual-compact-light.pdf`, `symbol-color.pdf`, `app-icon.pdf`).

### 5. Initial Brand Guide & Voice Standards
- [`Brand-Guide/FarmFelo-Brand-Guide-Draft.md`](./Brand-Guide/FarmFelo-Brand-Guide-Draft.md) — Complete written guide (name rules, clear space, min sizes, Do/Don't, all 3 color palettes with WCAG ratios, 8 bilingual tagline pairs, Bangla/English voice, and app copy samples).
- [`Brand-Guide/FarmFelo-Brand-Guide-Visual.pdf`](./Brand-Guide/FarmFelo-Brand-Guide-Visual.pdf) *(+ `.png` & `.html`)* — Visual Brand Guide sheet.

### 6. Bundled Commercial-Safe Fonts (`Fonts/`)
- [`Fonts/FONT-SPECIFICATION.md`](./Fonts/FONT-SPECIFICATION.md) — Full OpenType shaping audit, pairing rules, and licensing references.
- 12 verified **SIL OFL 1.1** font families with verbatim `OFL.txt` license files ready for commercial Android & Windows bundling.

### 7. Reproducible Build Scripts (`scripts/`)
Run from workspace root to regenerate any or all assets after client revisions:
```powershell
python d:\Projects\FarmFelo\Branding\scripts\build_brand_assets.py
python d:\Projects\FarmFelo\Branding\scripts\build_brand_guide_visual.py
```
