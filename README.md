# Wucherer.Pro Remote

Eigene Fernwartungs-App für **Windows (ARM64)** und **macOS (Apple Silicon)** mit eigener Oberfläche.
Verbindung, Bildübertragung und Eingaben übernimmt vorerst der **RustDesk-Kern** (Version 1.5.3).
Der Server ist `remote.wucherer.pro`.

## So ist es aufgebaut

Dieses Repository enthält **keinen kopierten RustDesk-Code**. Beim Bauen wird der offizielle Quellcode
automatisch geholt und dann:

1. auf Flutter 3.44 angepasst (nötig für Windows-ARM und Mac-ARM),
2. mit unserer Oberfläche überlagert (`overlay/`),
3. mit unseren Einstellungen versehen (`patches/apply_zero_patches.py`: Server, Schlüssel, App-Name).

| Ordner | Inhalt |
|---|---|
| `overlay/flutter/lib/zero/` | **Eigene Oberfläche** (Startseite, Farben). Hier wird gestaltet. |
| `patches/apply_zero_patches.py` | Servereinstellungen, App-Name, Einhängen der eigenen Startseite |
| `scripts/prepare_engine.sh` | Holt RustDesk und bereitet alles vor |
| `.github/workflows/build.yml` | Automatischer Build für Windows-ARM und Mac |

## Bauen (ohne lokale Werkzeuge)

1. Konto auf github.com anlegen, neues Repository erstellen (**Public** – die kostenlosen
   Windows-ARM-Server von GitHub stehen nur für öffentliche Repositories zur Verfügung).
2. Den Inhalt dieses Ordners hochladen (Button „Add file → Upload files“, alle Dateien inklusive
   des versteckten Ordners `.github`).
3. Reiter **Actions** öffnen → „Wucherer.Pro Remote bauen“ → **Run workflow**.
4. Nach etwa 45–90 Minuten sind die Ergebnisse unter dem fertigen Lauf bei **Artifacts** zu laden:
   - `Wucherer.Pro-windows-arm64-Setup` → `Wucherer.Pro-Setup-arm64.exe` doppelklicken (Installer).
   - `Wucherer.Pro-windows-arm64-Ordner` → entpacken, `Wucherer.Pro.exe` starten (ohne Installation).
   - `Wucherer.Pro-macos-arm64` → entpacken, `Wucherer.Pro.app` in „Programme“ ziehen. Beim ersten
     Start: im Terminal `xattr -cr /Applications/Wucherer.Pro.app`, dann Rechtsklick → „Öffnen“
     (die App ist nicht von Apple notarisiert).

Schlägt ein Schritt fehl: den roten Schritt im Lauf öffnen und die letzten Zeilen des Logs weitergeben.

## Stand

- Eigene Startseite: eigene ID, Einmalpasswort, Verbinden, Verlauf.
- **Das Fernsteuerungsfenster selbst (Bild, Werkzeugleiste) ist noch das von RustDesk.** Das ist der
  nächste Schritt für das eigene Design.
- Noch **nicht getestet**: der gesamte Build und eine echte Sitzung. Der erste GitHub-Lauf zeigt,
  ob alles passt.
- Das Mac-Fenster und die RustDesk-Config sind vom installierten RustDesk getrennt
  (eigener App-Name und eigene Bundle-ID).

## Lizenz

RustDesk steht unter **AGPL-3.0**. Wer diese App weitergibt, muss den Quellcode (dieses Repository
inklusive Patches) auf Verlangen offenlegen und den Lizenztext beilegen.
