#!/usr/bin/env python3
"""Runs the mod in RTS Core Engine, without a window, and checks what it logs.

    python tests/engine.py --engine <rts-core-engine.exe>        # or set RTS_ENGINE
    python tests/engine.py interface                             # only the named test
    python tests/engine.py --engine ... -- --fa DIR --game-dir DIR    # more options for the engine

It needs what the engine needs: the game and the FAF client's files. The engine must find the mod
where players have it, so run dev\\install.bat first, and again after a change.

What it tests is in tests/engine/. Those files run in the game and log "Requiem test: ..." lines.
"""
import argparse
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
MOD = HERE.parent / "mods" / "requiem"
UID = re.search(r'uid = "([^"]+)"', (MOD / "mod_info.lua").read_text(encoding="utf-8"))[1]
FACTIONS = ("uef", "aeon", "cybran", "seraphim")

# Lines that are the engine's or FAF's, whatever mod is on.
NOT_OURS = re.compile(r"avatars\.lua")  # its interface, once the score screen is up


def script(name):
    return HERE / "engine" / f"{name}.lua"


def tests():
    """Name -> the options that run it. Each stops by itself, or after its --ticks."""
    found = {f"full_run_{f}": ["--headless", "--faction", f, "--ticks", "1600", "--script", str(script("full_run"))]
             for f in FACTIONS}
    found["goals"] = ["--headless", "--faction", "uef", "--ticks", "1600", "--script", str(script("goals"))]
    # In real time, or the interface's clicks would be too late for the game.
    found["interface"] = ["--headless-with-ui", "--faction", "uef", "--ticks", "900", "--speed", "4",
                          "--ui-lua=" + script("interface").read_text(encoding="utf-8")]
    return found


def run(engine, options, extra, log):
    command = [engine, "--mod", UID, "--map", "/maps/requiem_proto/requiem_proto_scenario.lua",
               "--player", "1", "--armies", "1", "--victory", "sandbox", "--seed", "1", "--log", str(log)]
    subprocess.run(command + options + extra, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
    return log.read_text(encoding="utf-8", errors="replace").splitlines() if log.exists() else []


def problems_in(lines):
    problems = [line for line in lines
                if re.search(r"Requiem test: FAILED|Requiem error|\bERROR\b|runtime error", line) and not NOT_OURS.search(line)]
    if not any("Requiem test: finished with 0" in line for line in lines):
        problems.append("it did not finish. Is this version of the mod installed (dev\\install.bat)?")
    return problems


def checksums(lines):
    return [m[1] for line in lines if (m := re.search(r"progress tick=\d+ .*checksum=(\w+)", line))]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("names", nargs="*", help="which tests (default: all)")
    parser.add_argument("--engine", default=os.environ.get("RTS_ENGINE"))
    own, extra = sys.argv[1:], []
    if "--" in own:
        own, extra = own[:own.index("--")], own[own.index("--") + 1:]
    args = parser.parse_args(own)
    if not args.engine:
        parser.error("name the engine with --engine or RTS_ENGINE")

    failed = 0
    logs = Path(tempfile.mkdtemp(prefix="requiem-"))
    for name, options in tests().items():
        if args.names and name not in args.names:
            continue
        lines = run(args.engine, options, extra, logs / f"{name}.log")
        problems = problems_in(lines)
        if name == "full_run_uef" and not problems:
            again = run(args.engine, options, extra, logs / f"{name}_again.log")
            if not checksums(lines) or checksums(again) != checksums(lines):
                problems = ["a second run with the same seed went differently, which would be a desync in co-op"]
        checks = sum("Requiem test: ok" in line for line in lines)
        print(f"{'FAILED' if problems else 'ok':6}  {name} ({checks} checks)")
        for problem in problems[:5]:
            print("        " + problem[:300])
        failed += bool(problems)
    print(f"Logs: {logs}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
