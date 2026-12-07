#!/usr/bin/env python3
"""Erzeugt aus dem Logo die App-Icons (Windows .ico, Flutter-Icon, macOS-Symbole)."""
import json
import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    import importlib
    import site
    import subprocess
    subprocess.check_call([sys.executable, "-m", "pip", "install", "--quiet", "--user", "pillow"])
    importlib.invalidate_caches()
    sys.path.append(site.getusersitepackages())
    from PIL import Image

engine = Path(sys.argv[1]).resolve()
logo = Image.open(engine / "flutter/assets/wucherer-pro-logo.png").convert("RGBA")

ico = engine / "flutter/windows/runner/resources/app_icon.ico"
if ico.parent.exists():
    logo.save(ico, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print("ok: app_icon.ico")

for name in ("icon.png", "logo.png"):
    target = engine / "flutter/assets" / name
    if target.exists():
        logo.resize((512, 512), Image.LANCZOS).save(target)
        print("ok:", name)

iconset = engine / "flutter/macos/Runner/Assets.xcassets/AppIcon.appiconset"
contents = iconset / "Contents.json"
if contents.exists():
    for img in json.loads(contents.read_text())["images"]:
        fn = img.get("filename")
        if not fn:
            continue
        size = float(img["size"].split("x")[0]) * int(img.get("scale", "1x")[0])
        logo.resize((int(size), int(size)), Image.LANCZOS).save(iconset / fn)
    print("ok: macOS-Symbole")
else:
    print("WARNUNG: macOS-Symbolordner nicht gefunden, Standard-Symbol bleibt")
