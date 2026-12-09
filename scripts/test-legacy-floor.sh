#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/scripts/classroom-python.sh"
classroom_require_python
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/scripts" "$WORK/classroom/datapacks" "$WORK/server/plugins" "$WORK/server/world/region"
cp "$ROOT/scripts/configure-legacy-floor.sh" "$ROOT/scripts/classroom-python.sh" "$ROOT/stack-versions.env" "$WORK/scripts/"
mv "$WORK/scripts/stack-versions.env" "$WORK/"
cp -R "$ROOT/classroom/datapacks/tigercraft-legacy-floor" "$WORK/classroom/datapacks/"
printf '%s\n' 'level-name=world' 'level-type=minecraft\:normal' > "$WORK/server/server.properties"
printf 'unchanged\n' > "$WORK/server/world/region/r.0.0.mca"
source "$WORK/stack-versions.env"
classroom_python - "$WORK/server/plugins/ViaBackwards-$VIAVERSION_VERSION.jar" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "w") as z:
    z.writestr("assets/viabackwards/config.yml", "bedrock-at-y-0: false\nother-setting: true\n")
PY
cfg="$WORK/server/plugins/ViaBackwards/config.yml"
pack="$WORK/server/world/datapacks/tigercraft-legacy-floor"
bash "$WORK/scripts/configure-legacy-floor.sh" 1
grep -Fxq 'bedrock-at-y-0: true' "$cfg"
grep -Fxq 'other-setting: true' "$cfg"
diff -qr "$WORK/classroom/datapacks/tigercraft-legacy-floor" "$pack"
bash "$WORK/scripts/configure-legacy-floor.sh" 1
printf 'teacher edit\n' > "$pack/teacher-note.txt"
if bash "$WORK/scripts/configure-legacy-floor.sh" 0; then echo "Expected custom-pack refusal"; exit 1; fi
grep -Fxq 'bedrock-at-y-0: true' "$cfg"
rm "$pack/teacher-note.txt"
bash "$WORK/scripts/configure-legacy-floor.sh" 0
grep -Fxq 'bedrock-at-y-0: false' "$cfg"
grep -Fxq 'other-setting: true' "$cfg"
[ ! -e "$pack" ]
grep -Fxq 'unchanged' "$WORK/server/world/region/r.0.0.mca"
classroom_python - "$WORK/classroom/datapacks/tigercraft-legacy-floor" <<'PY'
import json, pathlib, sys
p = pathlib.Path(sys.argv[1])
assert json.loads((p/"pack.mcmeta").read_text())["pack"]["min_format"] == [94,1]
assert json.loads((p/"data/minecraft/tags/function/tick.json").read_text())["values"] == ["tigercraft_legacy_floor:tick"]
pred = json.loads((p/"data/tigercraft_legacy_floor/predicate/below_floor.json").read_text())["predicate"]
assert pred == {"dimension":"minecraft:overworld","position":{"y":{"max":0.99}}}
assert "positioned over motion_blocking" in (p/"data/tigercraft_legacy_floor/function/rescue.mcfunction").read_text()
PY
echo "Legacy floor configuration and reversible guard fixture passed."
