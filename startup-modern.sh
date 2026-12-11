#!/usr/bin/env bash
# Isolated native-protocol experiment. No proxy, legacy plugin or legacy datapack.
set -euo pipefail
umask 077
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUNTIME="$ROOT/.tigercraft-modern"
VERSION=1.21.11
USER_AGENT="TigerCraft-experiment/1.0 (https://github.com/SMalone16/Eaglercraft-1.21.11-Server)"
die() { echo "ERROR: $*" >&2; exit 1; }
for tool in java jar curl jq sha256sum flock; do
  command -v "$tool" >/dev/null || die "Install $tool first."
done
java_major="$(java -version 2>&1 | awk -F'"' '/version "/ {split($2,v,"."); print v[1]; exit}')"
[ "$java_major" = 21 ] || die "Use Java 21 for this experiment (found ${java_major:-unknown})."
[ ! -L "$RUNTIME" ] || die "Runtime may not be a symbolic link."
mkdir -p "$RUNTIME"
cd "$RUNTIME"
exec 9> .startup.lock
flock -n 9 || die "Modern server is already running."
[ ! -L plugins ] || die "Plugin directory may not be a symbolic link."
mkdir -p plugins
# Seed fresh native settings. No legacy configuration or world is copied.
if [ ! -e server.properties ]; then
  cat > server.properties <<'PROPERTIES'
server-ip=127.0.0.1
server-port=25565
online-mode=true
enforce-secure-profile=true
white-list=true
enforce-whitelist=true
max-players=20
motd=TigerCraft Modern - private experiment
pvp=false
view-distance=6
simulation-distance=4
network-compression-threshold=256
enable-rcon=false
enable-query=false
enable-management-server=false
level-name=world
PROPERTIES
fi
# Require the security invariants on every start; never silently rewrite existing data.
for pair in server-ip=127.0.0.1 server-port=25565 online-mode=true white-list=true enforce-whitelist=true enforce-secure-profile=true enable-rcon=false; do
  key="${pair%%=*}"
  [ "$(grep -c "^$key=" server.properties || true)" = 1 ] && grep -Fxq "$pair" server.properties || die "Restore exactly $pair in $RUNTIME/server.properties."
done
# EULA is a deliberate operator action, not an auto-accept flag.
if [ ! -e eula.txt ]; then
  printf '# Read https://aka.ms/MinecraftEULA before accepting.\neula=false\n' > eula.txt
fi
grep -Fxq 'eula=true' eula.txt || die "Read the Minecraft EULA; if you agree, set eula=true in $RUNTIME/eula.txt and rerun."
# Paper download pinned on first successful resolution. Keep exact build and digest.
if [ ! -e paper-build.json ]; then
  [ ! -e paper.jar ] || die "Untracked Paper JAR; move it aside and resolve a verified build."
  metadata="$(curl --fail --silent --show-error --retry 2 --max-time 60 -H "User-Agent: $USER_AGENT" "https://fill.papermc.io/v3/projects/paper/versions/$VERSION/builds")"
  printf '%s' "$metadata" | jq -e --arg version "$VERSION" 'first(.[] | select(.channel == "STABLE")) | {version:$version,build:.id,url:.downloads["server:default"].url,sha256:.downloads["server:default"].checksums.sha256} | select(.build!=null and (.url|type=="string") and (.sha256|type=="string"))' > paper-build.json.tmp || die "Could not resolve a stable Paper build with checksum."
  mv paper-build.json.tmp paper-build.json
fi
build="$(jq -er --arg v "$VERSION" 'select(.version==$v)|.build' paper-build.json)"
url="$(jq -er '.url' paper-build.json)"
sha="$(jq -er '.sha256' paper-build.json)"
[[ "$url" == https://fill-data.papermc.io/* || "$url" == https://fill.papermc.io/* ]] || die "Unexpected Paper download host."
[[ "$sha" =~ ^[0-9a-f]{64}$ ]] || die "Invalid Paper checksum."
if [ ! -e paper.jar ]; then
  curl --fail --silent --show-error --retry 2 --max-time 180 -H "User-Agent: $USER_AGENT" "$url" -o paper.jar.download
  printf '%s  paper.jar.download\n' "$sha" | sha256sum --check --status || die "Paper download checksum mismatch."
  mv paper.jar.download paper.jar
fi
printf '%s  paper.jar\n' "$sha" | sha256sum --check --status || die "Paper checksum mismatch."
jar tf paper.jar >/dev/null || die "Paper is not a valid JAR."
# The vanilla baseline must never accidentally include legacy compatibility JARs.
shopt -s nullglob nocaseglob
for file in plugins/*.jar; do
  case "$(basename "$file" | tr '[:upper:]' '[:lower:]')" in
    viaversion*|viabackwards*|viarewind*|tuff*|eaglerx*|eaglerweb*) die "Legacy compatibility JAR in isolated runtime: $file";;
  esac
done
shopt -u nullglob nocaseglob
# Prevent accidentally retaining legacy datapacks when a copied world is introduced.
for d in world/datapacks world_nether/datapacks world_the_end/datapacks; do
  if compgen -G "$d/tigercraft-legacy-*" >/dev/null; then
    die "Legacy datapack found in $d; use a fresh test world."
  fi
done
echo "Paper $VERSION build $build; native Minecraft protocol 774."
echo "Test world and plugin data: $RUNTIME"
# First launch defaults to none; use CLASSROOM_PLUGINS=menu for the existing picker.
selection="${CLASSROOM_PLUGINS:-none}"
if [ "$selection" = menu ]; then
  [ -t 0 ] || die "The plugin menu requires an interactive terminal."
  CLASSROOM_PLUGINS= CLASSROOM_MODERN_RUNTIME=1 bash "$ROOT/scripts/select-classroom-plugins.sh"
else
  CLASSROOM_PLUGINS="$selection" CLASSROOM_MODERN_RUNTIME=1 bash "$ROOT/scripts/select-classroom-plugins.sh"
fi
echo "Private server only: 127.0.0.1:25565. Do not make the port public."
echo "After Paper says Done, use 'whitelist add YOUR_JAVA_USERNAME' in this console."
echo "Stop using 'stop'. To test a Codespace remotely use a private TCP forward."
read -r -a JVM <<< "${PAPER_JAVA_OPTS:--Xms2G -Xmx6G -XX:+UseG1GC}"
exec java "${JVM[@]}" -jar paper.jar --nogui
