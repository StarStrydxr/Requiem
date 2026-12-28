#!/usr/bin/env python3
"""Checks and packs a release. .github/workflows/release.yml runs it, and it works anywhere with git.

    python dev/release.py next        # prints the version that's waiting to be released, or nothing
    python dev/release.py build       # checks it, then writes release/Requiem-<version>.zip and notes.md

The version is the newest one in CHANGELOG.md, and it's waiting if there's no tag for it.
dev/release.bat gets one ready. The zip holds what's committed, not what's only in the folder.
"""
import re
import subprocess
import sys
import zipfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
INFO = "mods/requiem/mod_info.lua"
READ_ME = "dev/READ ME FIRST.txt"


def git(*args):
    return subprocess.run(["git", "-C", str(REPO), *args], check=True, capture_output=True, encoding="utf-8").stdout


def newest(changelog):
    """The newest version in the changelog, and what it says about it."""
    for heading, entry in re.findall(r"^## (.+?)\s*\n(.*?)(?=^## |\Z)", changelog, re.M | re.S):
        if heading != "Unreleased":
            if not re.fullmatch(r"v\d+\.\d+\.\d+", heading):
                sys.exit(f'"## {heading}" in CHANGELOG.md isn\'t a version. It looks like "## v0.3.0".')
            return heading, entry.strip()
    sys.exit("CHANGELOG.md has no version.")


def mod_info(text):
    return int(re.search(r"^version = (\d+)", text, re.M)[1]), re.search(r'^uid = "([^"]+)"', text, re.M)[1]


def problems(version, entry, info, earlier):
    """What stands in the way of releasing. `earlier` is tag -> the mod_info.lua of each release so far."""
    found = []
    if not entry:
        found.append(f"CHANGELOG.md says nothing about {version}.")
    number, uid = mod_info(info)
    for tag, text in earlier.items():
        old_number, old_uid = mod_info(text)
        if number <= old_number:
            found.append(f"The mod's version is {number}, and {tag} had {old_number}. Raise it in {INFO}.")
        if uid == old_uid:
            found.append(f"The mod's uid is the one {tag} had. The game takes two mods with one uid for the same mod.")
    return found


def released():
    return git("tag", "--list", "v*").split()


def build():
    version, entry = newest(git("show", "HEAD:CHANGELOG.md"))
    earlier = {tag: git("show", f"{tag}:{INFO}") for tag in released() if tag != version}
    found = problems(version, entry, git("show", f"HEAD:{INFO}"), earlier)
    if found:
        sys.exit("Not ready to release:\n  " + "\n  ".join(found))

    folder = REPO / "release"
    folder.mkdir(exist_ok=True)
    package = folder / f"Requiem-{version}.zip"
    git("archive", "--format=zip", "--output", str(package), "--add-file", READ_ME, "HEAD", "mods", "maps")
    names = zipfile.ZipFile(package).namelist()
    wrong = [name for name in names if not name.startswith(("mods/", "maps/", "READ ME FIRST.txt"))]
    if wrong or "READ ME FIRST.txt" not in names or INFO not in names:
        sys.exit(f"The zip isn't what it should be: {wrong or names[:5]}")
    (folder / "notes.md").write_text(
        f"{entry}\n\n**To install:** download `{package.name}` below and follow `READ ME FIRST.txt` in it. "
        "Everyone in a game needs the same version.\n", encoding="utf-8")
    print(f"{package.relative_to(REPO)}: {len(names)} files, {package.stat().st_size / 1e6:.1f} MB")


if __name__ == "__main__":
    if sys.argv[1:] == ["next"]:
        waiting = newest((REPO / "CHANGELOG.md").read_text(encoding="utf-8"))[0]
        print("" if waiting in released() else waiting)
    elif sys.argv[1:] == ["build"]:
        build()
    else:
        sys.exit(__doc__)
