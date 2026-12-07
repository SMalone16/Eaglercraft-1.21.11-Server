#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# This branch is an experimental lab, never an in-place world upgrade.
if [ "${CLASSROOM_MIGRATION_LAB:-0}" != "1" ] || [ ! -f "$ROOT_DIR/.migration-lab-marker" ] || [[ "$(basename "$ROOT_DIR")" != .migration-lab-* ]]; then
  echo "REFUSED: Start this experimental branch with bash scripts/start-migration-lab.sh in a separate Codespace."
  exit 1
fi
JAVA_SPEC="$(java -XshowSettings:properties -version 2>&1 | awk -F ' = ' '/java.specification.version =/ {print $2}')"
[ "$JAVA_SPEC" = "25" ] || { echo "Java 25 required; rebuild the experimental devcontainer."; exit 1; }
VELOCITY_JAR="$ROOT_DIR/velocity/velocity-4.3.1-45.jar"
PAPER_JAR="$ROOT_DIR/server/server-26.3-273.jar"
PAPER_VERSION="26.3"

CPU_COUNT="$(nproc 2>/dev/null || echo 2)"
TOTAL_MEM_MB="$(awk '/MemTotal:/ { print int($2 / 1024) }' /proc/meminfo 2>/dev/null || echo 8192)"

if [ "$TOTAL_MEM_MB" -ge 14000 ]; then
  DEFAULT_VELOCITY_JAVA_OPTS="-Xms256M -Xmx768M -XX:+UseG1GC -XX:+ParallelRefProcEnabled"
  DEFAULT_PAPER_JAVA_OPTS="-Xms4G -Xmx8G -XX:+UseG1GC -XX:+ParallelRefProcEnabled"
else
  DEFAULT_VELOCITY_JAVA_OPTS="-Xms256M -Xmx512M -XX:+UseG1GC -XX:+ParallelRefProcEnabled"
  DEFAULT_PAPER_JAVA_OPTS="-Xms2G -Xmx5G -XX:+UseG1GC -XX:+ParallelRefProcEnabled"
fi

VELOCITY_JAVA_OPTS="${VELOCITY_JAVA_OPTS:-$DEFAULT_VELOCITY_JAVA_OPTS}"
PAPER_JAVA_OPTS="${PAPER_JAVA_OPTS:-$DEFAULT_PAPER_JAVA_OPTS}"
read -r -a VELOCITY_JAVA_ARGS <<< "$VELOCITY_JAVA_OPTS"
read -r -a PAPER_JAVA_ARGS <<< "$PAPER_JAVA_OPTS"

echo "============================================================"
echo " Eaglercraft Classroom Server"
echo "============================================================"
echo "Host resources: ${CPU_COUNT} CPU cores, ~${TOTAL_MEM_MB} MB RAM"
if [ "$CPU_COUNT" -lt 4 ]; then
  echo "WARNING: This Codespace has fewer than 4 CPU cores. Classroom play may lag."
  echo "For best results, create a new Codespace using the repository's recommended machine."
fi
echo "Paper JVM:    $PAPER_JAVA_OPTS"
echo "Velocity JVM: $VELOCITY_JAVA_OPTS"

for command_name in java jar curl; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "ERROR: $command_name is required."
    exit 1
  fi
done

python3 "$ROOT_DIR/scripts/install-experimental-runtime.py"

if [ ! -f "$VELOCITY_JAR" ]; then
  echo "ERROR: Velocity JAR not found: $VELOCITY_JAR"
  exit 1
fi

echo
bash "$ROOT_DIR/scripts/select-classroom-plugins.sh"

echo
echo "Installing/verifying pinned proxy and translation dependencies..."
bash "$ROOT_DIR/scripts/install-managed-dependencies.sh"

echo
if [ "${CLASSROOM_TUFF_AUTO_INSTALL:-1}" = "1" ]; then
  echo "Checking optional full-depth TuffClient browser build..."
  if ! bash "$ROOT_DIR/scripts/install-tuff-client.sh"; then
    echo "WARNING: TuffClient could not be installed; /js/ remains available."
    echo "You can retry with: bash scripts/install-tuff-client.sh"
  fi
fi

echo
echo "Validating classroom stack topology..."
bash "$ROOT_DIR/scripts/stack-smoke-test.sh"

[ -f "$PAPER_JAR" ] || { echo "Verified Paper launcher missing"; exit 1; }

VELOCITY_PID=""

cleanup() {
  echo
  echo "Stopping Eaglercraft proxy..."
  if [ -n "${VELOCITY_PID:-}" ]; then
    kill "$VELOCITY_PID" 2>/dev/null || true
    wait "$VELOCITY_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT INT TERM

echo
echo "Starting Velocity + EaglerXServer on port 25567..."
cd "$ROOT_DIR/velocity"
java "${VELOCITY_JAVA_ARGS[@]}" -jar "$VELOCITY_JAR" &
VELOCITY_PID=$!

PROXY_READY=false
for _ in $(seq 1 20); do
  if ! kill -0 "$VELOCITY_PID" 2>/dev/null; then
    echo "ERROR: Velocity exited during startup."
    echo "Check velocity/logs/latest.log for details."
    exit 1
  fi

  if (exec 3<>/dev/tcp/127.0.0.1/25567) 2>/dev/null; then
    exec 3>&-
    exec 3<&-
    PROXY_READY=true
    break
  fi

  sleep 1
done

if [ "$PROXY_READY" != "true" ]; then
  echo "ERROR: Velocity did not begin listening on port 25567."
  echo "Check velocity/logs/latest.log for details."
  exit 1
fi

echo
echo "Starting Paper $PAPER_VERSION classroom server on port 25565..."
echo
echo "When the server is ready:"
echo "  1. Open the PORTS tab in Codespaces."
echo "  2. Keep port 25567 PRIVATE in this experimental lab."
echo "  3. Open the private forwarded /js/ URL yourself for compatibility testing."
echo "  4. The root URL shows the isolated modern/experimental client slots."
echo
echo "Codespaces should detect this address and forward the port:"
echo "http://localhost:25567/"
echo
echo "Waiting for Paper to finish starting..."
echo "------------------------------------------------------------"

cd "$ROOT_DIR/server"
set +e
java "${PAPER_JAVA_ARGS[@]}" -jar "$PAPER_JAR" --nogui
PAPER_EXIT=$?
set -e

if [ "$PAPER_EXIT" -ne 0 ]; then
  echo
  echo "============================================================"
  echo " PAPER SERVER STOPPED WITH AN ERROR (exit code $PAPER_EXIT)"
  echo " The Eaglercraft proxy will now be stopped as well."
  echo " Review the Paper error immediately above this message."
  echo "============================================================"
  exit "$PAPER_EXIT"
fi

echo
echo "Paper has stopped normally."
