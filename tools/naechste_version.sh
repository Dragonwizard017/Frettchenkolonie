#!/usr/bin/env bash
# Naechste Version = hoechster Tag vX.Y + 1. Ohne Tags gilt die Version aus project.godot.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BASIS="$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$ROOT/FK_3D/project.godot")"
LETZTER="$(git -C "$ROOT" tag -l 'v[0-9]*.[0-9]*' | grep -E '^v[0-9]+\.[0-9]+$' | sed 's/^v//' | sort -t. -k1,1n -k2,2n | tail -1 || true)"
if [[ -z "$LETZTER" ]]; then echo "$BASIS"; exit; fi
# Grosser Sprung (z. B. 17.0): Version in project.godot hoeher setzen, dann gilt sie.
HOECHSTE="$(printf '%s\n%s\n' "$LETZTER" "$BASIS" | sort -t. -k1,1n -k2,2n | tail -1)"
if [[ "$HOECHSTE" != "$LETZTER" ]]; then echo "$BASIS"; else echo "${LETZTER%.*}.$(( ${LETZTER#*.} + 1 ))"; fi
