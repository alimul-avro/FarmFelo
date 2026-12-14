# FarmFelo (ফার্মফেলো) — Bilingual Typography Specification & Licensing Audit

> **Stage:** Prompt 1 of 4 — Bilingual Brand Foundation  
> **Language Hierarchy:** **Bangla First (প্রধান)**, **English Secondary (বাধ্যতামূলক)**  
> **Commercial Bundling Status:** 100% Verified **SIL Open Font License 1.1 (OFL-1.1)** — legally safe to bundle inside commercial Android (`.apk`/`.aab`), Windows desktop (`.exe`/`.msix`), web, PDF reports, and print materials.

---

## 1. Recommended Core Type System

| Role | Recommended Typeface | Weights to Bundle | License | Why It Fits FarmFelo |
|---|---|---|---|---|
| **Bangla Display & Wordmark** | **Hind Siliguri** *(Alt: Anek Bangla)* | Medium (500), SemiBold (600), Bold (700) | SIL OFL 1.1 | Warm, contemporary, open-counter Bengali humanist sans. Balanced *matra*, crisp *reph* (`র্ম`) and *kar* (`া`, `ে`, `ো`) spacing, beloved by educated Bangladeshi readers. |
| **Bangla Body & Dense UI** | **Noto Sans Bengali** | Regular (400), Medium (500), SemiBold (600), Bold (700) | SIL OFL 1.1 | Rock-solid OpenType Bengali conjunct (*যুক্তাক্ষর*) shaping at 12–16px across budget Android phones, clinical reference articles, and Windows dashboards. |
| **English Display & Wordmark** | **Plus Jakarta Sans** *(Alt: Manrope)* | SemiBold (600), Bold (700) | SIL OFL 1.1 | Friendly geometric-humanist warmth with software polish. Matches Hind Siliguri's stroke weight and open counter proportions so `ফার্মফেলো` and `FarmFelo` look like twin expressions of one brand. |
| **English Body & UI** | **Inter** | Regular (400), Medium (500), SemiBold (600) | SIL OFL 1.1 | Industry-standard screen legibility with high x-height and native OpenType `tnum` (tabular numerals) for aligned ledger columns. |
| **Numerical, Data & Clinical Codes** | **IBM Plex Mono** | Regular (400), Medium (500), SemiBold (600) | SIL OFL 1.1 | Crisp, unmistakable monospace for animal ear-tag IDs (`#FF-0482`), veterinary dosages (`2.5 mg/kg`), FCR figures, batch codes, and Taka/BDT accounting tables. |

### Concept-Specific Display Alternatives Evaluated
- **Anek Bangla** (Concepts 02 & 03): Slightly more geometric, modern variable Bengali sans—cleanly pairs with **Manrope** or **Plus Jakarta Sans**.
- **Noto Serif Bengali + Source Serif 4** (Concept 05): Distinguished literary/editorial Dhaka publishing voice—best if the user chooses an editorial/veterinary-reference lead identity.
- **Evaluated & Rejected for Primary Logo:**
  - *Baloo Da 2*: Friendly rounded strokes read slightly too soft/playful for veterinary clinic authority.
  - *Sora*: Subtle quirkiness on lowercase `l` in `FarmFelo` reduces timelessness.
  - *Tiro Bangla*: Regular weight only (no bold display weight) — better suited for long-form literary print than bilingual app lockups.

---

## 2. Actual Unicode Bengali OpenType Shaping Audit (`ফার্মফেলো`)

The official Bangla name **ফার্মফেলো** uses strictly valid Unicode codepoints (never manually reordered visual hacks):

```text
U+09AB (ফ) + U+09BE (া) + U+09B0 (র) + U+09CD (্) + U+09AE (ম) + U+09AB (ফ) + U+09C7 (ে) + U+09B2 (ল) + U+09CB (ো)
```

### Verified HarfBuzz (`uharfbuzz`) OpenType Glyph Shaping Output
Every bundled Bengali font was shaped programmatically through HarfBuzz AND visually inspected in headless Chromium & Microsoft Edge:

| Typeface | HarfBuzz Shaped Glyph Sequence for `ফার্মফেলো` | Reph (`র্ম`) | Pre-base `ে` & Split `ো` | Verdict |
|---|---|---|---|---|
| **Hind Siliguri Bold** | `bnPHA`, `bnmAA`, `bnMA`, `bnReph`, `bnmE`, `bnPHA`, `bnmE`, `bnLA`, `bnmAA` | Cleanly centered above `ম` | Crisp, zero collision | **PASS (Recommended)** |
| **Anek Bangla Bold** | `Pha.bn`, `SignAa.bn`, `Ma.bn`, `Reph.bn`, `SignE.bn`, `Pha.bn`, `SignE.bn`, `La.bn`, `SignAa.bn` | Cleanly balanced above `ম` | Crisp geometric balance | **PASS (Strong Alt)** |
| **Noto Sans Bengali** | `uni09AB`, `uni09BE`, `uni09AE`, `uni09B009CD`, `uni09C7`, `uni09AB`, `uni09C7`, `uni09B2`, `uni09BE` | Rock-solid across all weights | Bulletproof UI legibility | **PASS (Body Standard)** |
| **Noto Serif Bengali** | `uni09AB`, `uni09BE`, `uni09AE`, `uni09B009CD`, `uni09C7`, `uni09AB`, `uni09C7`, `uni09B2`, `uni09BE.fina` | Classic literary serif reph | Refined contextual `.fina` | **PASS (Editorial Alt)** |

### Additional Complex Conjunct Stress-Test Checked
`স্বাস্থ্য` (`স+্+ব`, `স+্+থ+্+য`), `চিকিৎসা` (`ৎ`), `প্রতিবেদন` (`প+্+র`), `উৎপাদন`, `খামারের`, `গুছিয়ে`, `দায়িত্বশীল`, `পরিচর্যা` (`র+্+য`), and Bengali digits `৳ ১,৪৫,৮২০.৫০` all render accurately with zero broken *hasanta* (`্`) sequences.

---

## 3. Optical Pairing Rules (Bangla-First + English)

1. **Optical Size Compensation:** Bengali glyphs have a visually denser vertical rhythm due to the *matra* and overhanging vowel signs (*আ-কার, ই-কার, রেফ, উ-কার*). When setting Bangla and English side-by-side at equal hierarchy, set **Bangla ~8–10% larger** (e.g., `16px` Bangla body alongside `14.5–15px` English body) and give Bangla **`1.55–1.65` line-height** (`1.45–1.5` for English).
2. **Never Track Out Bengali Words:** Do **not** add positive CSS `letter-spacing` to Bengali text—doing so breaks the continuous *matra* bar and disconnects *kar* attachments. Keep Bengali `letter-spacing: 0`.
3. **Master Logo SVGs Are Outlined:** All final master SVG logo files in `Branding/Concepts/Concept-XX/svg/` convert HarfBuzz-shaped `ফার্মফেলো` and `FarmFelo` into self-contained vector `<path>` curves so logos render identically on every computer even without installed fonts. Editable live-text sources are preserved separately in `editable-svg/`.

---

## 4. Bundled Font Files, Licensing & Official Sources

All font binaries and their verbatim `OFL.txt` license files are stored locally in `Branding/Fonts/`:

| Directory | Files Bundled | Official Source (Google Fonts / GitHub) | License |
|---|---|---|---|
| `Fonts/HindSiliguri/` | Regular, Medium, SemiBold, Bold `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Hind+Siliguri | SIL OFL 1.1 |
| `Fonts/NotoSansBengali/` | Variable `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Noto+Sans+Bengali | SIL OFL 1.1 |
| `Fonts/AnekBangla/` | Variable `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Anek+Bangla | SIL OFL 1.1 |
| `Fonts/NotoSerifBengali/` | Variable `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Noto+Serif+Bengali | SIL OFL 1.1 |
| `Fonts/TiroBangla/` | Regular `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Tiro+Bangla | SIL OFL 1.1 |
| `Fonts/BalooDa2/` | Variable `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Baloo+Da+2 | SIL OFL 1.1 |
| `Fonts/PlusJakartaSans/` | Variable `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Plus+Jakarta+Sans | SIL OFL 1.1 |
| `Fonts/Inter/` | Variable `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Inter | SIL OFL 1.1 |
| `Fonts/Manrope/` | Variable `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Manrope | SIL OFL 1.1 |
| `Fonts/SourceSerif4/` | Variable `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Source+Serif+4 | SIL OFL 1.1 |
| `Fonts/Sora/` | Variable `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/Sora | SIL OFL 1.1 |
| `Fonts/IBMPlexMono/` | Regular, Medium, SemiBold `.ttf` + `OFL.txt` | https://fonts.google.com/specimen/IBM+Plex+Mono | SIL OFL 1.1 |

> **Commercial Flutter Bundling Reminder (For Future Stage 4 Developers):** Include the corresponding `OFL.txt` license attribution in the app's **About / Open-Source Licenses** screen (`LicenseRegistry` in Flutter) when bundling these TTF assets inside Android and Windows builds.
