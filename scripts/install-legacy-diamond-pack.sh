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
