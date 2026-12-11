#!/usr/bin/env bash
# Read-only: report aggregate indicators, never raw player names/IPs.
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
echo "=== TigerCraft login snapshot ==="
date -u
echo "=== Listener login/connection settings ==="
grep -E '^[[:space:]]*(login-ratelimit|connection-timeout|read-timeout) =' velocity/velocity.toml
grep -E '^eagler_login_timeout =' velocity/plugins/eaglerxserver/settings.toml
awk '/\[listener_list\.ratelimit\.(ip|login|motd|query|http)\]/{active=1;print;next} active && /^[[:space:]]*(enable|period|limit|limit_lockout|lockout_duration) =/{print}' velocity/plugins/eaglerxserver/listeners.toml
echo "=== Recent indicators (last 3000 lines of each current log; may overlap) ==="
for log in velocity/logs/latest.log server/logs/latest.log; do
  if [ ! -r "$log" ]; then echo "$log: unavailable"; continue; fi
  echo "--- $log"
  for term in 'rate.limit|rate limit|throttl|lock.?out|logging in too fast' 'timed? ?out|timeout|handshake' 'connection refused|unable to connect|could not connect' 'already connected|duplicate|already logged' 'server is full|server full|whitelist|not whitelisted' 'settlement unavailable|settlement could not initialize|identity|recovery' 'invalid packet|decode|encoderexception|decoderexception' 'has connected|joined the game|logged in with entity id' 'disconnect|kicked'; do
    count="$(tail -n 3000 "$log" | grep -Eic "$term" || true)"
    printf '%s: %s\n' "$term" "$count"
  done
done
echo "Paper ready marker in current log (not proof of current process health):"
if [ -r server/logs/latest.log ] && grep -Eq 'Done \([0-9.]+s\)!' server/logs/latest.log; then echo "present"; else echo "not found"; fi
echo "Correlate exact student kick text and time with logs locally; do not share raw student identifiers."
echo "A zero count does not rule out a browser-side or Codespaces forwarding rejection."
