"""
FarmFelo (ফার্মফেলো) — Stage 2 Automated 10-Viewport Responsive Audit & Screenshot Gallery Generator.
Runs the actual Interactive Prototype in headless Chromium via CDP, verifies zero horizontal overflow,
logo SVG load integrity, zero JS exceptions, and captures Desktop, Android, Theme, Language & Module galleries.
"""
import asyncio
import base64
import json
import os
import sys
import websockets

sys.path.insert(0, r"d:\Projects\FarmFelo\Branding\scripts")
from cdp_renderer import CDPRenderer, CHROME_EXE

PROTO_INDEX = r"d:\Projects\FarmFelo\Design\Prototype\index.html"
SHOTS = r"d:\Projects\FarmFelo\Design\Screenshots"
RESP_DIR = r"d:\Projects\FarmFelo\Design\Responsive"

BASE_URI = "file:///" + PROTO_INDEX.replace("\\", "/")

# 10 Required Responsive Breakpoints (Section 6.3)
BREAKPOINTS = [
    ("360x640", 360, 640, "Android Compact Phone"),
    ("390x844", 390, 844, "Android Standard Phone"),
    ("430x932", 430, 932, "Android Large Phone"),
    ("600x960", 600, 960, "Android Small Tablet / Phablet"),
    ("800x1280", 800, 1280, "Android 8-10in Tablet"),
    ("1024x768", 1024, 768, "Compact Desktop / Tablet Landscape"),
    ("1280x720", 1280, 720, "HD Laptop / Windows"),
    ("1366x768", 1366, 768, "Standard Bangladesh Windows Laptop"),
    ("1600x900", 1600, 900, "Wide Desktop Monitor"),
    ("1920x1080", 1920, 1080, "Full HD Desktop Monitor"),
]

# Full curated capture jobs across Desktop, Android, Themes, Languages & all 16 Modules
GALLERY_JOBS = [
    # Desktop Core (Light/Dark x Bangla/English)
    ("Desktop/01-dashboard-bn-light.png", 1440, 900, "?route=dashboard&lang=bn&theme=light"),
    ("Desktop/02-dashboard-bn-dark.png", 1440, 900, "?route=dashboard&lang=bn&theme=dark"),
    ("Desktop/03-dashboard-en-light.png", 1440, 900, "?route=dashboard&lang=en&theme=light"),
    ("Desktop/04-dashboard-en-dark.png", 1440, 900, "?route=dashboard&lang=en&theme=dark"),

    # Android Core (Phone 390x844, Compact 360x640, Tablet 800x1280)
    ("Android/01-dashboard-bn-light-390x844.png", 390, 844, "?route=dashboard&lang=bn&theme=light"),
    ("Android/02-dashboard-bn-dark-390x844.png", 390, 844, "?route=dashboard&lang=bn&theme=dark"),
    ("Android/03-dashboard-en-light-390x844.png", 390, 844, "?route=dashboard&lang=en&theme=light"),
    ("Android/04-operations-worker-360x640.png", 360, 640, "?route=operations&lang=bn&theme=light&role=worker"),
    ("Android/05-livestock-mobile-list-390x844.png", 390, 844, "?route=livestock&lang=bn&theme=light"),
    ("Android/06-more-menu-390x844.png", 390, 844, "?route=more&lang=bn&theme=light"),
    ("Android/07-tablet-dashboard-800x1280.png", 800, 1280, "?route=dashboard&lang=bn&theme=light"),

    # Design System & Theme Preview (Light & Dark)
    ("Themes/01-design-system-light.png", 1440, 1080, "?route=design-system&lang=bn&theme=light"),
    ("Themes/02-design-system-dark.png", 1440, 1080, "?route=design-system&lang=bn&theme=dark"),

    # All 16 Modules Showcase (Desktop 1440x900)
    ("Modules/01-onboarding-language.png", 1280, 800, "?route=onboarding&lang=bn&theme=light&obstep=1"),
    ("Modules/02-onboarding-purpose.png", 1280, 800, "?route=onboarding&lang=bn&theme=light&obstep=2"),
    ("Modules/03-farms-sheds.png", 1440, 900, "?route=farms&lang=bn&theme=light"),
    ("Modules/04-livestock-cow001-drawer.png", 1440, 900, "?route=livestock&lang=bn&theme=light&detailType=animal&detailId=COW-001"),
    ("Modules/05-poultry-broiler-drawer.png", 1440, 900, "?route=poultry&lang=bn&theme=light&detailType=batch&detailId=BR-2026-01"),
    ("Modules/06-pets-milo-health-card.png", 1440, 900, "?route=pets&lang=bn&theme=light&detailType=pet&detailId=PET-101"),
    ("Modules/07-vet-desk-soap-drawer.png", 1440, 900, "?route=vet&lang=bn&theme=light&detailType=vet&detailId=VC-2026-019"),
    ("Modules/08-knowledge-library-offline.png", 1440, 900, "?route=library&lang=bn&theme=light&offline=1&detailType=ref&detailId=REF-001"),
    ("Modules/09-daily-operations.png", 1440, 900, "?route=operations&lang=bn&theme=light"),
    ("Modules/10-feed-inventory.png", 1440, 900, "?route=inventory&lang=bn&theme=light"),
    ("Modules/11-sales-receipt-preview.png", 1440, 900, "?route=sales&lang=bn&theme=light&modal=receipt"),
    ("Modules/12-finance-accounting.png", 1440, 900, "?route=finance&lang=bn&theme=light"),
    ("Modules/13-employees-roles.png", 1440, 900, "?route=employees&lang=bn&theme=light"),
    ("Modules/14-reports-pdf-preview.png", 1440, 900, "?route=reports&lang=bn&theme=light&modal=reportPreview"),
    ("Modules/15-backup-restore-preview.png", 1440, 900, "?route=backup&lang=bn&theme=light&modal=restoreBackup"),
    ("Modules/16-settings-concept06.png", 1440, 900, "?route=settings&lang=bn&theme=light"),
]


async def run_qa_and_capture(ws_url):
    results = []
    errors = []

    async with websockets.connect(ws_url, max_size=64 * 1024 * 1024) as ws:
        msg_id = 0

        async def call(method, params=None):
            nonlocal msg_id
            msg_id += 1
            mid = msg_id
            await ws.send(json.dumps({"id": mid, "method": method, "params": params or {}}))
            while True:
                raw = await ws.recv()
                data = json.loads(raw)
                if data.get("method") == "Runtime.exceptionThrown":
                    errors.append(data["params"])
                if data.get("id") == mid:
                    if "error" in data:
                        raise RuntimeError(f"CDP {method}: {data['error']}")
                    return data.get("result", {})

        await call("Page.enable")
        await call("Runtime.enable")

        async def test_page(url, w, h, out_png, label):
            await call("Emulation.setDeviceMetricsOverride", {
                "width": w, "height": h, "deviceScaleFactor": 1, "mobile": w < 900
            })
            await call("Page.navigate", {"url": url})
            await asyncio.sleep(0.45)

            eval_res = await call("Runtime.evaluate", {
                "expression": """(() => {
                    const sw = document.documentElement.scrollWidth;
                    const iw = window.innerWidth;
                    const imgs = Array.from(document.querySelectorAll('img'));
                    const brokenImgs = imgs.filter(im => !im.complete || im.naturalWidth === 0).map(im => im.getAttribute('src'));
                    const isOnboard = !!document.querySelector('.onboarding-card');
                    const navVisible = isOnboard ? true : (iw >= 1024 ? !!document.querySelector('.sidebar') : getComputedStyle(document.querySelector('.android-bottom-nav')).display !== 'none');
                    return { scrollWidth: sw, innerWidth: iw, overflowPx: Math.max(0, sw - iw), imgCount: imgs.length, brokenImgs, navVisible };
                })()""",
                "returnByValue": True
            })
            metrics = eval_res.get("result", {}).get("value", {})

            shot = await call("Page.captureScreenshot", {
                "format": "png",
                "fromSurface": True,
                "clip": {"x": 0, "y": 0, "width": w, "height": h, "scale": 1}
            })
            os.makedirs(os.path.dirname(out_png), exist_ok=True)
            with open(out_png, "wb") as f:
                f.write(base64.b64decode(shot["data"]))

            passed = (metrics.get("overflowPx", 999) == 0) and (len(metrics.get("brokenImgs", [])) == 0) and metrics.get("navVisible", False)
            rec = {"label": label, "width": w, "height": h, "metrics": metrics, "passed": passed, "file": out_png}
            results.append(rec)
            print(f"  [{'PASS' if passed else 'FAIL'}] {label} ({w}x{h}) -> overflow={metrics.get('overflowPx')}px, brokenImgs={len(metrics.get('brokenImgs', []))}")

        print("--- Testing ALL 10 Required Responsive Breakpoints (Bangla Primary) ---")
        for name, w, h, desc in BREAKPOINTS:
            out = os.path.join(SHOTS, "Responsive", f"bp-{name}-bn.png")
            await test_page(BASE_URI + "?route=dashboard&lang=bn&theme=light", w, h, out, f"{name} ({desc}) [BN]")

        print("--- Testing Compact & Desktop Breakpoints in English & Livestock Table ---")
        for name, w, h, q in [
            ("360x640-en", 360, 640, "?route=livestock&lang=en&theme=light"),
            ("390x844-vet-dark", 390, 844, "?route=vet&lang=bn&theme=dark"),
            ("1366x768-en-dark", 1366, 768, "?route=dashboard&lang=en&theme=dark"),
        ]:
            out = os.path.join(SHOTS, "Responsive", f"bp-{name}.png")
            await test_page(BASE_URI + q, w, h, out, f"Extra QA {name}")

        print(f"--- Capturing {len(GALLERY_JOBS)} Curated Gallery Screenshots ---")
        for rel, w, h, q in GALLERY_JOBS:
            out = os.path.join(SHOTS, rel.replace("/", os.sep))
            await test_page(BASE_URI + q, w, h, out, rel)

    return results, errors


def main():
    cdp = CDPRenderer(CHROME_EXE)
    cdp.start()
    try:
        results, errors = asyncio.run(run_qa_and_capture(cdp.ws_url))
    finally:
        cdp.stop()

    os.makedirs(RESP_DIR, exist_ok=True)
    with open(os.path.join(RESP_DIR, "test_results.json"), "w", encoding="utf-8") as f:
        json.dump({"results": results, "js_exceptions": errors}, f, indent=2, ensure_ascii=False)

    fails = [r for r in results if not r["passed"]]
    print(f"\n=== QA SUMMARY: {len(results) - len(fails)}/{len(results)} PASSED | JS Exceptions: {len(errors)} ===")
    if fails:
        for fl in fails:
            print("  FAILED:", fl["label"], fl["metrics"])


if __name__ == "__main__":
    main()
