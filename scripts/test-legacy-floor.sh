#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/scripts" "$WORK/classroom/datapacks" "$WORK/server/plugins" "$WORK/server/world/region"
cp "$ROOT/scripts/configure-legacy-floor.sh" "$ROOT/scripts/ClassroomFiles.java" "$ROOT/stack-versions.env" "$WORK/scripts/"
mv "$WORK/scripts/stack-versions.env" "$WORK/"
cp -R "$ROOT/classroom/datapacks/tigercraft-legacy-floor" "$WORK/classroom/datapacks/"
printf '%s\n' 'level-name=world' 'level-type=minecraft\:normal' > "$WORK/server/server.properties"
printf 'unchanged\n' > "$WORK/server/world/region/r.0.0.mca"
source "$WORK/stack-versions.env"
mkdir -p "$WORK/fixture/assets/viabackwards"
printf '%s\n' 'bedrock-at-y-0: false' 'other-setting: true' > "$WORK/fixture/assets/viabackwards/config.yml"
jar --create --file "$WORK/server/plugins/ViaBackwards-$VIAVERSION_VERSION.jar" -C "$WORK/fixture" .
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
src="$WORK/classroom/datapacks/tigercraft-legacy-floor"
jq -e '.pack.min_format == [94,1]' "$src/pack.mcmeta" >/dev/null
jq -e '.values == ["tigercraft_legacy_floor:tick"]' "$src/data/minecraft/tags/function/tick.json" >/dev/null
jq -e '.predicate == {"dimension":"minecraft:overworld","position":{"y":{"max":0.99}}}' "$src/data/tigercraft_legacy_floor/predicate/below_floor.json" >/dev/null
grep -Fq 'positioned over motion_blocking' "$src/data/tigercraft_legacy_floor/function/rescue.mcfunction"
echo "Legacy floor configuration and reversible guard fixture passed."
