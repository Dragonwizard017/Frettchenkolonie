#!/usr/bin/env bash
# Regel aus AGENTS.md: Wer FK_3D/ aendert, bringt eine Probierwelt in FK_3D/probe/ mit.
# Aufruf:  bash tools/probe_pflicht.sh            vergleicht mit dem Hauptzweig auf GitHub
#          ... | bash tools/probe_pflicht.sh -    Liste "A|M|D <Tab> Pfad" von der Eingabe (zum Testen)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; cd "$ROOT"
if [[ "${1:-}" == "-" ]]; then LISTE="$(cat)"
else
  # Auf main selbst ist nichts mehr zu vergleichen. Ist schon der naechste Pull Request gemergt, kaeme sonst ein Fehlalarm.
  [[ "${GITHUB_REF:-}" == "refs/heads/main" ]] && { echo "  uebersprungen (Hauptzweig)"; exit 0; }
  command -v git >/dev/null && git rev-parse --git-dir >/dev/null 2>&1 || { echo "  uebersprungen (kein Git)"; exit 0; }
  git fetch -q --depth=1 origin main 2>/dev/null || { echo "  uebersprungen (Hauptzweig nicht erreichbar)"; exit 0; }
  LISTE="$(git diff --no-renames --name-status FETCH_HEAD -- FK_3D; git ls-files -o --exclude-standard -- FK_3D | sed 's/^/A\t/')"
fi
SPIEL="$(grep -P '^[AMD]\tFK_3D/' <<<"$LISTE" | grep -vP '\tFK_3D/probe/|\.uid$' || true)"
[[ -z "$SPIEL" ]] && { echo "  ok      keine Aenderung am Spiel"; exit 0; }
NEU="$(grep -P '^[AM]\tFK_3D/probe/[^/]+\.gd$' <<<"$LISTE" | cut -f2 || true)"
if [[ -n "$NEU" ]]; then echo "  ok      Probierwelt:" $NEU; exit 0; fi
echo "FEHLER: Das Spiel wurde geaendert, aber es gibt keine neue Probierwelt in FK_3D/probe/."
echo "        Vorlage: tools/probe_vorlage.gd, Regeln: AGENTS.md, Abschnitt \"Probierwelt\"."
exit 1
