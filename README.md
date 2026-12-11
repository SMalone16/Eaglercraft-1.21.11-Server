# Eaglercraft Classroom Server

> **ExperimentalUpgrade:** For the separate native 1.21.11 / Gaius teacher-only experiment, see [TigerCraft Modern](docs/MODERN-UPGRADE.md). Start with `bash startup-modern.sh`; the existing `startup.sh` remains the legacy path.

Run a browser-based Minecraft classroom server from GitHub Codespaces.

Students only need a web browser. Teachers run the server from the Codespace terminal, choose which classroom plugins to test, and share one link.

## Teacher quick start

### 1. Fork this repository

Click **Fork** at the top of this GitHub page and create your own copy.

### 2. Create a Codespace

In your fork:

**Code → Codespaces → Create codespace on main**

The repository requests a **4-core / 16 GB** Codespace for smoother classroom play.

### 3. Start the server

In the Codespace terminal, run:

```bash
bash startup.sh
```

The startup script now checks GitHub `main` for safe fast-forward updates **before** displaying the plugin picker. It never resets a branch or overwrites local changes; set `CLASSROOM_AUTO_UPDATE=0` to disable the check.

A **Classroom Plugin Lab** menu will appear.

Use the number keys to turn student plugins on or off, then choose **START SERVER**.

Wait until Paper prints its normal **Done** message. The browser page may respond before the game backend is ready. For repeated connection failures, see [classroom login troubleshooting](docs/LOGIN.md).

### 4. Make the classroom port public

Open the **PORTS** tab in Codespaces.

Find:

```text
25567   Eaglercraft Classroom Server
```

Right-click it and choose:

**Port Visibility → Public**

Leave port **25565** private. That is the internal Paper server.

### 5. Share the student link

Copy the public URL for port 25567 and add:

```text
/js/
```

Example:

```text
https://your-codespace-name-25567.app.github.dev/js/
```

Students open that link, choose a Minecraft username, open **Multiplayer**, and join **Classroom Server**.

That's it.

---

## Classroom defaults and operator permissions

PvP is **disabled by default**. The backend listens only on loopback and no player is an operator by default. Use the local Paper console for administrator commands (omit the leading slash). Do not grant in-game operator permissions on the unauthenticated server, even temporarily: a username does not prove identity.

**Existing Codespaces:** Stop Paper first. If the auto-update refuses due to local changes, inspect `git status --short` and back up local files and worlds before reconciling. If `server/ops.json` contains entries, back it up outside the repo and clear it to `[]` before restarting. The startup smoke test rejects nonempty operator lists. Keep port 25565 private; only port 25567 serves students.

This is privilege hardening, not account authentication. Anyone with the public link can still impersonate ordinary usernames. Persistent wallets, land ownership and other identity-dependent features require real authentication or a trusted access design before public use.

### TigerCraft startup screen

The production `/js/` page retains the TigerCraft image on screen until the client reports that its main menu has loaded, covering the original Eaglercraft startup logos. The optional boot menu is disabled. An 18-second fallback prevents permanent blocking if the client lacks the callback. The Eaglercraft logos are **masked, not removed from the compiled game**, so a slow/unusual client may still briefly show a built-in screen. The compiled game and `/wasm/` client are unchanged.

## Start class another day

Open the same Codespace and run:

```bash
bash startup.sh
```

The plugin picker remembers the previous session.

Check that port **25567** is still Public, then share the same style of `/js/` link.

## Stop the server safely

In the server terminal, type:

```text
stop
```

Wait for Paper to finish saving before stopping the Codespace.

Do **not** delete the Codespace unless you are okay losing world changes that only exist inside that Codespace.

---

## Classroom plugins

The startup menu can currently load classroom project plugins such as:

- **Lucky Chests**
- **Eagler Soccer**
- **Eagler Zombies Fall 2026**
- **Eaglervators**
- **Eagler Locust Fall 2026**
- **Triple Jump**
- **Eagler Airplane**
- **Huxley's Space**
- **Eagler Trees**
- **Eagler City**
- **MathWorld — Beacon Challenges** (experimental, opt-in; dedicated protected math world; use `/math enter` and `/math exit`; test inventory recovery before classroom use; [project and rules](https://github.com/SMalone16/MathWorldMod))
- **Minecraft Economy — Settlement** (exclusive opt-in playtest; persistent property and wallet, resource trading, daily construction/hunting and fines; see [setup and safety](https://github.com/SMalone16/MinecraftEconomy))
- **Theme Park** (opt-in, 70×70 flattened spawn, circular lazy river, elevated coaster, nighttime barrier; **back up your world before its first run**)

A plugin can be disabled for one session without deleting its saved data. MathWorld is an exception when a crash leaves an unrecovered inventory snapshot: the picker refuses to start without MathWorld until affected players reconnect and their original inventory is restored. Keep the MathWorld vault directory in your world backups.

This makes it easy to test student mods independently when one project is unfinished or causing problems.

---

## Minecraft Economy — private playtest
Use a dedicated, backed-up Codespace/world. From the repository terminal, run:

```bash
CLASSROOM_PLUGINS=economy bash startup.sh
```

This selects only Minecraft Economy. The picker rejects mixing it with other classroom plugins and excludes it from the "all" selection. Existing core compatibility plugins remain enabled. The plugin initially locks player logins: stop the server, secure access/identity before setting `identity-reviewed: true` in `server/plugins/MinecraftEconomy/config.yml`. This flag is an acknowledgement, not authentication; never deploy persistent wallets using public unauthenticated usernames. Restart in economy mode, then run `economy setup` from the Paper console to install three protected merchant signs near spawn. Students use the usual /js/ browser client and need no commands. Keep the world, player data and economy ledger backed up together. See [Minecraft Economy](https://github.com/SMalone16/MinecraftEconomy) for balance defaults and the live-test checklist.


## If students cannot connect

Check these three things first:

1. Paper has printed **Done** in the terminal.
2. Port **25567** is **Public** in the Codespaces PORTS tab.
3. Students are using the URL ending in **/js/**.

If the server feels slow, see [Technical setup and performance](docs/TECHNICAL.md).

---

## What runs underneath

```text
Student browser
      ↓
Velocity + EaglerXServer
      ↓
Paper 1.21.11
      ↓
Classroom world + selected student plugins
```

The compatibility stack is installed and verified automatically by `startup.sh`. Teachers do not need to manually install server JARs or configure protocol plugins.

For maintainers, plugin authors, profiling, version pins, and world pre-generation, see:

**[docs/TECHNICAL.md](docs/TECHNICAL.md)**

---

### Classroom note

This setup uses classroom-style usernames rather than Microsoft account authentication. Treat the public Codespaces URL like a classroom invite link and only share it with the people who should be joining your server.

## Undercity integration (optional)
Choose **u) UNDERCITY preset** at the classroom plugin selector to enable just **EaglerCity, EaglerZombiesFall26, LuckyChests, and Eaglervators** together. For noninteractive startup, set `CLASSROOM_PLUGINS=undercity` (or use the comma-separated names `city,zombies,luckychests,eaglervators`). Individual plugin selections and all existing server functionality remain independent.

- **City** excavates a 40×30×20 cavern with its ceiling ten blocks below the town floor, builds a protected 16×16×16 stepped temple with four spawner rooms, a locked loot chamber, exterior shrines, and elevated torch-lit walkways. It persists cavern coordinates to the world PDC; existing city cottages are not rebuilt.
- **Zombies** activates the six matching cavern spawners. Zombie bites trigger a seven-second action-bar timer. Antidote splash potions prevent infection or restore infected teammates, with ten seconds of nonstacking immunity. Infected players can melee-infect, but cannot manipulate items, doors, chests, or the world.
- **Lucky Chests** supplies antidotes in Good/Awesome chests and the ultimate chest's one-time 50/50 award: the complete enchanted Awesome item set or a single Creative Elixir. Only the drinker and players inside the room gain Creative Mode; it ends after two minutes (configurable) or on logout.
- **Eaglervators** provides a city/Undercity up-and-down bubble lift facing the temple entrance, while retaining standalone cliff elevator behavior.

**Important:** The Eaglercraft 1.12.2 client does not support guaranteed server-side player skin substitution. Infection instead uses a following zombie avatar and invisible player, preserving armor/held items. Its local inventory screen may still open, but edits are blocked by the server. Verify water-column movement, door mechanics, and client visuals in-game after deployment. The underground cavern can alter existing terrain and should first be tested in a backup of the classroom world. Plugin runtime JARs are published to each plugin repo's `dist/` folder by their GitHub Actions **after merges to main**.

### Existing Codespace missing the Undercity option?

A GitHub merge does **not** automatically update a Codespace that is already open. If your menu has no `u) UNDERCITY` entry, safely stop Paper (`stop` in its console), then run these commands in the **Codespace terminal in the server repository**:

```bash
git status --short
git pull --ff-only origin main
bash startup.sh
```

If the pull refuses because files are modified, do not use `git reset --hard` or delete the Codespace. Preserve its world and local edits first. Once the updated `startup.sh` has been pulled, future server starts will check for a safe fast-forward automatically. At the interactive menu press **u**, confirm all four mods are marked `[x]`, then press **s** to start; only selected plugins are installed. For a noninteractive terminal, run `CLASSROOM_PLUGINS=undercity bash startup.sh`. Existing world data is not synchronized to GitHub by this update; take a separate backup before allowing Undercity generation.

If the plugin selector says `NOT BUILT / UNAVAILABLE`, that indicates a download/build availability problem; inspect the URL printed by the selector rather than continuing with an incomplete set.

---

### Students cannot reach diamond depth?

**Default classroom mode:** `bash startup.sh` enables ViaBackwards' virtual bedrock layer at Y=0 and installs a small safety datapack. The bedrock is only sent to older clients; the server still has its full terrain. A player who slips below the floor in the Overworld is returned to the surface of their current column. This checks online player positions only, with no chunk sweeps or block edits. Nether and End are not subject to the rescue guard. Check `datapack list enabled` in the Paper console for `file/tigercraft-legacy-floor` and `file/tigercraft-legacy-diamonds` before play; if either is missing, stop and investigate before sharing the link.

Diamonds remain rare: the normal generation pack now averages one extra shallow placement attempt per four new chunks at Y=5–15, rather than one per chunk. This is an attempt, not a guaranteed vein, and it does not change existing chunks. Previously installed unmodified v1 packs are backed up and migrated. Use `CLASSROOM_LEGACY_DIAMONDS=0` to skip installing/updating the diamond pack; it does not disable a previously installed pack.

For an isolated full-depth test, stop Paper and use `CLASSROOM_LEGACY_FLOOR=0 bash startup.sh`. This reverses the virtual floor and removes only the exact managed guard pack. A previously installed diamond pack persists unless removed separately. Back up the world before testing and use the stable client for normal sessions.

Paper already generates the full modern Overworld down to Y=-64, but the
stable Eaglercraft 1.12.2 browser client at `/js/` cannot see the negative-Y
layers. **TuffXPlus alone does not fix the standard client.**

The server now offers an isolated **TuffClient full-depth mining test** at
`/tuff/`, with an automatic installer on startup. Open your Codespaces URL
without `/js/`, choose the TuffClient link once it is available, and select
**TigerCraft (full-depth mining)** in the multiplayer server list. The stable
classroom client, all existing worlds, and student inventories remain
untouched. Mine around Y=-58/-59 to test for diamonds.

This is an *experimental classroom client*, not a verified production
replacement. See [Full-depth mining](docs/TECHNICAL.md#full-depth-mining-for-112-browser-clients)
for validation and troubleshooting instructions.

### Black void, missing blocks, or phantom mobs?

A mob visible in empty black space may indicate a **chunk rendering problem**
rather than a mob-spawning failure. The latest stable ViaVersion and
ViaBackwards fixes are available in the terrain-mapping diagnostic branch;
these fixes are not a guaranteed cure for TuffClient's negative-Y behavior.

In the live Codespace, run `bash scripts/diagnose-world-mapping.sh` to check
installed versions, TuffXPlus's generated Y0 config, saved region presence, and
recent chunk errors **without editing the world**. Compare the same locations
in `/tuff/` and a native Java 1.21.11 client before touching chunk data.
See [technical diagnostics](docs/TECHNICAL.md#missing-terrain-black-void-and-below-y0-verification).
