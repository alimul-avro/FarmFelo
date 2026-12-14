"""
Generates the polished Visual Brand Guide (HTML + PNG + Vector PDF)
and refreshes the Comparison Sheet after the 92.0/100 score alignment.
"""
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SCRIPT_DIR)
from brand_data import PALETTES, CONCEPTS, sym_c06, sym_c03
from build_brand_assets import furi, hex_to_rgb, wcag_ratio, build_comparison_sheet_html, build_concept_svgs
from cdp_renderer import CDPRenderer, CHROME_EXE, EDGE_EXE

ROOT = r"d:\Projects\FarmFelo\Branding"
BG_DIR = os.path.join(ROOT, "Brand-Guide")
COMP_DIR = os.path.join(ROOT, "Comparison")


def build_palette_card(p):
    rows = [
        ("Primary", p["primary_name"], p["primary"], f"{wcag_ratio(p['primary'], p['bg_light']):.1f}:1 on Light"),
        ("Secondary", p["secondary_name"], p["secondary"], f"{wcag_ratio(p['secondary'], p['bg_light']):.1f}:1 on Light"),
        ("Accent", p["accent_name"], p["accent"], "Focal & vitality"),
        ("Light BG", "Light Canvas", p["bg_light"], f"Text {wcag_ratio(p['text_primary_light'], p['bg_light']):.1f}:1 AAA"),
        ("Dark BG", "Dark Canvas", p["bg_dark"], f"Text {wcag_ratio(p['text_primary_dark'], p['bg_dark']):.1f}:1 AAA"),
        ("Semantic", "Positive / Warn", p["positive"], f"Warn {p['warning']}"),
    ]
    sw = ""
    for role, nm, hx, note in rows:
        bdr = "border:1px solid #D8D3C8;" if hx.upper() in ("#F7F5F0", "#F6F8F7", "#FAF7F2") else ""
        if role == "Semantic":
            chip = f'<div class="sw-split"><span style="background:{p["positive"]};"></span><span style="background:{p["warning"]};"></span><span style="background:{p["critical"]};"></span></div>'
        else:
            chip = f'<div class="sw-chip" style="background:{hx}; {bdr}"></div>'
        sw += f'''
        <div class="sw-item">
          {chip}
          <div class="sw-t1">{role} • {nm}</div>
          <div class="sw-t2">{hx} &nbsp;({note})</div>
        </div>'''
    return f'''
    <div class="pal-card">
      <div class="pal-head" style="border-left:5px solid {p['primary']};">
        <div class="pal-name">{p["name_en"]} <span>({p["name_bn"]})</span></div>
        <div class="pal-desc">{p["inspiration"]}</div>
      </div>
      <div class="sw-grid">{sw}</div>
    </div>'''


def build_visual_guide_html():
    c06_svg = open(os.path.join(ROOT, "Concepts", "Concept-06", "svg", "lockup-bilingual-horizontal-light.svg"), encoding="utf-8").read().split("?>", 1)[-1]
    c03_svg = open(os.path.join(ROOT, "Concepts", "Concept-03", "svg", "lockup-bilingual-horizontal-light.svg"), encoding="utf-8").read().split("?>", 1)[-1]
    c06_dark = open(os.path.join(ROOT, "Concepts", "Concept-06", "svg", "lockup-bilingual-horizontal-dark.svg"), encoding="utf-8").read().split("?>", 1)[-1]

    pal_cards = "".join(build_palette_card(PALETTES[k]) for k in ("mati_shobuj", "river_leaf", "ink_harvest"))

    clear_grid = f'''<svg viewBox="0 0 360 150" xmlns="http://www.w3.org/2000/svg" style="width:100%;height:auto;display:block;">
      <rect x="0" y="0" width="360" height="150" rx="12" fill="#FAF7F2"/>
      <!-- Clear-space shaded border (1x = 20px around symbol box) -->
      <rect x="18" y="18" width="324" height="114" fill="none" stroke="#C85D3B" stroke-dasharray="4,3" stroke-width="1.2"/>
      <rect x="38" y="38" width="284" height="74" fill="none" stroke="#1C252C" stroke-opacity="0.25" stroke-width="1"/>
      <rect x="18" y="18" width="20" height="20" fill="#C85D3B" fill-opacity="0.18"/>
      <rect x="322" y="112" width="20" height="20" fill="#C85D3B" fill-opacity="0.18"/>
      <text x="23" y="31" font-family="IBMPlexMono" font-size="9" fill="#C85D3B" font-weight="600">x</text>
      <text x="327" y="125" font-family="IBMPlexMono" font-size="9" fill="#C85D3B" font-weight="600">x</text>
      <g transform="translate(46,38) scale(0.74)">{sym_c06("#1C252C", "#3D6B52", "#C85D3B")}</g>
      <text x="136" y="79" font-family="HindSiliguri" font-weight="700" font-size="36" fill="#1A2227">ফার্মফেলো</text>
      <text x="138" y="102" font-family="Manrope" font-weight="700" font-size="16" fill="#1C252C" letter-spacing="0.4">FarmFelo</text>
      <text x="18" y="143" font-family="Inter" font-size="8.2" fill="#5A656C">Minimum clear space = 1x (20% of symbol height) on all sides • Shown with Matra Seal</text>
    </svg>'''

    return f'''<!DOCTYPE html>
<html lang="bn">
<head>
<meta charset="utf-8">
<title>FarmFelo (ফার্মফেলো) — Brand Identity Guide Draft</title>
<style>
@font-face {{ font-family: 'HindSiliguri'; src: url('{furi("HindSiliguri/HindSiliguri-Regular.ttf")}'); font-weight: 400; }}
@font-face {{ font-family: 'HindSiliguri'; src: url('{furi("HindSiliguri/HindSiliguri-Bold.ttf")}'); font-weight: 700; }}
@font-face {{ font-family: 'NotoSansBengali'; src: url('{furi("NotoSansBengali/NotoSansBengali-Variable.ttf")}'); font-weight: 100 900; }}
@font-face {{ font-family: 'PlusJakartaSans'; src: url('{furi("PlusJakartaSans/PlusJakartaSans-Variable.ttf")}'); font-weight: 200 800; }}
@font-face {{ font-family: 'Manrope'; src: url('{furi("Manrope/Manrope-Variable.ttf")}'); font-weight: 200 800; }}
@font-face {{ font-family: 'Inter'; src: url('{furi("Inter/Inter-Variable.ttf")}'); font-weight: 100 900; }}
@font-face {{ font-family: 'IBMPlexMono'; src: url('{furi("IBMPlexMono/IBMPlexMono-Medium.ttf")}'); font-weight: 500; }}

@page {{ size: 1600px 2120px; margin: 0; }}
* {{ box-sizing: border-box; }}
body {{
  margin: 0; padding: 44px 48px; width: 1600px; min-height: 2120px;
  background: #EFECE5; color: #17211C; font-family: 'Inter', 'NotoSansBengali', sans-serif;
}}
.top {{
  background: #16231D; color: #F2F5F3; border-radius: 18px; padding: 30px 36px;
  display: flex; justify-content: space-between; align-items: center; margin-bottom: 24px;
}}
.top .eyebrow {{ font-size: 11px; letter-spacing: 0.14em; text-transform: uppercase; color: #95B8A5; font-weight: 700; margin-bottom: 6px; }}
.top h1 {{ font-family: 'PlusJakartaSans', 'HindSiliguri', sans-serif; font-size: 34px; margin: 0; }}
.top p {{ margin: 6px 0 0; font-size: 14px; color: #C9D7CF; max-width: 780px; }}
.top-badge {{
  background: rgba(255,255,255,0.09); border: 1px solid rgba(255,255,255,0.18);
  padding: 12px 18px; border-radius: 12px; text-align: right; font-size: 12px; line-height: 1.55;
}}
.sec {{
  background: #FFFFFF; border: 1px solid #DFDAD0; border-radius: 16px; padding: 22px 26px; margin-bottom: 20px;
}}
.sec-h {{
  font-size: 11px; font-weight: 700; letter-spacing: 0.12em; text-transform: uppercase;
  color: #1B4D3E; margin: 0 0 14px; display: flex; justify-content: space-between;
}}
.two-col {{ display: grid; grid-template-columns: 1.1fr 1fr; gap: 22px; }}
.three-col {{ display: grid; grid-template-columns: repeat(3, 1fr); gap: 18px; }}
.four-col {{ display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; }}

.rule-box {{
  background: #FAF8F4; border: 1px solid #E6E2D9; border-radius: 12px; padding: 14px 16px;
}}
.rule-box h4 {{ margin: 0 0 6px; font-size: 13px; }}
.rule-box p, .rule-box li {{ font-size: 12px; line-height: 1.55; color: #404E47; margin: 0; }}
.rule-box ul {{ padding-left: 16px; margin: 6px 0 0; }}

.dont-card {{
  border-radius: 12px; border: 1px solid #EAD7D1; background: #FDF8F6; padding: 14px;
  display: flex; flex-direction: column; align-items: center; gap: 10px; text-align: center;
}}
.dont-stage {{ height: 74px; display: flex; align-items: center; justify-content: center; width: 100%; overflow: hidden; }}
.dont-lbl {{ font-size: 11px; font-weight: 700; color: #9E3422; }}

.pal-card {{ background: #FAF9F6; border: 1px solid #E4DFD5; border-radius: 13px; padding: 16px; }}
.pal-head {{ padding-left: 12px; margin-bottom: 12px; }}
.pal-name {{ font-family: 'PlusJakartaSans', 'HindSiliguri', sans-serif; font-weight: 700; font-size: 15px; }}
.pal-name span {{ font-family: 'HindSiliguri', sans-serif; color: #3D6B52; }}
.pal-desc {{ font-size: 11.5px; color: #54635B; margin-top: 3px; line-height: 1.45; }}
.sw-grid {{ display: grid; grid-template-columns: 1fr 1fr; gap: 9px; }}
.sw-item {{ background: #fff; border: 1px solid #E8E4DC; border-radius: 8px; padding: 8px; }}
.sw-chip {{ height: 28px; border-radius: 5px; margin-bottom: 6px; }}
.sw-split {{ display: grid; grid-template-columns: 1fr 1fr 1fr; gap: 4px; height: 28px; margin-bottom: 6px; }}
.sw-split span {{ border-radius: 5px; }}
.sw-t1 {{ font-size: 10.5px; font-weight: 700; color: #19221D; }}
.sw-t2 {{ font-family: 'IBMPlexMono', monospace; font-size: 9.5px; color: #5C6B63; margin-top: 2px; }}

.type-scale {{ display: grid; grid-template-columns: 1.15fr 1fr; gap: 18px; }}
.ts-card {{ background: #FAF8F4; border: 1px solid #E5E0D6; border-radius: 12px; padding: 16px 20px; }}
.ts-row {{ padding: 8px 0; border-bottom: 1px dashed #E1DDD3; }}
.ts-row:last-child {{ border-bottom: none; }}
.ts-meta {{ font-family: 'IBMPlexMono', monospace; font-size: 10px; color: #5B6B63; margin-bottom: 3px; }}

table {{ width: 100%; border-collapse: collapse; font-size: 12px; }}
th, td {{ padding: 9px 12px; text-align: left; border-bottom: 1px solid #EAE6DD; vertical-align: top; }}
th {{ font-size: 10px; text-transform: uppercase; letter-spacing: 0.08em; color: #5B6A62; background: #F7F5F0; }}
.rec-row td {{ background: #F1F7F3; }}
.svg-inline svg {{ max-height: 54px; width: auto; display: block; }}
</style>
</head>
<body>
  <div class="top">
    <div>
      <div class="eyebrow">FarmFelo (ফার্মফেলো) • Initial Brand Identity Guide Draft • Stage 1 of 4</div>
      <h1>Brand Foundation, Usage Rules & Bilingual System</h1>
      <p>Bangla-first (<strong>ফার্মফেলো</strong>), English mandatory secondary (<strong>FarmFelo</strong>) — unified visual & editorial standards built to guide designers and Flutter developers without guesswork.</p>
    </div>
    <div class="top-badge">
      <strong>Status:</strong> Stage 1 Draft<br>
      Locks upon logo approval<br>
      Fonts: 100% SIL OFL 1.1
    </div>
  </div>

  <!-- Section 1: Name, Construction, Clear Space & Minimum Sizes -->
  <div class="sec">
    <div class="sec-h"><span>01 — Brand Name Rules, Clear Space & Minimum Sizes</span><span>Bangla-First Architecture</span></div>
    <div class="two-col">
      <div>{clear_grid}</div>
      <div style="display:grid; grid-template-columns:1fr 1fr; gap:12px;">
        <div class="rule-box">
          <h4>Official Spelling</h4>
          <p><strong>Bangla:</strong> ফার্মফেলো (valid Unicode; never split or visually reordered)<br>
          <strong>English:</strong> FarmFelo (exact CamelCase)<br>
          <strong>Never:</strong> Farmfelo, Farm Felo, ফার্ম ফেলো</p>
        </div>
        <div class="rule-box">
          <h4>Minimum Sizes</h4>
          <ul>
            <li>App Icon / Favicon: <strong>16px</strong> min (32px UI)</li>
            <li>BN / EN Lockup: <strong>110px</strong> wide (26mm print)</li>
            <li>Bilingual Lockup: <strong>140px</strong> wide (32mm print)</li>
          </ul>
        </div>
        <div class="rule-box">
          <h4>Light & Dark Rules</h4>
          <p>Always use dedicated <code>-light</code> assets on warm paper/white surfaces and <code>-dark</code> assets (with lifted dark-mode symbol values) on dark canvases. Text contrast always &ge; 12:1 AAA.</p>
        </div>
        <div class="rule-box">
          <h4>Platform Icon Rule</h4>
          <p>App icons (Android adaptive 48–512px & Windows <code>.ico</code> 16–256px) carry the standalone symbol ONLY—never embed wordmarks or taglines inside launcher icons.</p>
        </div>
      </div>
    </div>
  </div>

  <!-- Section 2: Correct & Incorrect Usage -->
  <div class="sec">
    <div class="sec-h"><span>02 — Incorrect Logo Usage (Never Do)</span><span>Brand Protection</span></div>
    <div class="four-col">
      <div class="dont-card">
        <div class="dont-stage"><div class="svg-inline" style="transform:scaleX(1.42) scaleY(0.75);">{c06_svg}</div></div>
        <div class="dont-lbl">✕ Never stretch or distort ratio</div>
      </div>
      <div class="dont-card">
        <div class="dont-stage"><div class="svg-inline" style="transform:rotate(-11deg);">{c06_svg}</div></div>
        <div class="dont-lbl">✕ Never tilt or rotate lockups</div>
      </div>
      <div class="dont-card">
        <div class="dont-stage" style="background:#16231D; border-radius:8px; padding:6px;"><div class="svg-inline">{c06_svg}</div></div>
        <div class="dont-lbl">✕ Never put light-mode ink on dark bg</div>
      </div>
      <div class="dont-card">
        <div class="dont-stage" style="font-family:'HindSiliguri'; font-weight:700; font-size:28px; letter-spacing:8px; color:#E11D48;">ফার্মফেলো</div>
        <div class="dont-lbl">✕ Never track Bengali or use flag red</div>
      </div>
    </div>
  </div>

  <!-- Section 3: All 3 Color Directions -->
  <div class="sec">
    <div class="sec-h"><span>03 — Three Coordinated Color Directions</span><span>WCAG 2.1 Verified • Zero Flag Clichés</span></div>
    <div class="three-col">
      {pal_cards}
    </div>
  </div>

  <!-- Section 4: Bilingual Typography & Voice -->
  <div class="sec">
    <div class="sec-h"><span>04 — Bilingual Typography Hierarchy & Natural Application Copy</span><span>SIL OFL 1.1 Commercial-Safe</span></div>
    <div class="type-scale">
      <div class="ts-card">
        <div class="ts-row">
          <div class="ts-meta">BANGLA DISPLAY • HIND SILIGURI BOLD (700) • TRACKING 0</div>
          <div style="font-family:'HindSiliguri'; font-weight:700; font-size:28px; line-height:1.25;">প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব।</div>
        </div>
        <div class="ts-row">
          <div class="ts-meta">ENGLISH DISPLAY • PLUS JAKARTA SANS BOLD (700) • -0.02EM</div>
          <div style="font-family:'PlusJakartaSans'; font-weight:700; font-size:21px; color:#1B4D3E;">Care for every animal. Clarity for every farm.</div>
        </div>
        <div class="ts-row">
          <div class="ts-meta">BANGLA BODY • NOTO SANS BENGALI (400/500) • LINE-HEIGHT 1.6</div>
          <div style="font-family:'NotoSansBengali'; font-size:14.5px; line-height:1.6;">আগামীকাল টিকার তারিখ: গাভী #১০৪ (খুরারোগ বুস্টার)। ইন্টারনেট ছাড়াই সংরক্ষিত চিকিৎসা নির্দেশিকা ও রোগের প্রাথমিক তথ্য পড়ুন।</div>
        </div>
        <div class="ts-row">
          <div class="ts-meta">DATA & LEDGER • IBM PLEX MONO + TABULAR BENGALI NUMERALS</div>
          <div style="font-family:'IBMPlexMono','NotoSansBengali'; font-size:13px; color:#0F4C5C;">৳ ১,৪৮,৫০০ • BDT 148,500 • FCR 1.82 • Dose 2.5 mg/kg • #FF-0482</div>
        </div>
      </div>
      <div class="ts-card">
        <div class="ts-meta" style="margin-bottom:8px;">BILINGUAL VOICE COMPARISON — NATURAL APPLICATION COPY</div>
        <table>
          <thead><tr><th>Screen / Context</th><th>Bangla Primary</th><th>English Mandatory</th></tr></thead>
          <tbody>
            <tr><td><strong>Welcome</strong></td><td>ফার্মফেলোতে স্বাগতম। প্রাণীর যত্ন আর হিসাব শুরু করুন সহজভাবে।</td><td>Welcome to FarmFelo. Keep care and records in calm order.</td></tr>
            <tr><td><strong>Poultry Batch</strong></td><td>সোনালি ব্যাচ–০৭ (দিন ২৮): গড় ওজন ৬৪০ গ্রাম, FCR ১.৮২।</td><td>Sonali Batch 07 (Day 28): Avg 640 g, FCR 1.82.</td></tr>
            <tr><td><strong>Pet Card</strong></td><td>মিনি (বিড়াল): পরবর্তী র‍্যাবিস টিকা ১৪ ডিসেম্বর।</td><td>Mini (Cat): Next rabies vaccine on 14 Dec.</td></tr>
            <tr><td><strong>Vet Reference</strong></td><td>ইন্টারনেট ছাড়াই সংরক্ষিত চিকিৎসা নির্দেশিকা পড়ুন।</td><td>Read saved clinical guides offline anytime.</td></tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>

  <!-- Section 5: Tagline Recommendations -->
  <div class="sec" style="margin-bottom:0;">
    <div class="sec-h"><span>05 — Bilingual Tagline Options (Top 6 Pairs + Creative Director Pick)</span><span>Species-Broad & Timeless</span></div>
    <table>
      <thead><tr><th style="width:14%;">Rank</th><th style="width:36%;">Bangla Tagline (Primary)</th><th style="width:30%;">English Tagline (Mandatory)</th><th>Fit Across Entire Platform</th></tr></thead>
      <tbody>
        <tr class="rec-row"><td><strong>#1 Recommended</strong></td><td><strong>প্রতিটি প্রাণীর যত্ন, পুরো খামারের স্পষ্ট হিসাব।</strong></td><td><strong>Care for every animal. Clarity for every farm.</strong></td><td>Covers cattle, poultry, pets, vets & farm finance effortlessly.</td></tr>
        <tr><td>#2 Warm Companion</td><td>খামারের কাজ, প্রাণীর যত্ন—সবই থাকুক গুছিয়ে।</td><td>Your animals and your farm, kept in calm order.</td><td>Warmest natural Bangla; great for onboarding hero copy.</td></tr>
        <tr><td>#3 Clinical Short</td><td>যত্নে মনোযোগ, ব্যবস্থাপনায় স্বচ্ছতা।</td><td>Thoughtful care. Clearer records.</td><td>Ultra-concise; strong for vet clinic & dashboard footers.</td></tr>
        <tr><td>#4 "Felo" Partner</td><td>প্রাণীর পরিচর্যা ও খামার পরিচালনার নির্ভরযোগ্য সঙ্গী।</td><td>A steady companion for animal care and farm work.</td><td>Echoes "Felo" (সঙ্গী) naturally without promotional hype.</td></tr>
        <tr><td>#5 Unified Hub</td><td>হিসাব, স্বাস্থ্য ও তথ্য—প্রাণীর সবকিছু এক ঠিকানায়।</td><td>Health, records, and reference—kept in one place.</td><td>Highlights veterinary knowledge alongside daily farm ledger.</td></tr>
        <tr><td>#6 Grounded Daily</td><td>প্রাণীর সুস্থতায়, খামারের প্রতিদিনের কাজে।</td><td>Built for animal health and everyday farm work.</td><td>Humble, grounded, trustworthy everyday voice.</td></tr>
      </tbody>
    </table>
  </div>
</body>
</html>'''


def main():
    os.makedirs(BG_DIR, exist_ok=True)
    # Refresh Comparison Sheet HTML (with fixed 92.0/100 text)
    all_svgs = {}
    for c in CONCEPTS:
        all_svgs[c["slug"]] = build_concept_svgs(c)
    comp_html = os.path.join(COMP_DIR, "FarmFelo-Concepts-Comparison-Sheet.html")
    with open(comp_html, "w", encoding="utf-8") as f:
        f.write(build_comparison_sheet_html(all_svgs))

    guide_html = os.path.join(BG_DIR, "FarmFelo-Brand-Guide-Visual.html")
    with open(guide_html, "w", encoding="utf-8") as f:
        f.write(build_visual_guide_html())

    cdp = CDPRenderer(CHROME_EXE)
    cdp.start()
    try:
        cdp.render_batch([
            {"kind": "html_png", "html_file": guide_html, "width": 1600, "height": 2120, "wait": 0.45,
             "out": os.path.join(BG_DIR, "FarmFelo-Brand-Guide-Visual.png")},
            {"kind": "html_pdf", "html_file": guide_html, "width": 1600, "height": 2120, "wait": 0.3,
             "out": os.path.join(BG_DIR, "FarmFelo-Brand-Guide-Visual.pdf")},
            {"kind": "html_png", "html_file": comp_html, "width": 1720, "height": 1860, "wait": 0.45,
             "out": os.path.join(COMP_DIR, "FarmFelo-Concepts-Comparison-Sheet.png")},
            {"kind": "html_pdf", "html_file": comp_html, "width": 1720, "height": 1860, "wait": 0.3,
             "out": os.path.join(COMP_DIR, "FarmFelo-Concepts-Comparison-Sheet.pdf")},
        ])
    finally:
        cdp.stop()

    edge = CDPRenderer(EDGE_EXE)
    edge.start()
    try:
        edge.render_batch([
            {"kind": "html_png", "html_file": comp_html, "width": 1720, "height": 1860, "wait": 0.45,
             "out": os.path.join(COMP_DIR, "Cross-Viewer-SVG-Verification-Edge.png")},
        ])
    finally:
        edge.stop()
    print("Visual Brand Guide & updated Comparison Sheet rendered cleanly!")


if __name__ == "__main__":
    main()
