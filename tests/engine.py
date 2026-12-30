#!/usr/bin/env python3
"""Runs the mod in RTS Core Engine, without a window, and checks what it logs.

    python tests/engine.py --engine <rts-core-engine.exe>        # or set RTS_ENGINE
    python tests/engine.py interface                             # only the named test
    python tests/engine.py --engine ... -- --fa DIR --game-dir DIR    # more options for the engine
    python tests/engine.py --m28 <uid> m28                       # with M28AI, if the engine finds it too
    python tests/engine.py --m28 <uid> m28_enemy_act1            # the same after dev\\install.bat m28: it commands the enemy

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
NOT_OURS = re.compile(r"avatars\.lua|M28ERROR|m28ai|entity no longer exists")  # its interface, once the score screen is up, and what M28 says


def script(name):
    return HERE / "engine" / f"{name}.lua"


def on_map(key, players=1):
    """One of data/maps.lua's, with every slot of these played by a person. Only the first has an interface."""
    folder = next((HERE.parent / "maps").glob(f"requiem_{key}.v*")).name
    return ["--map", f"/maps/{folder}/requiem_{key}_scenario.lua", "--armies", str(players), "--no-ai", "--victory", "sandbox"]


def with_bots(options):
    """The same with an AI in every slot but the first."""
    at = options.index("--no-ai")
    return options[:at] + ["--ai", "adaptive"] + options[at + 1:]


def tests(m28=None):
    """Name -> the options that run it. Each stops by itself, or after its --ticks."""
    full_run = ["--headless", "--ticks", "4000", "--script", str(script("full_run"))]
    found = {f"full_run_act{act}_{faction}": on_map(f"act{act}") + ["--faction", faction] + full_run for act, faction in
             ((1, "uef"), (1, "aeon"), (1, "cybran"), (1, "seraphim"), (2, "cybran"), (3, "aeon"), (4, "uef"), (5, "seraphim"))}
    found["full_run_eight_players"] = on_map("act1", 8) + full_run
    # Three bots with one player, and seven, on another series' maps.
    longer = ["--headless", "--ticks", "7000", *full_run[3:]]
    found["full_run_bots"] = with_bots(on_map("red1", 4)) + longer
    found["full_run_seven_bots"] = with_bots(on_map("quiet2", 8)) + longer
    for key in ("red2", "red3", "red4", "red5", "quiet3", "quiet4", "quiet5"):
        found[f"full_run_{key}"] = on_map(key) + full_run
    for act in range(1, 6):
        found[f"goals_act{act}"] = on_map(f"act{act}", 2) + ["--headless", "--ticks", "14000", "--script", str(script("goals"))]
    # In real time, or the interface's clicks would be too late for the game.
    for act in range(1, 4):
        found[f"expedition_act{act}"] = on_map(f"act{act}") + ["--headless", "--ticks", "4000", "--script", str(script("expedition"))]
    for act in (1, 3):
        found[f"bonuses_act{act}"] = on_map(f"act{act}", 2) + ["--headless", "--ticks", "9000", "--script", str(script("bonuses"))]
    for faction in FACTIONS:
        found[f"gear_{faction}"] = on_map("act1") + ["--faction", faction, "--headless", "--ticks", "8000", "--script", str(script("gear"))]
    for act in range(1, 6):
        found[f"campaign_act{act}"] = on_map(f"act{act}") + ["--headless", "--ticks", "7000", "--script", str(script("campaign"))]
    found["interface"] = on_map("act1") + ["--headless-with-ui", "--faction", "uef", "--ticks", "2200", "--speed", "4",
                                      "--ui-lua=" + script("interface").read_text(encoding="utf-8")]
    found["two_computers"] = on_map("act2", 2) + ["--headless-with-ui", "--ticks", "14000", "--script", str(script("goals"))]
    # The slots after the second have an AI there anyway.
    found["two_computers_bots"] = on_map("quiet1", 4) + ["--headless-with-ui", "--ticks", "6000", "--script", str(script("full_run"))]
    if m28:
        options = on_map("quiet1", 2)
        at = options.index("--no-ai")
        found["m28"] = ["--mod", m28] + options[:at] + ["--ai", "m28ai"] + options[at + 1:] + ["--headless", "--ticks", "9000", "--script", str(script("m28"))]
        for act in (1, 3, 5):
            found[f"m28_enemy_act{act}"] = ["--mod", m28] + found[f"goals_act{act}"]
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
    parser.add_argument("--m28", metavar="UID", help="M28AI's uid, from its mod_info.lua: tests it as a teammate too, and as the enemy")
    own, extra = sys.argv[1:], []
    if "--" in own:
        own, extra = own[:own.index("--")], own[own.index("--") + 1:]
    args = parser.parse_args(own)
    if not args.engine:
        parser.error("name the engine with --engine or RTS_ENGINE")

    failed = 0
    logs = Path(tempfile.mkdtemp(prefix="requiem-"))
    for name, options in tests(args.m28).items():
        if args.names and name not in args.names:
            continue
        if name.startswith("two_computers"):
            lines, other = run_together(args.engine, options, extra, logs / f"{name}.log")
            problems = problems_in(lines) or problems_in(other)
            if not problems and not went_the_same(lines, other):
                problems = ["the two games went differently: a desync"]
        else:
            lines = run(args.engine, options, extra, logs / f"{name}.log")
            problems = problems_in(lines)
            if name.startswith("m28_enemy") and not any("M28 commands the enemy" in line for line in lines):
                problems = ["M28 didn't command the enemy: install this version with dev\\install.bat m28"]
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
