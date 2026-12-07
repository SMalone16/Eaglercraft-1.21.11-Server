#!/usr/bin/env python3
"""Download only the explicitly selected PaperMC releases and verify bytes."""
import hashlib
import json
import re
import urllib.request
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[1]
USER_AGENT = "TigerCraft-Migration/1.0 (https://github.com/SMalone16/Eaglercraft-1.21.11-Server)"
TARGETS = (
    ("paper", "26.3", 273, "paper-26.3-273.jar", ROOT / "server/server-26.3-273.jar"),
    ("velocity", "4.3.1", 45, "velocity-4.3.1-45.jar", ROOT / "velocity/velocity-4.3.1-45.jar"),
)


def request(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": USER_AGENT}), timeout=90)


def digest_file(path):
    with path.open("rb") as source:
        return hashlib.file_digest(source, "sha256").hexdigest()


def install(project, version, build, name, dest):
    url = f"https://fill.papermc.io/v3/projects/{project}/versions/{version}/builds"
    with request(url) as response:
        builds = json.load(response)
    if not isinstance(builds, list):
        raise RuntimeError(f"{project}: expected a build list")
    found = [b for b in builds if b["id"] == build]
    if len(found) != 1 or found[0]["channel"] not in ("STABLE", "RECOMMENDED"):
        raise RuntimeError(f"{project}: exact reviewed release build unavailable")
    assets = [a for a in found[0]["downloads"].values() if a["name"] == name]
    if len(assets) != 1:
        raise RuntimeError(f"{project}: expected exactly one {name}")
    asset = assets[0]
    expected = asset["checksums"]["sha256"]
    parsed = urlsplit(asset["url"])
    if not re.fullmatch(r"[0-9a-f]{64}", expected) or parsed.scheme != "https" or parsed.hostname != "fill-data.papermc.io":
        raise RuntimeError(f"{project}: invalid official metadata")
    if dest.exists() and digest_file(dest) == expected:
        print(f"Verified existing {name}")
        return
    temp = dest.with_suffix(".jar.download")
    try:
        with request(asset["url"]) as response, temp.open("wb") as out:
            while chunk := response.read(1024 * 1024):
                out.write(chunk)
        if digest_file(temp) != expected:
            raise RuntimeError(f"{name}: checksum mismatch")
        temp.replace(dest)
    finally:
        temp.unlink(missing_ok=True)
    print(f"Installed {name} (SHA-256 {expected})")


if __name__ == "__main__":
    for target in TARGETS:
        install(*target)
