#!/usr/bin/env bash
# Install only while Paper is stopped. No existing chunks are touched.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE="$ROOT/classroom/datapacks/tigercraft-legacy-diamonds"
# This pack is deliberately restricted to the repository's normal Overworld.
if ! grep -Fxq 'level-name=world' "$ROOT/server/server.properties" ||
   ! grep -Fxq 'level-type=minecraft\:normal' "$ROOT/server/server.properties"; then
  echo "Legacy diamonds: expected level-name=world and normal terrain; refusing to guess world path." >&2
  exit 1
fi
PACKS="$ROOT/server/world/datapacks"
TARGET="$PACKS/tigercraft-legacy-diamonds"
mkdir -p "$PACKS"
if [ -e "$TARGET" ] || [ -L "$TARGET" ]; then
  if [ ! -L "$TARGET" ] && [ -d "$TARGET" ] && diff -qr "$SOURCE" "$TARGET" >/dev/null; then
    echo "Legacy diamond pack already installed; existing files unchanged."
    exit 0
  fi
  # Migrate only the exact previous managed pack; never overwrite teacher edits.
  if [ ! -L "$TARGET" ] && [ -d "$TARGET" ] &&
     [ -z "$(find "$TARGET" -type l -print -quit)" ] &&
     [ "$(find "$TARGET" -type f | wc -l)" -eq 2 ] &&
     [ "$(git hash-object "$TARGET/pack.mcmeta" 2>/dev/null || true)" = "da1de8d8d7b4df29c05953554a76e657422781c5" ] &&
     [ "$(git hash-object "$TARGET/data/minecraft/worldgen/placed_feature/ore_diamond_medium.json" 2>/dev/null || true)" = "d2b09e1b68cfbb74d1c175db68cf11240636d9fa" ]; then
    backup="$ROOT/server/world/.tigercraft-pack-backups/legacy-diamonds-v1"
    mkdir -p "$(dirname "$backup")"
    if [ -e "$backup" ] || [ -L "$backup" ]; then
      echo "Legacy diamonds: previous backup exists; refusing overwrite." >&2; exit 1
    fi
    work="$(mktemp -d "$PACKS/.legacy-diamonds.XXXXXXXX")"
    trap 'rm -rf "$work"' EXIT
    cp -R "$SOURCE" "$work/pack"
    mv -T "$TARGET" "$backup"
    if ! mv -T "$work/pack" "$TARGET"; then
      mv -T "$backup" "$TARGET"
      exit 1
    fi
    echo "Legacy diamonds: migrated original managed pack to rarer generation; backup at $backup."
    exit 0
  fi
  echo "Legacy diamonds: existing pack differs; preserving it. Inspect $TARGET." >&2
  exit 1
fi
if [ -e "$TARGET.zip" ] || [ -L "$TARGET.zip" ]; then
  echo "Legacy diamonds: conflicting ZIP pack; preserving it." >&2
  exit 1
fi
WORK="$(mktemp -d "$PACKS/.legacy-diamonds.XXXXXXXX")"
trap 'rm -rf "$WORK"' EXIT
cp -R "$SOURCE" "$WORK/pack"
mv -T "$WORK/pack" "$TARGET"
echo "Legacy diamonds installed: new Overworld chunks can generate extra veins around Y=5..15."
echo "After Paper starts, check 'datapack list enabled' in its console."
