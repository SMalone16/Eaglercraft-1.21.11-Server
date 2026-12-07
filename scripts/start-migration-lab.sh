#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
# A fresh git archive cannot include untracked world data or credentials.
# Refuse tracked worlds too, including accidentally committed level data.
if git ls-tree -r --name-only HEAD | grep -E '(^|/)(level\.dat(_old)?|[^/]+\.mca|[^/]+\.mcr)$' >/dev/null; then
  echo "Refused: tracked world data detected; review before migration."
  exit 1
fi
git diff --quiet && git diff --cached --quiet || { echo "Commit or reconcile tracked edits before creating a lab."; exit 1; }
LAB="$(mktemp -d "$ROOT/.migration-lab-XXXXXXXX")"
git archive HEAD | tar -xf - -C "$LAB"
printf 'Isolated experimental snapshot of %s\n' "$(git rev-parse HEAD)" > "$LAB/.migration-lab-marker"
echo "Migration lab: $LAB"
echo "Keep the port private. No production data was copied."
cd "$LAB"
export CLASSROOM_MIGRATION_LAB=1
export CLASSROOM_PLUGINS="${CLASSROOM_PLUGINS:-none}"
exec bash startup.sh
