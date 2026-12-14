# FarmFelo (ফার্মফেলো) — Stage 2 UI/UX Design Package

> **Approved Brand:** Concept 06 — Matra Seal (`মাত্রা মুদ্রা`) | Ink & Harvest (`কালি ও ফসল`)  
> **Languages:** Bangla First (`বাংলা`) • English Mandatory Secondary (`English`)  
> **Platforms:** Windows Desktop/Laptop & Android Phones/Tablets

---

## How to Run the Interactive Prototype Locally

### Option 1 — Instant Direct Open (Zero Server Needed)
Double-click or open in Chrome / Edge:  
`d:\Projects\FarmFelo\Design\Prototype\index.html`

### Option 2 — Local HTTP Server (Recommended for Full DevTools & Print Testing)
Double-click [`Prototype/Start-Prototype.bat`](./Prototype/Start-Prototype.bat) or run:
```powershell
cd d:\Projects\FarmFelo
python -m http.server 8765 --bind 127.0.0.1
```
Then open: `http://127.0.0.1:8765/Design/Prototype/`

**Tips while reviewing the prototype:**
- Click **`EN` / `বাংলা`** in the top bar to switch languages live.
- Click the **Moon / Sun** button (or go to **Settings → Theme**) to switch **Light / Dark / System**.
- Switch user roles (**খামার মালিক / কর্মী / পোষা প্রাণীর মালিক / ভেটেরিনারি চিকিৎসক**) from the top-right dropdown to see permission-aware navigation.
- Click **৮টি মূল ব্যবহারপ্রবাহ / 8 Guided UX Flows** on the Dashboard to step through all 8 end-to-end user journeys.
- Resize your browser window from `1920px` down to `360px` to test live Windows Desktop ↔ Android Touch responsiveness.

---

## Stage 2 Deliverables Map

- **[DESIGN_SYSTEM.md](./DESIGN_SYSTEM.md)** — Complete Concept 06 design tokens, Light/Dark color architecture, Bangla/English typography scale, and 35-component library.
- **[Design-System/Tokens/tokens.json](./Design-System/Tokens/tokens.json)** — Machine-readable design tokens ready for Stage 3/4 Flutter architecture.
- **[SCREEN_INVENTORY.md](./SCREEN_INVENTORY.md)** — Full 16-module (A–P) screen inventory across Desktop & Android.
- **[UX_FLOWS.md](./UX_FLOWS.md)** — Complete Windows/Android navigation maps, role matrix, and Mermaid diagrams for all 8 end-to-end flows.
- **[Responsive/RESPONSIVE_TESTING_REPORT.md](./Responsive/RESPONSIVE_TESTING_REPORT.md)** — Real headless Chromium test report across all 10 required breakpoints (`360×640` to `1920×1080`) + [test_results.json](./Responsive/test_results.json).
- **[Documentation/ACCESSIBILITY_REVIEW.md](./Documentation/ACCESSIBILITY_REVIEW.md)** — WCAG 2.1 AA/AAA contrast audit, non-color status redundancy, Bangla legibility & Android touch ergonomics.
- **[Documentation/IMPLEMENTATION_NOTES.md](./Documentation/IMPLEMENTATION_NOTES.md)** — Stage 3/4 Flutter handoff guide (strictly design notes — no production Flutter code created yet).
- **[DESIGN_APPROVAL_REPORT.md](./DESIGN_APPROVAL_REPORT.md)** — Stage 2 sign-off summary, prototype disclosures & approval checklist.
- **[Screenshots/](./Screenshots/)** — 42 verified Chromium captures organized into `Desktop/`, `Android/`, `Themes/`, `Responsive/` (all 10 breakpoints), and `Modules/` (all 16 modules).
- **[scripts/verify_and_capture.py](./scripts/verify_and_capture.py)** — Reproducible automated Chromium QA & screenshot verification runner.
