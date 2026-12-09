#!/usr/bin/env bash
# Install an isolated, pinned TuffClient browser build. Never change the stable
# /js/ client or any Paper world/chunk files.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WEB_ROOT="$ROOT_DIR/velocity/plugins/eaglerweb/web"
TARGET="$WEB_ROOT/tuff"

# Official TuffNetwork/tufftest v2 tree, pinned to a reviewed Git commit.
VERSION="1.1UT15"
UPSTREAM_COMMIT="fc5f9eb2b738c24129d1ec85f288373c205a737b"
ARCHIVE_GIT_BLOB="dfeba8c1ffa6d935ab9b5ae9f4d4b8ffb884233e"
URL="https://raw.githubusercontent.com/TuffNetwork/tufftest/$UPSTREAM_COMMIT/files/1_1UT15/JS/JS.zip"

if [ -f "$TARGET/tigercraft-ready.txt" ] &&
   grep -Fxq "$VERSION $ARCHIVE_GIT_BLOB" "$TARGET/tigercraft-ready.txt"; then
  echo "TuffClient $VERSION (below-Y0 test client) is already installed at /tuff/."
  exit 0
fi

# Never overwrite someone else's /tuff/ directory or an incomplete manual build.
if [ -e "$TARGET" ]; then
  echo "TuffClient installer: $TARGET already exists but is not our pinned build." >&2
  echo "Preserving it. Inspect or rename this folder manually before retrying." >&2
  exit 1
fi

for cmd in curl git java; do
  command -v "$cmd" >/dev/null 2>&1 || {
    echo "TuffClient installer: missing dependency: $cmd" >&2
    exit 1
  }
done

work="$(mktemp -d "$WEB_ROOT/.tuff-install.XXXXXXXX")"
trap 'rm -rf "$work"' EXIT
echo "Fetching pinned TuffClient $VERSION browser build (~27 MB)..."
curl --fail --location --silent --show-error --retry 3 --retry-delay 2 \
  --connect-timeout 15 --max-time 180 "$URL" -o "$work/tuff.zip"

actual="$(git hash-object "$work/tuff.zip")"
if [ "$actual" != "$ARCHIVE_GIT_BLOB" ]; then
  echo "TuffClient installer: upstream archive integrity check FAILED." >&2
  echo "Expected Git blob $ARCHIVE_GIT_BLOB, received $actual." >&2
  exit 1
fi

# Unpack without trusting archive paths, preserve upstream launcher and client
# scripts, then inject only TigerCraft's same-origin server-list entry.
java "$ROOT_DIR/scripts/ClassroomFiles.java" tuff "$work" "$VERSION" "$ARCHIVE_GIT_BLOB"

mv -T "$work/client" "$TARGET"
echo "TuffClient available at /tuff/ (the stable /js/ client was not modified)."
