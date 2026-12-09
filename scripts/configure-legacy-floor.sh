#!/usr/bin/env bash
# Called while Paper is stopped. Reversible packet floor + tiny player-only guard.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/stack-versions.env"
mode="${1:-1}"
[[ "$mode" = 0 || "$mode" = 1 ]] || { echo "CLASSROOM_LEGACY_FLOOR must be 0 or 1" >&2; exit 1; }
if ! grep -Fxq 'level-name=world' "$ROOT/server/server.properties" ||
   ! grep -Fxq 'level-type=minecraft\:normal' "$ROOT/server/server.properties"; then
  if [ "$mode" = 1 ]; then
    echo "Legacy floor requires the default normal Overworld. Use CLASSROOM_LEGACY_FLOOR=0 for custom worlds." >&2; exit 1
  fi
fi
source "$ROOT/scripts/classroom-python.sh"
classroom_require_python
classroom_python - "$ROOT" "$mode" "$VIAVERSION_VERSION" <<'PY'
import pathlib, sys, tempfile, zipfile, re, os, shutil, filecmp
root = pathlib.Path(sys.argv[1])
enabled = sys.argv[2] == "1"
version = sys.argv[3]
src = root / "classroom/datapacks/tigercraft-legacy-floor"
target = root / "server/world/datapacks/tigercraft-legacy-floor"
config = root / "server/plugins/ViaBackwards/config.yml"
jar = root / f"server/plugins/ViaBackwards-{version}.jar"

def files(path):
    if path.is_symlink() or not path.is_dir() or any(p.is_symlink() for p in path.rglob("*")):
        raise SystemExit(f"Refusing to modify unexpected or linked pack: {path}")
    return {p.relative_to(path): p.read_bytes() for p in path.rglob("*") if p.is_file()}

# Verify before changing anything, including teachers' custom installed packs.
if target.exists() or target.is_symlink():
    if files(src) != files(target):
        raise SystemExit(f"Legacy floor pack differs from managed copy; preserving {target}")
if target.with_suffix(".zip").exists() or target.with_suffix(".zip").is_symlink():
    raise SystemExit("Conflicting legacy floor ZIP pack; preserving it")
if config.is_symlink():
    raise SystemExit("Refusing to replace a symlinked ViaBackwards config")
if config.exists():
    original = config.read_text(encoding="utf-8")
else:
    # Extract the exact default config from the already checksum-verified JAR.
    with zipfile.ZipFile(jar) as archive:
        original = archive.read("assets/viabackwards/config.yml").decode("utf-8")
key = re.compile(r"(?m)^bedrock-at-y-0:[^\r\n]*")
matches = list(key.finditer(original))
if len(matches) != 1:
    raise SystemExit("Expected one top-level bedrock-at-y-0 setting; preserving config")
old = matches[0].group(0)
if not re.fullmatch(r"bedrock-at-y-0:[ \t]*(true|false)[ \t]*(?:#.*)?", old):
    raise SystemExit("Unexpected ViaBackwards floor value; preserving config")
new = re.sub(r"(?<=:)[ \t]*(?:true|false)", " " + str(enabled).lower(), old, count=1)
updated = key.sub(lambda _: new, original, count=1)
if not config.exists() or original != updated:
    config.parent.mkdir(parents=True, exist_ok=True)
    if config.exists():
        backup = config.with_name("config.yml.before-legacy-floor")
        if not backup.exists():
            shutil.copy2(config, backup)
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=config.parent, delete=False) as f:
        f.write(updated)
        temp = pathlib.Path(f.name)
    if config.exists():
        shutil.copymode(config, temp)
    os.replace(temp, config)
if enabled and not target.exists():
    target.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".legacy-floor-", dir=target.parent) as work:
        staged = pathlib.Path(work) / "pack"
        shutil.copytree(src, staged)
        os.rename(staged, target)
elif not enabled and target.exists():
    # Only an exact managed copy reaches this point. No world files are removed.
    shutil.rmtree(target)
print("Legacy floor: " + ("ON (virtual Y=0 bedrock + Overworld rescue guard)" if enabled else "OFF (full-depth testing)"))
if enabled:
    print("After Paper starts, confirm file/tigercraft-legacy-floor in: datapack list enabled")
PY
