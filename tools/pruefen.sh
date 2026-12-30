#!/usr/bin/env bash
# Prueft das Spiel wie die Automatik auf GitHub.
# Aufruf im Repo-Ordner:  GODOT=/pfad/zu/godot bash tools/pruefen.sh [Test ...]
# Ohne GODOT laeuft nur die Syntaxpruefung. Arbeitet auf einer Kopie, FK_3D/ bleibt sauber.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
FEHLER=0
melde() { echo "FEHLER: $*"; FEHLER=1; }

echo "== 1. Syntax (gdparse)"
# Bekannte Fehlalarme: einzeilige Lambdas mit if (siehe General). Godot selbst prueft sie in Schritt 2.
FEHLALARM=" ui/ExpeditionPanel.gd ui/AchievementPanel.gd ui/TechTreePanel.gd ui/GraveyardPanel.gd ui/DistrictPanel.gd ui/BuildingInfo.gd "
command -v gdparse >/dev/null || { echo "gdparse fehlt: pip install gdtoolkit"; exit 2; }
while IFS= read -r f; do
  rel="${f#"$ROOT"/FK_3D/}"
  gdparse "$f" >"$TMP/parse.log" 2>&1 && continue
  if [[ "$FEHLALARM" == *" $rel "* ]]; then echo "  (bekannter Fehlalarm: $rel)"; continue; fi
  melde "Syntax in $rel"; tail -8 "$TMP/parse.log"
done < <(find "$ROOT/FK_3D" -name '*.gd' -not -path '*/_t/*' -not -path '*/.godot/*' | sort)

echo "== Probierwelt vorhanden?"
bash "$ROOT/tools/probe_pflicht.sh" || FEHLER=1

if [[ -z "${GODOT:-}" ]]; then
  echo "== GODOT nicht gesetzt: Engine-Tests uebersprungen"; exit $FEHLER
fi

echo "== 2. Import in Godot"
cp -r "$ROOT/FK_3D" "$TMP/proj"; rm -rf "$TMP/proj/.godot"
mkdir -p "$TMP/proj/_t"; cp "$ROOT"/tools/*.gd "$ROOT"/tools/*.tscn "$TMP/proj/_t/"
cd "$TMP/proj"
timeout 600 "$GODOT" --headless --import >"$TMP/import.log" 2>&1 || melde "Import abgebrochen"

echo "== 3. Tests"
TESTS=("$@"); [[ ${#TESTS[@]} -eq 0 ]] && TESTS=(MainFlow Regeln DevTut Colony Rail Fog Neighbor Innen Baum Arbeit Probe Finger Netz)
for t in "${TESTS[@]}"; do
  log="$TMP/$t.log"; s=$(date +%s)
  timeout 600 "$GODOT" --headless --path . "res://_t/$t.tscn" >"$log" 2>&1; rc=$?
  ok=1
  [[ $rc -eq 0 ]] || ok=0
  grep -aqE 'SCRIPT ERROR|Parse Error' "$log" && ok=0
  # MainFlow meldet kein "FERTIG", dort zaehlen nur Skriptfehler und Rueckgabewert
  [[ "$t" == MainFlow ]] || grep -aq 'FERTIG - 0 Fehler' "$log" || ok=0
  if [[ $ok -eq 1 ]]; then echo "  ok      $t ($(( $(date +%s)-s )) s)"
  else melde "Test $t (Rueckgabewert $rc)"; grep -aE 'SCRIPT ERROR|Parse Error|FEHLER|FAIL|FERTIG|   at: ' "$log" | head -30; fi
done
[[ $FEHLER -eq 0 ]] && echo "ALLES OK" || echo "ES GIBT FEHLER"
exit $FEHLER
