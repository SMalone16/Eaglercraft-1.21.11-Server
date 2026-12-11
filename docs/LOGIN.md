# Classroom login reliability

## Static findings

The browser connects over WebSocket via the Codespaces forwarded port (25567) to EaglerXServer/Velocity and then to local Paper (25565). School NAT or Codespaces forwarding may collapse students into one apparent source IP. The actual address presented by the tunnel is not known without live observation. EaglerXServer's existing loopback exemption can also mean that some of these limits never fire in Codespaces; don't assume all kicks are from rate limiting.

The previous Eagler login limit was 5 attempts per IP per 50 seconds, lockout at 10 for 300 seconds. The global IP limit was 60 per 90 seconds, lockout at 80 for 1200 seconds. Server list MOTD and HTTP asset fetches had tight limits too. Velocity also had a 3-second same-IP login spacing rule. A class opening browsers and clicking join at once could collide with these independent protections, especially if retries compound the counters.

## Classroom configuration

| Setting | Old | New |
|---|---:|---:|
| Eagler login per 50s | 5 / lock at 10 | 40 / lock at 60 |
| Eagler login lockout | 300s | 60s |
| Eagler global IP per 90s | 60 / lock at 80 | 240 / lock at 360 |
| Eagler global lockout | 1200s | 120s |
| MOTD per 30s | 5 / lock at 15 | 60 / lock at 90 |
| HTTP per 30s | 10 / lock at 20 | 160 / lock at 240 |
| MOTD/HTTP lockout | 300s | 60s |
| Velocity same-IP login spacing | 3000ms | 0 |
| Eagler login phase deadline | 10s | 25s |
| Velocity backend connect deadline | 5s | 10s |
| Velocity read deadline | 30s | 60s |

These are initial classroom-sized budgets, not measured capacity or a guarantee. HTTP/global budgets can still be exceeded during a completely cold asset load; the global cap also covers other requests. Query-specific limits, existing loopback exemption, frame size limits, Paper packet limits, max players (20), UUID forwarding, duplicate-session handling, and plugin login policies are unchanged. Paper's existing connection throttle is left unchanged because this backend uses Bungee-compatible forwarding and local connections; confirm any actual throttle rejection in logs before tuning it.

Removing Velocity's same-IP spacing and relaxing Eagler window limits trade abuse resistance for class arrivals. Keep this profile on the teacher-supervised Codespaces HTTP forwarding setup, not a raw public TCP listener. Existing loopback exclusions may bypass Eagler limits for tunneled traffic. Close the public port when class ends; do not trust arbitrary client-supplied IP headers, expose Paper, grant operator rights, or remove economy identity/recovery gates. A public offline-mode endpoint is not authenticated.

## Test after restart

1. Stop normally, back up world/plugin data, apply the changes, then start. Wait for Paper's Done marker, not merely a responding browser page.
2. On the same school network, have two students join using distinct valid usernames at the same time. Then repeat with 10, then up to 20 total players; test with a cold browser and warm browser cache. Use the same stable JS client first and then compare WASM independently.
3. Record first-attempt success, seconds until loaded, exact kick text, and whether failure happened before the world appeared. Aim for 20/20 first-attempt joins in at least two trials; not guaranteed. One retry after 10 seconds is preferable to rapid clicking. If explicitly rate limited, stop retries and allow the limiter window/lockout to expire.
4. In another Codespace terminal run `bash scripts/diagnose-login.sh` during failures; review local proxy and Paper logs at the failure time. Run `spark tps` in the Paper console if joining coincides with tick spikes.
5. Compare a no-classroom-plugin test on a disposable copy (never disable MathWorld with pending recovery snapshots, and never weaken economy identity checks). If only one plugin fails, investigate its login handler separately.

| Symptom | Investigate |
|---|---|
| Rate limited / logging in too fast | Eagler or Velocity limiter, effective shared IP, retry burst |
| Connection refused / backend unavailable | Paper startup, proxy-to-backend connection, current Codespace URL |
| Timed out / handshake | Slow browser, school WebSocket filtering, Codespaces forwarding, proxy or backend load, protocol translation |
| Server full | Existing 20-player cap; count teacher and stale sessions |
| Already connected / duplicate | Distinct usernames, close previous tab, allow previous session to disconnect |
| Settlement unavailable / recovery | Plugin's intended safety gate or initialization fault; do not bypass |
| Invalid packet / decode | Exact client, Via/Tuff compatibility, server/proxy logs |
| No corresponding proxy event | Browser, school network, Codespaces ingress or missing log detail |

Logs contain player identifiers. The diagnostic script prints aggregate counts only; they are not unique event counts, and absence of matches does not prove the connection worked.

## Rollback

Stop Paper and Velocity normally. Restore the three modified connection config files from the prior commit (back up local edits first) and restart. Do not delete world or player data. For public exposure beyond a supervised class, design trusted ingress and authentication rather than simply increasing limits.

References: [Velocity configuration](https://docs.papermc.io/velocity/configuration/), [EaglerXServer configuration](https://github.com/lax1dude/eaglerxserver/blob/main/CONFIG.md).
