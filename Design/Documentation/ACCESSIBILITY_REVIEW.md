# FarmFelo (ফার্মফেলো) — Accessibility & Bangla Readability Review

> **Standard Target:** WCAG 2.1 Level AA minimum across all UI controls, Level AAA for primary reading text in both Light Mode and Dark Mode.

---

## 1. Contrast Ratio Audit (Approved Concept 06 — Ink & Harvest)

| Text / Element Pairing | Light Mode Contrast | Dark Mode Contrast | WCAG Level |
|---|---|---|---|
| **Primary Text on Canvas** (`#1A2227` on `#FAF7F2` / `#F3F0EA` on `#11161A`) | **`15.1 : 1`** | **`16.0 : 1`** | **AAA** |
| **Primary Text on Card Surface** (`#1A2227` on `#FFFFFF` / `#F3F0EA` on `#1A2228`) | **`16.0 : 1`** | **`14.1 : 1`** | **AAA** |
| **Secondary Text on Card** (`#535E65` on `#FFFFFF` / `#A4AEB5` on `#1A2228`) | **`6.6 : 1`** | **`7.8 : 1`** | **AA+ / AAA** |
| **Primary Button (`#1C252C` / `#FAF7F2` & `#E6ECEF` / `#11161A`)** | **`14.5 : 1`** | **`14.8 : 1`** | **AAA** |
| **Botanical Olive Secondary Button (`#3D6B52` / `#FFFFFF` & `#6AB88D` / `#0D1912`)** | **`5.9 : 1`** | **`8.4 : 1`** | **AA+ / AAA** |
| **Positive / Warning / Error Badges on Soft Tint Surfaces** | **`≥ 5.2 : 1`** | **`≥ 6.4 : 1`** | **AA+** |

## 2. Never Color Alone (Status Redundancy)
- Every health status (`সুস্থ / পর্যবেক্ষণে / কোয়ারেন্টাইন`), inventory warning (`কম মজুত / মেয়াদ আসন্ন`), veterinary authorship tag (`চিকিৎসক-নথিভুক্ত` vs `মালিক-প্রদত্ত`), and Knowledge Library review status (`পর্যালোচিত ও অনুমোদিত`, `অপর্যালোচিত আমদানি`, `পুরোনো সংস্করণ`) combines **distinct icon + explicit text label + semantic border + tint fill**.
- Charts pair distinct ink/olive/terracotta hues with clear legend text, direct axis labels, and dashed reference strokes (`stroke-dasharray`) for benchmark lines.

## 3. Bangla Script & Outdoor Sunlight Legibility
- **Zero positive letter-spacing** (`letter-spacing: 0`) enforced across `html[lang="bn"]` so continuous *matra* lines and Bengali *kar* / *reph* (`ফার্মফেলো`, `খুরারোগ`, `প্রতিদিনের`, `ব্যবস্থাপনা`) never fracture.
- **+8% optical sizing & `1.58–1.62` line height** prevents vertical collisions between overhanging *reph* (`র্`) and subscript *u-kar* (`ু`, `ূ`) across table rows (`min-height: 48px`) and buttons.
- **Warm Book Cream (`#FAF7F2`)** light background reduces harsh white reflection when farmers read screens outdoors in direct sunlight.

## 4. Keyboard, Focus & Android Touch Accessibility
- **Windows Desktop:** Visible `2.5px` high-contrast focus rings (`:focus-visible`), `Ctrl+K` Global Search shortcut, `Escape` closes active modals or right drawers, semantic `<header>`, `<aside>`, `<main>`, `<nav>`, and `role="dialog"` `aria-modal="true"`.
- **Android Touch:** Primary bottom navigation tabs (`≥ 48px` height), FAB (`52–54px`), inputs & buttons (`46px` on mobile), and touch-friendly vertical card lists replacing cramped horizontal tables below `768px`.
- **Configurable Numerals:** Users who prefer English digits (`0–9`) inside Bangla UI can toggle Bangla numerals off in Settings without affecting stored numerical precision.
