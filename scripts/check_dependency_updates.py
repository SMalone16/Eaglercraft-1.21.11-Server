#!/usr/bin/env python3
"""Propose matched Via releases; report other dependencies for human review."""
import argparse
import json
import re
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PINS = ROOT / "stack-versions.env"
VERSION = re.compile(r"[0-9]+\.[0-9]+\.[0-9]+")
DIGEST = re.compile(r"sha256:[0-9a-f]{64}")


def read_pin(data, name):
    matches = re.findall(r'^' + re.escape(name) + r'="([^"]+)"$', data, re.M)
    if len(matches) != 1:
        raise ValueError(f"Expected exactly one {name} pin")
    return matches[0]


def version_tuple(tag):
    if not VERSION.fullmatch(tag):
        raise ValueError(f"Not a stable numeric tag: {tag}")
    return tuple(map(int, tag.split(".")))


def get_release(repo):
    url = f"https://api.github.com/repos/{repo}/releases/latest"
    req = urllib.request.Request(url, headers={
        "Accept": "application/vnd.github+json",
        "User-Agent": "TigerCraft-dependency-monitor",
    })
    with urllib.request.urlopen(req, timeout=30) as response:
        release = json.load(response)
    if release.get("draft") or release.get("prerelease"):
        raise ValueError(f"{repo}: release is not stable")
    return release


def verified_asset(release, repo, artifact):
    tag = release["tag_name"]
    name = f"{artifact}-{tag}.jar"
    expected_url = f"https://github.com/{repo}/releases/download/{tag}/{name}"
    assets = [a for a in release["assets"] if a["name"] == name]
    if len(assets) != 1:
        raise ValueError(f"{repo}: missing or duplicate {name}")
    a = assets[0]
    if a["browser_download_url"] != expected_url or not DIGEST.fullmatch(a.get("digest") or ""):
        raise ValueError(f"{repo}: unexpected URL or missing SHA-256 for {name}")
    return expected_url, a["digest"].split(":")[1]


def update_pair(data, via, backwards):
    current = read_pin(data, "VIAVERSION_VERSION")
    a, b = via["tag_name"], backwards["tag_name"]
    av, bv, cv = map(version_tuple, (a, b, current))
    if av != bv or a != b:
        print(f"Via release mismatch ({a}, {b}); wait for a matched pair.")
        return data
    if av <= cv:
        print(f"Via pins {current} already current or newer.")
        return data
    vu, vd = verified_asset(via, "ViaVersion/ViaVersion", "ViaVersion")
    bu, bd = verified_asset(backwards, "ViaVersion/ViaBackwards", "ViaBackwards")
    values = {"VIAVERSION_VERSION": a, "VIAVERSION_URL": vu,
              "VIAVERSION_SHA256": vd, "VIABACKWARDS_URL": bu,
              "VIABACKWARDS_SHA256": bd}
    for key, value in values.items():
        read_pin(data, key)
        data = re.sub(r'^' + re.escape(key) + r'="[^"]+"$',
                      lambda _: f'{key}="{value}"', data, count=1, flags=re.M)
    print(f"Matched stable Via proposal: {current} -> {a}")
    return data


def report_papermc(project):
    root = f"https://fill.papermc.io/v3/projects/{project}"
    headers = {"User-Agent": "TigerCraft-monitor/1.0 (https://github.com/SMalone16/Eaglercraft-1.21.11-Server)"}

    def get(url):
        with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=30) as response:
            return json.load(response)

    versions = {v for group in get(root)["versions"].values() for v in group
                if re.fullmatch(r"\d+\.\d+(?:\.\d+)?", v)}
    for v in sorted(versions, key=lambda x: tuple(map(int, x.split("."))), reverse=True)[:5]:
        builds = get(f"{root}/versions/{v}/builds")
        stable = [b["id"] for b in builds if b["channel"] in ("STABLE", "RECOMMENDED")]
        if stable:
            print(f"PaperMC {project}: latest reviewed-channel candidate {v} build {max(stable)} (manual review only)")
            return
    print(f"PaperMC {project}: no stable/recommended build among five newest numeric releases; review manually")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apply", action="store_true", help="Modify only the checked-out pins")
    args = parser.parse_args()
    data = PINS.read_text()
    candidate = update_pair(data, get_release("ViaVersion/ViaVersion"),
                            get_release("ViaVersion/ViaBackwards"))
    for repo, pin in [("ViaVersion/ViaRewind", "VIAREWIND_VERSION"),
                      ("lax1dude/eaglerxserver", "EAGLERX_VERSION"),
                      ("TuffNetwork/TuffXPlus", "TUFFXPLUS_VERSION")]:
        release = get_release(repo)
        print(f"{repo}: pinned {read_pin(data, pin)}, latest stable {release['tag_name']} (review manually)")
    for project in ("paper", "velocity"):
        try:
            report_papermc(project)
        except (OSError, ValueError, KeyError, TypeError) as error:
            print(f"PaperMC {project}: monitor unavailable ({type(error).__name__}); review manually")
    if args.apply and candidate != data:
        PINS.write_text(candidate)


if __name__ == "__main__":
    main()
