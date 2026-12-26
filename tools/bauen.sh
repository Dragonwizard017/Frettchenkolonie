#!/usr/bin/env bash
# Baut die Spiel-ZIP nach build/.  Aufruf:  bash tools/bauen.sh 16.20
# Die Version wird nur in der ZIP eingetragen, FK_3D/ bleibt unveraendert.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
V="${1:-$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$ROOT/FK_3D/project.godot")}"
[[ "$V" =~ ^[0-9]+\.[0-9]+$ ]] || { echo "Ungueltige Version: $V"; exit 1; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
cp -r "$ROOT/FK_3D" "$TMP/FK_3D"
sed -i "s/^config\/version=.*/config\/version=\"$V\"/" "$TMP/FK_3D/project.godot"
mkdir -p "$ROOT/build"
OUT="$ROOT/build/FrettchenKolonie_Godot4_v${V/./_}.zip"; rm -f "$OUT"
# Mit Ordner-Eintraegen (kein -D), sonst kann Godot die ZIP nicht importieren (v15.3).
(cd "$TMP" && zip -qr "$OUT" FK_3D -x '*/.godot/*' '*.import' '*/_t/*' '*_atlas.png' '*_texture*.jpg')
echo "$OUT"
