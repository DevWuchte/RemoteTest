#!/usr/bin/env python3
"""Wendet die Project-Zero-Änderungen auf einen frischen RustDesk-Checkout an.

Aufruf (aus dem Projekt-Hauptordner):  python3 patches/apply_zero_patches.py engine

Jede Änderung prüft ihren Anker. Passt der Anker nicht (z. B. weil sich Upstream
geändert hat), bricht das Skript mit einer klaren Meldung ab, statt still etwas
Falsches zu bauen.
"""
import re
import sys
from pathlib import Path

# --- Einstellungen (hier ändern) -------------------------------------------
SERVER = "remote.wucherer.pro"
# Öffentlicher Serverschlüssel (kein Geheimnis). Kommt aus dem bisherigen Projekt.
SERVER_KEY = "6yTuDae44MaMXnWU5UhXmUcYqEZzMt9iu1UIA6yTaP0="
APP_NAME = "Wucherer.Pro"
ORG = "pro.wucherer.projectzero"
BUNDLE_ID = "pro.wucherer.projectzero.remote"
# ---------------------------------------------------------------------------

root = Path(sys.argv[1] if len(sys.argv) > 1 else "engine").resolve()


def sub_once(path: Path, pattern: str, repl, what: str, flags=0):
    text = path.read_text(encoding="utf-8")
    new, n = re.subn(pattern, repl, text, count=0, flags=flags)
    if n != 1:
        sys.exit(f"FEHLER: '{what}' in {path}: {n} Treffer statt 1. "
                 f"Upstream hat sich geändert, Patch anpassen.")
    path.write_text(new, encoding="utf-8")
    print(f"ok: {what}")


# 1) Eigene Startseite statt der RustDesk-Startseite einhängen.
tab = root / "flutter/lib/desktop/pages/desktop_tab_page.dart"
sub_once(
    tab,
    r"DesktopHomePage\(\s*key:\s*const ValueKey\(kTabLabelHomePage\),?\s*\)",
    "ZeroHomePage(key: const ValueKey(kTabLabelHomePage))",
    "Startseite -> ZeroHomePage",
)
text = tab.read_text(encoding="utf-8")
imp = "import 'package:flutter_hbb/zero/zero_home_page.dart';\n"
if imp not in text:
    anchor = "import 'package:flutter_hbb/desktop/pages/desktop_home_page.dart';\n"
    if anchor not in text:
        sys.exit("FEHLER: Import-Anker in desktop_tab_page.dart nicht gefunden.")
    tab.write_text(text.replace(anchor, anchor + imp, 1), encoding="utf-8")
    print("ok: Import ZeroHomePage")

# 2) Servervorgaben und eigener App-Name (getrennt vom installierten RustDesk).
cfg = root / "libs/hbb_common/src/config.rs"
sub_once(
    cfg,
    r'(pub static ref APP_NAME: RwLock<String> = RwLock::new\()"[^"]*"(\.to_owned\(\)\);)',
    rf'\1"{APP_NAME}"\2',
    "APP_NAME",
)
sub_once(
    cfg,
    r'(pub static ref ORG: RwLock<String> = RwLock::new\()"[^"]*"(\.to_owned\(\)\);)',
    rf'\1"{ORG}"\2',
    "ORG (macOS)",
)
sub_once(
    cfg,
    r"pub static ref DEFAULT_SETTINGS: RwLock<HashMap<String, String>> = Default::default\(\);",
    'pub static ref DEFAULT_SETTINGS: RwLock<HashMap<String, String>> = '
    'RwLock::new(HashMap::from([\n'
    f'        ("custom-rendezvous-server".to_owned(), "{SERVER}".to_owned()),\n'
    f'        ("key".to_owned(), "{SERVER_KEY}".to_owned()),\n'
    "    ]));",
    "Servervorgaben",
)

# 2b) Zur Sicherheit auch die fest eingebauten Standardwerte von RustDesk ersetzen,
#     damit der eigene Server und Schlüssel überall gelten (nicht kritisch, wenn der Anker fehlt).
text = cfg.read_text(encoding="utf-8")
text, n1 = re.subn(r'(pub const RS_PUB_KEY: &str = )"[^"]*";', rf'\1"{SERVER_KEY}";', text)
text, n2 = re.subn(r'(pub const RENDEZVOUS_SERVERS: &\[&str\] = )&\[[^\]]*\];', rf'\1&["{SERVER}"];', text)
cfg.write_text(text, encoding="utf-8")
print(f"ok: Standardwerte (Schlüssel: {n1}, Server: {n2})")

# 3) macOS: eigene Bundle-ID (Bildschirmfreigabe & Co. getrennt vom echten RustDesk).
xc = root / "flutter/macos/Runner/Configs/AppInfo.xcconfig"
if xc.exists():
    text = xc.read_text(encoding="utf-8")
    new, n = re.subn(r"(PRODUCT_BUNDLE_IDENTIFIER\s*=\s*).*", rf"\g<1>{BUNDLE_ID}", text)
    if n == 1:
        xc.write_text(new, encoding="utf-8")
        print("ok: macOS Bundle-ID")
    else:
        print("WARNUNG: Bundle-ID nicht angepasst")

# 4) Sichtbare "RustDesk"-Texte durch den eigenen Namen ersetzen (nur Anzeigetexte,
#    die Schlüssel der Übersetzungstabellen bleiben, sonst findet die App sie nicht mehr).
pair = re.compile(r'\("((?:[^"\\]|\\.)*)",\s*"((?:[^"\\]|\\.)*)"\)')


def brand_pair(m):
    key, val = m.group(1), m.group(2)
    if "RustDesk" not in key and "RustDesk" not in val:
        return m.group(0)
    shown = val if val else key  # leerer Wert = App zeigt den Schlüssel an
    return '("%s", "%s")' % (key, shown.replace("RustDesk", APP_NAME))


changed = 0
for f in sorted((root / "src/lang").glob("*.rs")):
    text = f.read_text(encoding="utf-8")
    new = pair.sub(brand_pair, text)
    if new != text:
        f.write_text(new, encoding="utf-8")
        changed += 1
if changed == 0:
    sys.exit("FEHLER: keine Sprachdateien angepasst.")
print(f"ok: Anzeigetexte in {changed} Sprachdateien")

# 5) Windows-Dateieigenschaften (Name, Firma) und macOS-Copyright.
rc = root / "flutter/windows/runner/Runner.rc"
if rc.exists():
    t = rc.read_text(encoding="latin-1")
    for field, value in [
        ("CompanyName", "Wucherer.Pro"),
        ("FileDescription", "Wucherer.Pro"),
        ("ProductName", "Wucherer.Pro"),
        ("LegalCopyright", "Copyright 2026 Wucherer.Pro"),
    ]:
        t = re.sub(r'(VALUE "%s",\s*)"[^"]*"' % field, lambda m: m.group(1) + '"%s"' % value, t)
    rc.write_text(t, encoding="latin-1")
    print("ok: Windows-Dateieigenschaften")
if xc.exists():
    t = xc.read_text(encoding="utf-8")
    t = re.sub(r"(PRODUCT_COPYRIGHT\s*=\s*).*", r"\g<1>Copyright 2026 Wucherer.Pro", t)
    xc.write_text(t, encoding="utf-8")

print("Alle Project-Zero-Patches angewendet.")
