#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
LOG="$ROOT/migration-boot.log"
FIFO_DIR="$(mktemp -d)"
FIFO="$FIFO_DIR/console"
mkfifo "$FIFO"
exec 3<>"$FIFO"
rm "$FIFO"
rmdir "$FIFO_DIR"
CLASSROOM_PLUGINS=none CLASSROOM_TUFF_AUTO_INSTALL=0 PAPER_JAVA_OPTS="-Xms1G -Xmx3G" VELOCITY_JAVA_OPTS="-Xms256M -Xmx512M" \
  bash scripts/start-migration-lab.sh <&3 >"$LOG" 2>&1 &
PID=$!
cleanup() {
  printf 'stop\n' >&3 || true
  for _ in $(seq 1 30); do
    kill -0 "$PID" 2>/dev/null || break
    sleep 1
  done
  kill "$PID" 2>/dev/null || true
  wait "$PID" 2>/dev/null || true
  cat "$LOG"
}
trap cleanup EXIT
ready=false
for _ in $(seq 1 360); do
  kill -0 "$PID" 2>/dev/null || { echo "Experimental stack exited early"; exit 1; }
  if grep -Eq 'Done \([^)]+\)! For help' "$LOG" && curl --fail --silent --show-error --max-time 5 http://127.0.0.1:25567/js/ -o /tmp/migration-client.html; then
    ready=true
    break
  fi
  sleep 1
done
[ "$ready" = true ] || { echo "Stack failed readiness timeout"; exit 1; }
grep -qi 'Eaglercraft' /tmp/migration-client.html
for plugin in ViaVersion ViaBackwards ViaRewind TuffXPlus; do
  grep -Eiq "Enabling $plugin([[:space:]]| v)" "$LOG" || { echo "Missing Paper enable marker for $plugin"; exit 1; }
done
if grep -Ei 'Error occurred while enabling|Could not load plugin|Unable to load plugin|UnsupportedClassVersionError|NoSuchMethodError|NoClassDefFoundError' "$LOG"; then
  echo "Plugin compatibility error detected"
  exit 1
fi
echo "Isolated Java 25 stack boot and /js/ HTTP smoke passed; browser login still needs manual testing."
printf 'stop\n' >&3
for _ in $(seq 1 60); do
  if ! kill -0 "$PID" 2>/dev/null; then
    wait "$PID"
    trap - EXIT
    cat "$LOG"
    exit 0
  fi
  sleep 1
done
echo "Paper did not stop cleanly"; exit 1
