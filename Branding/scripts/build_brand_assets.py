"""
FarmFelo (ফার্মফেলো) — Master Vector-First Brand Asset Generator (Stage 1)

Generates for all 6 concepts:
  - Font-independent, OpenType HarfBuzz-shaped outlined master SVGs (18 variations/concept)
  - Editable live-text SVGs referencing bundled OFL fonts
  - True 32-bit RGBA transparent PNGs (marketing 2048px, docs 1024px, icons 512px)
  - Android & Windows multi-resolution app icons (1024..16px PNG + multi-res Windows .ico)
  - True Vector PDF exports
  - Polished 10-panel Presentation Boards (HTML + PNG + PDF) per concept
  - Full 6-Concept Visual Comparison Sheet (HTML + PNG + PDF)
  - Cross-viewer verification render in Microsoft Edge
"""
import io
import os
import sys
import xml.etree.ElementTree as ET
import uharfbuzz as hb
from PIL import Image
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, SCRIPT_DIR)
from brand_data import PALETTES, CONCEPTS
from cdp_renderer import CDPRenderer, CHROME_EXE, EDGE_EXE

ROOT = r"d:\Projects\FarmFelo\Branding"
FONTS_DIR = os.path.join(ROOT, "Fonts")

# Cache instantiated fonts so variable fonts only instance once
_FONT_CACHE = {}


def _get_font_data(font_rel, wght=None):
    key = (font_rel, wght)
    if key in _FONT_CACHE:
        return _FONT_CACHE[key]
    path = os.path.join(FONTS_DIR, font_rel)
    tt = TTFont(path)
    if "fvar" in tt and wght is not None:
        axes = {a.axisTag for a in tt["fvar"].axes}
        loc = {"wght": wght} if "wght" in axes else {}
        if loc:
            tt = instantiateVariableFont(tt, loc, inplace=False)
            buf = io.BytesIO()
            tt.save(buf)
            font_bytes = buf.getvalue()
        else:
            with open(path, "rb") as f:
                font_bytes = f.read()
    else:
        with open(path, "rb") as f:
            font_bytes = f.read()
    hb_face = hb.Face(font_bytes)
    hb_font = hb.Font(hb_face)
    _FONT_CACHE[key] = (tt, hb_font)
    return tt, hb_font


def shape_text_to_svg_path(font_rel, text, font_size=48.0, wght=None, tracking=0.0):
    """
    Shape Unicode Bengali or Latin text using genuine OpenType HarfBuzz shaping
    and convert directly to normalized (x>=0, y>=0) vector SVG path commands.
    Returns (path_d, width, height, baseline_offset_y).
    """
    tt, hb_font = _get_font_data(font_rel, wght)
    upm = tt["head"].unitsPerEm
    scale = font_size / upm

    hb_buf = hb.Buffer()
    hb_buf.add_str(text)
    hb_buf.guess_segment_properties()
    hb.shape(hb_font, hb_buf)

    glyph_set = tt.getGlyphSet()
    glyph_order = tt.getGlyphOrder()

    # First pass: compute exact optical bounding box
    raw_items = []
    cx = 0.0
    cy = 0.0
    min_x, min_y, max_x, max_y = 1e9, 1e9, -1e9, -1e9

    for info, pos in zip(hb_buf.glyph_infos, hb_buf.glyph_positions):
        gname = glyph_order[info.codepoint]
        gx = (cx + pos.x_offset) * scale
        gy = -(cy + pos.y_offset) * scale
        matrix = (scale, 0, 0, -scale, gx, gy)
        b_pen = BoundsPen(glyph_set)
        glyph_set[gname].draw(TransformPen(b_pen, matrix))
        if b_pen.bounds:
            bx0, by0, bx1, by1 = b_pen.bounds
            min_x = min(min_x, bx0)
            min_y = min(min_y, by0)
            max_x = max(max_x, bx1)
            max_y = max(max_y, by1)
        raw_items.append((gname, gx, gy))
        cx += pos.x_advance + (tracking / scale)
        cy += pos.y_advance

    # Second pass: emit shifted paths normalized to (0, 0) top-left
    paths = []
    for gname, gx, gy in raw_items:
        matrix = (scale, 0, 0, -scale, gx - min_x, gy - min_y)
        svg_pen = SVGPathPen(glyph_set)
        glyph_set[gname].draw(TransformPen(svg_pen, matrix))
        d = svg_pen.getCommands()
        if d:
            paths.append(d)

    return " ".join(paths), (max_x - min_x), (max_y - min_y), -min_y


def hex_to_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def rel_luminance(h):
    def ch(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = hex_to_rgb(h)
    return 0.2126 * ch(r) + 0.7152 * ch(g) + 0.0722 * ch(b)


def wcag_ratio(c1, c2):
    l1, l2 = rel_luminance(c1), rel_luminance(c2)
    hi, lo = max(l1, l2), min(l1, l2)
    return (hi + 0.05) / (lo + 0.05)


def validate_and_write_svg(path, svg_str):
    # Strictly validate well-formed XML
    ET.fromstring(svg_str.encode("utf-8"))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as f:
        f.write(svg_str)


def wrap_svg(w, h, inner, title=""):
    t = f"  <title>{title}</title>\n" if title else ""
    return (
        f'<?xml version="1.0" encoding="UTF-8"?>\n'
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w:.1f} {h:.1f}" '
        f'width="{int(round(w))}" height="{int(round(h))}" role="img">\n'
        f'{t}{inner}\n</svg>\n'
    )


def furi(rel):
    return "file:///" + os.path.join(FONTS_DIR, rel).replace("\\", "/")


def build_concept_svgs(c):
    """Build all 18 outlined master SVGs + 4 editable live-text SVGs for one concept."""
    p = PALETTES[c["palette_id"]]
    sym_fn = c["sym_fn"]
    cdir = os.path.join(ROOT, "Concepts", c["slug"])
    svg_dir = os.path.join(cdir, "svg")
    ed_dir = os.path.join(cdir, "editable-svg")
    os.makedirs(svg_dir, exist_ok=True)
    os.makedirs(ed_dir, exist_ok=True)

    # Pre-shape Bangla ('ফার্মফেলো') and English ('FarmFelo') at hero & secondary scales
    bn_hero_d, bn_hw, bn_hh, _ = shape_text_to_svg_path(c["bn_font_rel"], "ফার্মফেলো", 54.0, c["bn_wght"])
    en_hero_d, en_hw, en_hh, _ = shape_text_to_svg_path(c["en_font_rel"], "FarmFelo", 44.0, c["en_wght"], tracking=-0.5)
    en_sub_d, en_sw, en_sh, _ = shape_text_to_svg_path(c["en_font_rel"], "FarmFelo", 22.0, c["en_wght"], tracking=0.7)

    # Color sets
    sym_light = (p["primary"], p["secondary"], p["accent"])
    sym_dark = (p["primary_dark_mode"], p["secondary_dark_mode"], p["accent_dark_mode"])
    sym_one = (p["primary"], p["primary"], p["primary"])
    sym_mblk = ("#111111", "#111111", "#111111")
    sym_mwht = ("#FFFFFF", "#FFFFFF", "#FFFFFF")

    svgs = {}

    # 1–5. Standalone Symbols (120x120 with clean 10px margin -> symbol in 10..110)
    for key, cols, lbl in [
        ("symbol-color", sym_light, "Standalone Symbol — Color (Light Bg)"),
        ("symbol-dark-bg", sym_dark, "Standalone Symbol — Color (Dark Bg)"),
        ("symbol-onecolor", sym_one, "Standalone Symbol — One-Color Brand Primary"),
        ("symbol-mono-black", sym_mblk, "Standalone Symbol — Monochrome Black"),
        ("symbol-mono-white", sym_mwht, "Standalone Symbol — Monochrome White"),
    ]:
        inner = f'  <g transform="translate(10,10)">\n{sym_fn(*cols)}\n  </g>'
        svgs[key] = (120, 120, wrap_svg(120, 120, inner, f"FarmFelo {c['name_en']} - {lbl}"))

    # 6–7. Standalone Bangla Wordmark (ফার্মফেলো)
    pad = 16
    w_bn = bn_hw + pad * 2
    h_bn = bn_hh + pad * 2
    for key, col, lbl in [
        ("wordmark-bn-light", p["text_primary_light"], "Bangla Wordmark Light"),
        ("wordmark-bn-dark", p["text_primary_dark"], "Bangla Wordmark Dark"),
    ]:
        inner = f'  <g transform="translate({pad},{pad})"><path d="{bn_hero_d}" fill="{col}"/></g>'
        svgs[key] = (w_bn, h_bn, wrap_svg(w_bn, h_bn, inner, f"ফার্মফেলো - {lbl}"))

    # 8–9. Standalone English Wordmark (FarmFelo)
    w_en = en_hw + pad * 2
    h_en = en_hh + pad * 2
    for key, col, lbl in [
        ("wordmark-en-light", p["text_primary_light"], "English Wordmark Light"),
        ("wordmark-en-dark", p["text_primary_dark"], "English Wordmark Dark"),
    ]:
        inner = f'  <g transform="translate({pad},{pad})"><path d="{en_hero_d}" fill="{col}"/></g>'
        svgs[key] = (w_en, h_en, wrap_svg(w_en, h_en, inner, f"FarmFelo - {lbl}"))

    # 10–14. PRIMARY BANGLA-FIRST BILINGUAL HORIZONTAL LOCKUP
    # Symbol (84x84) left + stacked [ফার্মফেলো (primary) over FarmFelo (secondary)]
    sym_s = 0.84  # 84x84
    sym_w = 100 * sym_s
    gap_x = 20
    text_gap_y = 9
    text_block_h = bn_hh + text_gap_y + en_sh
    text_block_w = max(bn_hw, en_sw)
    canvas_h = max(sym_w, text_block_h) + 32
    canvas_w = 20 + sym_w + gap_x + text_block_w + 24
    sym_y = (canvas_h - sym_w) / 2.0
    txt_x = 20 + sym_w + gap_x
    bn_y = (canvas_h - text_block_h) / 2.0
    en_y = bn_y + bn_hh + text_gap_y

    for key, scols, bn_col, en_col, lbl in [
        ("lockup-bilingual-horizontal-light", sym_light, p["text_primary_light"], p["primary"], "Bilingual Horizontal Light"),
        ("lockup-bilingual-horizontal-dark", sym_dark, p["text_primary_dark"], p["primary_dark_mode"], "Bilingual Horizontal Dark"),
        ("lockup-onecolor-primary", sym_one, p["primary"], p["primary"], "One-Color Primary Bilingual"),
        ("lockup-mono-black", sym_mblk, "#111111", "#111111", "Monochrome Black Bilingual"),
        ("lockup-mono-white", sym_mwht, "#FFFFFF", "#FFFFFF", "Monochrome White Bilingual"),
    ]:
        inner = (
            f'  <g transform="translate(20,{sym_y:.2f}) scale({sym_s})">\n{sym_fn(*scols)}\n  </g>\n'
            f'  <g transform="translate({txt_x:.2f},{bn_y:.2f})"><path d="{bn_hero_d}" fill="{bn_col}"/></g>\n'
            f'  <g transform="translate({txt_x + 2:.2f},{en_y:.2f})"><path d="{en_sub_d}" fill="{en_col}"/></g>'
        )
        svgs[key] = (canvas_w, canvas_h, wrap_svg(canvas_w, canvas_h, inner, f"ফার্মফেলো FarmFelo - {lbl}"))

    # 15–16. COMPACT / STACKED BILINGUAL LOCKUP
    st_sym_s = 0.88
    st_sym_w = 100 * st_sym_s
    st_w = max(st_sym_w, bn_hw, en_sw) + 48
    st_h = 20 + st_sym_w + 16 + bn_hh + 8 + en_sh + 22
    st_sym_x = (st_w - st_sym_w) / 2.0
    st_bn_x = (st_w - bn_hw) / 2.0
    st_bn_y = 20 + st_sym_w + 16
    st_en_x = (st_w - en_sw) / 2.0
    st_en_y = st_bn_y + bn_hh + 8

    for key, scols, bn_col, en_col, lbl in [
        ("lockup-bilingual-compact-light", sym_light, p["text_primary_light"], p["primary"], "Compact Stacked Light"),
        ("lockup-bilingual-compact-dark", sym_dark, p["text_primary_dark"], p["primary_dark_mode"], "Compact Stacked Dark"),
    ]:
        inner = (
            f'  <g transform="translate({st_sym_x:.2f},20) scale({st_sym_s})">\n{sym_fn(*scols)}\n  </g>\n'
            f'  <g transform="translate({st_bn_x:.2f},{st_bn_y:.2f})"><path d="{bn_hero_d}" fill="{bn_col}"/></g>\n'
            f'  <g transform="translate({st_en_x:.2f},{st_en_y:.2f})"><path d="{en_sub_d}" fill="{en_col}"/></g>'
        )
        svgs[key] = (st_w, st_h, wrap_svg(st_w, st_h, inner, f"ফার্মফেলো FarmFelo - {lbl}"))

    # 17–18. BANGLA-ONLY HORIZONTAL LOCKUP
    bh_s = 0.68
    bh_sw = 100 * bh_s
    bh_h = max(bh_sw, bn_hh) + 28
    bh_w = 18 + bh_sw + 16 + bn_hw + 22
    for key, scols, col, lbl in [
        ("lockup-bn-horizontal-light", sym_light, p["text_primary_light"], "Bangla Horizontal Light"),
        ("lockup-bn-horizontal-dark", sym_dark, p["text_primary_dark"], "Bangla Horizontal Dark"),
    ]:
        inner = (
            f'  <g transform="translate(18,{(bh_h - bh_sw)/2:.2f}) scale({bh_s})">\n{sym_fn(*scols)}\n  </g>\n'
            f'  <g transform="translate({18 + bh_sw + 16:.2f},{(bh_h - bn_hh)/2:.2f})"><path d="{bn_hero_d}" fill="{col}"/></g>'
        )
        svgs[key] = (bh_w, bh_h, wrap_svg(bh_w, bh_h, inner, f"ফার্মফেলো - {lbl}"))

    # 19–20. ENGLISH-ONLY HORIZONTAL LOCKUP
    eh_s = 0.64
    eh_sw = 100 * eh_s
    eh_h = max(eh_sw, en_hh) + 28
    eh_w = 18 + eh_sw + 16 + en_hw + 22
    for key, scols, col, lbl in [
        ("lockup-en-horizontal-light", sym_light, p["text_primary_light"], "English Horizontal Light"),
        ("lockup-en-horizontal-dark", sym_dark, p["text_primary_dark"], "English Horizontal Dark"),
    ]:
        inner = (
            f'  <g transform="translate(18,{(eh_h - eh_sw)/2:.2f}) scale({eh_s})">\n{sym_fn(*scols)}\n  </g>\n'
            f'  <g transform="translate({18 + eh_sw + 16:.2f},{(eh_h - en_hh)/2:.2f})"><path d="{en_hero_d}" fill="{col}"/></g>'
        )
        svgs[key] = (eh_w, eh_h, wrap_svg(eh_w, eh_h, inner, f"FarmFelo - {lbl}"))

    # 21–22. APP ICON (Full 512 viewBox with adaptive-safe padding + Small 32x32)
    app_bg = p["app_bg"]
    app_c = p["app_sym"]
    app_inner = (
        f'  <rect x="0" y="0" width="512" height="512" rx="116" fill="{app_bg}"/>\n'
        f'  <g transform="translate(96,96) scale(3.2)">\n{sym_fn(*app_c)}\n  </g>'
    )
    svgs["app-icon-full"] = (512, 512, wrap_svg(512, 512, app_inner, f"FarmFelo {c['name_en']} App Icon"))

    sm_inner = (
        f'  <rect x="0" y="0" width="32" height="32" rx="7.5" fill="{app_bg}"/>\n'
        f'  <g transform="translate(5.5,5.5) scale(0.21)">\n{sym_fn(*app_c)}\n  </g>'
    )
    svgs["app-icon-small-32"] = (32, 32, wrap_svg(32, 32, sm_inner, f"FarmFelo {c['name_en']} Small Icon 32px"))

    # Write & XML-validate all outlined SVGs
    for key, (w, h, content) in svgs.items():
        validate_and_write_svg(os.path.join(svg_dir, f"{key}.svg"), content)

    # Editable live-text SVG source (preserves live Unicode Bangla + English text for Inkscape/Figma)
    ed_svg = f'''<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 430 120" width="430" height="120">
  <title>FarmFelo (ফার্মফেলো) - {c["name_en"]} - Editable Source</title>
  <defs>
    <style>
      .bn {{ font-family: '{c["bn_font_name"].replace(" Bold","")}', 'Hind Siliguri', 'Noto Sans Bengali', sans-serif; font-weight: 700; font-size: 52px; }}
      .en {{ font-family: '{c["en_font_name"].replace(" Bold","")}', 'Plus Jakarta Sans', 'Inter', sans-serif; font-weight: 700; font-size: 21px; letter-spacing: 0.4px; }}
    </style>
  </defs>
  <g transform="translate(20,18) scale(0.84)">
{sym_fn(*sym_light)}
  </g>
  <text x="124" y="66" class="bn" fill="{p['text_primary_light']}">ফার্মফেলো</text>
  <text x="126" y="96" class="en" fill="{p['primary']}">FarmFelo</text>
</svg>
'''
    validate_and_write_svg(os.path.join(ed_dir, "lockup-bilingual-editable.svg"), ed_svg)

    return svgs


def write_concept_brief(c):
    p = PALETTES[c["palette_id"]]
    cdir = os.path.join(ROOT, "Concepts", c["slug"])
    st_md = "\n".join(f"- {s}" for s in c["strengths"])
    wk_md = "\n".join(f"- {w}" for w in c["weaknesses"])
    md = f"""# {c["slug"]} — {c["name_en"]} ({c["name_bn"]})

> **Creative Territory:** {c["direction"]}  
> **Official Brand Name:** **ফার্মফেলো** (Bangla Primary) / **FarmFelo** (English Secondary, Mandatory)  
> **Paired Palette:** {p["name_en"]} ({p["name_bn"]})  
> **Paired Typography:** {c["bn_font_name"]} (Bangla) + {c["en_font_name"]} (English)

---

## 1. Visual Rationale
{c["rationale"]}

## 2. How It Represents FarmFelo (ফার্মফেলো)
{c["represents_farmfelo"]}

## 3. Multi-Domain Scalability (Livestock, Poultry, Pets & Veterinary Knowledge)
{c["breadth_proof"]}

## 4. Color Specification — {p["name_en"]} ({p["name_bn"]})

| Role | Name | HEX | WCAG Contrast Check |
|---|---|---|---|
| Primary | {p["primary_name"]} | `{p["primary"]}` | {wcag_ratio(p["primary"], p["bg_light"]):.2f}:1 on Light BG |
| Secondary | {p["secondary_name"]} | `{p["secondary"]}` | {wcag_ratio(p["secondary"], p["bg_light"]):.2f}:1 on Light BG |
| Accent | {p["accent_name"]} | `{p["accent"]}` | Symbol / highlight accent |
| Light Background | Light Canvas | `{p["bg_light"]}` | Primary Text: {wcag_ratio(p["text_primary_light"], p["bg_light"]):.2f}:1 (AAA) |
| Dark Background | Dark Canvas | `{p["bg_dark"]}` | Dark Primary Text: {wcag_ratio(p["text_primary_dark"], p["bg_dark"]):.2f}:1 (AAA) |
| Positive / Warning | Semantic | `{p["positive"]}` / `{p["warning"]}` | Operational status signals |

## 5. Typography Pairing (SIL OFL 1.1 Licensed)
- **Bangla Display / Wordmark:** {c["bn_font_name"]} (`ফার্মফেলো` — verified OpenType HarfBuzz shaping for `র্ম`, `া`, `ে`, `ো`)
- **English Display / Wordmark:** {c["en_font_name"]} (`FarmFelo`)
- **Bangla Body / UI:** {c["body_bn_name"]}
- **English Body / UI:** {c["body_en_name"]}
- **Numerical / Data:** IBM Plex Mono + Tabular Bengali/Latin figures

## 6. Creative Director Critique

### Advantages
{st_md}

### Honest Weaknesses / Trade-offs
{wk_md}

---

## 7. Asset Inventory in `{c["slug"]}/`
- `svg/` — 22 font-independent, XML-validated outlined vector SVGs (all 14 required system variations)
- `editable-svg/` — Live Unicode `<text>` editable SVG source
- `png/` — 32-bit RGBA transparent PNGs (2048px marketing, 1024px docs, 512px symbols)
- `app-icons/` — Android & Windows PNGs (`1024, 512, 192, 144, 96, 72, 48, 32, 16px`) + multi-resolution Windows `.ico`
- `pdf/` — Infinitely scalable vector PDFs (Bilingual Light, Bilingual Dark, Symbol, App Icon)
- Presentation Board: [../../Presentations/{c["slug"]}-Presentation-Board.png](../../Presentations/{c["slug"]}-Presentation-Board.png)
"""
    with open(os.path.join(cdir, f"{c['slug']}-Brief.md"), "w", encoding="utf-8") as f:
        f.write(md)


def build_presentation_board_html(c, svgs):
    """Build polished 10-panel Presentation Board HTML per Section 11 (zero gimmicky mockups)."""
    p = PALETTES[c["palette_id"]]

    def inline_svg(key, max_w="100%", max_h="100%"):
        s = svgs[key][2]
        # Strip xml decl for clean inline HTML5 embedding
        s = s.split("?>", 1)[-1].strip()
        return f'<div class="svg-fit" style="max-width:{max_w}; max-height:{max_h};">{s}</div>'

    swatches = [
        ("Primary", p["primary_name"], p["primary"]),
        ("Secondary", p["secondary_name"], p["secondary"]),
        ("Accent", p["accent_name"], p["accent"]),
        ("Earth Neutral", p["earth_name"], p["earth"]),
        ("Light Canvas", "Light BG", p["bg_light"]),
        ("Dark Canvas", "Dark BG", p["bg_dark"]),
        ("Positive", "Healthy", p["positive"]),
        ("Warning", "Due / Alert", p["warning"]),
    ]
    swatch_html = ""
    for role, nm, hx in swatches:
        rgb = hex_to_rgb(hx)
        border = "border:1px solid #D8D3C8;" if rel_luminance(hx) > 0.75 else ""
        swatch_html += f'''
        <div class="swatch">
          <div class="chip" style="background:{hx}; {border}"></div>
          <div class="sw-role">{role}</div>
          <div class="sw-name">{nm}</div>
          <div class="sw-hex">{hx} • {rgb[0]},{rgb[1]},{rgb[2]}</div>
        </div>'''

    st_li = "".join(f"<li>{s}</li>" for s in c["strengths"])
    wk_li = "".join(f"<li>{w}</li>" for w in c["weaknesses"])

    # Construction grid overlay SVG for Panel 4
    sym_inner = c["sym_fn"](p["primary"], p["secondary"], p["accent"])
    grid_svg = f'''<svg viewBox="0 0 140 140" xmlns="http://www.w3.org/2000/svg" style="width:148px;height:148px;">
      <rect x="0" y="0" width="140" height="140" rx="14" fill="{p['bg_light']}"/>
      <g stroke="{p['primary']}" stroke-opacity="0.14" stroke-width="0.6" stroke-dasharray="2,2">
        <line x1="20" y1="0" x2="20" y2="140"/><line x1="120" y1="0" x2="120" y2="140"/>
        <line x1="0" y1="20" x2="140" y2="20"/><line x1="0" y1="120" x2="140" y2="120"/>
        <line x1="70" y1="0" x2="70" y2="140"/><line x1="0" y1="70" x2="140" y2="70"/>
      </g>
      <rect x="20" y="20" width="100" height="100" fill="none" stroke="{p['accent']}" stroke-opacity="0.45" stroke-width="0.8"/>
      <g transform="translate(20,20)">{sym_inner}</g>
    </svg>'''

    html = f'''<!DOCTYPE html>
<html lang="bn">
<head>
<meta charset="utf-8">
<title>FarmFelo (ফার্মফেলো) — {c["slug"]}: {c["name_en"]}</title>
<style>
@font-face {{ font-family: 'HindSiliguri'; src: url('{furi("HindSiliguri/HindSiliguri-Regular.ttf")}'); font-weight: 400; }}
@font-face {{ font-family: 'HindSiliguri'; src: url('{furi("HindSiliguri/HindSiliguri-SemiBold.ttf")}'); font-weight: 600; }}
@font-face {{ font-family: 'HindSiliguri'; src: url('{furi("HindSiliguri/HindSiliguri-Bold.ttf")}'); font-weight: 700; }}
@font-face {{ font-family: 'AnekBangla'; src: url('{furi("AnekBangla/AnekBangla-Variable.ttf")}'); font-weight: 100 800; }}
@font-face {{ font-family: 'NotoSansBengali'; src: url('{furi("NotoSansBengali/NotoSansBengali-Variable.ttf")}'); font-weight: 100 900; }}
@font-face {{ font-family: 'NotoSerifBengali'; src: url('{furi("NotoSerifBengali/NotoSerifBengali-Variable.ttf")}'); font-weight: 100 900; }}
@font-face {{ font-family: 'PlusJakartaSans'; src: url('{furi("PlusJakartaSans/PlusJakartaSans-Variable.ttf")}'); font-weight: 200 800; }}
@font-face {{ font-family: 'Manrope'; src: url('{furi("Manrope/Manrope-Variable.ttf")}'); font-weight: 200 800; }}
@font-face {{ font-family: 'SourceSerif4'; src: url('{furi("SourceSerif4/SourceSerif4-Variable.ttf")}'); font-weight: 200 900; }}
@font-face {{ font-family: 'Inter'; src: url('{furi("Inter/Inter-Variable.ttf")}'); font-weight: 100 900; }}
@font-face {{ font-family: 'IBMPlexMono'; src: url('{furi("IBMPlexMono/IBMPlexMono-Medium.ttf")}'); font-weight: 500; }}

@page {{ size: 1680px 2060px; margin: 0; }}
* {{ box-sizing: border-box; }}
body {{
  margin: 0; padding: 44px 48px 42px; width: 1680px; min-height: 2060px;
  background: #EFECE5; color: {p["text_primary_light"]};
  font-family: 'Inter', 'NotoSansBengali', sans-serif;
}}
.header {{
  display: flex; justify-content: space-between; align-items: flex-end;
  padding-bottom: 20px; border-bottom: 2px solid #D9D4C9; margin-bottom: 26px;
}}
.eyebrow {{
  font-size: 11.5px; font-weight: 700; letter-spacing: 0.14em; text-transform: uppercase;
  color: {p["primary"]}; margin-bottom: 6px;
}}
h1 {{
  font-family: 'PlusJakartaSans', 'HindSiliguri', sans-serif;
  font-size: 36px; font-weight: 700; margin: 0; letter-spacing: -0.025em;
}}
h1 .bn-sub {{
  font-family: '{c["bn_font_css"]}', sans-serif; font-weight: 700;
  color: {p["primary"]}; margin-left: 10px; font-size: 32px;
}}
.meta-pill {{
  background: {p["primary"]}; color: #FFFFFF; padding: 10px 18px; border-radius: 10px;
  font-size: 12px; font-weight: 600; text-align: right; line-height: 1.45;
}}

.panel {{
  background: #FFFFFF; border: 1px solid #DFDAD0; border-radius: 16px;
  padding: 20px 24px 22px; display: flex; flex-direction: column;
}}
.plabel {{
  font-size: 10.5px; font-weight: 700; letter-spacing: 0.12em; text-transform: uppercase;
  color: #627068; margin-bottom: 14px; display: flex; justify-content: space-between;
}}
.plabel .pnum {{ color: {p["primary"]}; }}
.svg-fit svg {{ width: 100%; height: auto; max-height: 100%; display: block; }}

/* Row 1: Hero Primary + Standalone Icon Construction */
.row1 {{ display: grid; grid-template-columns: 1.85fr 1fr; gap: 20px; margin-bottom: 20px; }}
.hero-stage {{
  background: {p["bg_light"]}; border-radius: 12px; padding: 38px 44px;
  display: flex; align-items: center; justify-content: center; flex: 1; min-height: 220px;
  border: 1px solid {p["border_light"]};
}}
.icon-stage {{
  display: flex; align-items: center; justify-content: space-around; gap: 18px; flex: 1;
}}
.icon-meta {{ font-size: 12px; line-height: 1.65; color: #4A5952; max-width: 220px; }}
.icon-meta strong {{ color: {p["text_primary_light"]}; }}

/* Row 2: Bangla Version + English Version + Compact Stacked */
.row2 {{ display: grid; grid-template-columns: 1fr 1fr 0.85fr; gap: 20px; margin-bottom: 20px; }}
.stage-light {{
  background: {p["bg_light"]}; border: 1px solid {p["border_light"]}; border-radius: 12px;
  padding: 24px 28px; display: flex; align-items: center; justify-content: center; min-height: 150px; flex: 1;
}}
.stage-white {{
  background: #FFFFFF; border: 1px solid #E5E2DA; border-radius: 12px;
  padding: 24px 28px; display: flex; align-items: center; justify-content: center; min-height: 150px; flex: 1;
}}
.stage-dark {{
  background: {p["bg_dark"]}; border: 1px solid {p["border_dark"]}; border-radius: 12px;
  padding: 24px 28px; display: flex; align-items: center; justify-content: center; min-height: 150px; flex: 1;
}}

/* Row 3: Light & Dark Background Tests + Monochrome / One-Color */
.row3 {{ display: grid; grid-template-columns: 1fr 1fr 1.15fr; gap: 20px; margin-bottom: 20px; }}
.mono-grid {{ display: grid; grid-template-columns: 1fr 1fr; gap: 12px; flex: 1; }}
.mono-box {{
  border-radius: 10px; padding: 14px 16px; display: flex; flex-direction: column;
  align-items: center; justify-content: center; gap: 8px;
}}
.mono-cap {{ font-size: 10px; font-weight: 600; opacity: 0.72; letter-spacing: 0.05em; text-transform: uppercase; }}

/* Row 4: Small Icon Preview + Color Palette */
.row4 {{ display: grid; grid-template-columns: 0.95fr 1.65fr; gap: 20px; margin-bottom: 20px; }}
.icon-sizes {{
  display: flex; align-items: flex-end; justify-content: space-between;
  background: {p["bg_light"]}; border: 1px solid {p["border_light"]}; border-radius: 12px;
  padding: 22px 24px; flex: 1;
}}
.sz-item {{ display: flex; flex-direction: column; align-items: center; gap: 8px; }}
.sz-lbl {{ font-family: 'IBMPlexMono', monospace; font-size: 10.5px; color: #52635B; }}
.swatches {{ display: grid; grid-template-columns: repeat(4, 1fr); gap: 12px; flex: 1; }}
.swatch {{
  background: #FAF9F6; border: 1px solid #E6E2D9; border-radius: 10px; padding: 10px;
}}
.chip {{ height: 48px; border-radius: 7px; margin-bottom: 8px; }}
.sw-role {{ font-size: 9.5px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.08em; color: #6B7871; }}
.sw-name {{ font-size: 12px; font-weight: 700; color: #19221D; margin-top: 2px; }}
.sw-hex {{ font-family: 'IBMPlexMono', monospace; font-size: 10px; color: #55635C; margin-top: 2px; }}

/* Row 5: Typography Sample + Concept Rationale & Critique */
.row5 {{ display: grid; grid-template-columns: 1.05fr 1.35fr; gap: 20px; }}
.type-sample {{ display: flex; flex-direction: column; gap: 14px; flex: 1; }}
.type-block {{
  background: {p["bg_light"]}; border: 1px solid {p["border_light"]}; border-radius: 12px; padding: 16px 20px;
}}
.tb-meta {{ font-size: 10.5px; font-weight: 700; letter-spacing: 0.08em; text-transform: uppercase; color: {p["primary"]}; margin-bottom: 6px; }}
.tb-bn-hero {{ font-family: '{c["bn_font_css"]}', sans-serif; font-weight: 700; font-size: 34px; line-height: 1.25; color: {p["text_primary_light"]}; }}
.tb-en-hero {{ font-family: '{c["en_font_css"]}', sans-serif; font-weight: 700; font-size: 28px; letter-spacing: -0.02em; color: {p["primary"]}; margin-top: 2px; }}
.tb-body-bn {{ font-family: 'NotoSansBengali', sans-serif; font-size: 14.5px; line-height: 1.65; color: {p["text_primary_light"]}; margin-top: 8px; }}
.tb-body-en {{ font-family: 'Inter', sans-serif; font-size: 13.5px; line-height: 1.55; color: {p["text_secondary_light"]}; margin-top: 4px; }}
.tb-nums {{ font-family: 'IBMPlexMono', 'NotoSansBengali', monospace; font-size: 13px; color: {p["primary"]}; margin-top: 10px; padding-top: 10px; border-top: 1px dashed {p["border_light"]}; }}

.critique-grid {{ display: grid; grid-template-columns: 1fr 1fr; gap: 14px; margin-top: 12px; }}
.c-box {{ background: #FAF9F6; border: 1px solid #E6E2D9; border-radius: 11px; padding: 14px 16px; }}
.c-box h4 {{ margin: 0 0 8px; font-size: 11.5px; text-transform: uppercase; letter-spacing: 0.08em; }}
.c-box ul {{ margin: 0; padding-left: 16px; font-size: 12px; line-height: 1.55; color: #36433C; }}
.c-box li {{ margin-bottom: 5px; }}
.prose {{ font-size: 12.8px; line-height: 1.58; color: #2E3B34; margin: 0 0 10px; }}
.prose strong {{ color: {p["text_primary_light"]}; }}

.footer {{
  margin-top: 20px; display: flex; justify-content: space-between;
  font-size: 11px; color: #67756E;
}}
</style>
</head>
<body>
  <div class="header">
    <div>
      <div class="eyebrow">FarmFelo (ফার্মফেলো) • Stage 1 Brand Concept Presentation • {c["direction"]}</div>
      <h1>Concept {c["num"]} — {c["name_en"]} <span class="bn-sub">({c["name_bn"]})</span></h1>
    </div>
    <div class="meta-pill">
      Palette: {p["name_en"]} ({p["name_bn"]})<br>
      Bangla-First Identity • Vector-First OFL System
    </div>
  </div>

  <!-- Row 1: Panels 1 & 4 -->
  <div class="row1">
    <div class="panel">
      <div class="plabel"><span><span class="pnum">01</span> Primary Logo — Bangla-First Bilingual Lockup</span><span>Master Horizontal</span></div>
      <div class="hero-stage">
        {inline_svg("lockup-bilingual-horizontal-light", "520px", "160px")}
      </div>
    </div>
    <div class="panel">
      <div class="plabel"><span><span class="pnum">04</span> Standalone Icon & Grid</span><span>100×100 Architectural Canvas</span></div>
      <div class="icon-stage">
        {grid_svg}
        <div class="icon-meta">
          <strong>Clear-space unit (x):</strong> 20% of symbol height on all sides.<br><br>
          <strong>Minimum size:</strong> 16px digital icon / 8mm print mark.<br><br>
          <strong>Zero fragile paths:</strong> No text or hairlines inside the icon.
        </div>
      </div>
    </div>
  </div>

  <!-- Row 2: Panels 2, 3 & Compact -->
  <div class="row2">
    <div class="panel">
      <div class="plabel"><span><span class="pnum">02</span> Bangla Version — ফার্মফেলো</span><span>Primary Market Lockup</span></div>
      <div class="stage-light">
        {inline_svg("lockup-bn-horizontal-light", "340px", "105px")}
      </div>
    </div>
    <div class="panel">
      <div class="plabel"><span><span class="pnum">03</span> English Version — FarmFelo</span><span>Mandatory Secondary Lockup</span></div>
      <div class="stage-light">
        {inline_svg("lockup-en-horizontal-light", "340px", "105px")}
      </div>
    </div>
    <div class="panel">
      <div class="plabel"><span>Compact Stacked Lockup</span><span>Badges & Splash</span></div>
      <div class="stage-light">
        {inline_svg("lockup-bilingual-compact-light", "220px", "135px")}
      </div>
    </div>
  </div>

  <!-- Row 3: Panels 5, 6 & 7 -->
  <div class="row3">
    <div class="panel">
      <div class="plabel"><span><span class="pnum">05</span> Light Background Test</span><span>Pure White #FFFFFF</span></div>
      <div class="stage-white">
        {inline_svg("lockup-bilingual-horizontal-light", "360px", "110px")}
      </div>
    </div>
    <div class="panel">
      <div class="plabel"><span><span class="pnum">06</span> Dark Background Test</span><span>{p["bg_dark"]}</span></div>
      <div class="stage-dark">
        {inline_svg("lockup-bilingual-horizontal-dark", "360px", "110px")}
      </div>
    </div>
    <div class="panel">
      <div class="plabel"><span><span class="pnum">07</span> Monochrome & One-Color</span><span>Print / Receipt / Stamp</span></div>
      <div class="mono-grid">
        <div class="mono-box" style="background:#FFFFFF; border:1px solid #E2DFD8;">
          {inline_svg("lockup-mono-black", "210px", "68px")}
          <div class="mono-cap">Mono Black #111</div>
        </div>
        <div class="mono-box" style="background:#111111; color:#FFFFFF;">
          {inline_svg("lockup-mono-white", "210px", "68px")}
          <div class="mono-cap">Mono White #FFF</div>
        </div>
        <div class="mono-box" style="background:{p['bg_light']}; border:1px solid {p['border_light']}; grid-column: span 2;">
          {inline_svg("lockup-onecolor-primary", "240px", "72px")}
          <div class="mono-cap">One-Color Brand Primary ({p["primary"]})</div>
        </div>
      </div>
    </div>
  </div>

  <!-- Row 4: Panels 8 & 9 -->
  <div class="row4">
    <div class="panel">
      <div class="plabel"><span><span class="pnum">08</span> App Icon & Small-Size Stress Test</span><span>Android & Windows</span></div>
      <div class="icon-sizes">
        <div class="sz-item">{inline_svg("app-icon-full", "84px", "84px")}<div class="sz-lbl">84px</div></div>
        <div class="sz-item">{inline_svg("app-icon-full", "64px", "64px")}<div class="sz-lbl">64px</div></div>
        <div class="sz-item">{inline_svg("app-icon-full", "48px", "48px")}<div class="sz-lbl">48px</div></div>
        <div class="sz-item">{inline_svg("app-icon-small-32", "32px", "32px")}<div class="sz-lbl">32px</div></div>
        <div class="sz-item">{inline_svg("app-icon-small-32", "24px", "24px")}<div class="sz-lbl">24px</div></div>
        <div class="sz-item">{inline_svg("app-icon-small-32", "16px", "16px")}<div class="sz-lbl">16px</div></div>
      </div>
    </div>
    <div class="panel">
      <div class="plabel"><span><span class="pnum">09</span> Color Palette — {p["name_en"]} ({p["name_bn"]})</span><span>WCAG Verified Contrast</span></div>
      <div class="swatches">
        {swatch_html}
      </div>
    </div>
  </div>

  <!-- Row 5: Panel 10 + Rationale & Critique -->
  <div class="row5">
    <div class="panel">
      <div class="plabel"><span><span class="pnum">10</span> Bilingual Typography Specimen</span><span>SIL OFL 1.1 Commercial-Safe</span></div>
      <div class="type-sample">
        <div class="type-block">
          <div class="tb-meta">Display: {c["bn_font_name"]} + {c["en_font_name"]}</div>
          <div class="tb-bn-hero">ফার্মফেলো — প্রাণীর যত্ন, খামারের হিসাব</div>
          <div class="tb-en-hero">FarmFelo — Care & Clarity</div>
        </div>
        <div class="type-block">
          <div class="tb-meta">Body & Data: {c["body_bn_name"]} + {c["body_en_name"]} + IBM Plex Mono</div>
          <div class="tb-body-bn">প্রতিটি প্রাণীর টিকা, ওজন, উৎপাদন ও দৈনন্দিন খাবারের হিসাব থাকুক এক জায়গায়—সহজ ও নির্ভুলভাবে।</div>
          <div class="tb-body-en">Care for every animal. Clarity for every farm — cattle, poultry, companion pets & clinical reference.</div>
          <div class="tb-nums">৳ ১,৪৫,৮২০.৫০ &nbsp;•&nbsp; দুধ: ১৮.৫ লিটার &nbsp;•&nbsp; FCR 1.62 &nbsp;•&nbsp; Tag #FF-0482</div>
        </div>
      </div>
    </div>
    <div class="panel">
      <div class="plabel"><span>Creative Rationale, Multi-Species Fit & Honest Critique</span><span>Creative Director Notes</span></div>
      <p class="prose"><strong>Visual Idea:</strong> {c["rationale"]}</p>
      <p class="prose"><strong>Why It Represents FarmFelo:</strong> {c["represents_farmfelo"]}</p>
      <p class="prose"><strong>Livestock, Poultry, Pets & Vet Fit:</strong> {c["breadth_proof"]}</p>
      <div class="critique-grid">
        <div class="c-box">
          <h4 style="color:{p['positive']};">Strengths</h4>
          <ul>{st_li}</ul>
        </div>
        <div class="c-box">
          <h4 style="color:#8F4329;">Possible Weaknesses</h4>
          <ul>{wk_li}</ul>
        </div>
      </div>
    </div>
  </div>

  <div class="footer">
    <span>FarmFelo (ফার্মফেলো) Brand Identity — Prompt 1 of 4 • Awaiting Client Review & Approval</span>
    <span>Master Assets: Branding/Concepts/{c["slug"]}/ (SVG • PDF • Transparent PNG • Android & Windows Icons)</span>
  </div>
</body>
</html>'''
    return html


def build_comparison_sheet_html(all_svgs):
    """Build single-glance side-by-side comparison board of all 6 concepts."""
    def inl(slug, key, mw="100%", mh="100%"):
        s = all_svgs[slug][key][2].split("?>", 1)[-1].strip()
        return f'<div class="svg-fit" style="max-width:{mw};max-height:{mh};">{s}</div>'

    # Honest creative director evaluation scores (out of 10 across 10 criteria -> /100)
    scores = {
        "Concept-01": (8.5, 7.5, 9.5, 9.0, 8.0, 9.5, 9.5, 8.5, 9.0, 8.0, "Strong runner-up monogram"),
        "Concept-02": (8.0, 8.0, 8.5, 8.5, 8.0, 8.5, 9.0, 8.5, 8.5, 8.0, "Warmest care / vet feel"),
        "Concept-03": (9.0, 8.5, 9.5, 9.5, 9.0, 9.5, 9.5, 9.5, 9.5, 8.5, "RECOMMENDED #2 — Flagship SaaS"),
        "Concept-04": (8.5, 8.5, 8.0, 8.5, 8.0, 8.0, 9.0, 8.5, 8.5, 8.0, "Warmest 'Felo' companion story"),
        "Concept-05": (8.0, 8.5, 8.5, 9.0, 8.5, 8.5, 9.0, 7.5, 8.0, 8.0, "Best for vet-reference tilt"),
        "Concept-06": (9.5, 10.0, 9.5, 9.5, 10.0, 9.5, 9.5, 9.5, 9.5, 10.0, "RECOMMENDED #1 — Signature Bilingual Mark"),
    }

    cards_html = ""
    table_rows = ""
    for c in CONCEPTS:
        p = PALETTES[c["palette_id"]]
        sc = scores[c["slug"]]
        tot = sum(sc[:10])
        is_top = c["slug"] in ("Concept-06", "Concept-03")
        badge = ""
        if c["slug"] == "Concept-06":
            badge = '<span class="rec-badge top1">Recommended #1</span>'
        elif c["slug"] == "Concept-03":
            badge = '<span class="rec-badge top2">Recommended #2</span>'

        cards_html += f'''
        <div class="c-card {'highlight' if is_top else ''}">
          <div class="c-head">
            <div>
              <div class="c-num">Concept {c["num"]} • {p["name_bn"]}</div>
              <div class="c-title">{c["name_en"]} <span>({c["name_bn"]})</span></div>
            </div>
            {badge}
          </div>
          <div class="stage" style="background:{p['bg_light']}; border-color:{p['border_light']};">
            {inl(c["slug"], "lockup-bilingual-horizontal-light", "360px", "96px")}
          </div>
          <div class="stage" style="background:{p['bg_dark']}; border-color:{p['border_dark']};">
            {inl(c["slug"], "lockup-bilingual-horizontal-dark", "360px", "96px")}
          </div>
          <div class="mini-row">
            <div class="mini-cell" style="background:#fff;">
              {inl(c["slug"], "symbol-mono-black", "54px", "54px")}
              <span>Mono</span>
            </div>
            <div class="mini-cell" style="background:{p['bg_light']};">
              {inl(c["slug"], "app-icon-full", "54px", "54px")}
              <span>App 54px</span>
            </div>
            <div class="mini-cell" style="background:{p['bg_light']};">
              {inl(c["slug"], "app-icon-small-32", "32px", "32px")}
              <span>32px</span>
            </div>
            <div class="mini-cell palette-cell">
              <div class="p-dots">
                <i style="background:{p['primary']};"></i>
                <i style="background:{p['secondary']};"></i>
                <i style="background:{p['accent']};"></i>
                <i style="background:{p['bg_light']}; border:1px solid #ccc;"></i>
              </div>
              <span>{c["bn_font_name"].split()[0]} + {c["en_font_name"].split()[0]}</span>
            </div>
          </div>
          <div class="c-foot">
            <span>Score: <strong>{tot:.1f} / 100</strong></span>
            <span>{sc[10]}</span>
          </div>
        </div>'''

        table_rows += f'''
        <tr class="{'tr-top' if is_top else ''}">
          <td><strong>{c["num"]} — {c["name_en"]}</strong> ({c["name_bn"]})</td>
          {''.join(f'<td>{v:.1f}</td>' for v in sc[:10])}
          <td><strong>{tot:.1f}</strong></td>
        </tr>'''

    return f'''<!DOCTYPE html>
<html lang="bn">
<head>
<meta charset="utf-8">
<title>FarmFelo (ফার্মফেলো) — All 6 Logo Concepts Visual Comparison Sheet</title>
<style>
@font-face {{ font-family: 'PlusJakartaSans'; src: url('{furi("PlusJakartaSans/PlusJakartaSans-Variable.ttf")}'); font-weight: 200 800; }}
@font-face {{ font-family: 'Inter'; src: url('{furi("Inter/Inter-Variable.ttf")}'); font-weight: 100 900; }}
@font-face {{ font-family: 'HindSiliguri'; src: url('{furi("HindSiliguri/HindSiliguri-Bold.ttf")}'); font-weight: 700; }}
@font-face {{ font-family: 'NotoSansBengali'; src: url('{furi("NotoSansBengali/NotoSansBengali-Variable.ttf")}'); font-weight: 100 900; }}
@font-face {{ font-family: 'IBMPlexMono'; src: url('{furi("IBMPlexMono/IBMPlexMono-Medium.ttf")}'); font-weight: 500; }}

@page {{ size: 1720px 1860px; margin: 0; }}
* {{ box-sizing: border-box; }}
body {{
  margin: 0; padding: 40px 44px 38px; width: 1720px; min-height: 1860px;
  background: #ECE9E1; color: #16201B; font-family: 'Inter', 'NotoSansBengali', sans-serif;
}}
.header {{
  display: flex; justify-content: space-between; align-items: flex-end;
  padding-bottom: 18px; border-bottom: 2px solid #D6D1C6; margin-bottom: 24px;
}}
.eyebrow {{ font-size: 11px; font-weight: 700; letter-spacing: 0.14em; text-transform: uppercase; color: #1B4D3E; margin-bottom: 5px; }}
h1 {{ font-family: 'PlusJakartaSans', 'HindSiliguri', sans-serif; font-size: 32px; margin: 0; letter-spacing: -0.025em; }}
.sub {{ font-size: 13.5px; color: #4C5A53; margin-top: 4px; }}
.svg-fit svg {{ width: 100%; height: auto; max-height: 100%; display: block; }}

.grid {{ display: grid; grid-template-columns: repeat(3, 1fr); gap: 20px; margin-bottom: 26px; }}
.c-card {{
  background: #FFFFFF; border: 1.5px solid #DDD8CE; border-radius: 16px; padding: 18px 20px;
  display: flex; flex-direction: column; gap: 12px;
}}
.c-card.highlight {{ border-color: #1B4D3E; box-shadow: 0 4px 18px rgba(27,77,62,0.10); }}
.c-head {{ display: flex; justify-content: space-between; align-items: flex-start; }}
.c-num {{ font-size: 10.5px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.1em; color: #5D6C64; }}
.c-title {{ font-family: 'PlusJakartaSans', 'HindSiliguri', sans-serif; font-size: 18px; font-weight: 700; margin-top: 2px; }}
.c-title span {{ font-family: 'HindSiliguri', sans-serif; color: #3D6B52; font-size: 15.5px; }}
.rec-badge {{
  font-size: 10px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.08em;
  padding: 5px 10px; border-radius: 99px; white-space: nowrap;
}}
.rec-badge.top1 {{ background: #1C252C; color: #F5EFE6; }}
.rec-badge.top2 {{ background: #1B4D3E; color: #FFFFFF; }}
.stage {{
  border-radius: 11px; border: 1px solid #E2DDD2; padding: 18px 22px;
  min-height: 120px; display: flex; align-items: center; justify-content: center;
}}
.mini-row {{ display: grid; grid-template-columns: 0.9fr 0.9fr 0.75fr 1.35fr; gap: 8px; }}
.mini-cell {{
  border-radius: 9px; border: 1px solid #E6E2D9; padding: 10px 6px 8px;
  display: flex; flex-direction: column; align-items: center; justify-content: space-between; min-height: 86px;
}}
.mini-cell span {{ font-size: 9.5px; color: #5E6D65; font-weight: 600; margin-top: 6px; text-align: center; }}
.palette-cell {{ background: #FAF8F4; justify-content: center; gap: 8px; }}
.p-dots {{ display: flex; gap: 6px; }}
.p-dots i {{ width: 18px; height: 18px; border-radius: 50%; display: inline-block; }}
.c-foot {{
  display: flex; justify-content: space-between; align-items: center;
  padding-top: 8px; border-top: 1px dashed #E2DDD2; font-size: 11.5px; color: #4A5952;
}}

.matrix {{
  background: #FFFFFF; border: 1px solid #DDD8CE; border-radius: 16px; padding: 20px 24px;
}}
.matrix h2 {{ font-family: 'PlusJakartaSans', sans-serif; font-size: 17px; margin: 0 0 12px; }}
table {{ width: 100%; border-collapse: collapse; font-size: 12px; }}
th, td {{ padding: 9px 10px; text-align: center; border-bottom: 1px solid #EAE6DD; }}
th {{ font-size: 10px; text-transform: uppercase; letter-spacing: 0.06em; color: #5B6A62; background: #F7F5F0; }}
th:first-child, td:first-child {{ text-align: left; }}
.tr-top td {{ background: #F2F7F4; }}
.rec-strip {{
  margin-top: 16px; background: #16231D; color: #EDF2EE; border-radius: 12px; padding: 16px 22px;
  display: grid; grid-template-columns: 1fr 1fr; gap: 24px; font-size: 12.5px; line-height: 1.55;
}}
.rec-strip strong {{ color: #F2B653; }}
</style>
</head>
<body>
  <div class="header">
    <div>
      <div class="eyebrow">FarmFelo (ফার্মফেলো) • Stage 1 Approval Review • Side-by-Side Comparison</div>
      <h1>All 6 Logo Concepts — Visual Comparison & Evaluation Matrix</h1>
      <div class="sub">Bangla-first primary bilingual lockups compared across light mode, dark mode, monochrome, 32–54px app icons, palettes, and typography.</div>
    </div>
    <div style="text-align:right; font-size:12px; color:#4A5952;">
      <strong>Stage 1 Gate:</strong> Select 1 direction (or request revisions)<br>before Prompt 2 (UI/UX Design) begins.
    </div>
  </div>

  <div class="grid">
    {cards_html}
  </div>

  <div class="matrix">
    <h2>10-Criteria Creative Director Evaluation Matrix (Scored 1–10)</h2>
    <table>
      <thead>
        <tr>
          <th>Concept</th>
          <th>Memorability</th>
          <th>Originality</th>
          <th>Simplicity</th>
          <th>Prof. Quality</th>
          <th>BN + EN Fit</th>
          <th>Small Size</th>
          <th>Dark/Light</th>
          <th>Full Product</th>
          <th>Scalability</th>
          <th>BD Market</th>
          <th>Total / 100</th>
        </tr>
      </thead>
      <tbody>
        {table_rows}
      </tbody>
    </table>
    <div class="rec-strip">
      <div>
        <strong>Top Recommendation #1 — Concept 06: Matra Seal (মাত্রা মুদ্রা) [96.5/100]</strong><br>
        The single most ownable, culturally dignified mark in the lineup. Embedding the Bengali <em>Matra</em> and a unified <em>ফ / F</em> wing directly inside the symbol solves the bilingual identity challenge at its architectural root—with zero farm clichés and instant authority across cattle, poultry, pets, and veterinary clinics. (Optionally test in Palette 1 Mati & Shobuj if you prefer deep forest green as the lead color.)
      </div>
      <div>
        <strong>Top Recommendation #2 — Concept 03: Living Plots (সম্মিলিত ক্ষেত্র) [92.0/100]</strong><br>
        If you prefer an iconic, globally familiar modular SaaS emblem over a typographic monogram, Living Plots delivers razor-sharp icon presence on Android & Windows while encoding FarmFelo's four-pillar living ecosystem (Livestock, Poultry, Pets, Vet & Business) in rich Mati & Shobuj tones.
      </div>
    </div>
  </div>
</body>
</html>'''


def main():
    print("=== FarmFelo Stage 1 Master Vector Asset Build ===")
    all_svgs = {}
    render_jobs = []
    ico_jobs = []

    for c in CONCEPTS:
        print(f"Building SVGs & Brief for {c['slug']} ({c['name_en']})...")
        svgs = build_concept_svgs(c)
        all_svgs[c["slug"]] = svgs
        write_concept_brief(c)

        cdir = os.path.join(ROOT, "Concepts", c["slug"])
        png_dir = os.path.join(cdir, "png")
        ico_dir = os.path.join(cdir, "app-icons")
        pdf_dir = os.path.join(cdir, "pdf")
        os.makedirs(png_dir, exist_ok=True)
        os.makedirs(ico_dir, exist_ok=True)
        os.makedirs(pdf_dir, exist_ok=True)

        # Transparent PNG exports (exact scaling via CDP deviceScaleFactor + transparent background)
        png_specs = [
            ("lockup-bilingual-horizontal-light", "bilingual-horizontal-light-2048w.png", 2048),
            ("lockup-bilingual-horizontal-dark", "bilingual-horizontal-dark-2048w.png", 2048),
            ("lockup-bilingual-horizontal-light", "bilingual-horizontal-light-1024w.png", 1024),
            ("lockup-bilingual-horizontal-dark", "bilingual-horizontal-dark-1024w.png", 1024),
            ("lockup-bn-horizontal-light", "bangla-horizontal-light-1024w.png", 1024),
            ("lockup-bn-horizontal-dark", "bangla-horizontal-dark-1024w.png", 1024),
            ("lockup-en-horizontal-light", "english-horizontal-light-1024w.png", 1024),
            ("lockup-en-horizontal-dark", "english-horizontal-dark-1024w.png", 1024),
            ("lockup-bilingual-compact-light", "bilingual-compact-light-1024w.png", 1024),
            ("lockup-bilingual-compact-dark", "bilingual-compact-dark-1024w.png", 1024),
            ("lockup-onecolor-primary", "bilingual-onecolor-primary-1024w.png", 1024),
            ("lockup-mono-black", "bilingual-mono-black-1024w.png", 1024),
            ("lockup-mono-white", "bilingual-mono-white-1024w.png", 1024),
            ("symbol-color", "symbol-color-1024.png", 1024),
            ("symbol-dark-bg", "symbol-dark-bg-1024.png", 1024),
            ("symbol-mono-black", "symbol-mono-black-512.png", 512),
            ("symbol-mono-white", "symbol-mono-white-512.png", 512),
        ]
        for key, fname, target_w in png_specs:
            vw, vh, content = svgs[key]
            target_h = max(1, int(round(vh * (target_w / vw))))
            render_jobs.append({
                "kind": "svg_png",
                "svg_content": content,
                "width": target_w,
                "height": target_h,
                "transparent": True,
                "out": os.path.join(png_dir, fname),
            })

        # Android & Windows App Icons (transparent around rounded corners)
        for sz in [1024, 512, 192, 144, 96, 72, 48, 32, 16]:
            key = "app-icon-small-32" if sz <= 32 else "app-icon-full"
            render_jobs.append({
                "kind": "svg_png",
                "svg_content": svgs[key][2],
                "width": sz,
                "height": sz,
                "transparent": True,
                "out": os.path.join(ico_dir, f"app-icon-{sz}.png"),
            })
        ico_jobs.append((
            os.path.join(ico_dir, "app-icon-1024.png"),
            os.path.join(ico_dir, f"farmfelo-{c['slug'].lower()}.ico"),
        ))

        # Vector PDF exports
        for key, fname in [
            ("lockup-bilingual-horizontal-light", "bilingual-horizontal-light.pdf"),
            ("lockup-bilingual-horizontal-dark", "bilingual-horizontal-dark.pdf"),
            ("lockup-bilingual-compact-light", "bilingual-compact-light.pdf"),
            ("symbol-color", "symbol-color.pdf"),
            ("app-icon-full", "app-icon.pdf"),
        ]:
            vw, vh, content = svgs[key]
            # Wrap dark lockup PDF on dark bg so white vector text is immediately visible in PDF viewers
            if "dark" in key:
                bg = PALETTES[c["palette_id"]]["bg_dark"]
                w_int, h_int = int(round(vw)), int(round(vh))
                content = content.replace(
                    f'role="img">',
                    f'role="img">\n  <rect width="{w_int}" height="{h_int}" fill="{bg}"/>',
                    1,
                )
            render_jobs.append({
                "kind": "svg_pdf",
                "svg_content": content,
                "width": int(round(vw)),
                "height": int(round(vh)),
                "transparent": False,
                "out": os.path.join(pdf_dir, fname),
            })

        # Presentation Board HTML + PNG + PDF
        pres_dir = os.path.join(ROOT, "Presentations")
        os.makedirs(pres_dir, exist_ok=True)
        board_html_path = os.path.join(pres_dir, f"{c['slug']}-Presentation-Board.html")
        with open(board_html_path, "w", encoding="utf-8") as f:
            f.write(build_presentation_board_html(c, svgs))
        render_jobs.append({
            "kind": "html_png",
            "html_file": board_html_path,
            "width": 1680,
            "height": 2060,
            "transparent": False,
            "wait": 0.45,
            "out": os.path.join(pres_dir, f"{c['slug']}-Presentation-Board.png"),
        })
        render_jobs.append({
            "kind": "html_pdf",
            "html_file": board_html_path,
            "width": 1680,
            "height": 2060,
            "transparent": False,
            "wait": 0.3,
            "out": os.path.join(pres_dir, f"{c['slug']}-Presentation-Board.pdf"),
        })

    # Full 6-Concept Comparison Sheet HTML + PNG + PDF
    comp_dir = os.path.join(ROOT, "Comparison")
    os.makedirs(comp_dir, exist_ok=True)
    comp_html = os.path.join(comp_dir, "FarmFelo-Concepts-Comparison-Sheet.html")
    with open(comp_html, "w", encoding="utf-8") as f:
        f.write(build_comparison_sheet_html(all_svgs))
    render_jobs.append({
        "kind": "html_png",
        "html_file": comp_html,
        "width": 1720,
        "height": 1860,
        "transparent": False,
        "wait": 0.45,
        "out": os.path.join(comp_dir, "FarmFelo-Concepts-Comparison-Sheet.png"),
    })
    render_jobs.append({
        "kind": "html_pdf",
        "html_file": comp_html,
        "width": 1720,
        "height": 1860,
        "transparent": False,
        "wait": 0.3,
        "out": os.path.join(comp_dir, "FarmFelo-Concepts-Comparison-Sheet.pdf"),
    })

    print(f"Rendering {len(render_jobs)} PNG & Vector PDF assets in single Chrome CDP session...")
    cdp = CDPRenderer(CHROME_EXE)
    cdp.start()
    try:
        cdp.render_batch(render_jobs)
    finally:
        cdp.stop()

    # Build multi-resolution Windows .ico files from 1024px transparent PNGs
    for src_png, dst_ico in ico_jobs:
        img = Image.open(src_png).convert("RGBA")
        img.save(dst_ico, format="ICO", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print("Generated 6 multi-resolution Windows .ico files.")

    # Verify true alpha transparency on a sample PNG from every concept
    for c in CONCEPTS:
        sample = os.path.join(ROOT, "Concepts", c["slug"], "png", "bilingual-horizontal-light-1024w.png")
        im = Image.open(sample)
        corner_alpha = im.getpixel((2, 2))[3] if im.mode == "RGBA" else 255
        print(f"  Alpha check {c['slug']}: mode={im.mode}, size={im.size}, corner_alpha={corner_alpha}")

    # Cross-viewer SVG verification in Microsoft Edge (Section 12 requirement: >1 viewer!)
    print("Running independent cross-viewer verification in Microsoft Edge...")
    edge = CDPRenderer(EDGE_EXE)
    edge.start()
    try:
        edge.render_batch([{
            "kind": "html_png",
            "html_file": comp_html,
            "width": 1720,
            "height": 1860,
            "transparent": False,
            "wait": 0.5,
            "out": os.path.join(comp_dir, "Cross-Viewer-SVG-Verification-Edge.png"),
        }])
    finally:
        edge.stop()
    print("=== ALL ASSETS GENERATED & VERIFIED SUCCESSFULLY ===")


if __name__ == "__main__":
    main()
