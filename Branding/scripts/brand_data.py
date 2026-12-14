"""
FarmFelo (ফার্মফেলো) — Stage 1 Brand System Data, Palettes, Vector Symbols & Concept Definitions.
Single source of truth for generating SVGs, PNGs, PDFs, App Icons, Presentation Boards, and Comparison Sheets.
"""

PALETTES = {
    "mati_shobuj": {
        "id": "mati_shobuj",
        "name_en": "Direction 1 — Mati & Shobuj",
        "name_bn": "মাটি ও সবুজ",
        "inspiration": "Monsoon forest canopy, Bengal alluvial clay (mati), jute parchment paper, and warm turmeric ochre.",
        "primary": "#1B4D3E",
        "primary_name": "Deep Shobuj",
        "primary_dark_mode": "#5CC49A",
        "secondary": "#3A7D5C",
        "secondary_name": "Soft Canopy",
        "secondary_dark_mode": "#8ADBB8",
        "earth": "#7A5638",
        "earth_name": "Alluvial Mati",
        "accent": "#D48A29",
        "accent_name": "Turmeric Ochre",
        "accent_dark_mode": "#F2B653",
        "bg_light": "#F7F5F0",
        "surface_light": "#FFFFFF",
        "border_light": "#E1DDD2",
        "bg_dark": "#0E1A16",
        "surface_dark": "#162620",
        "border_dark": "#243A32",
        "text_primary_light": "#14211C",
        "text_secondary_light": "#4E6058",
        "text_primary_dark": "#EFF3F0",
        "text_secondary_dark": "#9CB0A6",
        "positive": "#237A4B",
        "warning": "#C97A16",
        "critical": "#B83B32",
        "app_bg": "#1B4D3E",
        "app_sym": ("#FFFFFF", "#9CE0C2", "#F2B653"),
    },
    "river_leaf": {
        "id": "river_leaf",
        "name_en": "Direction 2 — River & Leaf",
        "name_bn": "নদী ও পাতা",
        "inspiration": "Deep Padma-Meghna delta teal, tender paddy-shoot green, river chalk off-white, and brass lantern gold.",
        "primary": "#0F4C5C",
        "primary_name": "Delta Deep Teal",
        "primary_dark_mode": "#5BC0D6",
        "secondary": "#3A7D5C",
        "secondary_name": "Reed Sage Green",
        "secondary_dark_mode": "#6EC498",
        "earth": "#5A727A",
        "earth_name": "River Silt",
        "accent": "#D99B26",
        "accent_name": "Lantern Amber",
        "accent_dark_mode": "#F2BE4E",
        "bg_light": "#F6F8F7",
        "surface_light": "#FFFFFF",
        "border_light": "#DCE4E2",
        "bg_dark": "#0B181C",
        "surface_dark": "#12252B",
        "border_dark": "#203942",
        "text_primary_light": "#102227",
        "text_secondary_light": "#4B636A",
        "text_primary_dark": "#ECF2F3",
        "text_secondary_dark": "#97AEB5",
        "positive": "#277D56",
        "warning": "#C88219",
        "critical": "#BA433A",
        "app_bg": "#0F4C5C",
        "app_sym": ("#FFFFFF", "#92DEC0", "#F2BE4E"),
    },
    "ink_harvest": {
        "id": "ink_harvest",
        "name_en": "Direction 3 — Ink & Harvest",
        "name_bn": "কালি ও ফসল",
        "inspiration": "Educated Bengali print ink (kali), botanical field notebooks, warm book cream, and poramati terracotta.",
        "primary": "#1C252C",
        "primary_name": "Bengal Ledger Ink",
        "primary_dark_mode": "#E6ECEF",
        "secondary": "#3D6B52",
        "secondary_name": "Botanical Olive",
        "secondary_dark_mode": "#6AB88D",
        "earth": "#6E5A4B",
        "earth_name": "Harvest Bark",
        "accent": "#C85D3B",
        "accent_name": "Poramati Terracotta",
        "accent_dark_mode": "#EA8260",
        "bg_light": "#FAF7F2",
        "surface_light": "#FFFFFF",
        "border_light": "#E5DFD5",
        "bg_dark": "#11161A",
        "surface_dark": "#1A2228",
        "border_dark": "#2B363F",
        "text_primary_light": "#1A2227",
        "text_secondary_light": "#5A656C",
        "text_primary_dark": "#F3F0EA",
        "text_secondary_dark": "#A3ADB3",
        "positive": "#2E7D54",
        "warning": "#C98223",
        "critical": "#B94437",
        "app_bg": "#1C252C",
        "app_sym": ("#FFFFFF", "#7FD0A3", "#EA8260"),
    },
}


def sym_c01(c1, c2, c3):
    """Concept 01: The Guiding F — Architectural canopy F with angled shelter eave & cradled living sphere."""
    return (
        f'<path d="M 18 82 V 33 C 18 20.3 28.3 12 41 12 H 83.5 C 85.8 12 87.3 14.4 86.2 16.5 '
        f'L 81.6 25.1 C 80.4 27.2 78.2 28.5 75.8 28.5 H 41.5 C 37.9 28.5 35 31.4 35 35 V 82 '
        f'C 35 85.3 32.3 88 29 88 H 24 C 20.7 88 18 85.3 18 82 Z" fill="{c1}"/>\n'
        f'<path d="M 44 44.5 H 60.8 C 63 44.5 64.5 46.6 63.8 48.7 C 63 51 63 53.5 63.8 55.8 '
        f'C 64.5 57.9 63 60 60.8 60 H 44 C 41.8 60 40 58.2 40 56 V 48.5 C 40 46.3 41.8 44.5 44 44.5 Z" fill="{c2}"/>\n'
        f'<circle cx="77.5" cy="52.2" r="8.8" fill="{c3}"/>'
    )


def sym_c02(c1, c2, c3):
    """Concept 02: Warm Embrace — Asymmetric cupped stewardship canopy & cradle around a living seed."""
    return (
        f'<path d="M 15 54 C 14 29 32 12 56 12 C 70 12 81 18.5 87 28.5 C 89.1 32 87.6 36.6 83.9 38.2 '
        f'C 80.3 39.8 76.2 38.2 74.1 34.9 C 70.2 28.9 63.6 25.5 55.5 25.5 C 39.5 25.5 28.5 37 28.5 53.5 '
        f'C 28.5 57.4 25.4 60.5 21.5 60.5 C 17.8 60.5 15.1 57.7 15 54 Z" fill="{c1}"/>\n'
        f'<path d="M 85 46 C 86 71 68 88 44 88 C 30 88 19 81.5 13 71.5 C 10.9 68 12.4 63.4 16.1 61.8 '
        f'C 19.7 60.2 23.8 61.8 25.9 65.1 C 29.8 71.1 36.4 74.5 44.5 74.5 C 60.5 74.5 71.5 63 71.5 46.5 '
        f'C 71.5 42.6 74.6 39.5 78.5 39.5 C 82.2 39.5 84.9 42.3 85 46 Z" fill="{c2}"/>\n'
        f'<path d="M 50 36 C 50 36 61.5 45.5 61.5 53.5 C 61.5 59.9 56.4 65 50 65 '
        f'C 43.6 65 38.5 59.9 38.5 53.5 C 38.5 45.5 50 36 50 36 Z" fill="{c3}"/>'
    )


def sym_c03(c1, c2, c3):
    """Concept 03: Living Plots (Delta Grid) — Four-pillar modular ecosystem with organic river-nexus void."""
    return (
        f'<path d="M 12 27 C 12 18.7 18.7 12 27 12 H 42 C 44.2 12 46 13.8 46 16 V 32 '
        f'C 46 39.7 39.7 46 32 46 H 16 C 13.8 46 12 44.2 12 42 Z" fill="{c1}"/>\n'
        f'<path d="M 54 16 C 54 13.8 55.8 12 58 12 H 70 C 79.9 12 88 20.1 88 30 V 42 '
        f'C 88 44.2 86.2 46 84 46 H 72 C 62.1 46 54 37.9 54 28 Z" fill="{c3}"/>\n'
        f'<path d="M 12 58 C 12 55.8 13.8 54 16 54 H 28 C 37.9 54 46 62.1 46 72 V 84 '
        f'C 46 86.2 44.2 88 42 88 H 30 C 20.1 88 12 79.9 12 70 Z" fill="{c2}"/>\n'
        f'<path d="M 54 68 C 54 60.3 60.3 54 68 54 H 84 C 86.2 54 88 55.8 88 58 V 73 '
        f'C 88 81.3 81.3 88 73 88 H 58 C 55.8 88 54 86.2 54 84 Z" fill="{c1}"/>'
    )


def sym_c04(c1, c2, c3):
    """Concept 04: Steadfast Companion — Connected twin-arch 'ff' fellows linked across a shared bridge."""
    return (
        f'<path d="M 20 83 V 34 C 20 20.7 30.7 12 44 12 H 49 C 52.9 12 56 15.1 56 19 '
        f'C 56 22.9 52.9 26 49 26 H 44 C 38.5 26 35 29.5 35 35 V 83 C 35 85.8 32.8 88 30 88 '
        f'H 25 C 22.2 88 20 85.8 20 83 Z" fill="{c1}"/>\n'
        f'<path d="M 52 83 V 43 C 52 30.3 62.3 22 75 22 H 79 C 82.9 22 86 25.1 86 29 '
        f'C 86 32.9 82.9 36 79 36 H 75 C 70 36 66.5 39.5 66.5 44.5 V 83 C 66.5 85.8 64.3 88 61.5 88 '
        f'H 57 C 54.2 88 52 85.8 52 83 Z" fill="{c2}"/>\n'
        f'<path d="M 13 51 C 13 47.7 15.7 45 19 45 H 77 C 80.3 45 83 47.7 83 51 '
        f'C 83 54.3 80.3 57 77 57 H 19 C 15.7 57 13 54.3 13 51 Z" fill="{c1}"/>\n'
        f'<circle cx="79.5" cy="74" r="7.5" fill="{c3}"/>'
    )


def sym_c05(c1, c2, c3):
    """Concept 05: The Field Folio — Open record/knowledge ledger wings + calm rising organic living seed."""
    return (
        f'<path d="M 11 40 C 11 36.4 14.2 33.7 17.7 34.4 L 42.8 39.2 C 45.2 39.7 47 41.8 47 44.3 '
        f'V 83.5 C 47 86.5 44.2 88.7 41.3 88 L 15 81.6 C 12.6 81 11 78.9 11 76.5 Z" fill="{c1}"/>\n'
        f'<path d="M 89 40 C 89 36.4 85.8 33.7 82.3 34.4 L 57.2 39.2 C 54.8 39.7 53 41.8 53 44.3 '
        f'V 83.5 C 53 86.5 55.8 88.7 58.7 88 L 85 81.6 C 87.4 81 89 78.9 89 76.5 Z" fill="{c2}"/>\n'
        f'<path d="M 50 11 C 50 11 61 19.8 61 27 C 61 32.8 56.1 37.5 50 37.5 '
        f'C 43.9 37.5 39 32.8 39 27 C 39 19.8 50 11 50 11 Z" fill="{c3}"/>'
    )


def sym_c06(c1, c2, c3):
    """Concept 06: Matra Seal (মাত্রা মুদ্রা) — Unexpected bilingual ফ + F architectural monogram hung from a Bengali Matra beam."""
    return (
        f'<path d="M 14 18.5 C 14 15.5 16.5 13 19.5 13 H 84.5 C 87.3 13 89 16 87.6 18.4 '
        f'L 83.6 25.1 C 82.6 26.9 80.7 28 78.6 28 H 19.5 C 16.5 28 14 25.5 14 22.5 Z" fill="{c1}"/>\n'
        f'<path d="M 24 26 H 39.5 V 82 C 39.5 85.3 36.8 88 33.5 88 H 28.5 C 26 88 24 86 24 83.5 Z" fill="{c1}"/>\n'
        f'<path d="M 39.5 40 H 65 C 78.8 40 88.5 49.4 88.5 62 C 88.5 71.8 82.2 79.8 72.8 82.4 '
        f'C 69.5 83.3 66.2 81.1 65.7 77.7 C 65.2 74.4 67.4 71.4 70.6 70.4 C 74.6 69.1 76.6 66 76.6 62 '
        f'C 76.6 56.2 72.1 52.5 65 52.5 H 39.5 Z" fill="{c2}"/>\n'
        f'<circle cx="56.5" cy="67" r="7.4" fill="{c3}"/>'
    )


CONCEPTS = [
    {
        "num": "01",
        "slug": "Concept-01",
        "name_en": "The Guiding F",
        "name_bn": "পথপ্রদর্শক এফ",
        "direction": "Direction A — The FarmFelo Mark",
        "palette_id": "mati_shobuj",
        "sym_fn": sym_c01,
        "bn_font_rel": "HindSiliguri/HindSiliguri-Bold.ttf",
        "bn_font_name": "Hind Siliguri Bold",
        "bn_font_css": "HindSiliguri",
        "bn_wght": None,
        "en_font_rel": "PlusJakartaSans/PlusJakartaSans-Variable.ttf",
        "en_font_name": "Plus Jakarta Sans Bold",
        "en_font_css": "PlusJakartaSans",
        "en_wght": 700,
        "body_bn_name": "Noto Sans Bengali Regular/Medium",
        "body_en_name": "Inter Regular/Medium",
        "rationale": (
            "An architectural uppercase F built from three disciplined elements: a sweeping protective canopy "
            "with a subtle shelter eave, a sculpted mid-arm with a concave cradle, and a warm ochre living sphere. "
            "Instead of pasting a monogram onto a cliché leaf, the letterform itself becomes shelter, order, and life."
        ),
        "represents_farmfelo": (
            "The protective canopy expresses responsible stewardship and structured farm operations; the nestled "
            "ochre core represents the living animal and individual health record kept safe at the center."
        ),
        "breadth_proof": (
            "Completely species-neutral. Holds equal credibility on a commercial broiler ledger, a Bogura dairy herd "
            "tablet, a Dhaka pet vaccination certificate, or a veterinarian's desktop clinical reference."
        ),
        "strengths": [
            "Instant, unmistakable initial recognition ('F') down to 16px favicons and 32px Android/Windows icons.",
            "Only three clean vector shapes—prints cleanly in single-color ink, embroidery, or low-DPI thermal receipts.",
            "Warm, modern software character without tipping into childish or overly corporate territory.",
        ],
        "weaknesses": [
            "Because it is built primarily around the Latin letter 'F', it leans subtly English-first in symbol DNA compared to Concept 06.",
            "Monogram-with-dot structures are more common in global SaaS, so uniqueness depends on maintaining its bespoke eave and concave notch.",
        ],
    },
    {
        "num": "02",
        "slug": "Concept-02",
        "name_en": "Warm Embrace",
        "name_bn": "স্নেহবন্ধন",
        "direction": "Direction B — Care & Stewardship",
        "palette_id": "river_leaf",
        "sym_fn": sym_c02,
        "bn_font_rel": "AnekBangla/AnekBangla-Variable.ttf",
        "bn_font_name": "Anek Bangla Bold",
        "bn_font_css": "AnekBangla",
        "bn_wght": 700,
        "en_font_rel": "PlusJakartaSans/PlusJakartaSans-Variable.ttf",
        "en_font_name": "Plus Jakarta Sans Bold",
        "en_font_css": "PlusJakartaSans",
        "en_wght": 700,
        "body_bn_name": "Noto Sans Bengali Regular/Medium",
        "body_en_name": "Inter Regular/Medium",
        "rationale": (
            "Two interlocking, rotational cradling arcs—evoking protective palms, sheltering wings, and continuous "
            "biological stewardship—wrap calmly around an organic golden living seed at the center."
        ),
        "represents_farmfelo": (
            "Translates 'প্রাণীর যত্ন' (animal care) and human–animal–environment balance into pure modern geometry, "
            "without relying on literal hands, hearts, or cartoonish animal faces."
        ),
        "breadth_proof": (
            "Naturally bridges empathetic companion-animal care, clinical veterinary welfare, and responsible "
            "livestock and poultry husbandry under one humane emblem."
        ),
        "strengths": [
            "Deeply warm, humane, and approachable—resonates immediately with pet owners and veterinary professionals.",
            "River & Leaf palette (deep delta teal + reed sage + amber) breaks completely free from generic green farm apps.",
            "Works cleanly in monochrome because generous open channels separate the two arcs and central living form.",
        ],
        "weaknesses": [
            "More abstract than an initial or grid mark—carries slightly less immediate 'farm business & accounting' structure.",
            "Circular/rotational embrace motifs require consistent brand usage to stay distinct from wellness/eco nonprofits.",
        ],
    },
    {
        "num": "03",
        "slug": "Concept-03",
        "name_en": "Living Plots",
        "name_bn": "সম্মিলিত ক্ষেত্র",
        "direction": "Direction C — Fields & Living Systems",
        "palette_id": "mati_shobuj",
        "sym_fn": sym_c03,
        "bn_font_rel": "AnekBangla/AnekBangla-Variable.ttf",
        "bn_font_name": "Anek Bangla Bold",
        "bn_font_css": "AnekBangla",
        "bn_wght": 700,
        "en_font_rel": "Manrope/Manrope-Variable.ttf",
        "en_font_name": "Manrope Bold",
        "en_font_css": "Manrope",
        "en_wght": 700,
        "body_bn_name": "Noto Sans Bengali Regular/Medium",
        "body_en_name": "Inter Regular/Medium",
        "rationale": (
            "Inspired by the aerial rhythm of Bangladesh's fertile delta—structured farm plots, living enclosures, "
            "and water channels united in a 2×2 modular emblem. Two architectural anchor tiles pair diagonally "
            "with two organic seed-curved tiles around a central negative-space river nexus."
        ),
        "represents_farmfelo": (
            "Literally encodes FarmFelo's four-pillar living ecosystem—Livestock, Poultry, Companion Animals, and "
            "Veterinary Knowledge & Farm Business—working together in calm, structured harmony."
        ),
        "breadth_proof": (
            "Feels natively engineered for modular multi-species software: dashboards, flock batches, individual "
            "animal cards, inventory, financial ledgers, and clinical reference libraries."
        ),
        "strengths": [
            "Outstanding flagship software presence—looks world-class on Android home screens, Windows taskbars, and clinic desktops.",
            "Razor-sharp silhouette at 16px, 24px, 32px, and 48px with zero fragile details.",
            "Balanced 'structured + organic' diagonal geometry visually fuses order and living nature without clichés.",
        ],
        "weaknesses": [
            "Slightly more systematic and software-forward than emotionally intimate—needs warm copy and color to project the 'Felo' friendliness.",
            "Modular 4-tile silhouettes exist in broader tech (e.g., workspace tools), though the asymmetric organic diagonal carving creates strong differentiation.",
        ],
    },
    {
        "num": "04",
        "slug": "Concept-04",
        "name_en": "Steadfast Companion",
        "name_bn": "সঙ্গী চিহ্ন",
        "direction": "Direction D — Companion & Connection",
        "palette_id": "river_leaf",
        "sym_fn": sym_c04,
        "bn_font_rel": "HindSiliguri/HindSiliguri-Bold.ttf",
        "bn_font_name": "Hind Siliguri Bold",
        "bn_font_css": "HindSiliguri",
        "bn_wght": None,
        "en_font_rel": "PlusJakartaSans/PlusJakartaSans-Variable.ttf",
        "en_font_name": "Plus Jakarta Sans Bold",
        "en_font_css": "PlusJakartaSans",
        "en_wght": 700,
        "body_bn_name": "Noto Sans Bengali Regular/Medium",
        "body_en_name": "Inter Regular/Medium",
        "rationale": (
            "Two harmonious forward-stepping arches—a taller guardian pillar and a friendly companion arch standing "
            "side by side—united by one continuous partnership bridge, subtly forming a connected double-'ff' monogram "
            "for FarmFelo with a warm amber accent node."
        ),
        "represents_farmfelo": (
            "Directly honors the warmth of 'Felo' (সঙ্গী)—two capable partners working side-by-side: caretaker and "
            "animal, farmer and platform, clinician and record—with zero cartoon gimmicks."
        ),
        "breadth_proof": (
            "Approachable enough for an urban pet owner logging vaccines, yet confident and structured enough for "
            "a poultry supervisor managing 10,000 broilers or a dairy farm manager tracking monthly profitability."
        ),
        "strengths": [
            "Clever, memorable visual pun combining 'two companions walking together' and the exact 'ff' initials of FarmFelo.",
            "Distinctive silhouette on Android app launchers—impossible to confuse with local text-box farm icons.",
            "Deep delta teal + sage + amber exudes calm professionalism and friendliness simultaneously.",
        ],
        "weaknesses": [
            "Slightly busier horizontally than single-block icons at ultra-tiny 16px favicon scale.",
            "Like Concept 01, the 'ff' typographic hook is primarily Latin-driven rather than natively bilingual in geometry.",
        ],
    },
    {
        "num": "05",
        "slug": "Concept-05",
        "name_en": "The Field Folio",
        "name_bn": "ক্ষেত্রলিপি",
        "direction": "Direction E — Knowledge & Practical Work",
        "palette_id": "ink_harvest",
        "sym_fn": sym_c05,
        "bn_font_rel": "NotoSerifBengali/NotoSerifBengali-Variable.ttf",
        "bn_font_name": "Noto Serif Bengali Bold",
        "bn_font_css": "NotoSerifBengali",
        "bn_wght": 700,
        "en_font_rel": "SourceSerif4/SourceSerif4-Variable.ttf",
        "en_font_name": "Source Serif 4 Bold",
        "en_font_css": "SourceSerif4",
        "en_wght": 700,
        "body_bn_name": "Noto Sans Bengali Regular/Medium",
        "body_en_name": "Inter Regular/Medium",
        "rationale": (
            "An open architectural ledger folio (honoring both the farmer's trusted khata and clinical veterinary "
            "reference manuals) paired with a calm rising terracotta living seed emerging from the central spine—"
            "intentionally avoiding hospital red-cross clichés and generic AI sparkles."
        ),
        "represents_farmfelo": (
            "Unites observation, careful record-keeping, offline veterinary knowledge, and living care in an "
            "educated, dignified editorial identity inspired by Bengal print heritage."
        ),
        "breadth_proof": (
            "Excels in veterinary clinics, university/professional reference use, and disciplined farm accounting, "
            "while the warm terracotta living seed softens it for everyday livestock and pet care."
        ),
        "strengths": [
            "Unmatched clinical and editorial authority—paired with Noto Serif Bengali & Source Serif 4, it feels deeply educated and trustworthy.",
            "Distinctive Ink & Harvest palette (ledger ink + botanical olive + poramati terracotta) stands miles apart from every competitor.",
            "Clean, bold three-shape icon holds strong legibility even at 24–32px.",
        ],
        "weaknesses": [
            "Open-book iconography can risk reading slightly 'educational / publishing / dictionary app' at first glance before users read the name.",
            "Serif display wordmarks feel slightly more formal and less 'everyday mobile companion' for rural poultry/cattle workers than sans-serif locks.",
        ],
    },
    {
        "num": "06",
        "slug": "Concept-06",
        "name_en": "Matra Seal",
        "name_bn": "মাত্রা মুদ্রা",
        "direction": "Direction F — Unexpected Bilingual Concept",
        "palette_id": "ink_harvest",
        "sym_fn": sym_c06,
        "bn_font_rel": "HindSiliguri/HindSiliguri-Bold.ttf",
        "bn_font_name": "Hind Siliguri Bold",
        "bn_font_css": "HindSiliguri",
        "bn_wght": None,
        "en_font_rel": "Manrope/Manrope-Variable.ttf",
        "en_font_name": "Manrope Bold",
        "en_font_css": "Manrope",
        "en_wght": 700,
        "body_bn_name": "Noto Sans Bengali Regular/Medium",
        "body_en_name": "Inter Regular/Medium",
        "rationale": (
            "An original architectural monogram built from the single most iconic structural anchor of Bengali "
            "writing—the Matra (মাত্রা) beam with a subtle reed-pen chamfer—from which a bold vertical spine and "
            "sculpted open wing hang. It reads seamlessly as Bengali 'ফ' (ফার্মফেলো) AND English 'F' (FarmFelo), "
            "sheltering a warm poramati terracotta living core inside its curve."
        ),
        "represents_farmfelo": (
            "Fuses Bangla-first cultural dignity and modern international software precision inside the symbol itself: "
            "the Matra beam = order & shelter; the curved ফ/F wing = care & companion warmth; the terracotta core = living life."
        ),
        "breadth_proof": (
            "100% species-agnostic, 100% cliché-free (no cow, no leaf, no paw, no cross), and timeless across 20 years "
            "of expansion—from village cattle barns to Dhaka pet clinics to national veterinary reference databases."
        ),
        "strengths": [
            "Genuinely ownable, trademark-ready silhouette—nothing remotely like it exists in Bangladesh or global agritech.",
            "Solves the bilingual branding challenge at the symbol level: native to both ফার্মফেলো (ফ) and FarmFelo (F).",
            "Commands quiet authority in Ink & Harvest (and adapts effortlessly to Mati & Shobuj or River & Leaf as well).",
            "Exceptional small-size legibility at 16px, 24px, 32px, 48px, monochrome, light, and dark modes.",
        ],
        "weaknesses": [
            "Because it is culturally novel and geometric rather than literal, first-time viewers understand its full cleverness best alongside the wordmark before memorizing the standalone mark.",
            "Ink & Harvest primary charcoal-ink is more understated than traditional green—can optionally be paired with Palette 1 (Mati & Shobuj) if the client prefers a stronger botanical primary.",
        ],
    },
]
