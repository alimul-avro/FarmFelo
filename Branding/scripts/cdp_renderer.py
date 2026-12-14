"""
Reusable Headless Chromium (CDP) Vector-to-PNG (True Alpha Transparent) and Vector-PDF Renderer.
Also supports cross-viewer verification via Microsoft Edge.
"""
import asyncio
import base64
import json
import os
import socket
import subprocess
import tempfile
import time
import urllib.request
import websockets

CHROME_EXE = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
EDGE_EXE = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"


def _free_port():
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class CDPRenderer:
    def __init__(self, browser_exe=CHROME_EXE):
        self.browser_exe = browser_exe
        self.proc = None
        self.port = None
        self.user_data_dir = None
        self.ws_url = None

    def start(self):
        self.port = _free_port()
        self.user_data_dir = tempfile.mkdtemp(prefix="farmfelo_cdp_")
        self.proc = subprocess.Popen(
            [
                self.browser_exe,
                "--headless=new",
                "--disable-gpu",
                "--hide-scrollbars",
                "--no-first-run",
                "--no-default-browser-check",
                f"--remote-debugging-port={self.port}",
                f"--user-data-dir={self.user_data_dir}",
                "about:blank",
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        # Wait for DevTools JSON endpoint
        deadline = time.time() + 15
        while time.time() < deadline:
            try:
                with urllib.request.urlopen(f"http://127.0.0.1:{self.port}/json", timeout=1) as resp:
                    targets = json.loads(resp.read().decode("utf-8"))
                    for t in targets:
                        if t.get("type") == "page" and "webSocketDebuggerUrl" in t:
                            self.ws_url = t["webSocketDebuggerUrl"]
                            return
            except Exception:
                time.sleep(0.2)
        raise RuntimeError("Failed to connect to headless browser CDP endpoint.")

    def stop(self):
        if self.proc:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=5)
            except Exception:
                self.proc.kill()
            self.proc = None

    async def _run_batch(self, jobs):
        async with websockets.connect(self.ws_url, max_size=64 * 1024 * 1024) as ws:
            msg_id = 0

            async def call(method, params=None):
                nonlocal msg_id
                msg_id += 1
                mid = msg_id
                await ws.send(json.dumps({"id": mid, "method": method, "params": params or {}}))
                while True:
                    raw = await ws.recv()
                    data = json.loads(raw)
                    if data.get("id") == mid:
                        if "error" in data:
                            raise RuntimeError(f"CDP {method} error: {data['error']}")
                        return data.get("result", {})

            await call("Page.enable")

            for job in jobs:
                kind = job["kind"]  # "svg_png", "svg_pdf", "html_png", "html_pdf"
                width = job["width"]
                height = job["height"]
                scale = job.get("scale", 1)
                transparent = job.get("transparent", False)
                out_path = job["out"]
                os.makedirs(os.path.dirname(out_path), exist_ok=True)

                await call("Emulation.setDeviceMetricsOverride", {
                    "width": width,
                    "height": height,
                    "deviceScaleFactor": scale,
                    "mobile": False,
                })

                if transparent:
                    await call("Emulation.setDefaultBackgroundColorOverride", {
                        "color": {"r": 0, "g": 0, "b": 0, "a": 0}
                    })
                else:
                    await call("Emulation.setDefaultBackgroundColorOverride")

                if "html_file" in job:
                    uri = "file:///" + job["html_file"].replace("\\", "/")
                    await call("Page.navigate", {"url": uri})
                    await asyncio.sleep(job.get("wait", 0.35))
                elif "svg_content" in job:
                    html = (
                        "<!DOCTYPE html><html><head><meta charset='utf-8'><style>"
                        f"@page {{ size: {width}px {height}px; margin: 0; }}"
                        f"html,body {{ margin:0; padding:0; width:{width}px; height:{height}px; overflow:hidden; background:transparent; }}"
                        f"svg {{ display:block; width:{width}px; height:{height}px; }}"
                        "</style></head><body>" + job["svg_content"] + "</body></html>"
                    )
                    await call("Page.setDocumentContent", {
                        "frameId": (await call("Page.getFrameTree"))["frameTree"]["frame"]["id"],
                        "html": html,
                    })
                    await asyncio.sleep(0.06)

                if kind.endswith("_png"):
                    res = await call("Page.captureScreenshot", {
                        "format": "png",
                        "fromSurface": True,
                        "clip": {"x": 0, "y": 0, "width": width, "height": height, "scale": 1},
                    })
                    with open(out_path, "wb") as f:
                        f.write(base64.b64decode(res["data"]))
                elif kind.endswith("_pdf"):
                    res = await call("Page.printToPDF", {
                        "printBackground": True,
                        "preferCSSPageSize": True,
                        "marginTop": 0,
                        "marginBottom": 0,
                        "marginLeft": 0,
                        "marginRight": 0,
                    })
                    with open(out_path, "wb") as f:
                        f.write(base64.b64decode(res["data"]))

    def render_batch(self, jobs):
        asyncio.run(self._run_batch(jobs))
