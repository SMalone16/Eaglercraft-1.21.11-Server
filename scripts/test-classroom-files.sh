#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/bin" "$WORK/source/browser" "$WORK/valid" "$WORK/bad"
printf '%s\n' '#!/bin/sh' 'echo "Python must not be invoked" >&2' 'exit 99' > "$WORK/bin/python3"
chmod +x "$WORK/bin/python3"
export PATH="$WORK/bin:$PATH"
export PYTHONHOME="$WORK/missing" PYTHONPATH="$WORK/missing"
printf '<html><head><title>Fixture</title></head><body></body></html>\n' > "$WORK/source/browser/index.html"
printf 'client' > "$WORK/source/browser/classes.js"
printf 'assets' > "$WORK/source/browser/assets.epk"
jar --create --file "$WORK/valid/tuff.zip" -C "$WORK/source" .
java "$ROOT/scripts/ClassroomFiles.java" tuff "$WORK/valid" fixture digest
grep -Fq 'TigerCraft (full-depth mining)' "$WORK/valid/client/index.html"
grep -Fxq 'fixture digest' "$WORK/valid/client/tigercraft-ready.txt"
cmp "$WORK/source/browser/classes.js" "$WORK/valid/client/classes.js"
cmp "$WORK/source/browser/assets.epk" "$WORK/valid/client/assets.epk"
mkdir "$WORK/empty"
jar --create --file "$WORK/bad/tuff.zip" -C "$WORK/empty" .
if java "$ROOT/scripts/ClassroomFiles.java" tuff "$WORK/bad" fixture digest; then
  echo 'Expected invalid archive rejection' >&2; exit 1
fi
[ ! -e "$WORK/bad/client" ]
echo 'Java-only browser installer fixtures passed.'
