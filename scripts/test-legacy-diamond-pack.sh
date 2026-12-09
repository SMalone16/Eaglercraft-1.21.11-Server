#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/scripts" "$WORK/classroom/datapacks" "$WORK/server/world/region"
cp "$ROOT/scripts/install-legacy-diamond-pack.sh" "$WORK/scripts/"
cp -R "$ROOT/classroom/datapacks/tigercraft-legacy-diamonds" "$WORK/classroom/datapacks/"
printf '%s\n' 'level-name=world' 'level-type=minecraft\:normal' > "$WORK/server/server.properties"
printf 'existing student terrain\n' > "$WORK/server/world/region/r.0.0.mca"
pack="$WORK/server/world/datapacks/tigercraft-legacy-diamonds"
bash "$WORK/scripts/install-legacy-diamond-pack.sh"
diff -qr "$WORK/classroom/datapacks/tigercraft-legacy-diamonds" "$pack"
bash "$WORK/scripts/install-legacy-diamond-pack.sh"
grep -Fxq 'existing student terrain' "$WORK/server/world/region/r.0.0.mca"
jq -e '.pack | .min_format == [94,1] and .max_format == [94,1]' "$pack/pack.mcmeta" >/dev/null
jq -e '.feature == "minecraft:ore_diamond_medium" and
  ([.placement[].type] == ["minecraft:count","minecraft:in_square","minecraft:height_range","minecraft:biome"]) and
  .placement[0].count == 2 and
  (.placement[2].height | .type == "minecraft:weighted_list" and
  ([.distribution[] | [.weight,.data.min_inclusive.absolute,.data.max_inclusive.absolute]] == [[7,-64,-4],[1,5,15]]))' "$pack/data/minecraft/worldgen/placed_feature/ore_diamond_medium.json" >/dev/null
printf 'teacher customization\n' > "$pack/teacher-note.txt"
if bash "$WORK/scripts/install-legacy-diamond-pack.sh"; then
  echo "Expected refusal to overwrite a custom pack" >&2; exit 1
fi
grep -Fxq 'teacher customization' "$pack/teacher-note.txt"
printf '%s\n' 'level-name=custom' 'level-type=minecraft\:normal' > "$WORK/server/server.properties"
if bash "$WORK/scripts/install-legacy-diamond-pack.sh"; then
  echo "Expected refusal for custom world" >&2; exit 1
fi
echo "Legacy diamond installer and pack static tests passed."
