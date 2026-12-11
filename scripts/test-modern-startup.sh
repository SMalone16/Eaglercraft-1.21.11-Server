#!/usr/bin/env bash
# Hermetic checks: never downloads game content, starts Java, or edits real world data.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
bash -n "$ROOT/startup-modern.sh"
bash -n "$ROOT/scripts/select-classroom-plugins.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/repo/scripts" "$TMP/bin" "$TMP/repo/server"
cp "$ROOT/startup-modern.sh" "$TMP/repo/"
cp "$ROOT/scripts/select-classroom-plugins.sh" "$TMP/repo/scripts/"
cp -r "$ROOT/classroom" "$TMP/repo/"
printf 'unchanged\n' > "$TMP/repo/server/sentinel"
cat > "$TMP/bin/java" <<'EOF'
#!/usr/bin/env bash
if [ "$1" = -version ]; then echo 'openjdk version "21.0.1"' >&2; exit 0; fi
echo "Unexpected Java execution" >&2; exit 99
EOF
for tool in curl jar jq; do
  printf '#!/bin/sh\necho "Unexpected tool execution" >&2\nexit 99\n' > "$TMP/bin/$tool"
done
chmod +x "$TMP/bin/"*
export PATH="$TMP/bin:$PATH"
run_fails() {
  local expected="$1"
  if bash "$TMP/repo/startup-modern.sh" > "$TMP/output" 2>&1; then
    echo "Unexpected successful startup" >&2; exit 1
  fi
  grep -Fq "$expected" "$TMP/output" || { cat "$TMP/output"; exit 1; }
}
run_fails "Read the Minecraft EULA"
R="$TMP/repo/.tigercraft-modern"
grep -Fxq 'online-mode=true' "$R/server.properties"
grep -Fxq 'white-list=true' "$R/server.properties"
grep -Fxq 'server-ip=127.0.0.1' "$R/server.properties"
grep -Fxq 'eula=false' "$R/eula.txt"
sed -i 's/^online-mode=true$/online-mode=false/' "$R/server.properties"
run_fails "Restore exactly online-mode=true"
sed -i 's/^online-mode=false$/online-mode=true/' "$R/server.properties"
# The real classroom selector must write only its experimental runtime when opted in.
mkdir -p "$TMP/repo/server/plugins" "$R/plugins"
printf 'legacy\n' > "$TMP/repo/server/plugins/classroom-session-existing.jar"
printf 'experiment\n' > "$R/plugins/classroom-session-old.jar"
CLASSROOM_MODERN_RUNTIME=1 CLASSROOM_PLUGINS=none bash "$TMP/repo/scripts/select-classroom-plugins.sh"
test -f "$TMP/repo/server/plugins/classroom-session-existing.jar"
test ! -e "$R/plugins/classroom-session-old.jar"
test -f "$R/.classroom-plugin-selection"
test ! -e "$TMP/repo/.classroom-plugin-selection"
grep -Fxq unchanged "$TMP/repo/server/sentinel"
echo "PASS: shell syntax, EULA gate, authentication guard, isolated plugin state."
