#!/usr/bin/env bash
# Called while Paper is stopped. Reversible packet floor + tiny player-only guard.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/stack-versions.env"
mode="${1:-1}"
[[ "$mode" = 0 || "$mode" = 1 ]] || { echo "CLASSROOM_LEGACY_FLOOR must be 0 or 1" >&2; exit 1; }
if ! grep -Fxq 'level-name=world' "$ROOT/server/server.properties" ||
   ! grep -Fxq 'level-type=minecraft\:normal' "$ROOT/server/server.properties"; then
  if [ "$mode" = 1 ]; then
    echo "Legacy floor requires the default normal Overworld. Use CLASSROOM_LEGACY_FLOOR=0 for custom worlds." >&2; exit 1
  fi
fi
java "$ROOT/scripts/ClassroomFiles.java" floor "$ROOT" "$mode" "$VIAVERSION_VERSION"
