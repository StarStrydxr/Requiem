#!/usr/bin/env python3
"""Checks the mod's rules and data without the game.

    pip install lupa
    python tests/run.py            # everything; the FAF checks need a checkout of FAForever/fa
    python tests/run.py --fa DIR   # beside this repository (../fa), or where --fa says

It runs the mod's real Lua files in Lua 5.1 with stand-ins for the few game functions they call.
It can't show that the game does what we expect of it. tests/engine.py does that, in the real engine.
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
MOD = REPO / "mods" / "requiem"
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
    """A Lua state with the game's `import`, reading /mods/requiem from this repository.

    The game's own modules (/lua/...) are empty in it.
    """
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    g = lua.globals()
    g.read_file = lambda path: (REPO / path.lstrip("/")).read_text(encoding="utf-8") if path.startswith("/mods/") else ""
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
        function GetGameTimeSeconds() return 83 end
        function BuffBlueprint() end
        function ClassUnit(base)
            return function(class) return setmetatable(class, { __index = base }) end
        end
    """)
    return lua


def load(path):
    lua = game()
    return lua, lua.eval("import")(f"/mods/requiem/{path}")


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

    def test_offers_leave_out_what_would_take_an_items_slot(self):
        self.commander.GiveItem(1, "uel0001", "DamageStabilization")
        fits = lambda upgrade: self.commander.Fits(1, self.enhancements["uel0001"], upgrade)
        self.assertFalse(fits("AdvancedEngineering"), "both are on the left arm")
        self.assertTrue(fits("HeavyAntiMatterCannon"))
        self.assertFalse(fits("SomethingElse"))
        self.commander.StartRun()
        self.commander.GiveItem(1, "uel0001", "AdvancedEngineering")
        self.assertTrue(self.commander.Fits(1, self.enhancements["uel0001"], "T3Engineering"), "it builds on the item")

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

    def begin(self, scenario):
        """Starts a game the way the engine does, and returns what happened in which order."""
        lua = game()
        lua.execute(f"ScenarioInfo, Order = {scenario}, {{}}")
        lua.execute("""
            function ShouldCreateInitialArmyUnits() return true end
            function BeginSession()
                table.insert(Order, 'game ' .. tostring(ShouldCreateInitialArmyUnits()) .. ' ' .. ScenarioInfo.Options.Victory)
            end
            import('/mods/requiem/modules/sim/Run.lua').Start = function(info) table.insert(Order, 'run ' .. info.act) end
        """)
        hook(lua, "simInit.lua")
        lua.globals().BeginSession()
        self.assertTrue(lua.globals().ShouldCreateInitialArmyUnits(), "as it was")
        return list(lua.globals().Order.values())

    def test_a_requiem_map_starts_a_run(self):
        """The run makes the commanders, and it decides when the game is over."""
        self.assertEqual(self.begin("{ Options = { Victory = 'demoralization' }, requiem = { act = 1 } }"), ["game false sandbox", "run 1"])

    def test_another_map_plays_as_usual(self):
        self.assertEqual(self.begin("{ Options = { Victory = 'demoralization' } }"), ["game true demoralization"])

    def test_nobody_can_act_for_another_army(self):
        lua = game()
        lua.execute("""
            Callbacks, Asked, ScenarioInfo, Source = {}, {}, { requiem = {} }, 2
            function GetCurrentCommandSourceArmy() return Source end
            local rewards = import('/mods/requiem/modules/sim/Rewards.lua')
            rewards.Pick = function(army, number, choice) table.insert(Asked, army) return false end
        """)
        hook(lua, "SimCallbacks.lua")
        lua.execute("Callbacks.RequiemPick({ Number = 1, Choice = 1, Army = 1, From = 1 })")
        lua.execute("Source = nil Callbacks.RequiemPick({ Number = 1, Choice = 1 }) Callbacks.RequiemPick(nil)")
        self.assertEqual(list(lua.globals().Asked.values()), [2])


class Randomness(unittest.TestCase):
    def setUp(self):
        self.lua, self.random = load("modules/sim/Random.lua")

    def rolls(self, seed, count=30, sides=6):
        self.random.Seed(seed)
        return [self.random.Whole(sides) for _ in range(count)]

    def test_a_seed_always_gives_the_same_rolls(self):
        self.assertEqual(self.rolls(1234), self.rolls(1234))
        self.assertNotEqual(self.rolls(1234), self.rolls(1235))

    def test_every_side_comes_up_about_as_often(self):
        for seed in (1, 77, 30000):
            rolls = self.rolls(seed, 6000)
            self.assertEqual(set(rolls), set(range(1, 7)))
            for side in range(1, 7):
                self.assertAlmostEqual(rolls.count(side), 1000, delta=150)

    def test_first_rolls_differ_between_seeds(self):
        self.assertEqual({self.rolls(seed, 1)[0] for seed in range(1, 60)}, set(range(1, 7)))

    def test_it_stays_within_the_original_games_whole_numbers(self):
        code = (MOD / "modules/sim/Random.lua").read_text(encoding="utf-8")
        for factor, modulus in re.findall(r"math\.mod\((\d+) \* \w, (\d+)\)", code):
            self.assertLess(int(factor) * int(modulus), 2 ** 24)

    def test_some_never_repeats(self):
        self.random.Seed(5)
        picked = list(self.random.Some(self.lua.eval("{ 'a', 'b', 'c', 'd' }"), 3).values())
        self.assertEqual(len(set(picked)), 3)
        self.assertEqual(len(list(self.random.Some(self.lua.eval("{ 'a' }"), 3))), 1)


class Content(unittest.TestCase):
    def setUp(self):
        self.tech = list(load("data/tech.lua")[1].Technologies.values())
        self.relics = list(load("data/relics.lua")[1].Relics.values())
        self.units = load("data/enemies.lua")[1].Units
        self.data = load("data/sectors.lua")[1]
        self.sectors = list(self.data.Sectors.values())

    def test_ids_are_unique(self):
        for entries in (self.tech, self.relics, self.sectors):
            ids = [entry.id for entry in entries]
            self.assertEqual(len(ids), len(set(ids)))

    def test_what_a_technology_needs_can_be_had(self):
        ids = {entry.id for entry in self.tech + self.relics}
        for technology in self.tech:
            for need in (technology.needs or {}).values():
                self.assertIn(need, ids, technology.id)

    def test_relics_only_give_upgrades_that_may_be_given(self):
        rules = load("data/upgrades.lua")[1].Upgrades
        for relic in self.relics:
            self.assertEqual(sum(bool(part) for part in (relic.buff, relic.item, relic.effect)), 1, relic.id)
            self.assertEqual(bool(relic.buff), bool(relic.on), relic.id)
            for unit, upgrade in (relic.item or {}).items():
                self.assertEqual(rules[unit][upgrade], "start", relic.id)

    def test_every_enemy_exists_for_all_four_factions(self):
        for kind, ids in self.units.items():
            self.assertEqual(len(list(ids)), 4, kind)
        for sector in self.sectors:
            used = [part[1] for part in [*sector.waves.values(), *(sector.base or {}).values()]]
            if sector.target:
                used += [sector.target.unit, *(guard[1] for guard in sector.target.guards.values())]
                self.assertIn(sector.target.upgrade, {None, *(relic.id for relic in self.relics if relic.item)})
            for kind in used:
                self.assertIsNotNone(self.units[kind], (sector.id, kind))

    def test_enemies_arrive_inside_the_sector(self):
        for sector in self.sectors:
            for entry in sector.entries.values():
                away = max(abs(entry[1] - sector.at[1]), abs(entry[2] - sector.at[2]))
                self.assertLess(away, self.data.Reach - 10, sector.id)
                self.assertGreater(away, 60, sector.id)

    def test_only_the_boss_pays_nothing(self):
        self.assertEqual([bool(sector.boss) for sector in self.sectors], [False] * 4 + [True])
        for sector in self.sectors:
            self.assertEqual(len(list(sector.rewards)) == 0, bool(sector.boss), sector.id)

    def test_waves_grow(self):
        lua, enemies = load("modules/sim/Enemies.lua")
        waves = lua.eval("{ { 'scout', 1, 0, 1 }, { 'tank', 3, 1, 1 }, { 'artillery', 1, 0.5, 4 } }")
        wave = lambda number: [(part[1], part[2]) for part in enemies.WaveAt(waves, number).values()]
        self.assertEqual(wave(1), [("scout", 1), ("tank", 3)])
        self.assertEqual(wave(6), [("scout", 1), ("tank", 8), ("artillery", 2)])


class Rewards(unittest.TestCase):
    def setUp(self):
        self.lua = game()
        self.lua.execute("""
            Given = {}
            for _, name in ipairs({ 'Tech', 'Relics' }) do
                local module = import('/mods/requiem/modules/sim/' .. name .. '.lua')
                module.Available = function(army) return Offered[name] end
                module.Give = function(army, id) table.insert(Given, id) end
            end
            Offered = { Tech = { 'air', 'artillery', 'anti_air', 't2_mex' }, Relics = { 'plating', 'gun' } }
        """)
        self.rewards = self.lua.eval("import")("/mods/requiem/modules/sim/Rewards.lua")
        self.rewards.StartRun()

    def test_one_of_three_then_the_next_kind(self):
        self.rewards.Offer(1, self.lua.eval("{ 'tech', 'relic' }"))
        first = self.rewards.Describe(1)
        self.assertEqual(len(list(first.Choices)), 3)
        self.assertFalse(self.rewards.AllPicked(self.lua.eval("{ 1 }")))
        for number, choice in ((first.Number, 4), (first.Number, 0), (first.Number, "1"), (first.Number + 1, 1), (None, 1), (first.Number, None)):
            self.assertFalse(self.rewards.Pick(1, number, choice), (number, choice))
        self.assertFalse(self.rewards.Pick(2, first.Number, 1), "somebody else's")
        self.assertTrue(self.rewards.Pick(1, first.Number, 2))
        self.assertFalse(self.rewards.Pick(1, first.Number, 2), "twice")
        second = self.rewards.Describe(1)
        self.assertEqual(len(list(second.Choices)), 2, "there are only two left")
        self.assertTrue(self.rewards.Pick(1, second.Number, 1))
        self.assertTrue(self.rewards.AllPicked(self.lua.eval("{ 1 }")))
        self.assertEqual(len(list(self.lua.globals().Given)), 2)

    def test_nothing_left_to_offer(self):
        self.lua.execute("Offered = { Tech = {}, Relics = {} }")
        self.rewards.Offer(1, self.lua.eval("{ 'tech', 'relic' }"))
        self.assertIsNone(self.rewards.Describe(1))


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

    def test_faf_would_load_the_folders(self):
        """What FAF's init file asks of a map folder, and the lobby of a mod."""
        self.assertTrue((MOD / "mod_info.lua").is_file())
        for folder in (REPO / "maps").iterdir():
            for ending in (".scmap", "_save.lua", "_scenario.lua", "_script.lua"):
                self.assertTrue((folder / (folder.name + ending)).is_file(), folder.name + ending)

    def test_the_installer_knows_its_own_copies(self):
        """dev/requiem.ps1 only replaces a folder that has these texts in it."""
        script = (REPO / "dev" / "requiem.ps1").read_text(encoding="utf-8")
        for file, text in re.findall(r"'([\w.]+\.lua)' '([^']+)'", script):
            found = next(iter([*MOD.rglob(file), *(REPO / "maps").rglob(file)]))
            self.assertIn(text, found.read_text(encoding="utf-8"), file)

    def test_players_get_debugging_off(self):
        """And the installer for developers finds the line it switches."""
        options = list(load("lua/AI/LobbyOptions/lobbyoptions.lua")[1].AIOpts.values())
        debugging = next(option for option in options if option.key == "RequiemDebug")
        self.assertEqual(debugging["values"][debugging.default].key, "off")
        line, switched = re.search(r"Replace\('(default[^']+)', '([^']+)'\)", (REPO / "dev" / "requiem.ps1").read_text(encoding="utf-8")).groups()
        text = (MOD / "lua/AI/LobbyOptions/lobbyoptions.lua").read_text(encoding="utf-8")
        self.assertEqual((text.count(line), switched), (1, "default = 2,"))

    def test_the_map_script_knows_the_mod(self):
        uid = re.search(r'uid = "([^"]+)"', (MOD / "mod_info.lua").read_text(encoding="utf-8"))[1]
        for path in (REPO / "maps").rglob("*_script.lua"):
            self.assertIn(uid, path.read_text(encoding="utf-8"), path.name)

    def test_every_debug_button_does_something(self):
        panel = (MOD / "modules/ui/Debug.lua").read_text(encoding="utf-8")
        buttons = set(re.findall(r"^    \{ '[^']+', '(\w+)' \},$", panel, re.M)) | set(re.findall(r"Gifts\(\w+, '(\w+)'\)", panel))
        commands = set(re.findall(r"^function Commands\.(\w+)", (MOD / "modules/sim/Debug.lua").read_text(encoding="utf-8"), re.M))
        self.assertGreater(len(buttons), 10)
        self.assertEqual(buttons, commands)

    def test_every_import_of_our_own_exists(self):
        for path in [*MOD.rglob("*.lua"), *(REPO / "tests").rglob("*.lua")]:
            for file in re.findall(r"import\('(/mods/requiem/[^']+)'\)", path.read_text(encoding="utf-8")):
                self.assertTrue((REPO / file.lstrip("/")).is_file(), f"{path.name}: {file}")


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

    def test_enemies_exist(self):
        for ids in load("data/enemies.lua")[1].Units.values():
            for unit in ids.values():
                self.blueprint(unit)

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
