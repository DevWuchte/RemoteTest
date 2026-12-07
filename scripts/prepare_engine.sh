#!/usr/bin/env bash
# Holt den offiziellen RustDesk-Quellcode (fest auf eine Version) und bereitet ihn vor:
#   1. Checkout von Upstream (nicht Teil dieses Repos)
#   2. Flutter-3.44-Anpassungen (nur nötig für Windows-ARM und Mac-ARM)
#   3. Project-Zero-Oberfläche (overlay/) hineinkopieren
#   4. Project-Zero-Patches anwenden
# Aufruf aus dem Projekt-Hauptordner:  bash scripts/prepare_engine.sh
set -euo pipefail

RUSTDESK_TAG="${RUSTDESK_TAG:-1.5.3}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE="$ROOT/engine"

if [[ -d "$ENGINE" ]]; then
  echo "engine/ existiert schon – zuerst löschen (rm -rf engine)." >&2
  exit 1
fi

git clone --branch "$RUSTDESK_TAG" --depth 1 --recurse-submodules --shallow-submodules \
  https://github.com/rustdesk/rustdesk.git "$ENGINE"

# Flutter-3.44-Anpassung: bevorzugt die von Upstream, sonst unsere mitgelieferte Kopie.
cd "$ENGINE"
if [[ -f .github/patches/apply_flutter_3.44_source_patches.sh ]]; then
  bash .github/patches/apply_flutter_3.44_source_patches.sh
else
  bash "$ROOT/patches/upstream_apply_flutter_3.44_source_patches.sh"
fi

# Eigene Oberfläche darüberlegen.
cp -R "$ROOT/overlay/." "$ENGINE/"

PY="$(command -v python3 || command -v python)"
cd "$ROOT"
"$PY" patches/apply_zero_patches.py "$ENGINE"
"$PY" scripts/make_icons.py "$ENGINE" || echo "WARNUNG: Icons nicht erzeugt (nur Optik), Build läuft weiter."
echo "Engine vorbereitet: $ENGINE"
