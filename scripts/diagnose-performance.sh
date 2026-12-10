#!/usr/bin/env bash
# Read-only, local snapshot. Run during lag in a second Codespaces terminal.
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
echo "=== TigerCraft performance snapshot ==="
date -u
echo "=== Host resources ==="
nproc
free -m || true
uptime || true
df -h . || true
for key in cpu.max cpu.stat memory.max memory.current memory.events; do
  if [ -r "/sys/fs/cgroup/$key" ]; then
    echo "--- $key"
    cat "/sys/fs/cgroup/$key"
  fi
done
echo "=== Java processes (CPU is lifetime average; no player info) ==="
ps -C java -o pid,pcpu,pmem,rss,etime,comm || true
echo "=== Configured distances and chunk budgets ==="
grep -E '^(view-distance|simulation-distance|max-players|network-compression-threshold)=' server/server.properties || true
grep -E 'player-max-chunk-(generate|load|send)-rate:|max-joins-per-tick:' server/config/paper-global.yml || true
echo "=== Active classroom JARs ==="
for jar in server/plugins/classroom-session-*.jar; do
  [ -e "$jar" ] && basename "$jar"
done
echo "=== Recent server/proxy log indicators (last 2000 lines; counts only) ==="
for log in server/logs/latest.log velocity/logs/latest.log; do
  [ -r "$log" ] || continue
  echo "--- $log"
  for term in "Can't keep up" "overloaded" "watchdog" "exception" "timed out" "chunk"; do
    count="$(tail -n 2000 "$log" | grep -icF "$term" || true)"
    printf '%s: %s\n' "$term" "$count"
  done
done
echo "=== In the running PAPER console (not this terminal) ==="
echo "spark tps"
echo "spark profiler start --timeout 120"
echo "Compare Chromebook and desktop FPS while looking at the same water and land."
echo "Run this snapshot twice 30-60 seconds apart to compare cgroup throttling counters."
echo "Inspect Spark reports privately: they may contain identifying details."
