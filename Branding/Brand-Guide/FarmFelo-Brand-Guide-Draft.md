# FarmFelo (ফার্মফেলো) — Initial Brand Identity Guide (Stage 1 Draft)

> **Status:** Draft pending final logo & palette approval (Prompt 1 of 4)  
> **Primary Language:** **Bangla (বাংলা — প্রথম ভাষা)**  
> **Secondary Language (Mandatory):** **English (বাধ্যতামূলক দ্বিতীয় ভাষা)**  
> **Visual Guide Companion:** [FarmFelo-Brand-Guide-Visual.pdf](./FarmFelo-Brand-Guide-Visual.pdf)

---

## 1. Brand Name, Spelling & Language Rules

| Property | Official Specification | Never Use |
|---|---|---|
| **Primary Bangla Name** | **ফার্মফেলো** | ফার্ম ফেলো (with space), ফার্মফ্যালো, ফার্মফিলো |
| **Mandatory English Name** | **FarmFelo** | Farmfelo, FARMFELO (in prose), Farm Felo, FarmFellow |
| **Unicode Sequence (BN)** | `U+09AB U+09BE U+09B0 U+09CD U+09AE U+09AB U+09C7 U+09B2 U+09CB` | Visually rearranged ASCII/Bijoy hacks |
| **Bilingual Hierarchy** | **ফার্মফেলো** leads visually; **FarmFelo** appears cleanly underneath or alongside | Treating English & Bangla as two disconnected logos |

The name **ফার্মফেলো / FarmFelo** is always written as a single compound word in both scripts. Both language expressions belong to one unified identity system.

---

## 2. Brand Idea & Positioning

**FarmFelo (ফার্মফেলো)** is a complete farm, animal-care, and veterinary information management platform built for Bangladesh—serving cattle and goat farmers, poultry farm operators (broiler, layer, Sonali, native, duck, quail), companion-animal owners (dogs and cats), veterinary doctors and clinics, farm managers, and animal-health teams.

**Core Brand Idea:**  
*A thoughtful, steady companion that respects every living animal, brings quiet order to daily farm work, and keeps reliable veterinary and financial records within reach.*

**বাংলায় মূল ভাবনা:**  
*প্রাণীর যত্ন, খামারের প্রতিদিনের কাজ আর সঠিক হিসাব—সবকিছু গুছিয়ে রাখার এক শান্ত, নির্ভরযোগ্য সঙ্গী।*

---

## 3. Brand Personality

| FarmFelo IS | FarmFelo IS NOT |
|---|---|
| **Friendly** and welcoming ("Felo" / সঙ্গী) | Childish, cartoonish, or mascot-driven |
| **Professional** and dependable on a vet monitor | Cold, rigid, or distant corporate software |
| **Knowledgeable** and clinically grounded | Academic, intimidating, or jargon-heavy |
| **Contemporary** and cleanly engineered | Chasing disposable tech trends or AI clichés |
| **Rooted in Bangladesh** with dignity | Stereotypical village clip-art or red-green flag shortcuts |
| **Trustworthy** through clarity and honesty | Full of exaggerated marketing hype |

---

## 4. Logo Construction, Clear Space & Minimum Size

*(Final construction ratios will lock to the exact concept you approve—below are the system-wide engineering rules shared across all 6 candidate concepts.)*

### Architectural Construction
- Every candidate symbol is built on an exact **`100 × 100` unit vector grid** with bold structural strokes (`12–16 units` minimum stroke mass) and zero fragile hairlines.
- All master SVG wordmarks are OpenType-shaped through HarfBuzz (`uharfbuzz`) and converted into self-contained vector `<path>` curves so they never shift or break when opened on machines missing fonts.

### Clear Space (`x`)
- Define **`x` = 20% of the symbol height** (or the height of the uppercase `F` in `FarmFelo` for wordmark-only placements).
- Maintain at least **`1x` clear space** around all four edges of the standalone symbol, and **`1.5x`** around horizontal and compact bilingual lockups. Never crowd buttons, borders, badges, or other logos into this zone.

### Minimum Sizes

| Asset Variation | Digital Minimum | Print Minimum |
|---|---|---|
| **Standalone App Icon / Favicon** | `16 × 16 px` (small-size icon), `32 × 32 px` (standard UI) | `8 × 8 mm` |
| **Bangla-Only / English-Only Horizontal Lockup** | `110 px` wide (`28 px` symbol height) | `26 mm` wide |
| **Primary Bilingual Horizontal Lockup** | `140 px` wide (`36 px` symbol height) | `32 mm` wide |
| **Compact Stacked Bilingual Lockup** | `96 px` wide | `24 mm` wide |

---

## 5. Approved Logo System Variations (14 Required States)

Every approved FarmFelo concept provides all 14 official variations inside `Branding/Concepts/Concept-XX/`:

1. **Primary English Wordmark:** `FarmFelo` (light & dark)
2. **Primary Bangla Wordmark:** `ফার্মফেলো` (light & dark)
3. **Bilingual Lockup (Master Primary — Bangla-First):** Symbol + `ফার্মফেলো` primary over `FarmFelo` secondary
4. **Standalone Symbol:** Color (light-bg & dark-bg tuned)
5. **Light-Mode Logo:** Tuned for warm paper canvases (`#F7F5F0` / `#F6F8F7` / `#FAF7F2`) and pure white (`#FFFFFF`)
6. **Dark-Mode Logo:** Desaturated, lifted luminance tones for deep dark canvases (`#0E1A16` / `#0B181C` / `#11161A`)
7. **One-Color Version:** Single brand primary ink (`symbol-onecolor.svg` & `lockup-onecolor-primary.svg`)
8. **Monochrome Version:** Pure `#111111` Black & Pure `#FFFFFF` White for thermal receipts, stamps, embroidery, and laser print
9. **App Icon:** Full rounded-square launcher icon (`1024px` to `48px` + Windows multi-res `.ico`) with adaptive safe-zone padding and **zero embedded text**
10. **Small-Size Icon:** Optically calibrated `32px` / `24px` / `16px` icon (`app-icon-small-32.svg`)
11. **Horizontal Lockup:** Bilingual, Bangla-only, and English-only wide headers
12. **Compact Lockup:** Centered vertical stacked lockup for splash screens, certificates, and square profiles
13. **Light Background Rules:** Always use dark-ink wordmarks (`WCAG AAA > 12:1`) and standard-saturation symbol
14. **Dark Background Rules:** Always switch to the dedicated `-dark.svg` exports with light text (`WCAG AAA > 12:1`) and lifted dark-mode symbol colors—never place dark-ink logos on dark surfaces

---

## 6. Correct & Incorrect Logo Usage

### Do (Correct Usage)
- Use the **Bangla-first Bilingual Horizontal Lockup** for primary product headers, onboarding, official documents, and marketing in Bangladesh.
- Use the **Standalone Symbol** inside tight navigation bars, app drawers, avatars, and Android/Windows launcher icons.
- Use **Monochrome Black** on thermal POS receipts, clinic prescriptions, or monochrome PDF forms.
- Maintain exact proportional scaling (`aspect-ratio` locked).

### Don't (Incorrect Usage)
- **Never** stretch, skew, rotate, or change the aspect ratio of the symbol or wordmarks.
- **Never** retype `ফার্মফেলো` in an unapproved font, add positive letter-spacing to Bengali text, or break the *matra*.
- **Never** place the light-mode logo on a dark background, or place multi-color logos over busy farm photography without a clean solid scrim/container.
- **Never** add drop shadows, neon glows, gradients, outlines, or extra farm illustrations (cows, chickens, leaves) onto the logo.
- **Never** cram taglines or small words inside the app icon.
- **Never** recolor the logo into Bangladesh national-flag bright red + bright green.

---

## 7. Three Coordinated Color Palette Directions

All three directions avoid generic lime-green ag-app clichés and avoid the national flag red+green shortcut. Every primary text pairing achieves **WCAG 2.1 AAA (> 12:1)** contrast.

### Direction 1 — **Mati & Shobuj (মাটি ও সবুজ)** *(Paired with Concepts 01 & 03)*
*Grounded monsoon foliage, river alluvial clay, jute parchment, and turmeric ochre.*

| Role | Name | HEX | RGB | Contrast / Usage |
|---|---|---|---|---|
| **Primary** | Deep Shobuj | `#1B4D3E` | `27, 77, 62` | `8.92:1` on Light BG (AAA) — primary actions, nav, headers |
| **Secondary** | Soft Canopy | `#3A7D5C` | `58, 125, 92` | `4.61:1` on Light BG (AA) — secondary controls, living status |
| **Earth Neutral** | Alluvial Mati | `#7A5638` | `122, 86, 56` | `6.14:1` on Light BG (AA+) — warm farm/soil divider tones |
| **Accent** | Turmeric Ochre | `#D48A29` | `212, 138, 41` | Warm focal signal, badges, symbol vitality core |
| **Light Background** | Jute Parchment | `#F7F5F0` | `247, 245, 240` | Primary light canvas (low glare in bright outdoor sun) |
| **Dark Background** | Deep Canopy Ink | `#0E1A16` | `14, 26, 22` | Primary dark canvas (`#162620` elevated card surface) |
| **Primary Text** | Light / Dark | `#14211C` / `#EFF3F0` | — | `15.1:1` (Light) / `15.4:1` (Dark) — WCAG AAA |
| **Secondary Text** | Light / Dark | `#4E6058` / `#9CB0A6` | — | `6.10:1` (Light) / `7.65:1` (Dark) — WCAG AA+ |
| **Positive / Warning / Alert** | Semantic | `#237A4B` / `#C97A16` / `#B83B32` | — | Healthy, Due Reminder, Critical Clinical Alert |

---

### Direction 2 — **River & Leaf (নদী ও পাতা)** *(Paired with Concepts 02 & 04)*
*Deep Bengal river teal, tender reed-shoot green, river chalk, and brass lantern gold.*

| Role | Name | HEX | RGB | Contrast / Usage |
|---|---|---|---|---|
| **Primary** | Delta Deep Teal | `#0F4C5C` | `15, 76, 92` | `8.89:1` on Light BG (AAA) — bridges clinical & farm trust |
| **Secondary** | Reed Sage Green | `#3A7D5C` | `58, 125, 92` | `4.73:1` on Light BG (AA) — living nature & vitality |
| **Accent** | Lantern Amber | `#D99B26` | `217, 155, 38` | Companion warmth, focal dot/highlights |
| **Light Background** | River Chalk | `#F6F8F7` | `246, 248, 247` | Clean, calm clinical + field canvas |
| **Dark Background** | Deep River Night | `#0B181C` | `11, 24, 28` | Primary dark canvas (`#12252B` elevated card surface) |
| **Primary Text** | Light / Dark | `#102227` / `#ECF2F3` | — | `15.4:1` (Light) / `15.7:1` (Dark) — WCAG AAA |
| **Secondary Text** | Light / Dark | `#4B636A` / `#97AEB5` | — | `6.07:1` (Light) / `7.75:1` (Dark) — WCAG AA+ |
| **Positive / Warning / Alert** | Semantic | `#277D56` / `#C88219` / `#BA433A` | — | Healthy, Attention Due, Urgent Care |

---

### Direction 3 — **Ink & Harvest (কালি ও ফসল)** *(Paired with Concepts 05 & 06)*
*Educated Bengali journal ink, muted botanical olive, warm book cream, and poramati terracotta.*

| Role | Name | HEX | RGB | Contrast / Usage |
|---|---|---|---|---|
| **Primary** | Bengal Ledger Ink | `#1C252C` | `28, 37, 44` | `14.5:1` on Light BG (AAA) — quiet modern authority |
| **Secondary** | Botanical Olive | `#3D6B52` | `61, 107, 82` | `5.75:1` on Light BG (AA+) — grounded living green |
| **Accent** | Poramati Terracotta | `#C85D3B` | `200, 93, 59` | Culturally resonant Bengal fired-clay warmth |
| **Light Background** | Warm Book Cream | `#FAF7F2` | `250, 247, 242` | Refined editorial & comfortable ledger canvas |
| **Dark Background** | Deep Ledger Slate | `#11161A` | `17, 22, 26` | Primary dark canvas (`#1A2228` elevated card surface) |
| **Primary Text** | Light / Dark | `#1A2227` / `#F3F0EA` | — | `15.1:1` (Light) / `16.2:1` (Dark) — WCAG AAA |
| **Secondary Text** | Light / Dark | `#5A656C` / `#A3ADB3` | — | `5.65:1` (Light) / `8.11:1` (Dark) — WCAG AA+ |
| **Positive / Warning / Alert** | Semantic | `#2E7D54` / `#C98223` / `#B94437` | — | Healthy, Schedule Warning, Urgent Alert |

---

## 8. Bilingual Voice & Writing Standards

### Bangla Writing Voice (প্রধান ভাষা)
Write like an educated, empathetic Bangladeshi colleague who genuinely knows both animal care and daily farm realities. Read every line aloud—if it sounds like a translated brochure or a government circular, rewrite it.

- **Use natural vocabulary:** `প্রাণীর যত্ন`, `খামারের কাজ`, `সুস্থতা`, `দায়িত্বশীল পরিচর্যা`, `সঠিক হিসাব`, `উৎপাদন`, `তথ্য ও জ্ঞান`, `প্রতিদিনের ব্যবস্থাপনা`, `টিকার সময়সূচি`, `খরচ ও আয়`।
- **Avoid:** Mechanical English translations (`আপনার খামারকে ক্ষমতায়ন করুন`), stiff bureaucratic wording (`সংশ্লিষ্ট গবাদিপশুর তথ্যাদি সংরক্ষণকরণ`), forced rustic caricatures, or unnecessary Banglish (`ফার্ম ম্যানেজমেন্ট স্মার্টলি অপটিমাইজ করুন`)।
- **Technical terms:** Keep universally accepted local clinical/farm abbreviations only when farmers & vets naturally say them (e.g., `FCR`, `AI`, `টিকা`, `লিটার`, `কেজি`, `৳`)।

### English Writing Voice (Mandatory Secondary)
Calm, direct, specific, understated.

- **Use:** Clear verbs, real operational benefits, respectful tone (*"Keep vaccination schedules clear"*, *"Track feed cost per flock"*).
- **Avoid:** Hype clichés (*"Empowering tomorrow"*, *"Revolutionizing agriculture"*, *"Smart AI-powered solutions for a better future"*, *"Your trusted digital partner"*).

---

## 9. Tagline Development (8 Bilingual Pairs & Recommendation)

Each pair expresses the same brand promise naturally in its own language—never word-for-word mechanical translation.

| # | Bangla Tagline (Primary) | English Tagline (Secondary) | Assessment |
|---|---|---|---|
| **1 (Recommended)** | **প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব।** | **Care for every animal. Clarity for every farm.** | **Best overall fit.** Scales effortlessly across cattle, goats, poultry, pets (`প্রতিটি প্রাণীর যত্ন`), clinical vet care, and farm accounting (`স্পষ্ট হিসাব`) with zero hype. |
| **2 (Warm Runner-Up)** | খামারের কাজ, প্রাণীর যত্ন—সবই থাকুক গুছিয়ে। | Your animals and your farm, kept in calm order. | Warmest conversational Bangla; ideal for hero/onboarding copy alongside Tagline #1. |
| **3 (Clinical Runner-Up)** | যত্নে মনোযোগ, ব্যবস্থাপনায় স্বচ্ছতা। | Thoughtful care. Clearer records. | Crisp, dignified, ultra-short; excels in veterinary clinics and commercial dashboards. |
| **4 (Companion Focus)** | প্রাণীর পরিচর্যা ও খামার পরিচালনার নির্ভরযোগ্য সঙ্গী। | A steady companion for animal care and farm work. | Explicitly reflects "Felo" (*সঙ্গী*); slightly longer for tight header lockups. |
| **5 (Unified Platform)** | হিসাব, স্বাস্থ্য ও তথ্য—প্রাণীর সবকিছু এক ঠিকানায়। | Health, records, and reference—kept in one place. | Clearly highlights veterinary knowledge + financial accounting; strong store subtitle. |
| **6 (Quiet Everyday)** | প্রাণীর সুস্থতায়, খামারের প্রতিদিনের কাজে। | Built for animal health and everyday farm work. | Grounded, modest, sincere—great for footers and splash screens. |
| **7 (Story-Led)** | প্রতিটি প্রাণীর নিজস্ব গল্প আছে—যত্নে থাকুক সব তথ্য। | Every animal has a story. Keep its record clear. | Emotionally strong for dairy breeders and pet owners; less natural for batch broiler flocks. |
| **8 (Institutional)** | দায়িত্বশীল প্রাণিপালন, গোছানো খামার ব্যবস্থাপনা। | Responsible animal care, well-ordered farm management. | Credible for commercial enterprises and training bodies; slightly formal for casual app users. |

**Creative Director Recommendation:** Adopt **Pair #1** (*"প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব।"* / *"Care for every animal. Clarity for every farm."*) as the official primary tagline, and use **Pair #3** (*"যত্নে মনোযোগ, ব্যবস্থাপনায় স্বচ্ছতা।"* / *"Thoughtful care. Clearer records."*) where ultra-compact space demands 4–5 words.

---

## 10. Natural Application Copy Examples (Bangla-First + English)

| Context | Bangla Copy (Primary) | English Copy (Mandatory Secondary) |
|---|---|---|
| **First-Launch Welcome** | ফার্মফেলোতে স্বাগতম। প্রাণীর যত্ন আর খামারের প্রতিদিনের হিসাব শুরু করুন সহজভাবে। | Welcome to FarmFelo. Keep animal care and daily farm records in calm order. |
| **Vaccination Reminder** | আগামীকাল টিকার তারিখ: গাভী #১০৪ (খুরারোগ বুস্টার)। সময়মতো প্রস্তুতি নিন। | Vaccine due tomorrow: Cow #104 (FMD Booster). Prepare dose ahead of time. |
| **Poultry Flock Summary** | সোনালি ব্যাচ–০৭ (দিন ২৮): গড় ওজন ৬৪০ গ্রাম, FCR ১.৮২, মৃত্যুহার ১.১%। | Sonali Batch 07 (Day 28): Avg weight 640 g, FCR 1.82, mortality 1.1%. |
| **Pet Health Card** | মিনি (বিড়াল • ২ বছর): পরবর্তী র‍্যাবিস টিকা ১৪ ডিসেম্বর। সর্বশেষ ওজন ৩.৬ কেজি। | Mini (Cat • 2 yrs): Next rabies vaccine on 14 Dec. Last weight 3.6 kg. |
| **Offline Veterinary Note** | ইন্টারনেট ছাড়াই সংরক্ষিত চিকিৎসা নির্দেশিকা ও রোগের প্রাথমিক তথ্য পড়ুন। | Read saved clinical guides and disease references even without internet. |
| **Empty State (Feed Stock)** | এখনো কোনো খাদ্যের হিসাব যোগ করা হয়নি। প্রথম ক্রয়ের তথ্য লিখে শুরু করুন। | No feed inventory added yet. Record your first purchase to get started. |
| **Monthly Profit Summary** | চলতি মাসে মোট আয় ৳ ১,৪৮,৫০০ এবং ব্যয় ৳ ৯২,৩০০। নিট উদ্বৃত্ত ৳ ৫৬,২০০। | This month: ৳ 1,48,500 income, ৳ 92,300 expenses. Net surplus ৳ 56,200. |

---

## 11. Icon Usage & Platform Rules

- **Android Launcher Icon:** Exported from `app-icon-full.svg` at `48, 72, 96, 144, 192, 512px` with generous safe-zone margin (`~19%` padding) so Android Adaptive Icon masks (circle, squircle, rounded square, teardrop) never clip the symbol.
- **Windows Desktop Icon:** Multi-resolution `.ico` (`16, 24, 32, 48, 64, 128, 256px`) bundled per concept; uses the optically tuned `app-icon-small-32.svg` geometry at `≤ 32px`.
- **No Text Inside Icons:** Neither `ফার্মফেলো` nor `FarmFelo` is ever placed inside launcher icons or tiny square badges.
