#!/usr/bin/env python3
"""Checks the mod's rules and data without the game.

    pip install lupa
    python tests/run.py            # everything; the FAF checks need a checkout of FAForever/fa
    python tests/run.py --fa DIR   # beside this repository (../fa), or where --fa says

It runs the mod's real Lua files in Lua 5.1 with stand-ins for the few game functions they call.
It can't show that the game does what we expect of it: play for that (MAINTAINING.md, "Testing").
"""
import argparse
import re
import sys
import unittest
from pathlib import Path

try:
    from lupa import lua51
except ImportError:
    sys.exit("This needs lupa, which runs Lua from Python: pip install lupa")

REPO = Path(__file__).resolve().parent.parent
MOD = REPO / "mods" / "gatefall"
FA = REPO.parent / "fa"

COMMANDERS = {"uel0001": "UEF", "ual0001": "Aeon", "url0001": "Cybran", "xsl0001": "Seraphim"}

# The owner's list: never a starting upgrade. A change here is a change of the rules.
BANNED = {
    "uel0001": {"Shield", "ShieldGeneratorField", "TacticalMissile", "TacticalNukeMissile", "Teleporter"},
    "ual0001": {"ChronoDampener", "Shield", "ShieldHeavy", "Teleporter", "ResourceAllocationAdvanced"},
    "url0001": {"MicrowaveLaserGenerator", "CloakingGenerator", "Teleporter"},
    "xsl0001": {"BlastAttack", "Missile", "Teleporter", "ResourceAllocationAdvanced"},
}

# What each part of a base costs. test_fa checks these against FAF's blueprints.
MASS = {"mex": 36, "power": 75, "landFactory": 240, "airFactory": 210, "engineer": 52,
        "pointDefence": 250, "antiAir": 150, "radar": 80, "massStorage": 200}

# The slots and prerequisites the tests of the commander's rules need, as in FAF's blueprints.
ENHANCEMENTS = """{
    uel0001 = {
        AdvancedEngineering = { Slot = 'LCH' },
        T3Engineering = { Slot = 'LCH', Prerequisite = 'AdvancedEngineering' },
        DamageStabilization = { Slot = 'LCH' },
        HeavyAntiMatterCannon = { Slot = 'RCH' },
        ResourceAllocation = { Slot = 'RCH' },
        Shield = { Slot = 'Back' },
        TacticalMissile = { Slot = 'Back' },
        TacticalNukeMissile = { Slot = 'Back', Prerequisite = 'TacticalMissile' },
    },
    ual0001 = {
        ResourceAllocation = { Slot = 'Back' },
        ResourceAllocationAdvanced = { Slot = 'Back', Prerequisite = 'ResourceAllocation' },
    },
    url0001 = {
        StealthGenerator = { Slot = 'Back' },
        FAF_SelfRepairSystem = { Slot = 'Back', Prerequisite = 'StealthGenerator' },
        CloakingGenerator = { Slot = 'Back', Prerequisite = 'FAF_SelfRepairSystem' },
    },
}"""


def game():
    """A Lua state with the game's `import`, reading /mods/gatefall from this repository."""
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    g = lua.globals()
    g.read_file = lambda path: (REPO / path.lstrip("/")).read_text(encoding="utf-8")
    lua.execute("""
        local modules = {}
        function import(path)
            if not modules[path] then
                local env = setmetatable({}, { __index = _G })
                modules[path] = env
                setfenv(assert(loadstring(read_file(path), '@' .. path)), env)()
            end
            return modules[path]
        end
        Warnings, Logs = {}, {}
        function WARN(text) table.insert(Warnings, text) end
        function LOG(text) table.insert(Logs, text) end
        function ClassUnit(base)
            return function(class) return setmetatable(class, { __index = base }) end
        end
    """)
    return lua


def load(path):
    lua = game()
    return lua, lua.eval("import")(f"/mods/gatefall/{path}")


def hook(lua, path):
    lua.execute((MOD / "hook" / "lua" / path).read_text(encoding="utf-8"))


class Upgrades(unittest.TestCase):
    def test_the_owners_bans(self):
        _, data = load("data/upgrades.lua")
        for unit, banned in BANNED.items():
            never = {name for name, rule in data.Upgrades[unit].items() if rule == "never"}
            self.assertEqual(never, banned, unit)

    def test_only_first_stage_ras_needs_fragments(self):
        _, data = load("data/upgrades.lua")
        for unit in COMMANDERS:
            rules = dict(data.Upgrades[unit].items())
            self.assertEqual({n for n, r in rules.items() if r == "ras"}, {"ResourceAllocation"}, unit)
            self.assertLessEqual(set(rules.values()), {"start", "never", "ras"}, unit)


class CommanderRules(unittest.TestCase):
    def setUp(self):
        self.lua, self.commander = load("modules/sim/Commander.lua")
        self.enhancements = self.lua.eval(ENHANCEMENTS)
        self.commander.StartRun()

    def unit(self, unit_id, army=1, brain="Human"):
        make = self.lua.eval("function(i, a, b, e) return { UnitId = i, Army = a, Brain = { BrainType = b }, Blueprint = { Enhancements = e } } end")
        return make(unit_id, army, brain, self.enhancements[unit_id])

    def starts(self, unit_id, army=1):
        return list(self.commander.StartingUpgrades(army, self.enhancements[unit_id]).values())

    def may_build(self, unit_id, upgrade, **who):
        return self.commander.MayBuild(self.unit(unit_id, **who), upgrade)

    def test_nothing_without_an_item(self):
        self.assertEqual(self.starts("uel0001"), [])
        for upgrade in self.enhancements["uel0001"]:
            self.assertFalse(self.may_build("uel0001", upgrade), upgrade)

    def test_an_item_is_on_at_the_start(self):
        self.assertTrue(self.commander.GiveItem(1, "uel0001", "HeavyAntiMatterCannon"))
        self.assertFalse(self.commander.GiveItem(1, "uel0001", "HeavyAntiMatterCannon"), "once is enough")
        self.assertEqual(self.starts("uel0001"), ["HeavyAntiMatterCannon"])
        self.assertTrue(self.may_build("uel0001", "HeavyAntiMatterCannon"), "to put back after swapping it")

    def test_items_are_the_players_own(self):
        self.commander.GiveItem(1, "uel0001", "HeavyAntiMatterCannon")
        self.commander.GiveBlueprint(1, "uel0001", "Shield")
        self.assertEqual(self.starts("uel0001", army=2), [])
        self.assertFalse(self.may_build("uel0001", "Shield", army=2))

    def test_no_item_gives_a_banned_upgrade(self):
        for unit, banned in BANNED.items():
            for upgrade in banned | {"ResourceAllocation", "NotAnUpgrade"}:
                self.assertFalse(self.commander.GiveItem(1, unit, upgrade), (unit, upgrade))

    def test_a_blueprint_is_built_never_given(self):
        self.assertTrue(self.commander.GiveBlueprint(1, "uel0001", "Shield"))
        self.assertTrue(self.may_build("uel0001", "Shield"))
        self.assertEqual(self.starts("uel0001"), [])
        self.assertFalse(self.commander.GiveBlueprint(1, "uel0001", "HeavyAntiMatterCannon"))

    def test_a_blueprint_covers_what_it_needs_first(self):
        self.commander.GiveBlueprint(1, "uel0001", "TacticalNukeMissile")
        self.assertTrue(self.may_build("uel0001", "TacticalMissile"))
        self.commander.GiveBlueprint(2, "url0001", "CloakingGenerator")
        self.assertTrue(self.may_build("url0001", "StealthGenerator", army=2))

    def test_no_blueprint_opens_first_stage_ras(self):
        self.commander.GiveBlueprint(1, "ual0001", "ResourceAllocationAdvanced")
        self.assertFalse(self.may_build("ual0001", "ResourceAllocation"))

    def test_ras_takes_three_fragments(self):
        for have in (1, 2):
            self.assertEqual(self.commander.GiveRasFragment(1), have)
            self.assertEqual(self.starts("uel0001"), [])
        self.assertEqual(self.commander.GiveRasFragment(1), 3)
        self.assertEqual(self.starts("uel0001"), ["ResourceAllocation"])
        self.assertEqual(self.commander.GiveRasFragment(1), 3, "a fourth does nothing")

    def test_the_newer_item_takes_a_shared_slot(self):
        self.commander.GiveItem(1, "uel0001", "DamageStabilization")
        self.commander.GiveItem(1, "uel0001", "T3Engineering")
        self.assertEqual(self.starts("uel0001"), ["AdvancedEngineering", "T3Engineering"])

    def test_items_that_build_on_each_other(self):
        for first, second in (("StealthGenerator", "FAF_SelfRepairSystem"), ("FAF_SelfRepairSystem", "StealthGenerator")):
            self.commander.StartRun()
            self.commander.GiveItem(1, "url0001", first)
            self.commander.GiveItem(1, "url0001", second)
            self.assertEqual(self.starts("url0001"), ["StealthGenerator", "FAF_SelfRepairSystem"], first)

    def test_removing_and_computer_players_are_left_alone(self):
        self.assertTrue(self.may_build("uel0001", "ShieldRemove"))
        self.assertTrue(self.may_build("uel0001", "Shield", brain="AI"))

    def test_an_ordinary_game_is_left_alone(self):
        self.lua, self.commander = load("modules/sim/Commander.lua")
        self.enhancements = self.lua.eval(ENHANCEMENTS)
        self.assertTrue(self.may_build("uel0001", "Shield"))


class Hooks(unittest.TestCase):
    def test_a_locked_upgrade_fails_as_faf_fails_a_restricted_one(self):
        lua, commander = load("modules/sim/Commander.lua")
        commander.StartRun()
        commander.GiveBlueprint(1, "uel0001", "Shield")
        lua.execute("Began, Failed = {}, {}")
        lua.execute("ACUUnit = { OnWorkBegin = function(self, work) table.insert(Began, work) return true end,"
                    " OnWorkFail = function(self, work) table.insert(Failed, work) end }")
        hook(lua, "sim/units/ACUUnit.lua")
        lua.globals().Enhancements = lua.eval(ENHANCEMENTS)["uel0001"]
        lua.execute("""
            local unit = setmetatable({ UnitId = 'uel0001', Army = 1, Brain = { BrainType = 'Human' },
                Blueprint = { Enhancements = Enhancements } }, { __index = ACUUnit })
            assert(unit:OnWorkBegin('Shield') == true)
            assert(unit:OnWorkBegin('HeavyAntiMatterCannon') == false)
        """)
        self.assertEqual(list(lua.globals().Began.values()), ["Shield"])
        self.assertEqual(list(lua.globals().Failed.values()), ["HeavyAntiMatterCannon"])

    def start(self, scenario, refuse=""):
        lua = game()
        lua.execute(f"ScenarioInfo, Refuse, Made, Order = {scenario}, '{refuse}', {{}}, {{}}")
        lua.execute("""
            local function brain(kind, faction)
                local function make(self, id, x, z)
                    if id == Refuse then return nil end
                    table.insert(Made, id)
                    return {}
                end
                return { BrainType = kind, Nickname = kind .. faction, CreateUnitNearSpot = make,
                    CreateResourceBuildingNearest = make, GetArmyStartPos = function() return 10, 20 end,
                    GetFactionIndex = function() return faction end }
            end
            ArmyBrains = { brain('Human', 3), brain('AI', 1) }
            function BeginSession() table.insert(Order, 'game') end
        """)
        hook(lua, "simInit.lua")
        lua.globals().BeginSession()
        return lua.globals()

    def test_a_gatefall_map_starts_a_run(self):
        g = self.start("{ gatefall = { act = 1 } }")
        made = list(g.Made.values())
        self.assertEqual(len(made), 11)
        self.assertEqual(made.count("urb1103"), 4, "Cybran mexes, for the human player only")
        self.assertIn("base of 11 units", g.Logs[1])
        self.assertEqual(len(list(g.Warnings)), 0)

    def test_a_part_that_does_not_fit_is_reported(self):
        g = self.start("{ gatefall = { act = 1 } }", refuse="urb0101")
        self.assertIn("landFactory", g.Warnings[1])
        self.assertIn("base of 10 units", g.Logs[1])

    def test_another_map_plays_as_usual(self):
        g = self.start("{}")
        self.assertEqual(list(g.Order.values()), ["game"])
        self.assertEqual(len(list(g.Made)), 0)


class Bases(unittest.TestCase):
    def test_the_readme_shows_the_same_steps(self):
        _, base = load("modules/sim/Base.lua")
        _, data = load("data/bases.lua")
        rows = re.findall(r"^\| Act (\d), stop (\d) \|.*\| ([\d,]+) \|$", (REPO / "README.md").read_text(encoding="utf-8"), re.M)
        shown = {(int(a), int(s)): int(m.replace(",", "")) for a, s, m in rows}
        ours = {}
        for step in data.Steps.values():
            ours[step.act, step.stop] = sum(MASS[p] for p in base.PartsAt(step.act, step.stop).values())
        self.assertEqual(shown, ours)

    def test_stops_between_steps_keep_the_last_one(self):
        _, base = load("modules/sim/Base.lua")
        count = lambda act, stop: len(list(base.PartsAt(act, stop)))
        self.assertEqual(count(1, 2), count(1, 1))
        self.assertEqual(count(1, 5), count(1, 3))
        self.assertGreater(count(2, 1), count(1, 5))


class Files(unittest.TestCase):
    def test_lua_the_original_game_reads(self):
        """`#` starts a comment there and `%` is an error: use table.getn and math.mod."""
        for path in [*MOD.rglob("*.lua"), *(REPO / "maps").rglob("*.lua")]:
            code = re.sub(r"--\[\[.*?\]\]|--[^\n]*|'(?:\\.|[^'\\\n])*'|\"(?:\\.|[^\"\\\n])*\"", "", path.read_text(encoding="utf-8"), flags=re.S)
            self.assertNotRegex(code, r"[#%]", path.name)

    def test_play_bat_runs_this_mod(self):
        uid = re.search(r'uid = "([^"]+)"', (MOD / "mod_info.lua").read_text(encoding="utf-8"))[1]
        self.assertIn(f"--mod {uid} ", (REPO / "dev" / "play.bat").read_text(encoding="utf-8"))


class Fa(unittest.TestCase):
    """What the mod relies on in FAF's blueprints."""

    def setUp(self):
        if not (FA / "units" / "UEL0001").is_dir():
            self.skipTest(f"no checkout of FAForever/fa at {FA}")

    def blueprint(self, unit):
        folder = FA / "units" / unit.upper()
        self.assertTrue(folder.is_dir(), f"FAF has no unit {unit}")
        return next(folder.glob("*_unit.bp")).read_text(encoding="utf-8", errors="replace")

    def enhancements(self, unit):
        """Every upgrade with its prerequisite, `...Remove` ones left out."""
        text = self.blueprint(unit)
        depth, name, found = 0, None, {}
        for line in text[text.index("Enhancements = {") + len("Enhancements = "):].split("\n"):
            key = re.match(r"\s*(\w+)\s*=\s*\{", line)
            if depth == 1 and key:
                name = key[1]
                found[name] = None
            needs = re.match(r'\s*Prerequisite\s*=\s*"(\w+)"', line)
            if needs and depth == 2:
                found[name] = needs[1]
            depth += line.count("{") - line.count("}")
            if depth <= 0:
                break
        return {n: p for n, p in found.items() if n != "Slots" and not n.endswith("Remove")}

    def test_every_upgrade_has_a_rule(self):
        _, data = load("data/upgrades.lua")
        for unit in COMMANDERS:
            self.assertEqual(set(data.Upgrades[unit]), set(self.enhancements(unit)), unit)

    def test_no_item_needs_a_banned_upgrade_first(self):
        _, data = load("data/upgrades.lua")
        for unit in COMMANDERS:
            needs = self.enhancements(unit)
            for upgrade, rule in data.Upgrades[unit].items():
                first = needs[upgrade]
                while rule == "start" and first:
                    self.assertEqual(data.Upgrades[unit][first], "start", (unit, upgrade, first))
                    first = needs[first]

    def test_base_parts_exist_and_cost_what_we_say(self):
        _, base = load("modules/sim/Base.lua")
        for faction in range(1, 5):
            for part, mass in MASS.items():
                unit = base.UnitIdOf(faction, part)
                cost = re.search(r"^\s*BuildCostMass\s*=\s*([\d.]+)", self.blueprint(unit), re.M)
                self.assertEqual(float(cost[1]), mass, unit)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(add_help=False)
    parser.add_argument("--fa", type=Path, default=FA)
    known, rest = parser.parse_known_args()
    FA = known.fa
    unittest.main(argv=[sys.argv[0], *rest])
