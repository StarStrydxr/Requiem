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
import time
from pathlib import Path

HERE = Path(__file__).resolve().parent
MOD = HERE.parent / "mods" / "requiem"
UID = re.search(r'uid = "([^"]+)"', (MOD / "mod_info.lua").read_text(encoding="utf-8"))[1]
FACTIONS = ("uef", "aeon", "cybran", "seraphim")
NET_PORT = "16321"

# Lines that are the engine's or FAF's, whatever mod is on.
NOT_OURS = re.compile(r"avatars\.lua")  # its interface, once the score screen is up


def script(name):
    return HERE / "engine" / f"{name}.lua"


def on_map(act, players=1):
    """An act's map, with every slot of these played by a person. Only the first has an interface."""
    folder = next((HERE.parent / "maps").glob(f"requiem_act{act}.v*")).name
    return ["--map", f"/maps/{folder}/requiem_act{act}_scenario.lua", "--armies", str(players), "--no-ai", "--victory", "sandbox"]


def tests():
    """Name -> the options that run it. Each stops by itself, or after its --ticks."""
    full_run = ["--headless", "--ticks", "4000", "--script", str(script("full_run"))]
    found = {f"full_run_act{act}_{faction}": on_map(act) + ["--faction", faction] + full_run for act, faction in
             ((1, "uef"), (1, "aeon"), (1, "cybran"), (1, "seraphim"), (2, "cybran"), (3, "aeon"), (4, "uef"), (5, "seraphim"))}
    found["full_run_eight_players"] = on_map(1, 8) + full_run
    for act in range(1, 6):
        found[f"goals_act{act}"] = on_map(act, 2) + ["--headless", "--ticks", "5000", "--script", str(script("goals"))]
    # In real time, or the interface's clicks would be too late for the game.
    for act in range(1, 4):
        found[f"expedition_act{act}"] = on_map(act) + ["--headless", "--ticks", "4000", "--script", str(script("expedition"))]
    for act in range(1, 6):
        found[f"campaign_act{act}"] = on_map(act) + ["--headless", "--ticks", "7000", "--script", str(script("campaign"))]
    found["interface"] = on_map(1) + ["--headless-with-ui", "--faction", "uef", "--ticks", "900", "--speed", "4",
                                      "--ui-lua=" + script("interface").read_text(encoding="utf-8")]
    found["two_computers"] = on_map(2, 2) + ["--headless-with-ui", "--ticks", "5000", "--script", str(script("goals"))]
    return found


def start(engine, options, extra, log):
    command = [engine, "--mod", UID, "--log", str(log), *options, *extra]
    return subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def read(log):
    return log.read_text(encoding="utf-8", errors="replace").splitlines() if log.exists() else []


def run(engine, options, extra, log):
    start(engine, options + ["--player", "1", "--seed", "1"], extra, log).wait(timeout=600)
    return read(log)


def run_together(engine, options, extra, log):
    """The same game on two copies of the engine, over the network. Returns both logs."""
    other = log.with_name("other_" + log.name)
    joins = options[options.index("sandbox") + 1:]
    copies = [start(engine, options + ["--net-host", "2", "--net-port", NET_PORT], extra, log)]
    time.sleep(3)
    copies.append(start(engine, joins + ["--net-join", f"127.0.0.1:{NET_PORT}"], extra, other))
    for copy in copies:
        copy.wait(timeout=600)
    return read(log), read(other)


def problems_in(lines):
    problems = [line for line in lines
                if re.search(r"Requiem test: FAILED|Requiem error|\bERROR\b|runtime error", line) and not NOT_OURS.search(line)]
    if not any("Requiem test: finished with 0" in line for line in lines):
        problems.append("it did not finish. Is this version of the mod installed (dev\\install.bat)?")
    return problems


def checksums(lines):
    return [m[1] for line in lines if (m := re.search(r"progress tick=\d+ .*checksum=(\w+)", line))]


def ours(lines):
    """What the mod logged, without the times of day."""
    return [line.split("INFO", 1)[1] for line in lines if "INFO lua: Requiem" in line]


def went_the_same(lines, others):
    return bool(checksums(lines)) and checksums(lines) == checksums(others) and ours(lines) == ours(others)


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
        if name == "two_computers":
            lines, other = run_together(args.engine, options, extra, logs / f"{name}.log")
            problems = problems_in(lines) or problems_in(other)
            if not problems and not went_the_same(lines, other):
                problems = ["the two games went differently: a desync"]
        else:
            lines = run(args.engine, options, extra, logs / f"{name}.log")
            problems = problems_in(lines)
        if name == "goals_act1" and not problems:
            again = run(args.engine, options, extra, logs / f"{name}_again.log")
            if not went_the_same(lines, again):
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
