# TigerCraft Java 25 migration lab

**Do not merge this branch into main.** This is a separate experiment, stacked on the Via/security maintenance PR. Target exact releases: Java 25, Paper 26.3 build 273, Velocity 4.3.1 build 45, ViaVersion/ViaBackwards 5.12.3, unchanged ViaRewind 4.2.0, TuffXPlus 1.1.1, EaglerXServer/EaglerWeb/EaglerXRewind 1.1.1.

## First test

1. Open a **new Codespace** from this branch (never switch the existing classroom Codespace).
2. Confirm `java -version` is 25; rebuild the container if necessary.
3. Run `bash scripts/start-migration-lab.sh`. It archives only committed files to a fresh ignored lab directory and refuses tracked world data. No production world, old runtime plugin data, local edits or credentials are copied.
4. Keep 25567 private and 25565 unforwarded; open the private forwarded /js/ URL. Test only with the teacher initially.
5. Stop with `stop` in the Paper console. The lab path is printed. To restart that same **experimental** snapshot, cd into the printed directory and run `CLASSROOM_MIGRATION_LAB=1 CLASSROOM_PLUGINS=none bash startup.sh`. Never copy a production world there without a verified independent backup and explicit migration plan.

The ordinary startup command refuses outside a marked lab. The Dockerfile on this branch intentionally does not launch the experiment; Codespaces and CI are supported targets. The installer gets exact build IDs and SHA-256 metadata from PaperMC Fill, accepts only stable/recommended channels, and verifies files before replacement. A missing build, mismatched digest or unsupported API response fails closed. The old tracked Velocity JAR is never selected.

## Acceptance gates

- CI: Java 25, existing topology smoke test, isolated boot with core plugins only, Paper ready, /js/ HTTP response, plugin enable markers, compatibility error scan, clean stop. This is **not** an authenticated Eaglercraft login or a full integration test.
- Stage A: test Paper with a fresh world and a native matching Java client via a safe private path; verify plugin enablement, save/restart and new world layout. Never expose the backend.
- Stage B: test Velocity and EaglerXServer with the existing /js/ 1.12.2 browser client; join, movement, inventory, chat, placement, entities, dimensions, respawn and reconnect. The old EaglerXServer may be incompatible with Velocity 4.x; if so, stop and investigate before touching main.
- Stage C: compare /js/ and experimental /tuff/ in known coordinates at Y=0 and negative Y; test ghost blocks, drops, inventory and chunk rendering. TuffXPlus fallback mapping is not proof of actual 26.3 compatibility.
- Stage D: start a fresh lab for each classroom plugin using CLASSROOM_PLUGINS=<catalog ID>; validate game-specific state, persistence, inventory restoration, regions, PvP and shutdown. Economy remains private and identity-gated. Test Undercity synergy separately. Recompile against 26.3 API only where required; no plugin repo was modified.
- Stage E: compare baseline and lab on equivalent 4-core/16 GB hosts with up to 20 players: TPS, p95 MSPT, heap/GC, disconnects, chunk latency and Chromebook frame rate. Require stable 20 TPS under normal load and p95 MSPT below 50 ms; investigate regressions before cutover.
- Stage F: stop production, make independent verified backups of all world folders and plugin persistence (including ledgers/inventories), restore a copy in a separate migration environment, verify dimensions, player UUIDs/inventories and region data, and test restore on the original stack. Upgraded worlds must not be opened by old Paper. No production cutover until explicit approval and a tested rollback.

Official references: https://docs.papermc.io/paper/getting-started/ ; https://docs.papermc.io/velocity/getting-started/ ; https://docs.papermc.io/misc/downloads-service/ ; https://docs.papermc.io/paper/migration/ .

This branch is a runnable experiment, not proof of EaglerXServer, custom plugins or world migration compatibility.
