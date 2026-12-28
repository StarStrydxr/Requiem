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
        "pointDefence": 250, "antiAir": 150, "radar": 80, "massStorage": 200, "energyStorage": 250}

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
        self.start()

    def start(self, first="uel0001", second="uel0001"):
        """A run with a commander for each of two players."""
        self.commander.StartRun()
        for army, unit in ((1, first), (2, second)):
            self.commander.Enlist(army, unit, self.enhancements[unit])

    def unit(self, unit_id, army=1, brain="Human"):
        make = self.lua.eval("function(i, a, b, e) return { UnitId = i, Army = a, Brain = { BrainType = b }, Blueprint = { Enhancements = e } } end")
        return make(unit_id, army, brain, self.enhancements[unit_id])

    def starts(self, army=1):
        return list(self.commander.StartingUpgrades(army).values())

    def may_build(self, unit_id, upgrade, **who):
        return self.commander.MayBuild(self.unit(unit_id, **who), upgrade)

    def test_nothing_without_an_item(self):
        self.assertEqual(self.starts(), [])
        for upgrade in self.enhancements["uel0001"]:
            self.assertFalse(self.may_build("uel0001", upgrade), upgrade)

    def test_an_item_is_on_at_the_start(self):
        self.assertTrue(self.commander.GiveItem(1, "HeavyAntiMatterCannon"))
        self.assertFalse(self.commander.GiveItem(1, "HeavyAntiMatterCannon"), "once is enough")
        self.assertEqual(self.starts(), ["HeavyAntiMatterCannon"])
        self.assertTrue(self.may_build("uel0001", "HeavyAntiMatterCannon"), "to put back after swapping it")

    def test_items_are_the_players_own(self):
        self.commander.GiveItem(1, "HeavyAntiMatterCannon")
        self.commander.GiveBlueprint(1, "Shield")
        self.assertEqual(self.starts(army=2), [])
        self.assertFalse(self.may_build("uel0001", "Shield", army=2))

    def test_no_item_gives_a_banned_upgrade(self):
        for unit, banned in BANNED.items():
            self.commander.Enlist(1, unit, None)
            for upgrade in banned | {"ResourceAllocation", "NotAnUpgrade"}:
                self.assertFalse(self.commander.GiveItem(1, upgrade), (unit, upgrade))

    def test_a_blueprint_is_built_never_given(self):
        self.assertTrue(self.commander.GiveBlueprint(1, "Shield"))
        self.assertTrue(self.may_build("uel0001", "Shield"))
        self.assertEqual(self.starts(), [])
        self.assertFalse(self.commander.GiveBlueprint(1, "HeavyAntiMatterCannon"))

    def test_a_blueprint_covers_what_it_needs_first(self):
        self.start(second="url0001")
        self.commander.GiveBlueprint(1, "TacticalNukeMissile")
        self.assertTrue(self.may_build("uel0001", "TacticalMissile"))
        self.commander.GiveBlueprint(2, "CloakingGenerator")
        self.assertTrue(self.may_build("url0001", "StealthGenerator", army=2))

    def test_no_blueprint_opens_first_stage_ras(self):
        self.start(first="ual0001")
        self.commander.GiveBlueprint(1, "ResourceAllocationAdvanced")
        self.assertFalse(self.may_build("ual0001", "ResourceAllocation"))

    def test_ras_takes_three_fragments(self):
        for have in (1, 2):
            self.assertEqual(self.commander.GiveRasFragment(1), have)
            self.assertEqual(self.starts(), [])
        self.assertEqual(self.commander.GiveRasFragment(1), 3)
        self.assertEqual(self.starts(), ["ResourceAllocation"])
        self.assertEqual(self.commander.GiveRasFragment(1), 3, "a fourth does nothing")

    def test_the_newer_item_takes_a_shared_slot(self):
        self.commander.GiveItem(1, "DamageStabilization")
        self.commander.GiveItem(1, "T3Engineering")
        self.assertEqual(self.starts(), ["AdvancedEngineering", "T3Engineering"])

    def test_items_that_build_on_each_other(self):
        for first, second in (("StealthGenerator", "FAF_SelfRepairSystem"), ("FAF_SelfRepairSystem", "StealthGenerator")):
            self.start(first="url0001")
            self.commander.GiveItem(1, first)
            self.commander.GiveItem(1, second)
            self.assertEqual(self.starts(), ["StealthGenerator", "FAF_SelfRepairSystem"], first)

    def test_offers_leave_out_what_would_take_an_items_slot(self):
        self.commander.GiveItem(1, "DamageStabilization")
        self.assertFalse(self.commander.Fits(1, "AdvancedEngineering"), "both are on the left arm")
        self.assertTrue(self.commander.Fits(1, "HeavyAntiMatterCannon"))
        self.assertFalse(self.commander.Fits(1, "SomethingElse"))
        self.start()
        self.commander.GiveItem(1, "AdvancedEngineering")
        self.assertTrue(self.commander.Fits(1, "T3Engineering"), "it builds on the item")

    def test_blueprints_on_offer_are_the_banned_upgrades(self):
        self.assertEqual(set(self.commander.BlueprintsFor(1).values()), BANNED["uel0001"])
        self.commander.GiveBlueprint(1, "Shield")
        self.assertEqual(set(self.commander.BlueprintsFor(1).values()), BANNED["uel0001"] - {"Shield"})
        for unit, banned in BANNED.items():
            self.commander.Enlist(1, unit, None)
            for upgrade in banned:
                self.assertIsNotNone(self.commander.NameOf(1, upgrade), (unit, upgrade))

    def test_what_is_saved_comes_back(self):
        self.commander.GiveItem(1, "HeavyAntiMatterCannon")
        self.commander.GiveBlueprint(1, "Shield")
        for _ in range(3):
            self.commander.GiveRasFragment(1)
        saved, starts = self.commander.Pack(1), self.starts()
        self.start()
        self.assertTrue(self.commander.Unpack(1, saved))
        self.assertEqual(self.starts(), starts)
        self.assertTrue(self.may_build("uel0001", "Shield"))
        self.assertEqual(self.commander.GiveRasFragment(1), 3)

    def test_an_edited_save_gives_nothing_banned(self):
        for saved in ("{ UnitId = 'uel0001', Items = { 'Shield' }, Blueprints = {}, Fragments = 0 }",
                      "{ UnitId = 'uel0001', Items = { 'ResourceAllocation' }, Blueprints = {}, Fragments = 2 }",
                      "{ UnitId = 'uel0001', Items = {}, Blueprints = { 'ResourceAllocation' }, Fragments = 0 }",
                      "{ UnitId = 'uel0001', Items = {}, Blueprints = {}, Fragments = 9 }",
                      "{ UnitId = 'ual0001', Items = {}, Blueprints = {}, Fragments = 0 }",
                      "{ UnitId = 'uel0001' }", "'nothing'"):
            self.start()
            self.assertFalse(self.commander.Unpack(1, self.lua.eval(saved)), saved)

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
        commander.Enlist(1, "uel0001", lua.eval(ENHANCEMENTS)["uel0001"])
        commander.GiveBlueprint(1, "Shield")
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
            local screens = import('/mods/requiem/modules/sim/Screens.lua')
            screens.Pick = function(army, number, choice) table.insert(Asked, army) return false end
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

    def test_a_saved_run_goes_on_where_it_was(self):
        self.random.Seed(9)
        state = self.random.State()
        rolls = [self.random.Whole(1000) for _ in range(20)]
        self.random.Seed(10)
        self.assertTrue(self.random.Restore(state))
        self.assertEqual([self.random.Whole(1000) for _ in range(20)], rolls)
        for state in ("{ 1, 2 }", "{ 1, 2, 0.5 }", "{ -1, 2, 3 }", "{ 1, 2, 99999 }", "'x'"):
            self.assertFalse(self.random.Restore(self.lua.eval(state)), state)

    def test_some_never_repeats(self):
        self.random.Seed(5)
        picked = list(self.random.Some(self.lua.eval("{ 'a', 'b', 'c', 'd' }"), 3).values())
        self.assertEqual(len(set(picked)), 3)
        self.assertEqual(len(list(self.random.Some(self.lua.eval("{ 'a' }"), 3))), 1)


def entries(path, name):
    return list(load(f"data/{path}.lua")[1][name].values())


class Content(unittest.TestCase):
    def setUp(self):
        self.tech = entries("tech", "Technologies")
        self.relics = entries("relics", "Relics")
        self.modules = entries("modules", "Modules")
        self.events = entries("events", "Events")
        self.bonuses = entries("sectors", "Bonuses")
        self.fights = [fight for kind in ("Fights", "Elites", "Bosses") for fight in entries("sectors", kind)]
        self.units = load("data/enemies.lua")[1].Units

    def test_ids_are_unique(self):
        for things in (self.tech, self.relics, self.modules, self.events, self.bonuses, self.fights):
            ids = [thing.id for thing in things]
            self.assertEqual(len(ids), len(set(ids)))

    def test_everything_on_sale_has_a_name_a_text_and_a_price(self):
        for thing in self.tech + self.relics + self.modules:
            self.assertTrue(thing.name and thing.text and thing.price > 0, thing.id)
            if thing.better:
                self.assertTrue(thing.better.text, thing.id)

    def test_what_a_technology_needs_can_be_had(self):
        ids = {thing.id for thing in self.tech + self.relics}
        for technology in self.tech:
            for need in (technology.needs or {}).values():
                self.assertIn(need, ids, technology.id)

    def test_relics_only_give_upgrades_that_may_be_given(self):
        rules = load("data/upgrades.lua")[1].Upgrades
        for relic in self.relics:
            does = (relic.buff, relic.damage, relic.item, relic.effect)
            self.assertEqual(sum(bool(part) for part in does), 1, relic.id)
            self.assertEqual(bool(relic.buff or relic.damage), bool(relic.on), relic.id)
            for version in (relic, relic.better):
                for unit, upgrade in ((version and version.item) or {}).items():
                    self.assertEqual(rules[unit][upgrade], "start", relic.id)

    def test_a_workshop_improves_a_relic_the_way_it_works(self):
        for relic in self.relics:
            for how in ("buff", "damage", "item"):
                if relic.better:
                    self.assertEqual(bool(relic.better[how]), bool(relic[how]), relic.id)

    def test_every_enemy_exists_for_all_four_factions(self):
        for kind, ids in self.units.items():
            self.assertEqual(len(list(ids)), 4, kind)
        items = {None, *(relic.id for relic in self.relics if relic.item)}
        used = {send[1] for style in entries("opponents", "Styles") for act in style.sends.values() for send in act.values()}
        for fight in self.fights:
            used |= {part[1] for part in fight.base.values()}
            if fight.target:
                used |= {fight.target.unit, *(guard[1] for guard in fight.target.guards.values())}
                self.assertIn(fight.target.upgrade, items)
        for kind in used:
            self.assertIsNotNone(self.units[kind], kind)

    def test_every_fight_can_be_won(self):
        """What each kind of goal needs. A base without a factory would end the waves at once."""
        needs = {"hold": "time", "protect": "time", "seize": "time", "hunt": "target", "destroy": "base"}
        for fight in self.fights:
            self.assertTrue(fight[needs[fight.goal]], fight.id)
            self.assertIn("factory", [part[1] for part in fight.base.values()], fight.id)
            self.assertTrue(any(fight.goal in bonus["with"].values() for bonus in self.bonuses), fight.id)
        self.assertEqual({fight.goal for fight in self.fights}, set(needs))

    def test_targets_have_a_health_for_the_acts_they_are_in(self):
        bosses = entries("sectors", "Bosses")
        self.assertEqual(len(bosses), 3)
        for act, boss in enumerate(bosses, 1):
            self.assertGreater(boss.target.health[act], 0)
        for fight in entries("sectors", "Fights") + entries("sectors", "Elites"):
            if fight.target:
                self.assertEqual(len(list(fight.target.health)), 3, fight.id)

    def test_styles_send_something_in_every_act(self):
        for style in entries("opponents", "Styles"):
            self.assertEqual(len(list(style.sends)), 3, style.id)
        waves = [wave.mass for wave in entries("opponents", "Waves")]
        self.assertEqual(waves, sorted(waves))

    def test_no_event_gives_a_fragment(self):
        kinds = {None, "tech", "relic", "module", "blueprint"}
        for event in self.events:
            for option in event.options.values():
                self.assertIn(option.give, kinds, event.id)
        self.assertNotIn("Fragment", (MOD / "modules/sim/Events.lua").read_text(encoding="utf-8"))

    def test_every_event_can_be_left_for_nothing(self):
        for event in self.events:
            self.assertTrue(any((option.rq or 0) >= 0 for option in event.options.values()), event.id)


class Waves(unittest.TestCase):
    COSTS = {"scout": 12, "tank": 56, "heavy_tank": 200}

    def wave(self, seed, mass):
        lua, enemies = load("modules/sim/Enemies.lua")
        lua.eval("import")("/mods/requiem/modules/sim/Random.lua").Seed(seed)
        sends = lua.eval("{ { 'scout', 1 }, { 'tank', 3 }, { 'heavy_tank', 1 } }")
        return list(enemies.WaveOf(sends, mass, lambda kind: self.COSTS[kind]).values())

    def test_a_wave_costs_what_it_may(self):
        for seed in range(1, 40):
            wave = self.wave(seed, 600)
            cost = sum(self.COSTS[kind] for kind in wave)
            self.assertLessEqual(cost, 600)
            self.assertTrue(cost > 600 - 12 or len(wave) == 24, (cost, len(wave)))

    def test_a_wave_is_never_empty_or_endless(self):
        self.assertEqual(self.wave(1, 5), ["scout"])
        self.assertEqual(len(self.wave(1, 1e6)), 24)


class Screens(unittest.TestCase):
    def setUp(self):
        self.lua, self.screens = load("modules/sim/Screens.lua")
        self.lua.execute("Picked = {}")
        self.screens.StartRun()
        self.show = self.lua.eval("""function(screens, army, after)
            screens.Show(army, { Title = 'x', Choices = { {}, { Off = true }, {} },
                OnPick = function(who, choice) table.insert(Picked, who .. ' ' .. choice) return after end })
        end""")

    def test_only_what_is_offered_can_be_picked(self):
        self.show(self.screens, 1, None)
        number = self.screens.Describe(1).Number
        for wrong in ((number, 4), (number, 0), (number, "1"), (number, 2), (number + 1, 1), (None, 1), (number, None)):
            self.assertFalse(self.screens.Pick(1, *wrong), wrong)
        self.assertFalse(self.screens.Pick(2, number, 1), "somebody else's")
        self.assertFalse(self.screens.AllDone(self.lua.eval("{ 2, 1 }")))
        self.assertTrue(self.screens.Pick(1, number, 3))
        self.assertFalse(self.screens.Pick(1, number, 3), "twice")
        self.assertTrue(self.screens.AllDone(self.lua.eval("{ 2, 1 }")))
        self.assertEqual(list(self.lua.globals().Picked.values()), ["1 3"])

    def test_one_screen_can_lead_to_the_next(self):
        self.show(self.screens, 1, self.lua.eval("{ Title = 'y', Choices = { {} }, OnPick = function() end }"))
        first = self.screens.Describe(1).Number
        self.assertTrue(self.screens.Pick(1, first, 1))
        self.assertEqual(self.screens.Describe(1).Title, "y")
        self.assertFalse(self.screens.Pick(1, first, 1), "a second click on the old one")


class World(unittest.TestCase):
    """The parts that share a run: money, goods, the merchant, the route, events and saving."""

    def setUp(self):
        self.lua = game()
        self.lua.execute("""
            ArmyBrains = { { Nickname = 'One' }, { Nickname = 'Two' } }
            -- Sets of units, which can be added, multiplied and subtracted.
            local set = {}
            local function same() return set end
            setmetatable(set, { __add = same, __mul = same, __sub = same })
            categories = setmetatable({}, { __index = same })
            local framework = import('/lua/scenarioframework.lua')
            framework.AddRestriction = function() end
            framework.RemoveRestriction = function() end
        """)
        self.at("Random").Seed(7)
        self.reset()

    def at(self, name):
        return self.lua.eval("import")(f"/mods/requiem/modules/sim/{name}.lua")

    def reset(self, act=1):
        self.at("Commander").StartRun()
        self.at("Screens").StartRun()
        self.at("Events").StartRun()
        self.at("Tech").StartAct(act)
        for army in (1, 2):
            self.at("Commander").Enlist(army, "uel0001", self.lua.eval(ENHANCEMENTS)["uel0001"])
            for owner in ("Tech", "Relics", "Modules"):
                self.at(owner).Reset(army)
            self.at("Wallet").Set(army, 0)
        self.at("Route").StartAct(act)

    def armies(self):
        return self.lua.eval("{ 1, 2 }")

    def pick(self, army, choice):
        screens = self.at("Screens")
        return screens.Pick(army, screens.Describe(army).Number, choice)

    def names(self, army):
        return [choice.Name for choice in self.at("Screens").Describe(army).Choices.values()]

    def test_money(self):
        wallet = self.at("Wallet")
        self.assertEqual(wallet.Earn(1, 50), 50)
        self.assertFalse(wallet.Pay(1, 51))
        self.assertFalse(wallet.Pay(1, -5))
        self.assertTrue(wallet.Give(1, 2, 20))
        self.assertFalse(wallet.Give(1, 1, 20), "to yourself")
        self.assertFalse(wallet.Give(1, 3, 20), "to nobody")
        self.assertEqual((wallet.Of(1), wallet.Of(2)), (30, 20))
        self.at("Relics").Give(1, "quartermaster")
        self.assertEqual(wallet.Earn(1, 50), 62)

    def test_rewards_are_one_of_three(self):
        self.at("Screens").Show(1, self.at("Rewards").Screen(1, self.lua.eval("{ 'tech' }"), ""))
        self.assertEqual(len(self.names(1)), 3)
        self.assertTrue(self.pick(1, 2))
        self.assertIsNone(self.at("Screens").Describe(1))
        self.assertEqual([len(list(self.at("Tech").OwnedBy(army))) for army in (1, 2)], [1, 0])

    def test_nothing_is_offered_twice_and_it_runs_out(self):
        goods = self.at("Goods")
        for kind in ("tech", "relic", "module", "blueprint"):
            seen = set()
            while found := list(goods.Roll(1, kind, 1).values()):
                self.assertNotIn(found[0], seen)
                seen.add(found[0])
                goods.Kinds[kind].Give(1, found[0])
            self.assertGreater(len(seen), 4, kind)
        # The rest of the technologies come in act 2.
        self.assertIsNone(self.at("Rewards").Screen(1, self.lua.eval("{ 'tech', 'relic', 'module' }"), ""))

    def test_the_merchant(self):
        wallet, shop = self.at("Wallet"), self.at("Shop")
        wallet.Set(1, 400)
        self.at("Screens").Show(1, shop.Screen(1, self.armies()))
        choices = list(self.at("Screens").Describe(1).Choices.values())
        self.assertEqual([choice.Name for choice in choices if choice.Button], ["New stock: 20 RQ", "Give Two 25 RQ", "Leave"])
        self.assertTrue(self.pick(1, 1))
        self.assertEqual(wallet.Of(1), 400 - choices[0].Price)
        self.assertFalse(self.pick(1, 1), "it's sold")
        self.assertTrue(self.pick(1, self.names(1).index("New stock: 20 RQ") + 1))
        self.assertIn("New stock: 30 RQ", self.names(1))
        self.assertTrue(self.pick(1, self.names(1).index("Give Two 25 RQ") + 1))
        self.assertEqual(wallet.Of(2), 25)
        wallet.Set(1, 0)
        self.at("Screens").Show(1, shop.Screen(1, self.armies()))
        self.assertFalse(self.pick(1, 1), "not without money")
        self.assertTrue(self.pick(1, len(self.names(1))))
        self.assertIsNone(self.at("Screens").Describe(1))

    def die(self, difficulty, rq=101, relics=("plating", "gun")):
        """A player with these dies. Returns their RQ, relics and starting upgrades afterwards."""
        self.reset()
        self.at("Wallet").Set(1, rq)
        self.at("Wallet").Set(2, 40)
        for relic in relics:
            self.at("Relics").Give(1, relic)
        self.at("Screens").Show(1, self.at("Deaths").Screen(1, difficulty))
        self.assertEqual(self.names(1), ["Continue"])
        self.assertTrue(self.pick(1, 1))
        self.assertEqual(self.at("Wallet").Of(2), 40, "it's the player's own loss")
        return (self.at("Wallet").Of(1), list(self.at("Relics").OwnedBy(1).values()),
                list(self.at("Commander").StartingUpgrades(1).values()))

    def test_a_death_costs_more_on_a_higher_difficulty(self):
        self.assertEqual(self.die("easy"), (101, ["plating", "gun"], ["HeavyAntiMatterCannon"]))
        self.assertEqual(self.die("normal"), (51, ["plating", "gun"], ["HeavyAntiMatterCannon"]))
        self.assertEqual(self.die("hard"), (51, ["plating"], []), "the relic's upgrade goes with it")

    def test_a_death_without_anything_to_lose(self):
        for difficulty in ("easy", "normal", "hard"):
            self.assertEqual(self.die(difficulty, rq=0, relics=()), (0, [], []))

    def test_an_improved_relic_is_lost_whole(self):
        self.reset()
        self.at("Relics").Give(1, "engineering")
        self.at("Relics").Improve(1, "engineering")
        self.assertEqual(list(self.at("Commander").StartingUpgrades(1).values()), ["AdvancedEngineering", "T3Engineering"])
        self.assertEqual(self.at("Relics").TakeNewest(1), "engineering")
        self.assertEqual(list(self.at("Commander").StartingUpgrades(1).values()), [])
        self.at("Relics").Give(1, "engineering")
        self.assertFalse(self.at("Relics").IsImproved(1, "engineering"), "found again, it's as new")

    def test_every_difficulty_says_what_a_death_costs(self):
        deaths = load("data/route.lua")[1].Deaths
        self.assertEqual(set(deaths), set(load("data/opponents.lua")[1].Strength.difficulty))
        costs = [(deaths[name].rq, deaths[name].relics) for name in ("easy", "normal", "hard")]
        self.assertEqual(costs[0], (0, 0), "on easy it's the rewards alone")
        for lower, higher in zip(costs, costs[1:]):
            self.assertTrue(higher[0] >= lower[0] and higher[1] >= lower[1] and higher != lower)

    def test_the_workshop_improves_once(self):
        self.at("Relics").Give(1, "plating")
        self.at("Modules").Give(1, "t2_mex")
        for expected in (["Thick plating", "T2 extractor", "Leave"], ["T2 extractor", "Leave"], ["Leave"]):
            self.at("Screens").Show(1, self.at("Workshop").Screen(1))
            self.assertEqual(self.names(1), expected)
            self.assertTrue(self.pick(1, 1))
        self.assertTrue(self.at("Relics").IsImproved(1, "plating"))
        self.assertTrue(self.at("Modules").IsImproved(1, "t2_mex"))

    def test_events_do_what_they_say(self):
        events = self.at("Events")
        for event in self.lua.eval("import")("/mods/requiem/data/events.lua").Events.values():
            for number, option in event.options.items():
                self.reset()
                self.at("Wallet").Set(1, 100)
                self.at("Screens").Show(1, events.Screen(1, event))
                self.assertTrue(self.pick(1, number), (event.id, number))
                self.assertAlmostEqual(events.PressureNow(), option.pressure or 0)
                if not option.gamble:
                    self.assertEqual(self.at("Wallet").Of(1), 100 + (option.rq or 0), (event.id, number))
                given = {"tech": "Tech", "relic": "Relics", "module": "Modules"}.get(option.give)
                if given:
                    self.assertEqual(len(list(self.at(given).OwnedBy(1))), 1, event.id)
                self.assertTrue(self.pick(1, 1), "and then the result is read")
        self.assertGreaterEqual(events.TakePressure(), 0)
        self.assertEqual(events.PressureNow(), 0, "it counts for one fight")

    def test_every_route_reaches_the_boss(self):
        data = load("data/route.lua")[1]
        route = self.at("Route")
        stops = list(data.Stops.values())
        self.assertEqual(len(list(data.SectorOfStop)), len(stops))
        for act in (1, 2, 3):
            route.StartAct(act)
            reached = {1}
            for stop, places in enumerate(stops, 1):
                self.assertEqual(reached, set(places), f"every place at stop {stop} can be reached")
                following = set()
                for place in reached:
                    route.GoTo(stop, place)
                    fights = route.KindHere() in ("fight", "elite", "boss")
                    self.assertEqual(bool(route.FightHere()), fights)
                    self.assertFalse(fights and stop == 4, "stop 3 has its sector")
                    following |= set(places[place].to.values())
                reached = following
            self.assertEqual(route.KindHere(), "boss")
            self.assertTrue(route.AtEnd())

    def vote(self, *votes):
        """Both players vote after the first fight of an act. Returns where the group goes."""
        route = self.at("Route")
        route.StartAct(1)
        for army, place in enumerate(votes, 1):
            self.at("Screens").Show(army, route.Screen(army, lambda: None))
            self.assertTrue(self.pick(army, place))
        route.Decide(self.armies())
        self.assertEqual(route.Where()[0], 2)
        return route.Where()[1]

    def test_votes_are_counted(self):
        self.assertEqual((self.vote(2, 2), self.vote(3, 3)), (2, 3))
        self.assertEqual({self.vote(1, 3) for _ in range(40)}, {1, 3}, "a tie can go either way, and nowhere else")

    def test_a_place_that_cannot_be_reached_cannot_be_voted_for(self):
        route = self.at("Route")
        route.GoTo(2, 1)
        self.at("Screens").Show(1, route.Screen(1, lambda: None))
        self.assertEqual([self.pick(1, place) for place in (3, 2, 1)], [False, False, True])

    def saved(self, done=False):
        """A run with a bit of everything, packed, and copied as a player's profile would copy it."""
        self.reset()
        self.at("Tech").Give(1, "air")
        self.at("Relics").Give(1, "gun")
        self.at("Relics").Give(2, "plating")
        self.at("Relics").Improve(2, "plating")
        self.at("Modules").Give(1, "hydro")
        self.at("Commander").GiveRasFragment(1)
        self.at("Wallet").Set(1, 123)
        self.at("Route").GoTo(3, 2)
        copy = self.lua.eval("function(copy, t) if type(t) ~= 'table' then return t end "
                             "local new = {} for k, v in pairs(t) do new[k] = copy(copy, v) end return new end")
        return copy(copy, self.at("Save").Pack(1, self.armies(), done))

    def test_a_run_can_be_continued(self):
        saved = self.saved()
        fight = self.at("Route").FightHere().id
        self.reset()
        self.at("Random").Seed(1)
        self.assertIsNone(self.at("Save").Unpack(1, self.armies(), saved))
        self.assertEqual(self.at("Route").Where(), (3, 2))
        self.assertEqual(self.at("Route").FightHere().id, fight)
        self.assertEqual(list(self.at("Tech").OwnedBy(1).values()), ["air"])
        self.assertEqual(list(self.at("Commander").StartingUpgrades(1).values()), ["HeavyAntiMatterCannon"])
        self.assertTrue(self.at("Relics").IsImproved(2, "plating"))
        self.assertEqual(self.at("Commander").Pack(1).Fragments, 1)
        self.assertEqual((self.at("Wallet").Of(1), self.at("Wallet").Of(2)), (123, 0))

    def test_a_finished_act_goes_on_in_the_next(self):
        saved = self.saved(done=True)
        self.reset()
        self.assertIn("act 2", self.at("Save").Unpack(1, self.armies(), saved))
        self.reset(act=2)
        self.assertIsNone(self.at("Save").Unpack(2, self.armies(), saved))
        self.assertEqual(self.at("Route").Where(), (1, 1))

    def test_a_run_that_is_not_possible_is_refused(self):
        self.assertIn("2 player(s)", self.at("Save").Unpack(1, self.lua.eval("{ 1 }"), self.saved()))
        edits = ("s.Format = 0", "s.Players = nil", "s.Players[1] = 1", "s.Players[1].Rq = -5", "s.Players[1].Rq = 0.5",
                 "s.Players[1].Rq = 1e9", "s.Players[1].Tech = { 'nothing' }", "s.Players[1].Relics = { 5 }",
                 "s.Players[2].BetterRelics = { 'vanguard' }", "s.Players[1].Modules = nil", "s.Random = nil",
                 "s.Route.Stop = 9", "s.Route.Place = 'x'", "s.Route.Rolled[1][1] = 'nowhere'",
                 "s.Players[1].Commander.Items = { 'Shield' }", "s.Players[1].Commander.UnitId = 'ual0001'")
        for edit in edits:
            saved = self.saved()
            self.lua.eval(f"function(s) {edit} end")(saved)
            self.reset()
            self.assertIsNotNone(self.at("Save").Unpack(1, self.armies(), saved), edit)
        for nothing in ("nil", "{}", "false", "'x'"):
            self.assertIsNotNone(self.at("Save").Unpack(1, self.armies(), self.lua.eval(nothing)), nothing)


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

    def test_what_base_modules_do(self):
        lua, base = load("modules/sim/Base.lua")
        modules = lua.eval("import")("/mods/requiem/modules/sim/Modules.lua")
        for module in entries("modules", "Modules"):
            for improve in (False, True) if module.better else (False,):
                modules.Reset(1)
                before = sorted(base.PartsOf(1, 1, 1).values())
                modules.Give(1, module.id)
                if improve:
                    modules.Improve(1, module.id)
                after = list(base.PartsOf(1, 1, 1).values())
                self.assertNotEqual(sorted(after), before, module.id)
                self.assertGreaterEqual(len(after), len(before), module.id)
                for part in after:
                    self.assertIsNotNone(base.UnitIdOf(1, part), (module.id, part))
                deposits = [part in ("mex", "t2Mex", "hydro") for part in after]
                self.assertEqual(deposits, sorted(deposits, reverse=True), "what needs a deposit comes first")


class Maps(unittest.TestCase):
    """The places the mod asks a map for (modules/sim/Places.lua). dev/maps.py made them."""

    def test_every_sector_has_its_places(self):
        folders = sorted((REPO / "maps").iterdir())
        self.assertEqual([folder.name.split(".")[0] for folder in folders], ["requiem_act1", "requiem_act2", "requiem_act3"])
        for act, folder in enumerate(folders, 1):
            name = folder.name.split(".")[0]
            save = (folder / f"{name}_save.lua").read_text(encoding="utf-8")
            scenario = (folder / f"{name}_scenario.lua").read_text(encoding="utf-8")
            self.assertIn(f"requiem = {{ act = {act} }}", scenario)
            for number in range(1, 9):
                self.assertRegex(save, rf"\['ARMY_{number}'\] = \{{ \['type'\]", "where the lobby shows a player")
                self.assertTrue(f"'ARMY_{number}'" in scenario and f"REQUIEM_{number}" in scenario, (name, number))
            places = {}
            for line in save.split("\n"):
                place = re.match(r"\s*\['S(\d)_(\w+)'\]", line)
                if place:
                    x, z = re.search(r"\['position'\] = VECTOR3\(([\d.]+), [\d.]+, ([\d.]+)\)", line).groups()
                    places.setdefault(place[1], {})[place[2]] = (float(x) // 512, float(z) // 512)
            names = {"Zone", *(f"{kind}{n}" for kind in "PE" for n in range(1, 9)), *(f"F{n}" for n in range(1, 5))}
            self.assertEqual({sector: set(there) for sector, there in places.items()}, {sector: names for sector in "1234"}, name)
            quarters = [set(there.values()) for there in places.values()]
            self.assertEqual([len(quarter) for quarter in quarters], [1] * 4, "each sector stays in its quarter")
            self.assertEqual(len(set.union(*quarters)), 4, "and has it alone")


class Files(unittest.TestCase):
    def test_every_file_is_lua(self):
        """The interface's files don't run here, so at least they have to compile."""
        compiles = lua51.LuaRuntime().eval("function(text, name) local _, problem = loadstring(text, name) return problem end")
        for folder in (MOD, REPO / "maps", REPO / "tests", REPO / "dev"):
            for path in folder.rglob("*.lua"):
                self.assertIsNone(compiles(path.read_text(encoding="utf-8"), "@" + path.name))

    def test_lua_the_original_game_reads(self):
        """`#` starts a comment there and `%` is an error: use table.getn and math.mod."""
        for path in [*MOD.rglob("*.lua"), *(REPO / "maps").rglob("*.lua")]:
            code = re.sub(r"--\[\[.*?\]\]|--[^\n]*|'(?:\\.|[^'\\\n])*'|\"(?:\\.|[^\"\\\n])*\"", "", path.read_text(encoding="utf-8"), flags=re.S)
            self.assertNotRegex(code, r"[#%]", path.name)

    def test_faf_would_load_the_folders(self):
        """What FAF's init file asks of a map folder, and the lobby of a mod."""
        self.assertTrue((MOD / "mod_info.lua").is_file())
        for folder in (REPO / "maps").iterdir():
            name = folder.name.split(".")[0]
            for ending in (".scmap", "_save.lua", "_scenario.lua", "_script.lua"):
                self.assertTrue((folder / (name + ending)).is_file(), name + ending)

    def test_the_installer_knows_its_own_copies(self):
        """dev/requiem.ps1 only replaces a folder that has these texts in it."""
        script = (REPO / "dev" / "requiem.ps1").read_text(encoding="utf-8")
        marks = set(re.findall(r"'([\w.*]+\.lua)' '([^']+)'", script))
        self.assertEqual({file for file, _ in marks}, {"mod_info.lua", "*_scenario.lua"})
        for file, text in marks:
            for found in [*MOD.rglob(file), *(REPO / "maps").rglob(file)]:
                self.assertIn(text, found.read_text(encoding="utf-8"), found.name)

    def test_players_get_debugging_off(self):
        """And the installer for developers finds the line it switches."""
        options = list(load("lua/AI/LobbyOptions/lobbyoptions.lua")[1].AIOpts.values())
        debugging = next(option for option in options if option.key == "RequiemDebug")
        self.assertEqual(debugging["values"][debugging.default].key, "off")
        line, switched = re.search(r"Replace\('(default[^']+)', '([^']+)'\)", (REPO / "dev" / "requiem.ps1").read_text(encoding="utf-8")).groups()
        text = (MOD / "lua/AI/LobbyOptions/lobbyoptions.lua").read_text(encoding="utf-8")
        self.assertEqual((text.count(line), switched), (1, line.replace("1", "2")))

    def test_the_map_scripts_know_the_mod(self):
        name = re.search(r'^name = "([^"]+)"', (MOD / "mod_info.lua").read_text(encoding="utf-8"), re.M)[1]
        for path in (REPO / "maps").rglob("*_script.lua"):
            self.assertIn(f"mod.name == '{name}'", path.read_text(encoding="utf-8"), path.name)

    def test_every_debug_button_does_something(self):
        panel = (MOD / "modules/ui/Debug.lua").read_text(encoding="utf-8")
        buttons = set(re.findall(r"^    \{ '[^']+', '(\w+)' \},$", panel, re.M)) | set(re.findall(r"Gifts\(\w+, '(\w+)'\)", panel))
        sim = (MOD / "modules/sim/Debug.lua").read_text(encoding="utf-8")
        gifts = re.search(r"for _, kind in ipairs\(\{ (.+?) \}\) do", sim)[1]
        commands = set(re.findall(r"^function Commands\.(\w+)", sim, re.M)) | set(re.findall(r"'(\w+)'", gifts))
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
            for part in load("data/bases.lua")[1].Parts:
                self.blueprint(base.UnitIdOf(faction, part))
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
