# TigerCraft performance playbook

## Findings and scope

Static audit of the four-core classroom stack, not a measurement of a live class. The stable JavaScript client draws the scene locally in WebGL; transparent water, shaders, dynamic lights, large framebuffers and chunk remeshing can stress low-end Chromebook GPUs/CPUs. A desktop with smooth gameplay does not rule out network or server problems, but points toward client rendering. Modern terrain passes through ViaVersion/ViaBackwards and TuffXPlus for a legacy client; that is necessary compatibility work, not dead code. No binary client was replaced.

The server already uses view distance 6, simulation distance 4, uncompressed local Paper-to-proxy packets, WebSocket compression level 3 and one skin-cache thread. The legacy floor datapack checks online player positions, not all blocks. Cached libraries and startup downloads do not run every game tick merely because they exist. Do not delete them indiscriminately. No changes to water physics, fluid tick budgets, lighting mechanics, mob spawning, ore generation, redstone, inventories, permissions, world data or the protocol stack.

## Changes

- Paper per-player generation/load/send limits: unlimited/100/75 → 16/60/35 chunks per second. Peak exploration or joining may be slower; pacing should reduce bursts of work rather than increase total throughput. Three rather than five joins per tick.
- Spigot animal, monster and miscellaneous entity tracking: 96 → 64 blocks; player and display tracking unchanged. Does not change mob activation, AI, spawn caps or persistence. Some distant entities become visible later.
- Existing WASM alternative is surfaced on the launcher; VSync is explicitly requested via its launch options. Older browser/build support may vary. Stable JS and Tuff remain intact. No forced browser flags or GPU policies.
- Local browser help and one-shot WebGL/JSPI capability check at /performance/. No analytics or external requests.
- Read-only server snapshot script reports resource limits, Java CPU averages, active classroom JARs and counts of recent log indicators, not raw player records.

## Five-minute A/B test

Run during class with the same server, world, coordinates, view direction, and comparable player count. Use one Chromebook and one desktop. Start with the stable JS client, default textures, shaders and dynamic lights disabled, 4 chunks, VSync on. Record F3 FPS or the client's FPS display at land and then water, standing still for 20 seconds each; repeat while moving. Compare WASM on the same Chromebook (close JS first), then change one graphics option at a time. Do not compare a native desktop client to a Chromebook browser without recording the client type.

From a separate Codespace terminal:
```bash
bash scripts/diagnose-performance.sh
```
From the running Paper console:
```text
spark tps
spark profiler start --timeout 120
```
Repeat the snapshot after 30–60 seconds if investigating CPU throttling. Keep the generated Spark link private unless reviewed for sensitive details. Record FPS, approximate ping if exposed, TPS and median/95th-percentile MSPT where available. Aim for steady 30+ FPS on Chromebooks, approximately 20 TPS and tick times comfortably below 50 ms. Targets, not guarantees.

| Symptom | Likely next step |
| --- | --- |
| FPS falls only while looking at water, TPS remains near 20 | Client GPU/CPU; shaders, lights, particles, render distance, window size, WASM, school IT graphics acceleration |
| Everyone has delayed blocks or mobs, MSPT above 50 | Paper tick bottleneck; inspect Spark tree for chunk generation, fluid ticks, entity AI or plugin scheduler |
| FPS and TPS fine, but players rubber-band or actions arrive late | Network/proxy/translation; compare same browser on another approved network, inspect proxy CPU and timeouts |
| Stutters while exploring but not while stationary | Chunk generation, translation, meshing; compare previously visited terrain and inspect Spark |
| Only one project causes lag | Test with and without that plugin on a disposable backed-up world; do not disable MathWorld while recovery snapshots are pending |

UnderwaterWorld specifically generates large water-filled chunks and has a scheduled seabed lighting pass, movement and jellyfish/boss logic. First-time lighting can trigger light/block updates; do not remove its lighting or change its mechanics without measuring. Test initial entry vs a fully loaded city and compare plain ocean vs Bikini Bottom. Other plugins may also generate or modify terrain. Profile the exact session; the repository cannot reveal which plugins a running Codespace has selected.

## Rollback / follow-up

Stop Paper normally before changing settings. Save current configs and world/plugin data separately. Restore the previous Paper global settings (generation -1.0, load 100.0, send 75.0, max joins 5) and Spigot tracking (animals/monsters/misc 96), or revert the performance commit on a clean checkout. Restart; do not delete regions or reset local changes. Check world-specific Spigot/Paper overrides if behavior differs. If a cap causes unacceptable chunk pop-in or slow traversal, raise the send rate to 45–50 first and remeasure. Never throttle fluids simply because the picture stutters. If generation is the measured bottleneck, consider bounded off-hours Chunky pre-generation after backup and disk checks.

References: [Paper global configuration](https://docs.papermc.io/paper/reference/global-configuration/), [Paper profiling](https://docs.papermc.io/paper/profiling/), [Eaglercraft browser requirements](https://dev.eaglercraft.com/play?version=1.12.2-wasm).
