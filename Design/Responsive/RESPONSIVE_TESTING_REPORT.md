# FarmFelo (ফার্মফেলো) — Responsive Testing Report (10 Verified Breakpoints)

> **Testing Method:** Automated real headless **Google Chromium** verification via Chrome DevTools Protocol (`Design/scripts/verify_and_capture.py`) inspecting live DOM `scrollWidth`, `innerWidth`, frozen Concept 06 SVG image load (`naturalWidth > 0`), active navigation shell visibility, and zero uncaught JavaScript runtime exceptions — followed by direct visual inspection of rendered screenshots.  
> **Raw Telemetry Artifact:** [test_results.json](./test_results.json)

---

## 1. Ten Required Breakpoints Verification Matrix

| # | Viewport | Device Class | Navigation Shell | Horizontal Overflow (`px`) | Concept 06 Logo Loaded | JS Errors | Proof Screenshot | Result |
|---:|---|---|---|---:|---|---:|---|---|
| 1 | **`360 × 640`** | Compact Android Phone | Android 5-Tab Bottom Nav + FAB | `0 px` | Yes (`0` broken) | `0` | [bp-360x640-bn.png](../Screenshots/Responsive/bp-360x640-bn.png) | **PASS** |
| 2 | **`390 × 844`** | Standard Android Phone | Android 5-Tab Bottom Nav + FAB | `0 px` | Yes (`0` broken) | `0` | [bp-390x844-bn.png](../Screenshots/Responsive/bp-390x844-bn.png) | **PASS** |
| 3 | **`430 × 932`** | Large Android Phone | Android 5-Tab Bottom Nav + FAB | `0 px` | Yes (`0` broken) | `0` | [bp-430x932-bn.png](../Screenshots/Responsive/bp-430x932-bn.png) | **PASS** |
| 4 | **`600 × 960`** | Small Tablet / Phablet | Hybrid Touch Topbar + Bottom Nav | `0 px` | Yes (`0` broken) | `0` | [bp-600x960-bn.png](../Screenshots/Responsive/bp-600x960-bn.png) | **PASS** |
| 5 | **`800 × 1280`** | Android Tablet (8–10") | Tablet 2-Col Grid + Bottom Nav | `0 px` | Yes (`0` broken) | `0` | [bp-800x1280-bn.png](../Screenshots/Responsive/bp-800x1280-bn.png) | **PASS** |
| 6 | **`1024 × 768`** | Compact Desktop / Tablet Landscape | Collapsible Left Sidebar (`224px`) | `0 px` | Yes (`0` broken) | `0` | [bp-1024x768-bn.png](../Screenshots/Responsive/bp-1024x768-bn.png) | **PASS** |
| 7 | **`1280 × 720`** | HD Windows Laptop | Collapsible Left Sidebar (`256px`) | `0 px` | Yes (`0` broken) | `0` | [bp-1280x720-bn.png](../Screenshots/Responsive/bp-1280x720-bn.png) | **PASS** |
| 8 | **`1366 × 768`** | Standard Bangladesh Laptop | Collapsible Left Sidebar (`256px`) | `0 px` | Yes (`0` broken) | `0` | [bp-1366x768-bn.png](../Screenshots/Responsive/bp-1366x768-bn.png) | **PASS** |
| 9 | **`1600 × 900`** | Wide Desktop Monitor | Expanded Sidebar + Wide Max-Width | `0 px` | Yes (`0` broken) | `0` | [bp-1600x900-bn.png](../Screenshots/Responsive/bp-1600x900-bn.png) | **PASS** |
| 10 | **`1920 × 1080`** | Full HD Windows Monitor | Full Workspace + Split Detail Panel | `0 px` | Yes (`0` broken) | `0` | [bp-1920x1080-bn.png](../Screenshots/Responsive/bp-1920x1080-bn.png) | **PASS** |

---

## 2. Visual Defects Caught & Fixed During QA Pass

During visual inspection of the initial render pass, three real layout issues were identified and immediately corrected before final verification:

1. **Sidebar Group Header Vertical Compression (`720px–900px` heights):** `.nav-section-title` lacked `flex-shrink: 0`, causing slight vertical compression when 15 nav destinations scrolled inside `100vh`. Fixed by setting `flex-shrink: 0` on both `.nav-section-title` and `.nav-item`.
2. **Poultry 3-Column Grid Squeezing Beside Open Detail Drawer (`1440px`):** Opening the `410px` right contextual panel left `~774px` for 3 Poultry cards. Fixed via `.workspace-body:has(.detail-panel.open) .grid-3 { grid-template-columns: repeat(2, minmax(0, 1fr)); }` so content gracefully reflows to spacious 2-column layouts whenever a side drawer opens.
3. **Dark Theme Swatch Caption Sync (`Design System` Screen):** Updated the first three swatch HEX labels to dynamically display the lifted Dark Mode tokens (`#E6ECEF`, `#6AB88D`, `#EA8260`) when Dark Theme is active and balanced the 8 swatches into an even 4×2 grid.

## 3. Additional Cross-Script & Dark-Mode Responsive Checks
- `360 × 640` English Livestock Table → automatic touch list conversion (`0 px` overflow).
- `390 × 844` Bangla Veterinary Desk Dark Mode → clean contrast, readable SOAP cards (`0 px` overflow).
- `1366 × 768` English Dark Mode Dashboard → balanced desktop grid (`0 px` overflow).
