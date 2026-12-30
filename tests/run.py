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
import struct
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
MASS = {"mex": 36, "hydro": 160, "power": 75, "landFactory": 240, "airFactory": 210, "engineer": 52,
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
    g.read_file = lambda path: (REPO / path.lstrip("/")).read_text(encoding="utf-8") if path.startswith("/mods/requiem/") else ""
    lua.execute("""
        local modules = {}
        function import(path)
            if not modules[path] then
                -- As in the game, reading a global that nobody has set is an error.
                local env = setmetatable({}, { __index = function(_, name)
                    local value = _G[name]
                    if value == nil then
                        error('access to nonexistent global variable "' .. name .. '"', 2)
                    end
                    return value
                end })
                modules[path] = env
                setfenv(assert(loadstring(read_file(path), '@' .. path)), env)()
            end
            return modules[path]
        end
        -- Lua 5.1 has these and the original game hasn't.
        xpcall, select, newproxy, require, module, load = nil, nil, nil, nil, nil, nil
        math.fmod, math.modf, math.huge, table.maxn, coroutine.running = nil, nil, nil, nil, nil
        string.match, string.gmatch, string.reverse = nil, nil, nil
        Warnings, Logs = {}, {}
        function WARN(text) table.insert(Warnings, text) end
        function LOG(text) table.insert(Logs, text) end
        function GetGameTimeSeconds() return 83 end
        function Random() return 1 end
        function BuffBlueprint() end
        ScenarioInfo = { ArmySetup = {}, Options = {} }
        import('/lua/game.lua').IsRestricted = function() return false end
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
        self.commander.StartRun(3)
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

    def test_a_longer_run_takes_more_fragments(self):
        self.commander.StartRun(5)
        self.commander.Enlist(1, "uel0001", self.enhancements["uel0001"])
        for have in range(1, 6):
            self.assertEqual(self.starts(), [])
            self.assertEqual(self.commander.GiveRasFragment(1), have)
        self.assertEqual(self.starts(), ["ResourceAllocation"])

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
        self.assertTrue(self.may_build("uel0001", "Shield", army=3, brain="AI"), "an opponent's")
        self.assertFalse(self.may_build("uel0001", "Shield", army=2, brain="AI"), "but not a teammate's")

    def test_an_ordinary_game_is_left_alone(self):
        self.lua, self.commander = load("modules/sim/Commander.lua")
        self.enhancements = self.lua.eval(ENHANCEMENTS)
        self.assertTrue(self.may_build("uel0001", "Shield"))


class Hooks(unittest.TestCase):
    def test_a_locked_upgrade_fails_as_faf_fails_a_restricted_one(self):
        lua, commander = load("modules/sim/Commander.lua")
        commander.StartRun(3)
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


def styles():
    """Every style of opponent, the ones only one faction has included."""
    own = load("data/opponents.lua")[1].OwnStyles
    return entries("opponents", "Styles") + [style for each in own.values() for style in each.values()]


def our_units():
    """The ids of the units this mod adds."""
    return sorted(folder.name for folder in (MOD / "units").iterdir())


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
            # A buff and damage can go together, as they do for the glass cannon.
            does = (relic.buff or relic.damage, relic.veteran, relic.item, relic.effect)
            self.assertEqual(sum(bool(part) for part in does), 1, relic.id)
            self.assertEqual(bool(relic.buff or relic.damage or relic.veteran), bool(relic.on), relic.id)
            for version in (relic, relic.better):
                for unit, upgrade in ((version and version.item) or {}).items():
                    self.assertEqual(rules[unit][upgrade], "start", relic.id)

    def test_a_workshop_improves_a_relic_the_way_it_works(self):
        for relic in self.relics:
            for how in ("buff", "veteran", "item"):
                if relic.better:
                    self.assertEqual(bool(relic.better[how]), bool(relic[how]), relic.id)
            if relic.better and relic.damage:
                self.assertGreater(relic.better.damage, relic.damage, relic.id)

    def test_every_enemy_exists_for_every_faction(self):
        for kind, ids in self.units.items():
            self.assertEqual(len(list(ids)), len(entries("enemies", "Factions")), kind)
        items = {None, *(relic.id for relic in self.relics if relic.item)}
        used = {send[1] for style in styles() for act in style.sends.values() for send in act.values()}
        for fight in self.fights:
            if fight.target:
                guards = [fight.target.guards] if fight.target.guards else fight.target.guardsIn.values()
                used |= {fight.target.unit, *(guard[1] for each in guards for guard in each.values())}
                self.assertIn(fight.target.upgrade, items)
        used |= {part[1] for post in entries("sectors", "Posts") for part in post.values()}
        used |= {guard[1] for fight in self.fights if fight.guards for act in fight.guards.values() for guard in act.values()}
        for kind in used:
            self.assertIsNotNone(self.units[kind], kind)

    def test_every_fight_can_be_won(self):
        """What each kind of goal needs. A base without a factory would end the waves at once."""
        acts = load("data/route.lua")[1].MostActs
        needs = {"hold": ["time"], "protect": ["time", "health"], "seize": ["time"], "hunt": ["target"], "destroy": ["base"],
                 "convoy": ["convoys", "trucks", "first", "every", "health", "escape", "guards"], "capture": ["time", "health"], "escort": ["base"],
                 "domination": ["time"], "beacons": ["posts", "health"], "repair": ["health"]}
        for fight in self.fights:
            for need in needs[fight.goal]:
                self.assertTrue(fight[need], (fight.id, need))
                if need in ("time", "escape"):
                    self.assertEqual(set(fight[need]), {"easy", "normal", "hard"}, fight.id)
                elif need in ("health", "guards") and fight.goal in ("convoy", "capture", "beacons", "repair"):
                    self.assertEqual(len(list(fight[need])), acts, (fight.id, need))
            self.assertIn(fight.base, dict(load("data/strongholds.lua")[1].Kinds), fight.id)
            self.assertTrue(any(fight.goal in bonus["with"].values() for bonus in self.bonuses), fight.id)
        self.assertEqual({fight.goal for fight in self.fights}, set(needs))
        self.assertEqual({goal for bonus in self.bonuses for goal in bonus["with"].values()}, set(needs))
        self.assertEqual(len(entries("sectors", "Posts")), acts)

    def test_bonus_goals_fit_every_act(self):
        acts = load("data/route.lua")[1].MostActs
        known = load("modules/sim/Bonuses.lua")[1].Bonus
        for bonus in [*self.bonuses, *(one for kind in load("data/sectors.lua")[1].Settlements.values() for one in kind.values())]:
            self.assertTrue(known[bonus.id] and known[bonus.id].Check, bonus.id)
            for value in bonus.values():
                if not isinstance(value, (int, float, str)) and all(isinstance(one, (int, float)) for one in value.values()):
                    self.assertEqual(len(list(value)), acts, bonus.id)
        for goal in {fight.goal for fight in self.fights}:
            fitting = [bonus.id for bonus in self.bonuses if goal in bonus["with"].values() and not known[bonus.id].Possible]
            self.assertGreaterEqual(len(fitting), 3, f"{goal}, whatever is on the map")

    def test_targets_have_a_health_for_the_acts_they_are_in(self):
        acts = load("data/route.lua")[1].MostActs
        *bosses, last = entries("sectors", "Bosses")
        self.assertEqual(len(bosses), acts - 1, "one for every act that can come before the last")
        for act, boss in enumerate(bosses, 1):
            self.assertGreater(boss.target.health[act], 0)
        for fight in [last, *entries("sectors", "Fights"), *entries("sectors", "Elites")]:
            if fight.target:
                self.assertEqual(len(list(fight.target.health)), acts, fight.id)
        self.assertEqual(len(list(last.target.guardsIn)), acts)

    def test_styles_send_something_in_every_act(self):
        for style in styles():
            self.assertEqual(len(list(style.sends)), 3, style.id)
        self.assertLessEqual(set(load("data/opponents.lua")[1].OwnStyles), set(entries("enemies", "Factions")))
        waves = [wave.mass for wave in entries("opponents", "Waves")]
        self.assertEqual(waves, sorted(waves))
        self.assertEqual(len(waves), load("data/route.lua")[1].MostActs)

    def test_no_event_gives_a_fragment(self):
        kinds = {None, "tech", "relic", "module", "blueprint"}
        for event in self.events:
            for option in event.options.values():
                self.assertIn(option.give, kinds, event.id)
        self.assertNotIn("Fragment", (MOD / "modules/sim/Events.lua").read_text(encoding="utf-8"))

    def test_every_event_can_be_left_for_nothing(self):
        for event in self.events:
            self.assertTrue(any((option.coins or 0) >= 0 for option in event.options.values()), event.id)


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


class Opponents(unittest.TestCase):
    """Who an opponent turns out to be."""

    def settled(self, seeds, only=None):
        lua, enemies = load("modules/sim/Enemies.lua")
        lua.execute("""
            function SetArmyColor() end
            function SetIgnoreArmyUnitCap() end
            function SetAlliance() end
            local unit = { SetCapturable = function() end }
            ArmyBrains = { { Name = 'REQUIEM_1', Army = 1, CreateUnitNearSpot = function(self, id) table.insert(Placed, id) return unit end } }
        """)
        enemies.StartRun()
        enemies.FightOnly(only)
        found = []
        for seed in range(1, seeds + 1):
            lua.execute("Placed = {}")
            lua.eval("import")("/mods/requiem/modules/sim/Random.lua").Seed(seed)
            enemies.Settle(1, lua.eval("{ 10, 10 }"), lua.eval("{ 90, 90 }"))
            opponent = enemies.Active()[1]
            for kind in ("factory", "tank"):
                enemies.Place(opponent, kind, lua.eval("{ 10, 10 }"))
            found.append((opponent.Faction, opponent.Style.name, tuple(lua.eval("Placed").values())))
        return found

    def test_every_faction_comes_with_its_own_units_and_styles(self):
        names = entries("enemies", "Factions")
        units = load("data/enemies.lua")[1].Units
        own = load("data/opponents.lua")[1].OwnStyles
        found = self.settled(300)
        for number, name in enumerate(names, 1):
            theirs = [one for one in found if one[0] == number]
            self.assertGreater(len(theirs), 300 / len(names) / 2, name)
            self.assertEqual({one[2] for one in theirs}, {(units.factory[number], units.tank[number])})
            expected = own[name].values() if own[name] else entries("opponents", "Styles")
            self.assertEqual({one[1] for one in theirs}, {style.name for style in expected}, name)

    def test_one_faction_can_be_chosen(self):
        self.assertEqual({one[0] for one in self.settled(20, only=5)}, {5})

    def test_the_lobby_offers_every_faction(self):
        _, enemies = load("modules/sim/Enemies.lua")
        options = {option.key: option for option in load("lua/AI/LobbyOptions/lobbyoptions.lua")[1].AIOpts.values()}
        first, *keys = [value.key for value in options["RequiemEnemy"]["values"].values()]
        self.assertEqual(first, "random")
        self.assertEqual(keys, entries("enemies", "Factions"))
        for number, key in enumerate(keys, 1):
            self.assertTrue(enemies.FightOnlyNamed(key))
            self.assertEqual(enemies.FightsOnly(), number)
        for key in ("random", None):
            self.assertFalse(enemies.FightOnlyNamed(key))
            self.assertIsNone(enemies.FightsOnly())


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


class Shared(unittest.TestCase):
    """The parts that share a run, with a stand-in for the game around them."""

    def setUp(self):
        self.lua = game()
        self.lua.execute("""
            local function faction() return 1 end
            ArmyBrains = { { Nickname = 'One', GetFactionIndex = faction }, { Nickname = 'Two', GetFactionIndex = faction } }
            -- Sets of units, which can be added, multiplied and subtracted.
            local set = {}
            local function same() return set end
            setmetatable(set, { __add = same, __mul = same, __sub = same })
            categories = setmetatable({}, { __index = same })
            local framework = import('/lua/scenarioframework.lua')
            framework.AddRestriction = function() end
            framework.RemoveRestriction = function() end
            -- A map: a big sector, two long ones and a small one.
            local sectors = {}
            for i, size in ipairs({ { 640, 640, 8 }, { 384, 640, 8 }, { 640, 384, 8 }, { 384, 384, 4 } }) do
                sectors[i] = { x = 0, z = 0, width = size[1], height = size[2], places = size[3], ground = 'Ground ' .. i }
            end
            ScenarioInfo = { requiem = { act = 1, map = 'act1', sectors = sectors } }
        """)
        self.data = self.lua.eval("import")("/mods/requiem/data/route.lua")
        self.at("Random").Seed(7)
        self.reset()

    def at(self, name):
        return self.lua.eval("import")(f"/mods/requiem/modules/sim/{name}.lua")

    def reset(self, act=1, length=5, acts=3, campaign=False):
        self.at("Record").StartRun(self.armies())
        self.at("Burdens").StartRun()
        self.at("Expedition").StartRun()
        self.at("Story").StartRun(self.lua.eval("{}"))
        self.at("Route").StartRun(length, acts, campaign)
        self.at("Commander").StartRun(self.at("Route").FragmentsForRas())
        self.at("Screens").StartRun()
        self.at("Events").StartRun()
        self.at("Tech").StartAct(act)
        for army in (1, 2):
            self.at("Commander").Enlist(army, "uel0001", self.lua.eval(ENHANCEMENTS)["uel0001"])
            for owner in ("Tech", "Relics", "Modules"):
                self.at(owner).Reset(army)
            self.at("Wallet").Set(army, 0)
        self.at("Route").StartAct(act, self.parts())

    def parts(self, players=2):
        """Where on the stand-in map as many players can fight."""
        return self.at("Places").PartsFor(players)

    def armies(self):
        return self.lua.eval("{ 1, 2 }")

    def pick(self, army, choice):
        screens = self.at("Screens")
        return screens.Pick(army, screens.Describe(army).Number, choice)

    def names(self, army):
        return [choice.Name for choice in self.at("Screens").Describe(army).Choices.values()]

    def show_route(self, army):
        self.at("Screens").Show(army, self.at("Route").Screen(army, "Where next?", self.lua.eval("{}")))

    def through_a_profile(self, thing):
        """A copy, as the interface and a player's profile would make one."""
        copy = self.lua.eval("function(copy, t) if type(t) ~= 'table' then return t end "
                             "local new = {} for k, v in pairs(t) do new[k] = copy(copy, v) end return new end")
        return copy(copy, thing)

    def saved(self, done=False, mode="roguelike", difficulty="normal", **shape):
        """A run with a bit of everything, packed, and as it comes back."""
        self.reset(**shape)
        self.at("Tech").Give(1, "air")
        self.at("Relics").Give(1, "gun")
        self.at("Relics").Give(2, "plating")
        self.at("Relics").Improve(2, "plating")
        self.at("Modules").Give(1, "second_factory")
        self.at("Commander").GiveRasFragment(1)
        self.at("Wallet").Set(1, 123)
        self.at("Route").GoTo(3, 1 if mode == "campaign" else 2)
        run = self.lua.table_from({"Act": 1, "From": 1, "Mode": mode, "Difficulty": difficulty})
        return self.through_a_profile(self.at("Save").Pack(run, self.armies(), done))

    def unpack(self, saved, armies=None, act=1):
        """What Run.lua does with a saved run. Returns why it's refused, or None."""
        shape = self.at("Save").ShapeOf(saved)
        if not shape:
            return "it can't be read"
        self.reset(act, *shape, saved.Mode == "campaign")
        return self.at("Save").Unpack(act, armies or self.armies(), saved)


class World(Shared):
    """Money, goods, the merchant, the route, events and saving."""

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
        self.at("Screens").Show(1, shop.Screen(1, "The merchant", self.armies()))
        choices = list(self.at("Screens").Describe(1).Choices.values())
        self.assertEqual([choice.Name for choice in choices if choice.Button], ["New stock: 20 CC", "Give Two 25 CC", "Leave"])
        self.assertTrue(self.pick(1, 1))
        self.assertEqual(wallet.Of(1), 400 - choices[0].Price)
        self.assertFalse(self.pick(1, 1), "it's sold")
        self.assertTrue(self.pick(1, self.names(1).index("New stock: 20 CC") + 1))
        self.assertIn("New stock: 30 CC", self.names(1))
        self.assertTrue(self.pick(1, self.names(1).index("Give Two 25 CC") + 1))
        self.assertEqual(wallet.Of(2), 25)
        wallet.Set(1, 0)
        self.at("Screens").Show(1, shop.Screen(1, "The merchant", self.armies()))
        self.assertFalse(self.pick(1, 1), "not without money")
        self.assertTrue(self.pick(1, len(self.names(1))))
        self.assertIsNone(self.at("Screens").Describe(1))

    def test_supplies(self):
        """They're the same until the next stop, however often a player looks at them."""
        wallet, shop, screens = self.at("Wallet"), self.at("Shop"), self.at("Screens")
        wallet.Set(1, 400)
        visit = shop.NewVisit(1, "supplies")
        open_ = self.lua.eval("function(shop, visit) return shop.Supplies(1, 'Supplies', visit, function() return { Title = 'the route', Choices = {} } end) end")
        screens.Show(1, open_(shop, visit))
        offered = list(screens.Describe(1).Choices.values())
        self.assertEqual([choice.Tag for choice in offered], ["Technology", "Technology", "Base module", None])
        self.assertTrue(self.pick(1, 3))
        self.assertEqual(wallet.Of(1), 400 - offered[2].Price)
        self.assertEqual(len(list(self.at("Modules").OwnedBy(1))), 1)
        self.assertTrue(self.pick(1, 4))
        self.assertEqual(screens.Describe(1).Title, "the route")
        screens.Show(1, open_(shop, visit))
        self.assertEqual(self.names(1), [choice.Name for choice in offered])
        self.assertFalse(self.pick(1, 3), "it's sold")

    def die(self, difficulty, coins=101, relics=("plating", "gun")):
        """A player with these dies. Returns their coins, relics and starting upgrades afterwards."""
        self.reset()
        self.at("Wallet").Set(1, coins)
        self.at("Wallet").Set(2, 40)
        for relic in relics:
            self.at("Relics").Give(1, relic)
        self.at("Screens").Show(1, self.at("Deaths").Screen(1, difficulty, "Dead"))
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
            self.assertEqual(self.die(difficulty, coins=0, relics=()), (0, [], []))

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
        costs = [(deaths[name].coins, deaths[name].relics) for name in ("easy", "normal", "hard")]
        self.assertEqual(costs[0], (0, 0), "on easy it's the rewards alone")
        for lower, higher in zip(costs, costs[1:]):
            self.assertTrue(higher[0] >= lower[0] and higher[1] >= lower[1] and higher != lower)

    def test_the_workshop_improves_once(self):
        self.at("Relics").Give(1, "plating")
        self.at("Modules").Give(1, "t2_mex")
        for expected in (["Thick plating", "T2 extractor", "Leave"], ["T2 extractor", "Leave"], ["Leave"]):
            self.at("Screens").Show(1, self.at("Workshop").Screen(1, "The workshop"))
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
                    self.assertEqual(self.at("Wallet").Of(1), 100 + (option.coins or 0), (event.id, number))
                given = {"tech": "Tech", "relic": "Relics", "module": "Modules"}.get(option.give)
                if given:
                    self.assertEqual(len(list(self.at(given).OwnedBy(1))), 1, event.id)
                self.assertTrue(self.pick(1, 1), "and then the result is read")
        self.assertGreaterEqual(events.TakePressure(), 0)
        self.assertEqual(events.PressureNow(), 0, "it counts for one fight")

    def test_every_route_reaches_the_boss(self):
        route = self.at("Route")
        for length, stops in self.data.Routes.items():
            stops = list(stops.values())
            self.assertEqual(len(stops), length)
            self.assertIsNotNone(self.data.Routes[self.data.DefaultLength])
            for act in range(1, self.data.MostActs + 1):
                self.reset(act, length, self.data.MostActs)
                reached, before, sides = {1}, set(), set()
                for stop, places in enumerate(stops, 1):
                    self.assertEqual(reached, set(places), f"every place at stop {stop} of {length} can be reached")
                    following, here = set(), []
                    for place in reached:
                        route.GoTo(stop, place)
                        fights = route.KindHere() in ("fight", "elite", "boss")
                        self.assertEqual(bool(route.FightHere()), fights)
                        if fights:
                            part = route.PartHere()
                            here.append(part.Sector)
                            sides.add((part.Sector, part.Group, part.Flip))
                            self.assertIn((part.Sector, part.Group), {(one.Sector, one.Group) for one in self.parts().values()})
                        following |= set(places[place].to.values())
                    self.assertEqual(len(set(here)), len(here), "the places of a stop are all somewhere else")
                    if here and len(here) == 1 and len(before) == 1:
                        self.assertNotEqual(set(here), before, "and not where the last fight was")
                    before = set(here) or before
                    reached = following
                self.assertEqual(route.KindHere(), "boss")
                self.assertTrue(route.AtEnd())
                fought = sum(any(place.kind in ("fight", "elite", "boss") for place in places.values()) for places in stops)
                self.assertGreaterEqual(len(sides), fought, "no ground twice from the same side")

    def test_big_groups_fight_where_there_is_room(self):
        self.assertEqual({part.Sector for part in self.parts(1).values()}, {1, 2, 3, 4})
        self.assertEqual(len(list(self.parts(4))), 7, "a big sector is good for two fights")
        self.assertEqual([(part.Sector, part.Group) for part in self.parts(5).values()], [(1, 1), (2, 1), (3, 1)])
        self.at("Route").StartAct(1, self.parts(8))
        for stop in (1, 5):
            self.at("Route").GoTo(stop, 1)
            self.assertNotEqual(self.at("Route").PartHere().Sector, 4)

    def test_a_card_says_what_the_ground_is(self):
        self.show_route(1)
        for choice in self.at("Screens").Describe(1).Choices.values():
            self.assertEqual("Ground" in choice.Text, choice.Icon in ("fight", "elite", "boss"), choice.Name)

    def test_the_last_act_has_the_last_boss(self):
        bosses = [boss.id for boss in entries("sectors", "Bosses")]
        for acts in range(1, self.data.MostActs + 1):
            found = []
            for act in range(1, acts + 1):
                self.reset(act, 5, acts)
                self.at("Route").GoTo(5, 1)
                found.append(self.at("Route").FightHere().id)
            self.assertEqual(found, bosses[:acts - 1] + bosses[-1:])

    def test_ras_is_as_hard_to_get_in_a_longer_run(self):
        route = self.at("Route")
        for length, stops in self.data.Routes.items():
            elites = sum(any(place.kind == "elite" for place in places.values()) for places in stops.values())
            for acts in range(1, self.data.MostActs + 1):
                route.StartRun(length, acts)
                self.assertGreaterEqual(route.FragmentsForRas(), max(3, elites * acts / 2))

    def test_the_lobby_offers_the_routes_there_are(self):
        options = {option.key: option for option in load("lua/AI/LobbyOptions/lobbyoptions.lua")[1].AIOpts.values()}
        for key, expected, default in (("RequiemLength", sorted(self.data.Routes), self.data.DefaultLength),
                                       ("RequiemActs", list(range(1, self.data.MostActs + 1)), self.data.DefaultActs)):
            values = [int(value.key) for value in options[key]["values"].values()]
            self.assertEqual(values, expected)
            self.assertEqual(values[options[key].default - 1], default)

    def vote(self, *votes):
        """Both players vote after the first fight of an act. Returns where the group goes."""
        route = self.at("Route")
        route.StartAct(1, self.parts())
        for army, place in enumerate(votes, 1):
            self.show_route(army)
            self.assertTrue(self.pick(army, place))
        route.Decide(self.armies())
        self.assertEqual(route.Where()[0], 2)
        return route.Where()[1]

    def test_the_route_leads_to_other_screens_and_back(self):
        button = self.lua.eval("{ { Name = 'Supplies', Open = function() return { Title = 'Supplies', Choices = {} } end } }")
        self.at("Screens").Show(1, self.at("Route").Screen(1, "Where next?", button))
        self.assertEqual(self.names(1)[-1], "Supplies")
        self.assertTrue(self.pick(1, 4))
        self.assertEqual(self.at("Screens").Describe(1).Title, "Supplies")
        self.assertEqual(len(list(self.at("Route").Describe(self.armies()).Votes)), 0, "that's no vote")

    def test_votes_are_counted(self):
        self.assertEqual((self.vote(2, 2), self.vote(3, 3)), (2, 3))
        self.assertEqual({self.vote(1, 3) for _ in range(40)}, {1, 3}, "a tie can go either way, and nowhere else")

    def test_a_place_that_cannot_be_reached_cannot_be_voted_for(self):
        route = self.at("Route")
        route.GoTo(2, 1)
        self.show_route(1)
        self.assertEqual([self.pick(1, place) for place in (3, 2, 1)], [False, False, True])

    def test_a_run_keeps_its_length(self):
        for length in self.data.Routes:
            saved = self.saved(length=length, acts=4)
            self.at("Route").GoTo(1, 1)
            part = self.at("Route").PartHere().Sector
            self.assertIsNone(self.unpack(saved))
            self.assertEqual(self.at("Route").Shape(), (4, length))
            self.at("Route").GoTo(1, 1)
            self.assertEqual(self.at("Route").PartHere().Sector, part, "the map is gone through in the same order")

    def test_a_run_can_be_continued(self):
        saved = self.saved()
        fight = self.at("Route").FightHere().id
        self.at("Random").Seed(1)
        self.assertIsNone(self.unpack(saved))
        self.assertEqual(self.at("Route").Where(), (3, 2))
        self.assertEqual(self.at("Route").FightHere().id, fight)
        self.assertEqual(list(self.at("Tech").OwnedBy(1).values()), ["air"])
        self.assertEqual(list(self.at("Commander").StartingUpgrades(1).values()), ["HeavyAntiMatterCannon"])
        self.assertTrue(self.at("Relics").IsImproved(2, "plating"))
        self.assertEqual(self.at("Commander").Pack(1).Fragments, 1)
        self.assertEqual((self.at("Wallet").Of(1), self.at("Wallet").Of(2)), (123, 0))

    def test_a_fight_whose_ground_is_gone_gets_another(self):
        """The maps can change between two versions, and v0.3.0 didn't save where the fights are."""
        for edit in ("s.Route.Grounds = nil", "s.Route.Grounds = 5", "s.Route.Grounds[3][2] = { Sector = 9, Group = 1 }",
                     "s.Route.Grounds[3][2] = { Sector = 4, Group = 2 }", "s.Route.Grounds[3] = 'x'", "s.Route.Grounds[3][2] = nil"):
            saved = self.saved()
            self.lua.eval(f"function(s) {edit} end")(saved)
            self.assertIsNone(self.unpack(saved), edit)
            part = self.at("Route").PartHere()
            self.assertIn((part.Sector, part.Group), {(one.Sector, one.Group) for one in self.parts().values()}, edit)

    def test_a_finished_act_goes_on_in_the_next(self):
        saved = self.saved(done=True)
        self.assertIn("act 2", self.unpack(saved))
        self.assertIsNone(self.unpack(saved, act=2))
        self.assertEqual(self.at("Route").Where(), (1, 1))

    def test_a_run_that_is_not_possible_is_refused(self):
        self.assertIn("2 player(s)", self.unpack(self.saved(), armies=self.lua.eval("{ 1 }")))
        edits = ("s.Format = 0", "s.Players = nil", "s.Players[1] = 1", "s.Players[1].Coins = -5", "s.Players[1].Coins = 0.5",
                 "s.Players[1].Coins = 1e9", "s.Players[1].Tech = { 'nothing' }", "s.Players[1].Relics = { 5 }",
                 "s.Players[2].BetterRelics = { 'vanguard' }", "s.Players[1].Modules = nil", "s.Random = nil",
                 "s.Route.Stop = 9", "s.Route.Place = 'x'", "s.Route.Rolled[1][1] = 'nowhere'",
                 "s.Length = 6", "s.Length = nil", "s.Acts = 0", "s.Acts = 2.5", "s.Acts = 9",
                 "s.From = nil", "s.From = 2", "s.From = 0.5", "s.Mode = nil", "s.Mode = 'other'", "s.Difficulty = 'x'", "s.Difficulty = nil", "s.Burdens = { 'x' }", "s.Burdens = { 5 }",
                 "s.Flags = nil", "s.Flags = { 1 }",
                 "s.Players[1].Commander.Items = { 'Shield' }", "s.Players[1].Commander.UnitId = 'ual0001'")
        for edit in edits:
            saved = self.saved()
            self.lua.eval(f"function(s) {edit} end")(saved)
            self.assertIsNotNone(self.unpack(saved), edit)
        for nothing in ("nil", "{}", "false", "'x'"):
            self.assertIsNotNone(self.unpack(self.lua.eval(nothing)), nothing)


class Lasting(Shared):
    """What stays when a run is over: the record, and what's asked before the first fight."""

    def load_record(self, record="false", army=1):
        self.at("Record").StartRun(self.armies())
        self.at("Record").Load(army, self.lua.eval(record))
        return self.at("Record").Of(army)

    def screen(self, army=1):
        return self.at("Screens").Describe(army)

    def click(self, name, army=1, text=None):
        names = self.names(army)
        self.assertIn(name, names)
        screens = self.at("Screens")
        return screens.Pick(army, screens.Describe(army).Number, names.index(name) + 1, text)

    def owned(self, owner, army=1):
        return list(self.at(owner).OwnedBy(army).values())

    def test_a_new_player_has_the_starters(self):
        starters = load("data/expedition.lua")[1].Starters
        record = self.load_record()
        for kind in ("tech", "relic", "module"):
            self.assertEqual(list(record.Vault[kind].values()), list(starters[kind].values()))
        self.assertEqual((record.Weight, record.Depth), (0, 0))
        self.assertEqual(self.at("Record").LevelOf(1), (1, 0))

    def test_nothing_in_a_broken_record_gets_through(self):
        for record in ("'x'", "{}", "{ Format = 99, Weight = 5 }", "{ Format = 1, Service = 5, Weight = 'x', Vault = 3, Out = false, Depth = {} }"):
            found = self.load_record(record)
            self.assertEqual((found.Weight, found.Depth, found.Service.UEF), (0, 0, 0), record)
        found = self.load_record("{ Format = 1, Service = { UEF = 1e9, Nobody = 5, Aeon = 2.5, Cybran = -4, Seraphim = 0/0 }, Weight = 99, Depth = 99,"
                                 " Vault = { tech = { 'air', 'air', 'nothing', 5 }, relic = 'x', extra = { 'gun' } } }")
        self.assertLessEqual(found.Service.UEF, 10000)
        self.assertEqual((found.Service.Nobody, found.Service.Aeon, found.Service.Cybran, found.Service.Seraphim), (None, 2, 0, 0))
        self.assertEqual(found.Weight, len(entries("burdens", "Burdens")))
        self.assertEqual((found.Depth, found.Vault.extra), (5, None))
        self.assertEqual(list(found.Vault.tech.values()), ["air"])
        self.assertEqual(len(list(found.Vault.relic)), 0)

    def test_a_record_is_only_kept_if_it_came(self):
        """Otherwise a slow start would replace what a player has with nothing."""
        record = self.at("Record")
        record.StartRun(self.armies())
        self.assertFalse(record.AllHere(self.armies()))
        record.Serve(1, "boss")
        self.assertIsNone(record.News(1))
        self.load_record("{ Format = 1, Service = { UEF = 30 } }")
        self.assertIsNone(record.News(1), "nothing has changed")
        record.Serve(1, "boss")
        self.assertEqual(record.News(1).Service.UEF, 36)
        self.assertIsNone(record.News(1), "it's told once")
        record.Load(1, self.lua.eval("{ Format = 1, Service = { UEF = 9000 } }"))
        self.assertEqual(record.Of(1).Service.UEF, 36, "only the first one counts")
        record.Load(3, self.lua.eval("{}"))
        self.assertIsNone(record.Of(3), "somebody who doesn't play")

    def test_service_opens_something_at_every_level(self):
        service = load("data/service.lua")[1]
        levels = list(service.Levels.values())
        self.assertEqual(levels, sorted(set(levels)))
        self.assertEqual(set(service.Pays), {"fight", "elite", "boss"})
        commanders, relics = load("data/commanders.lua")[1].Commanders, entries("relics", "Relics")
        self.assertEqual(set(commanders), set(COMMANDERS.values()))
        for faction, theirs in commanders.items():
            opens = [one.level for one in theirs.values()] + [relic.level for relic in relics if relic.faction == faction]
            self.assertEqual(sorted(opens), list(range(1, len(levels) + 1)), faction)
        for relic in relics:
            self.assertEqual(bool(relic.level), bool(relic.faction), relic.id)

    def test_service_is_told_and_counts_for_one_faction(self):
        record = self.at("Record")
        self.load_record()
        self.assertIsNone(record.Serve(1, "boss"))
        self.assertIn("Captain Tomas Reeve", record.Serve(1, "boss"))
        self.assertEqual(record.LevelOf(1), (2, 12))
        self.assertEqual(record.Of(1).Service.Aeon, 0)
        self.assertNotIn("bulwark", list(self.at("Relics").Available(1).values()))
        record.Serve(1, "boss")
        self.assertIn("Reinforced concrete", record.Serve(1, "boss"))
        available = list(self.at("Relics").Available(1).values())
        self.assertIn("bulwark", available)
        self.assertNotIn("living_walls", available, "somebody else's")

    def test_commanders_bring_what_they_can_use(self):
        tech = {one.id: one for one in entries("tech", "Technologies")}
        relics = {one.id: one for one in entries("relics", "Relics")}
        unit = {faction: unit for unit, faction in COMMANDERS.items()}
        ids = []
        for faction, theirs in load("data/commanders.lua")[1].Commanders.items():
            pairs = set()
            for one in theirs.values():
                ids.append(one.id)
                relic, technology = relics[one.relic], tech[one.tech]
                self.assertTrue(one.name and one.text)
                self.assertLessEqual(len(one.name), 22, "or it's wider than its card")
                self.assertFalse(relic.faction, one.id)
                self.assertTrue(not relic.item or relic.item[unit[faction]], one.id)
                self.assertTrue(not technology.needs or one.relic in technology.needs.values(), one.id)
                self.assertFalse(technology.act, one.id)
                self.assertTrue(130 <= relic.price + technology.price <= 270, (one.id, relic.price + technology.price))
                pairs.add((one.relic, one.tech))
            self.assertEqual(len(pairs), len(list(theirs)), faction)
        self.assertEqual(len(ids), len(set(ids)))

    def muster(self, army=1, **setup):
        setup = {"Expedition": False, "First": True, "Hard": False, **setup}
        self.at("Screens").Show(army, self.at("Muster").Screen(army, "Who goes?", self.lua.table_from(setup)))

    def test_who_goes(self):
        self.load_record()
        self.muster()
        choices = list(self.screen().Choices.values())
        self.assertEqual([bool(choice.Off) for choice in choices], [False, True, True, True, False])
        self.assertEqual(choices[4].Name, "Make your own")
        self.assertFalse(self.pick(1, 2), "not yet")
        self.assertTrue(self.pick(1, 1))
        self.assertEqual((self.owned("Relics"), self.owned("Tech")), (["plating"], ["artillery"]))
        self.assertIsNone(self.screen(), "nothing else is asked in a normal run")
        self.reset()
        self.load_record("{ Format = 1, Service = { UEF = 10 } }")
        self.muster()
        self.assertTrue(self.pick(1, 2))
        self.assertEqual((self.owned("Relics"), self.owned("Tech")), (["engineer_corps"], ["t2_mex"]))

    def avatars(self, army=1):
        return [(one.Name, one.Icon, one.Relic, one.Tech) for one in self.at("Record").Of(army).Avatars.values()]

    def make_avatar(self, name, emblem="Wolf", relic="Long sights", tech="Air wing"):
        self.assertTrue(self.click("Make an avatar"))
        self.assertTrue(self.click(emblem, text=name))
        self.assertTrue(self.click(relic))
        self.assertTrue(self.click(tech))

    def test_making_an_avatar_and_sending_it(self):
        self.load_record()
        self.muster()
        self.assertTrue(self.click("Make your own"))
        self.assertEqual(self.names(1), ["Make an avatar", "Back"])
        self.make_avatar("  Ștefan <the> 2nd ")
        self.assertEqual(self.avatars(), [("Ștefan the 2nd", "wolf", "long_sights", "air")])
        self.assertIsNotNone(self.at("Record").News(1), "it's kept")
        self.assertEqual(self.names(1), ["Ștefan the 2nd", "Make an avatar", "Change an avatar", "Back"])
        self.assertTrue(self.click("Back"))
        self.assertIn("Your avatars (1)", self.names(1))
        self.assertTrue(self.click("Your avatars (1)"))
        self.assertTrue(self.click("Ștefan the 2nd"))
        self.assertEqual((self.owned("Relics"), self.owned("Tech")), (["long_sights"], ["air"]))
        self.assertEqual(self.at("Commander").WhoIs(1), ("Ștefan the 2nd", "wolf"))
        self.assertIsNone(self.screen(), "the run begins")

    def test_an_expedition_with_an_avatar_still_asks_the_rest(self):
        self.load_record("{ Format = 1, Avatars = { { Name = 'Dan', Icon = 'moon', Relic = 'light_frames', Tech = 'air' } } }")
        self.muster(Expedition=True)
        self.assertTrue(self.click("Your avatars (1)"))
        self.assertTrue(self.click("Dan"))
        self.assertEqual(self.screen().Title, "Your vault")

    def test_changing_and_deleting_an_avatar(self):
        self.load_record("{ Format = 1, Avatars = { { Name = 'Dan', Icon = 'moon', Relic = 'light_frames', Tech = 'air' },"
                         " { Name = 'Shrek', Icon = 'wolf', Relic = 'field_repairs', Tech = 'artillery' } } }")
        self.muster()
        self.click("Your avatars (2)")
        self.click("Change an avatar")
        self.assertTrue(self.click("Shrek"))
        self.assertEqual(self.screen().Input.Text, "Shrek")
        self.assertTrue(self.click("Skull", text="Shrek the Second"))
        self.assertTrue(self.click("Back"), "back to the emblem, with what was typed")
        self.assertEqual(self.screen().Input.Text, "Shrek the Second")
        self.click("Back", text="Shrek the Third")
        self.assertEqual(self.avatars()[1], ("Shrek", "wolf", "field_repairs", "artillery"), "going back changes nothing")
        self.click("Change an avatar")
        self.click("Shrek")
        self.click("Skull", text="Fiona")
        self.click("Engineer corps")
        self.click("Logistics")
        self.assertEqual(self.avatars()[1], ("Fiona", "skull", "engineer_corps", "logistics"))
        self.click("Change an avatar")
        self.click("Dan")
        self.assertTrue(self.click("Delete this avatar"))
        self.assertEqual([one[0] for one in self.avatars()], ["Fiona"])

    def test_a_player_can_only_keep_so_many(self):
        most = load("data/commanders.lua")[1].Avatars.most
        self.load_record()
        self.muster()
        self.click("Make your own")
        for number in range(most):
            self.make_avatar(f"Number {number}")
        self.assertFalse(self.click("Make an avatar"))
        self.assertEqual(len(self.avatars()), most)

    def test_any_text_makes_a_name_that_can_be_shown(self):
        clean = self.at("Avatars").CleanName
        letters = load("data/commanders.lua")[1].Avatars.letters
        for text, name in (("Dan", "Dan"), ("", None), ("   ", None), (5, None), (None, None), ("a\nb\tc", "abc"), ("<LOC x>", "LOC x"),
                           ("x" * 90, "x" * letters), ("ș" * 90, "ș" * letters), ("a" * (letters - 1) + "  b", "a" * (letters - 1))):
            self.assertEqual(clean(text), name, text)
        self.load_record()
        self.muster()
        self.click("Make your own")
        self.make_avatar("  ")
        self.assertEqual(self.avatars()[0][0], "One", "the player's own name")

    def test_an_avatar_from_an_edited_profile(self):
        good = "{ Name = 'Dan', Icon = 'moon', Relic = 'light_frames', Tech = 'air' }"
        for bad in ("5", "{}", good.replace("light_frames", "gun"), good.replace("'air'", "'t3_land'"), good.replace("moon", "boss"), good.replace("'Dan'", "'  '")):
            self.load_record(f"{{ Format = 1, Avatars = {{ {bad}, {good} }} }}")
            self.assertEqual(self.avatars(), [("Dan", "moon", "light_frames", "air")], bad)
        self.load_record(f"{{ Format = 1, Avatars = {{ {', '.join([good] * 9)} }} }}")
        self.assertEqual(len(self.avatars()), load("data/commanders.lua")[1].Avatars.most)
        self.load_record("{ Format = 1, Avatars = 'x' }")
        self.assertEqual(self.avatars(), [])

    def test_avatars_start_with_the_cheapest_there_is(self):
        data = load("data/commanders.lua")[1].Avatars
        relics = sorted((one for one in entries("relics", "Relics") if not one.faction), key=lambda one: one.price)
        techs = sorted((one for one in entries("tech", "Technologies") if not one.needs), key=lambda one: one.price)
        for mine, everything in ((data.relics, relics), (data.techs, techs)):
            ids = list(mine.values())
            chosen = [one for one in everything if one.id in ids]
            self.assertEqual(len(chosen), len(ids))
            dearest = max(one.price for one in chosen)
            self.assertTrue(all(one.price >= dearest for one in everything if one.id not in ids))
            self.assertFalse(any(one.item or one.act for one in chosen), "every faction can use them, from the start")
        icons = {path.stem for path in (MOD / "textures/icons").iterdir()}
        self.assertLessEqual({emblem.icon for emblem in data.emblems.values()}, icons)

    def test_a_saved_run_knows_who_went(self):
        self.reset()
        self.at("Commander").Introduce(1, "Ștefan", "wolf")
        run = self.lua.table_from({"Act": 1, "From": 1, "Mode": "roguelike", "Difficulty": "normal"})
        saved = self.through_a_profile(self.at("Save").Pack(run, self.armies(), False))
        self.assertIsNone(self.unpack(saved))
        self.assertEqual(self.at("Commander").WhoIs(1), ("Ștefan", "wolf"))
        self.assertEqual(self.at("Commander").WhoIs(2), (None, None), "a run saved in v0.3.0 doesn't say")
        saved.Players[1].Commander.Name, saved.Players[1].Commander.Icon = 5, "boss"
        self.assertIsNone(self.unpack(saved))
        self.assertEqual(self.at("Commander").WhoIs(1), (None, None))

    def test_burdens_are_asked_only_of_who_earned_them(self):
        for weight, first, hard, asked in ((0, True, True, False), (2, True, False, False), (2, False, True, False), (2, True, True, True)):
            self.reset()
            self.load_record(f"{{ Format = 1, Weight = {weight} }}")
            self.muster(First=first, Hard=hard)
            self.assertTrue(self.pick(1, 1))
            self.assertEqual(self.screen() is not None, asked, (weight, first, hard))

    def test_as_many_burdens_as_a_player_may_carry(self):
        burdens = self.at("Burdens")
        self.load_record("{ Format = 1, Weight = 2 }")
        self.muster(Hard=True)
        self.pick(1, 1)
        self.assertEqual(self.names(1)[-1], "Carry none")
        self.assertTrue(self.click("Hard bargains"))
        self.assertTrue(self.click("No time"))
        self.assertFalse(self.click("Old plans"), "a third")
        self.assertTrue(self.click("Hard bargains"), "put down again")
        self.assertTrue(self.click("Old plans"))
        self.assertTrue(self.click("Carry these 2"))
        self.assertIsNone(self.screen())
        self.assertEqual(list(burdens.Pack().values()), ["hasty", "behind"])

    def test_winning_with_all_of_them_lets_you_carry_one_more(self):
        record = self.at("Record")
        most = len(entries("burdens", "Burdens"))
        self.load_record()
        self.assertIn("a burden", record.CarryMore(1, 0))
        self.assertIsNone(record.CarryMore(1, 0), "again, with as few")
        for carried in range(1, most):
            self.assertIsNotNone(record.CarryMore(1, carried))
        self.assertIsNone(record.CarryMore(1, most))
        self.assertEqual(record.Of(1).Weight, most)

    def test_what_burdens_do(self):
        """Each sets a number that something reads, and no two the same."""
        data = entries("burdens", "Burdens")
        sets = [what for burden in data for what in burden.does]
        self.assertEqual(len(sets), len(set(sets)))
        code = "".join(path.read_text(encoding="utf-8") for path in (MOD / "modules/sim").glob("*.lua"))
        read = set(re.findall(r"Burdens\.Of\('(\w+)'", code))
        self.assertEqual(read, set(sets))
        burdens, goods = self.at("Burdens"), self.at("Goods")
        self.assertEqual(goods.PriceOf(1, "tech", "air"), 60)
        self.assertTrue(burdens.StartRun(self.lua.eval("{ 'dear', 'narrow', 'closed', 'behind' }")))
        self.assertEqual(goods.PriceOf(1, "tech", "air"), 84)
        self.assertEqual(len(list(self.at("Rewards").Screen(1, self.lua.eval("{ 'tech' }"), "").Choices)), 2)
        self.at("Route").GoTo(4, 2)
        self.assertEqual(self.at("Route").KindHere(), "event")
        self.at("Route").GoTo(3, 2)
        self.show_route(1)
        self.assertEqual([choice.Icon for choice in self.screen().Choices.values()], ["merchant", "event"])
        count = lambda act, stop: len(list(self.at("Base").PartsAt(act, stop)))
        behind = [count(*step) for step in ((1, 1), (1, 3), (2, 1))]
        burdens.StartRun()
        self.assertEqual(behind, [count(1, 1), count(1, 1), count(1, 3)])

    def hold(self, record="false"):
        self.reset()
        self.load_record(record)
        self.at("Screens").Show(1, self.at("Expedition").HoldScreen(1))

    def test_the_hold_only_takes_so_much(self):
        self.hold()
        names = self.names(1)
        self.assertEqual(names, ["Air wing", "Light frames", "Missile defence", "Go with nothing"])
        self.assertTrue(self.click("Air wing"))
        self.assertTrue(self.click("Light frames"))
        self.assertIn("130 of 200", self.screen().Text)
        self.assertFalse(self.click("Missile defence"), "90 more is too much")
        self.assertTrue(self.click("Go"))
        self.assertEqual((self.owned("Tech"), self.owned("Relics"), self.owned("Modules")), (["air"], ["light_frames"], []))
        record, expedition = self.at("Record").Of(1), self.at("Expedition")
        self.assertEqual(list(record.Vault.tech), [])
        self.assertEqual(list(record.Out.relic.values()), ["light_frames"])
        self.assertAlmostEqual(expedition.Strength(), 1.104)
        self.assertEqual(expedition.LoadNow(), 130)

    def test_the_hold_grows_with_how_far_you_came_home_from(self):
        for depth, hold in ((0, 200), (3, 320), (5, 400)):
            self.hold(f"{{ Format = 1, Depth = {depth} }}")
            self.assertIn(f"of {hold}.", self.screen().Text)

    def test_what_is_out_there_comes_back_if_nobody_lost_it(self):
        self.hold("{ Format = 1, Vault = { tech = { 'air' } }, Out = { tech = { 'air', 't2_mex' }, relic = { 'gun' } } }")
        self.assertEqual(self.names(1)[:3], ["Air wing", "Deep extraction", "Gun upgrade"])
        self.assertEqual(list(self.at("Record").Of(1).Out.tech), [])

    def test_a_full_vault_has_pages(self):
        everything = ", ".join(f"'{one.id}'" for one in entries("tech", "Technologies"))
        self.hold(f"{{ Format = 1, Vault = {{ tech = {{ {everything} }}, relic = {{ 'plating', 'living_walls' }} }} }}")
        count = len(entries("tech", "Technologies"))
        self.assertEqual(len(self.names(1)), 8 + 2)
        self.assertTrue(self.pick(1, 1))
        pages = -(-(count + 1) // 8)
        for page in range(1, pages):
            self.assertTrue(self.click(f"Page {page} of {pages}"))
        self.assertEqual(len(self.names(1)), count + 1 - 8 * (pages - 1) + 2, "without a relic of another faction")
        self.assertTrue(self.click(f"Page {pages} of {pages}"))
        self.assertTrue(self.screen().Choices[1].Chosen, "still taken")

    def test_coming_home(self):
        self.hold()
        self.click("Light frames")
        self.click("Go")
        for owner, id_ in (("Tech", "t2_mex"), ("Relics", "gun"), ("Modules", "shield"), ("Modules", "missile_defence")):
            self.at(owner).Give(1, id_)
        for _ in range(9):
            self.at("Commander").GiveRasFragment(1)
        kept = self.lua.eval("{}")
        home = self.lua.eval("function(expedition, kept) return expedition.HomeScreen(1, 2, function(count) kept.count = count end) end")
        self.at("Screens").Show(1, home(self.at("Expedition"), kept))
        self.assertEqual(self.names(1), ["Deep extraction", "Light frames", "Gun upgrade", "Base shield", "Done"],
                         "what's in the vault already isn't asked about, and a fragment can't be kept")
        for name in ("Deep extraction", "Light frames", "Gun upgrade"):
            self.assertTrue(self.click(name))
        self.assertFalse(self.click("Base shield"), "three from two acts")
        self.assertTrue(self.click("Done"))
        record = self.at("Record").Of(1)
        self.assertEqual(kept["count"], 3)
        self.assertEqual({kind: sorted(record.Vault[kind].values()) for kind in ("tech", "relic", "module")},
                         {"tech": ["air", "t2_mex"], "relic": ["gun", "light_frames"], "module": ["missile_defence"]})
        self.assertEqual((record.Depth, list(record.Out.relic)), (2, []))

    def test_a_lost_expedition_saves_one_thing(self):
        self.hold()
        self.click("Light frames")
        self.click("Go")
        self.at("Relics").Give(1, "gun")
        self.at("Screens").Show(1, self.at("Expedition").WreckScreen(1, self.lua.eval("function() end")))
        self.assertTrue(self.click("Gun upgrade"))
        self.assertFalse(self.click("Light frames"))
        self.assertTrue(self.click("Done"))
        record = self.at("Record").Of(1)
        self.assertEqual((list(record.Vault.relic.values()), list(record.Out.relic), record.Depth), (["gun"], [], 0))

    def test_an_expeditions_things_are_ordinary(self):
        """Nothing that can be taken along is a blueprint or a fragment, or as strong as one."""
        code = (MOD / "modules/sim/Expedition.lua").read_text(encoding="utf-8")
        self.assertNotRegex(code, r"Fragment|Blueprint")
        data = load("data/expedition.lua")[1]
        self.assertEqual(set(data.Starters), {"tech", "relic", "module"})
        cheapest = min(one.price for name, path in (("Technologies", "tech"), ("Relics", "relics"), ("Modules", "modules")) for one in entries(path, name))
        self.assertGreaterEqual(data.Hold.first, 2 * cheapest)

    def test_the_readme_lists_them_all(self):
        """Commanders, service levels, burdens and the factions' relics, as the data has them."""
        text = (REPO / "README.md").read_text(encoding="utf-8")
        rows = {tuple(cell.strip() for cell in line.strip("|").split("|")[-3:]) for line in text.splitlines() if line.startswith("|")}
        tech = {one.id: one.name for one in entries("tech", "Technologies")}
        relics = {one.id: one for one in entries("relics", "Relics")}
        for theirs in load("data/commanders.lua")[1].Commanders.values():
            for one in theirs.values():
                self.assertIn((one.name, str(one.level), f"{relics[one.relic].name}, {tech[one.tech]}"), rows)
        for relic in relics.values():
            if relic.faction:
                self.assertTrue(any(row[:2] == (relic.name, str(relic.level)) for row in rows), relic.name)
        for level, points in enumerate(load("data/service.lua")[1].Levels.values(), 1):
            self.assertTrue(any(row[:2] == (str(level), str(points)) for row in rows), level)
        for burden in entries("burdens", "Burdens"):
            self.assertIn(f"\n| {burden.name} | ", text)

    def test_a_run_remembers_its_mode_and_burdens(self):
        saved = self.saved(mode="expedition", difficulty="hard")
        saved.Burdens = self.lua.eval("{ 'closed' }")
        saved.Load = 150
        self.assertEqual((saved.Mode, saved.Difficulty, saved.From), ("expedition", "hard", 1))
        self.assertIsNone(self.unpack(saved))
        self.assertEqual(list(self.at("Burdens").Pack().values()), ["closed"])
        self.assertAlmostEqual(self.at("Expedition").Strength(), 1.12)

    def test_the_lobby_offers_every_mode(self):
        options = {option.key: option for option in load("lua/AI/LobbyOptions/lobbyoptions.lua")[1].AIOpts.values()}
        modes = [value.key for value in options["RequiemMode"]["values"].values()]
        self.assertEqual(modes[options["RequiemMode"].default - 1], "roguelike", "the one for any number of players")
        for file, name in (("modules/sim/Run.lua", "Modes"), ("modules/sim/Save.lua", "Modes"), ("modules/ui/Saves.lua", "RunKeys"), ("modules/ui/Hud.lua", "Names")):
            table = re.search(rf"^(?:local )?{name} = \{{ (.+) \}}$", (MOD / file).read_text(encoding="utf-8"), re.M)[1]
            self.assertEqual(re.findall(r"(\w+) = ", table), modes, file)


class Campaign(Shared):
    def setUp(self):
        super().setUp()
        self.story = self.lua.eval("import")("/mods/requiem/data/campaign.lua")
        self.chapters = list(self.story.Chapters.values())
        self.places = [(number, place) for number, chapter in enumerate(self.chapters, 1) for place in chapter.route.values()]

    def options(self):
        return [option for _, place in self.places if place.event for option in place.event.options.values()]

    def test_a_chapter_for_every_map(self):
        self.assertEqual(len(self.chapters), self.data.MostActs)
        ours = {fight.id: (kind, fight) for kind, name in (("fight", "Fights"), ("elite", "Elites"), ("boss", "Bosses")) for fight in entries("sectors", name)}
        waves = load("data/opponents.lua")[1].Waves
        for number, chapter in enumerate(self.chapters, 1):
            kinds = [place.kind for place in chapter.route.values()]
            self.assertTrue(chapter.name and chapter.text)
            self.assertEqual((kinds[0], kinds[-1], kinds.count("boss")), ("fight", "boss", 1), "it starts with a fight and ends with its boss")
            self.assertLessEqual(sum(kind in ("fight", "elite", "boss") for kind in kinds), 4, "every fight has a sector of its own")
            fights = [place.fight for place in chapter.route.values() if place.fight]
            self.assertEqual(len(fights), len(set(fights)), chapter.name)
            for place in chapter.route.values():
                if place.fight:
                    kind, fight = ours[place.fight]
                    self.assertEqual(kind, place.kind, place.fight)
                    self.assertTrue(place.name and place.text and place.enemy, place.fight)
                    if fight.target:
                        self.assertGreater(fight.target.health[number], 0, place.fight)
                self.assertIsNotNone(waves[number])
            self.assertEqual(bool(chapter.after), number < len(self.chapters))

    def test_every_line_can_be_heard(self):
        fights = {fight.id: fight for name in ("Fights", "Elites", "Bosses") for fight in entries("sectors", name)}
        for _, place in self.places:
            for line in (place.says or self.lua.eval("{}")).values():
                who, text = line[1], line[2]
                self.assertIn(who, ("Control", "Sorrel", "FOREMAN"))
                self.assertLess(len(text), 150, text)
                self.assertEqual(text == text.upper(), who == "FOREMAN", text)
                self.assertEqual(sum(bool(line[when]) for when in ("at", "half", "won")), 1, text)
                if line.half:
                    self.assertEqual(fights[place.fight].goal, "hunt", text)
                if line.at and fights[place.fight].time:
                    self.assertLess(line.at, 200, text)

    def test_every_decision_changes_something(self):
        made = {option.flag for option in self.options() if option.flag}
        text = (MOD / "data/campaign.lua").read_text(encoding="utf-8")
        code = re.sub(r"--[^\n]*", "", text)
        used = set(re.findall(r"\bwith(?:out)? = '(\w+)'", code)) | set(re.findall(r"\{ flag = '(\w+)',", code))
        self.assertEqual(made, used)
        for _, place in self.places:
            if place.event:
                self.assertTrue(any((option.coins or 0) >= 0 for option in place.event.options.values()), place.name)
                self.assertTrue(all(option.result for option in place.event.options.values()), place.name)

    def test_kits_are_things_there_are(self):
        for chapter in self.chapters:
            for kind, owner in (("tech", "Tech"), ("relic", "Relics"), ("module", "Modules")):
                for id_ in chapter.kit[kind].values():
                    self.assertIsNotNone(self.at(owner).Find(id_), id_)
        values = [sum(1 for kind in ("tech", "relic", "module") for _ in chapter.kit[kind]) for chapter in self.chapters]
        self.assertEqual(values, sorted(values))

    def test_enemies_and_friends_exist(self):
        enemies, story = load("data/enemies.lua")[1], self.at("Story")
        for flags in ("{}", "{ 'sorrel', 'book', 'talked' }"):
            story.StartRun(self.lua.eval(flags))
            for faction in range(1, 6):
                self.lua.execute(f"ArmyBrains[1].GetFactionIndex = function() return {faction} end")
                for _, place in self.places:
                    if place.fight:
                        enemy = story.EnemyOf(1, place)
                        self.assertIn(enemy, enemies.Factions.values(), place.name)
                        self.assertNotEqual(enemy, enemies.Factions[faction] if faction < 5 else None, place.name)
                        self.assertEqual(bool(story.HelpOf(1, place)), bool(place.brings and flags != "{}"), place.name)

    def test_the_route_is_the_story(self):
        route = self.at("Route")
        for act, chapter in enumerate(self.chapters, 1):
            self.reset(act, 5, 5, campaign=True)
            for stop, place in enumerate(chapter.route.values(), 1):
                route.GoTo(stop, 1)
                self.assertEqual(route.KindHere(), place.kind)
                self.assertEqual(route.FightHere() and route.FightHere().id, place.fight)
                if not route.AtEnd():
                    self.show_route(1)
                    self.assertEqual(len(self.names(1)), 1)
            self.assertTrue(route.AtEnd())
        self.assertGreaterEqual(route.FragmentsForRas(), 3)

    def heard(self, story, seconds):
        lines = []
        for _ in range(seconds):
            story.Update()
            line = story.Describe()
            if line and (not lines or lines[-1] != line.Text):
                lines.append(line.Text)
        return lines

    def test_lines_are_said_one_after_another(self):
        story = self.at("Story")
        place = self.lua.eval("{ says = { { 'A', 'first', at = 2 }, { 'B', 'second', at = 3 }, { 'B', 'without', at = 3, without = 'known' },"
                              " { 'A', 'with', at = 3, with = 'known' }, { 'A', 'half', half = true }, { 'A', 'won', won = true } } }")
        story.StartRun(self.lua.eval("{ 'known' }"))
        story.StartFight(place)
        story.DuringFight(1, None)
        self.assertEqual(self.heard(story, 3), [])
        story.DuringFight(2, 1)
        story.DuringFight(3, 1)
        story.DuringFight(4, 1)
        self.assertEqual(self.heard(story, 40), ["first", "second", "with"])
        self.assertIsNone(story.Describe())
        story.DuringFight(5, 0.4)
        story.DuringFight(6, 0.3)
        story.AfterFight()
        self.assertEqual(self.heard(story, 40), ["won"], "what wasn't said in time never is")

    def test_decisions_are_remembered_and_change_the_end(self):
        story, screens = self.at("Story"), self.at("Screens")
        done = self.lua.eval("function(title) Ended = title end")
        last = len(self.chapters)
        for flags, endings in (("{}", 2), ("{ 'book' }", 3)):
            self.assertTrue(story.StartRun(self.lua.eval(flags)))
            for number in range(1, endings + 1):
                screens.Show(1, story.AfterScreen(last, done))
                self.assertEqual(len(self.names(1)), endings)
                self.assertTrue(self.pick(1, number))
                self.assertGreater(len(screens.Describe(1).Text), 100)
                self.assertTrue(self.pick(1, 1))
                self.assertIsNotNone(self.lua.eval("Ended"))
        saved = self.saved(mode="campaign", acts=5, campaign=True)
        saved.Flags = self.lua.eval("{ 'sorrel', 'book' }")
        self.assertIsNone(self.unpack(saved))
        self.assertEqual(list(story.Pack().values()), ["book", "sorrel"])
        self.assertEqual(self.at("Route").FightHere().id, "foundry")


class Together(Shared):
    """A player and a bot, or two players: bots, trading, and the relic every act starts with."""

    def setUp(self):
        super().setUp()
        self.people()

    def people(self, second="Human"):
        """Who plays the second army. The first is always a person."""
        self.lua.execute(f"""
            for i, brain in ipairs(ArmyBrains) do
                brain.Name = 'ARMY_' .. i
                brain.BrainType = i == 1 and 'Human' or '{second}'
            end
            ScenarioInfo.ArmySetup = {{ ARMY_1 = {{}}, ARMY_2 = {{ RequiemBot = {"nil" if second == "Human" else "true"} }} }}
        """)
        self.at("Bots").StartRun()

    def give(self, army, **things):
        for owner, ids in things.items():
            for name in ids:
                self.at(owner).Give(army, name)

    def owned(self, owner, army):
        return sorted(self.at(owner).OwnedBy(army).values())

    def click(self, name, army=1):
        """Picks the choice with this name, which has to be there and on."""
        names = self.names(army)
        self.assertIn(name, names)
        self.assertTrue(self.pick(army, names.index(name) + 1), name)

    def title(self, army=1):
        screen = self.at("Screens").Describe(army)
        return screen and screen.Title

    def test_an_ai_in_a_players_slot_becomes_a_bot(self):
        for scenario, setup, bot in (("requiem = {}", "AIPersonality = 'adaptive'", True), ("requiem = {}", "Human = true, AIPersonality = ''", False),
                                     ("requiem = {}", "Civilian = true, AIPersonality = 'adaptive'", False), ("requiem = {}", "AIPersonality = ''", False),
                                     ("", "AIPersonality = 'adaptive'", False), ("", "AIPersonality = 'm28ai'", False)):
            lua = game()
            lua.execute(f"ScenarioInfo = {{ {scenario} ArmySetup = {{ ARMY_1 = {{ {setup} }} }} }}" if not scenario else
                        f"ScenarioInfo = {{ {scenario}, ArmySetup = {{ ARMY_1 = {{ {setup} }} }} }}")
            lua.execute("function OnCreateArmyBrain(index, brain, name) Made = ScenarioInfo.ArmySetup[name].AIPersonality return index end")
            hook(lua, "simInit.lua")
            self.assertEqual(lua.eval("OnCreateArmyBrain(3, {}, 'ARMY_1', 'Somebody')"), 3)
            there = lua.eval("ScenarioInfo.ArmySetup.ARMY_1")
            self.assertEqual(bool(there.RequiemBot), bot, setup)
            self.assertEqual(lua.globals().Made, "" if bot else re.search(r"AIPersonality = '(\w*)'", setup)[1], "FAF's own AI stays out of it")

    def test_m28_plays_as_itself(self):
        lua = game()
        lua.execute("""
            ScenarioInfo = { requiem = {}, ArmySetup = { ARMY_1 = { AIPersonality = 'm28aicheat' }, ARMY_2 = { AIPersonality = 'rush' } } }
            ArmyBrains = { { Name = 'ARMY_1' }, { Name = 'ARMY_2' } }
            function OnCreateArmyBrain() end
            import('/mods/M28AI/lua/AI/M28Map.lua').bIsCampaignMap = false
            local overseer = import('/mods/M28AI/lua/AI/M28Overseer.lua')
            overseer.bUnitRestrictionsArePresent = false
            overseer.RefreshMaxUnitCap = function(brain) Caps[brain.Army] = 1000 end
            Caps = {}
            function SetArmyUnitCap(army, cap) Caps[army] = cap end
            local acu = import('/mods/M28AI/lua/AI/M28ACU.lua')
            acu.reftPreferredUpgrades = 'Wanted'
            acu.GetUpgradePathForACU = function(unit) unit.Wanted = { 'HeavyAntiMatterCannon', 'ResourceAllocation', 'Shield' } end
            import('/mods/M28AI/lua/AI/M28UnitInfo.lua').GetUnitUpgradeBlueprint = function() return 'ueb0201' end
            import('/mods/M28AI/lua/AI/M28Economy.lua').UpgradeUnit = function() return 'begun' end
        """)
        hook(lua, "simInit.lua")
        lua.execute("OnCreateArmyBrain(1, ArmyBrains[1], 'ARMY_1', 'x') OnCreateArmyBrain(2, ArmyBrains[2], 'ARMY_2', 'y')")
        at = lambda name: lua.eval("import")(f"/mods/requiem/modules/sim/{name}.lua")
        first, second = lua.eval("ArmyBrains[1]"), lua.eval("ArmyBrains[2]")
        self.assertEqual([(at("Bots").IsBot(brain), at("M28").Plays(brain)) for brain in (first, second)], [(True, True), (True, False)], "each is a teammate")
        self.assertEqual(lua.eval("ScenarioInfo.ArmySetup.ARMY_1.AIPersonality"), "m28aicheat", "M28 needs to see its own name")
        self.assertTrue(lua.eval("import('/mods/M28AI/lua/AI/M28Map.lua').bIsCampaignMap"))
        self.assertTrue(lua.eval("import('/mods/M28AI/lua/AI/M28Overseer.lua').bUnitRestrictionsArePresent"))
        at("Commander").StartRun(3)
        at("Commander").Enlist(1, "uel0001", lua.eval(ENHANCEMENTS)["uel0001"])
        at("Commander").GiveItem(1, "HeavyAntiMatterCannon")
        lua.globals().Enhancements = lua.eval(ENHANCEMENTS)["uel0001"]
        lua.execute("""Unit = { UnitId = 'uel0001', Army = 1, Brain = ArmyBrains[1], Blueprint = { Enhancements = Enhancements } }
            import('/mods/M28AI/lua/AI/M28ACU.lua').GetUpgradePathForACU(Unit)""")
        self.assertEqual(list(lua.eval("Unit.Wanted").values()), ["HeavyAntiMatterCannon"], "its commander has the rules of any other")
        upgrade = lambda: (lua.eval("import('/mods/M28AI/lua/AI/M28UnitInfo.lua').GetUnitUpgradeBlueprint(Factory, true)"),
                           lua.eval("import('/mods/M28AI/lua/AI/M28Economy.lua').UpgradeUnit(Factory, true)"))
        lua.execute("""Has = 1
            categories = setmetatable({}, { __index = function(all) return all end, __mul = function(all) return all end })
            function EntityCategoryContains() return true end
            for _, brain in ipairs(ArmyBrains) do brain.GetCurrentUnits = function() return Has end end
            Factory = { Brain = ArmyBrains[1] }""")
        self.assertEqual(upgrade(), (None, None), "its only factory has units to build")
        lua.execute("Has = 2")
        self.assertEqual(upgrade(), ("ueb0201", "begun"))
        lua.execute("Has, Factory.Brain = 1, ArmyBrains[2]")
        self.assertEqual(upgrade(), ("ueb0201", "begun"), "that's nobody else's business")
        lua.execute("local refresh = import('/mods/M28AI/lua/AI/M28Overseer.lua').RefreshMaxUnitCap refresh({ Army = 1 }) refresh({ Army = 2, RequiemUnitCap = 80 })")
        self.assertEqual(list(lua.globals().Caps.values()), [1000, 80], "an opponent keeps its own")

    def test_m28_commands_the_enemy_if_the_lobby_says_so(self):
        armies = "ARMY_1 = { Human = true }, ARMY_2 = { AIPersonality = 'rush' }, ARMY_3 = { Civilian = true }, " + ", ".join(f"REQUIEM_{i} = {{ Civilian = true }}" for i in range(1, 9))
        for option, mods, commanded in (("m28", "{ location = '/mods/M28AI' }", {1, 2}), ("m28", "{ location = '/mods/other' }", set()), ("mod", "{ location = '/mods/m28ai' }", set())):
            lua = game()
            lua.execute(f"ScenarioInfo = {{ requiem = {{}}, Options = {{ RequiemCommander = '{option}' }}, ArmySetup = {{ {armies} }} }} __active_mods = {{ {mods} }}")
            lua.execute('''
                function OnCreateArmyBrain(index, brain, name) Made[name] = ScenarioInfo.ArmySetup[name].AIPersonality end
                Made = {}
                import('/mods/M28AI/lua/AI/M28ACU.lua').GetUpgradePathForACU = function() end
                import('/mods/M28AI/lua/AI/M28Overseer.lua').RefreshMaxUnitCap = function() end
                import('/mods/M28AI/lua/AI/M28UnitInfo.lua').GetUnitUpgradeBlueprint = function() end
                import('/mods/M28AI/lua/AI/M28Economy.lua').UpgradeUnit = function() end''')
            hook(lua, "simInit.lua")
            for number in range(1, 9):
                lua.execute(f"OnCreateArmyBrain({number}, {{}}, 'REQUIEM_{number}', 'x')")
            there = lua.eval("ScenarioInfo.ArmySetup")
            self.assertEqual({number for number in range(1, 9) if there[f"REQUIEM_{number}"].RequiemM28}, commanded, "as many as there are players and bots")
            self.assertEqual({number for number in range(1, 9) if not there[f"REQUIEM_{number}"].Civilian}, commanded, "the others stay as they are")
            self.assertEqual(dict(lua.globals().Made), {f"REQUIEM_{number}": "m28ai" for number in commanded})
            self.assertFalse(any(there[f"REQUIEM_{number}"].RequiemBot for number in range(1, 9)))

    def test_the_mod_never_needs_m28(self):
        """Its files are only read with an M28 AI in the game: they aren't there for everyone."""
        for path in (MOD / "modules").rglob("*.lua"):
            text = path.read_text(encoding="utf-8")
            self.assertEqual("/mods/M28AI" in text, path.name == "M28.lua", path.name)
        lua = game()
        m28 = lua.eval("import")("/mods/requiem/modules/sim/M28.lua")
        m28.Move(lua.eval("{}"))
        m28.TakeOver(None, None)

    def test_a_bot_answers_everything_and_leaves_the_votes(self):
        self.people("AI")
        bots, screens = self.at("Bots"), self.at("Screens")
        self.at("Record").Load(2, bots.Veteran)
        self.assertEqual(self.at("Record").LevelOf(2)[0], len(list(load("data/service.lua")[1].Levels)), "any commander can go")
        screens.Show(2, self.at("Muster").Screen(2, "Who?", self.lua.eval("{}")))
        bots.AnswerAll(2)
        self.assertIsNone(screens.Describe(2))
        self.assertEqual((len(self.owned("Relics", 2)), len(self.owned("Tech", 2))), (1, 1), "somebody went")
        for kind in ("tech", "relic", "module"):
            screens.Show(2, self.at("Rewards").Screen(2, self.lua.table_from([kind]), ""))
            bots.AnswerAll(2)
            self.assertIsNone(screens.Describe(2))
        self.assertEqual(sum(len(self.owned(owner, 2)) for owner in ("Tech", "Relics", "Modules")), 5)
        screens.Show(2, self.at("Atlas").Screen(2))
        bots.AnswerAll(2)
        self.assertIsNone(self.at("Route").Elect(self.lua.eval("{}"), self.lua.eval("{ 2 }"), 3))
        self.assertIsNone(screens.Describe(2))

    def test_a_bot_buys_what_it_can_and_goes_on(self):
        self.people("AI")
        bots, screens, wallet = self.at("Bots"), self.at("Screens"), self.at("Wallet")
        wallet.Set(2, 1000)
        visit = self.at("Shop").NewVisit(2, "supplies")
        self.lua.globals().visit = visit
        self.lua.execute("""
            local at = function(name) return import('/mods/requiem/modules/sim/' .. name .. '.lua') end
            function RouteOf(army)
                return at('Route').Screen(army, 'Where?', { { Name = 'Buy', Open = function() return at('Shop').Supplies(army, 'Supplies', visit, function() return RouteOf(army) end) end } })
            end
        """)
        screens.Show(2, self.lua.globals().RouteOf(2))
        bots.AnswerAll(2)
        self.assertIsNone(screens.Describe(2))
        self.assertLess(wallet.Of(2), 1000)
        self.assertEqual(list(self.at("Route").Describe(self.armies()).Votes.values()), [], "where to go is for people")
        screens.Show(2, self.at("Shop").Screen(2, "Merchant", self.armies()))
        bots.AnswerAll(2)
        self.assertIsNone(screens.Describe(2))
        self.assertEqual(wallet.Of(1), 0, "it keeps its coins")

    def trade(self, army=1):
        """The trade screen, as the route opens it."""
        self.lua.execute("function Back() return { Title = 'Route', Text = '', Choices = { { Button = true, Name = 'Go' } }, Again = Back, OnPick = function() end } end")
        self.at("Screens").Show(army, self.at("Trade").Screen(army, self.armies(), self.lua.globals().Back))

    def test_what_can_be_traded(self):
        self.give(1, Tech=["air", "gunships", "artillery"], Relics=["plating", "gun"])
        self.give(2, Tech=["artillery"])
        relics = self.at("Relics")
        own = next(relic.id for relic in entries("relics", "Relics") if relic.faction == "UEF")
        relics.Give(1, own)
        self.trade()
        self.click("Two")
        offered = {name for name in self.names(1) if not name.endswith(" CC")} - {"Nothing", "Back"}
        name = lambda owner, thing: self.at(owner).Find(thing).name
        self.assertEqual(offered, {name("Relics", "plating"), name("Relics", "gun")},
                         "not a faction's own relic, not what the other has, not what a technology needs, nor what is no use without that")
        self.assertFalse(self.at("Trade").CanGive(1, 2, self.lua.eval(f"{{ Kind = 'relic', Id = '{own}' }}")))

    def test_two_players_trade(self):
        self.give(1, Tech=["artillery"], Relics=["plating"])
        self.give(2, Relics=["hot_barrels"])
        self.at("Relics").Improve(1, "plating")
        plating, barrels = (self.at("Relics").Find(name).name for name in ("plating", "hot_barrels"))
        self.lua.execute("function Back2() return { Title = 'Route 2', Text = '', Choices = { { Button = true, Name = 'Go' } }, Again = Back2, OnPick = function() end } end")
        self.at("Screens").Show(2, self.lua.globals().Back2())
        self.trade()
        self.click("Two")
        self.click(plating + "+")
        self.click(barrels)
        self.assertIn("on the screen of Two", self.at("Screens").Describe(1).Text)
        self.click("Back")
        self.assertEqual(self.title(1), "Route", "whoever offers can go on")
        self.assertEqual(self.owned("Relics", 1), ["plating"], "nothing has changed hands yet")
        self.assertIn(plating + "+", self.names(2))
        self.click("Agree", 2)
        self.assertEqual(self.title(2), "Route 2", "back to what was there before")
        self.assertEqual((self.owned("Relics", 1), self.owned("Relics", 2)), (["hot_barrels"], ["plating"]))
        self.assertTrue(self.at("Relics").IsImproved(2, "plating"), "a workshop's work goes with it")
        self.assertFalse(self.at("Relics").IsImproved(1, "plating"))
        self.assertEqual(self.title(1), "You have a deal")
        self.click("Very well")
        self.assertEqual(self.title(1), "Route")

    def test_a_trade_can_be_refused_or_come_too_late(self):
        for agree, taken_away, told in ((False, False, "No deal"), (True, True, "Too late")):
            self.reset()
            self.give(1, Tech=["artillery"])
            self.at("Wallet").Set(2, 100)
            self.trade()
            self.click("Two")
            self.click(self.at("Tech").Find("artillery").name)
            self.click("50 CC")
            if taken_away:
                self.at("Wallet").Set(2, 10)
            self.click("Agree" if agree else "No, thank you", 2)
            self.assertEqual(self.title(1), told)
            self.assertEqual((self.owned("Tech", 1), self.owned("Tech", 2), self.at("Wallet").Of(1)), (["artillery"], [], 0))

    def test_a_bot_takes_what_is_worth_it(self):
        self.people("AI")
        price = self.at("Tech").Find("artillery").price
        for coins, title in ((price // 50 * 25, "No deal"), (200, "You have a deal")):
            self.reset()
            self.give(2, Tech=["artillery"])
            self.at("Wallet").Set(1, 200)
            self.trade()
            self.click("Two")
            self.click(f"{min((sum_ for sum_ in (25, 50, 100, 200)), key=lambda sum_: abs(sum_ - coins))} CC")
            self.click(self.at("Tech").Find("artillery").name)
            self.assertEqual(self.title(1), title)
            self.assertEqual(self.owned("Tech", 1), ["artillery"] if title == "You have a deal" else [])
            self.click("Very well")
            self.assertEqual(self.title(1), "Trade with whom?")

    def test_a_gift(self):
        self.at("Wallet").Set(1, 60)
        self.trade()
        self.click("Two")
        self.click("50 CC")
        self.click("Nothing: it's a gift")
        self.click("Agree", 2)
        self.assertEqual((self.at("Wallet").Of(1), self.at("Wallet").Of(2)), (10, 50))
        self.assertEqual(self.title(1), "A gift")

    def test_a_long_list_has_pages(self):
        for relic in entries("relics", "Relics"):
            if not relic.faction:
                self.at("Relics").Give(1, relic.id)
        self.trade()
        self.click("Two")
        seen, page = [], 1
        while more := next((name for name in self.names(1) if name.startswith(f"More ({page} ")), None):
            seen += [name for name in self.names(1)][:next(i for i, name in enumerate(self.names(1)) if name.startswith("More"))]
            self.click(more)
            page += 1
        self.assertGreater(page, 2)
        self.assertEqual(sorted(seen), sorted(self.at("Relics").Find(name).name for name in self.owned("Relics", 1)))
        self.assertTrue(any(name.startswith("More (1 ") for name in self.names(1)), "and round again")

    def test_what_is_given_away_cannot_be_built_any_more(self):
        self.lua.execute("""
            Rights = {}
            local framework = import('/lua/scenarioframework.lua')
            framework.AddRestriction = function(army) Rights[army] = 0 end
            framework.RemoveRestriction = function(army) Rights[army] = Rights[army] + 1 end
        """)
        self.reset()
        self.give(1, Tech=["artillery", "logistics"])
        self.assertEqual(self.lua.eval("Rights[1]"), 3, "what everyone builds, and two more")
        self.at("Tech").Take(1, "artillery")
        self.assertEqual(self.lua.eval("Rights[1]"), 2)
        self.assertEqual(self.owned("Tech", 1), ["logistics"])

    def test_every_act_starts_with_a_relic(self):
        muster, screens = self.at("Muster"), self.at("Screens")
        self.lua.execute("Before = { Title = 'Who?', Text = '', Choices = { { Name = 'Me' } }, OnPick = function() end }")
        screens.Show(1, muster.WithRelic(1, 1, self.lua.globals().Before))
        self.click("Me")
        screens.Show(2, muster.WithRelic(2, 1, None))
        for army in (1, 2):
            self.assertEqual(len(self.names(army)), 3)
            self.pick(army, 1)
            self.assertIsNone(screens.Describe(army))
            self.assertEqual(len(self.owned("Relics", army)), 1)


class Lists(Shared):
    """Which map comes after which, and which the lobby shows."""

    def setUp(self):
        super().setUp()
        self.atlas = self.at("Atlas")
        self.maps = self.lua.eval("import")("/mods/requiem/data/maps.lua")

    def test_a_series_stays_together(self):
        for start, then in (("act1", "act2"), ("red2", "red3"), ("quiet4", "quiet5")):
            here = self.maps.Maps[start]
            self.atlas.StartRun(start, here.act, "series")
            self.assertEqual(self.atlas.Next(here.act + 1, False), then)
            self.assertEqual(self.maps.Maps[self.atlas.FirstMap()].series, here.series)
            self.assertEqual(self.maps.Maps[self.atlas.FirstMap()].act, 1)

    def test_a_random_way_goes_everywhere(self):
        self.atlas.StartRun("act1", 1, "random")
        self.assertEqual({self.atlas.Next(2, False) for _ in range(60)}, set(self.maps.OfAct(2).values()))
        self.assertEqual(self.atlas.Next(2, True), "act2", "but not in the campaign")

    def test_everyone_votes_for_the_next_map(self):
        self.atlas.StartRun("red1", 1, "choose")
        self.assertIsNone(self.atlas.Next(2, False), "that's for the players to say")
        maps = list(self.maps.OfAct(2).values())
        screens = self.at("Screens")
        for army in (1, 2):
            screens.Show(army, self.atlas.Screen(2))
            self.assertEqual(self.names(army), [self.maps.Maps[key].name for key in maps])
            self.pick(army, 3)
        self.assertEqual(self.atlas.Decide(2, self.armies()), maps[2])
        self.assertIn(self.atlas.Decide(2, self.armies()), maps, "nobody voted: any of them")

    def test_a_map_from_before_there_were_series(self):
        self.atlas.StartRun(None, 2, None)
        self.assertEqual((self.atlas.MapHere(), self.atlas.WayNow()), ("act2", "series"))

    def test_a_saved_run_only_goes_on_where_it_should(self):
        self.atlas.StartRun("red1", 1, "choose")
        saved = self.saved(done=True)
        self.assertEqual((saved.Map, saved.Way), (saved.Map, "choose"))
        saved.Map = "quiet2"
        saved.Route = None
        self.atlas.StartRun("act2", 2, "series")
        self.assertIn("The Orchard", self.unpack(saved, act=2))
        self.atlas.StartRun("quiet2", 2, "series")
        self.assertIsNone(self.unpack(saved, act=2))
        self.assertEqual(self.atlas.WayNow(), "choose", "it keeps its own way")

    def test_a_run_saved_by_an_older_version_goes_on(self):
        self.atlas.StartRun("act1", 1, "series")
        saved = self.saved()
        saved.Map = saved.Way = None
        self.atlas.StartRun("act1", 1, "series")
        self.assertIsNone(self.unpack(saved))

    def shown(self, **profile):
        """The lobby's list, for a player with these in their profile."""
        lua = game()
        lua.globals().Profile = lua.table_from({key: lua.table_from(value) if isinstance(value, dict) else value for key, value in profile.items()})
        lua.execute("""
            import('/lua/user/prefs.lua').GetFromCurrentProfile = function(key) return Profile[key] end
            local data = import('/mods/requiem/data/maps.lua')
            local all = { { name = 'Setons Clutch' }, { name = 'of an older version', requiem = { act = 1, map = 'act1' } } }
            for act = 1, 5 do
                for _, map in ipairs(data.OfAct(act)) do table.insert(all, { name = map, requiem = { act = act, map = map, sectors = {} } }) end
            end
            local util = import('/lua/ui/maputil.lua')
            util.EnumerateSkirmishScenarios = function() return all end
            local list = import('/mods/requiem/modules/ui/MapList.lua')
            list.Install()
            list.Install()
            Shown = util.EnumerateSkirmishScenarios()
        """)
        return [scenario.name for scenario in lua.globals().Shown.values()]

    def test_the_lobby_shows_the_first_act_and_where_runs_go_on(self):
        first = ["Setons Clutch", "act1", "red1", "quiet1"]
        self.assertEqual(self.shown(), first)
        self.assertEqual(self.shown(RequiemRun=False), first)
        self.assertEqual(self.shown(RequiemRun={"Act": 3, "Map": "red3"}), first + ["red3 - your run"])
        self.assertEqual(self.shown(RequiemRun={"Act": 3, "Map": "red3"}, RequiemCampaign={"Act": 2}), first + ["act2 - your run", "red3 - your run"],
                         "a run from an older version has no map: it's on the first series")
        self.assertEqual(self.shown(RequiemRun={"Act": 1, "Map": "red1"}), ["Setons Clutch", "act1", "red1 - your run", "quiet1"])

    def test_a_broken_profile_keeps_the_list(self):
        for broken in ({"Act": "x", "Map": {}}, {"Map": "nowhere"}, {}, 7, "x"):
            self.assertGreaterEqual(len(self.shown(RequiemRun=broken if not isinstance(broken, dict) else {k: v for k, v in broken.items() if not isinstance(v, dict)})), 4)


class Fights(unittest.TestCase):
    """What a fight has besides its goal: how long it is, reinforcements, a base that faces the enemy, settlements."""

    def test_harder_fights_are_longer(self):
        for name in ("Fights", "Elites", "Bosses"):
            for fight in entries("sectors", name):
                if fight.goal in ("hold", "protect", "seize"):
                    self.assertLess(fight.time.easy, fight.time.normal, fight.id)
                    self.assertLess(fight.time.normal, fight.time.hard, fight.id)
        after = load("data/opponents.lua")[1].Reinforcements.after
        self.assertGreater(after.easy, after.normal)
        self.assertGreater(after.normal, after.hard)

    def test_reinforcements_grow_and_come_again(self):
        lua, sector = load("modules/sim/Sector.lua")
        lua.execute("""
            Came = {}
            local at = function(name) return import('/mods/requiem/modules/sim/' .. name .. '.lua') end
            local enemies = at('Enemies')
            Opponent = { Asleep = 0, Alive = {} }
            enemies.Active = function() return { Opponent } end
            enemies.Settle = function() end
            enemies.Spare = function() end
            Waves = 0
            enemies.SendWave = function() Waves = Waves + 1 end
            enemies.Update = function() end
            enemies.CountFighting = function() return 0 end
            enemies.CountFactories = function() return 1, 1 end
            enemies.Reinforce = function(_, act, strength) table.insert(Came, { at('Sector').State().Seconds, strength }) end
            at('Places').Flanks = function() return {} end
            at('Places').OfOpponent = function() return { 0, 0 } end
            at('Places').OfPlayer = function() return { 0, 0 } end
            at('Commander').IsAlive = function() return false end
            at('Goals').Main.destroy.Outcome = function() end
            at('Goals').Main.hold.Outcome = function() end
            at('Burdens').StartRun()
            at('Strongholds').Build = function() end
            at('Strongholds').Update = function() end
            at('Strongholds').StrengthOf = function() return 1 end
            Setup = { Act = 1, Here = { Sector = 1, Group = 1 }, Humans = {}, Strength = 2, Difficulty = 'normal', Area = {} }
            Fight = function(goal)
                Came = {}
                at('Sector').Start({ id = goal, goal = goal, name = goal, text = '', base = 'camp', time = { easy = 1, normal = 2, hard = 3 } }, Setup)
                for _ = 1, 600 do at('Sector').Update() end
                return Came
            end
        """)
        lua.eval("import")("/mods/requiem/modules/sim/Random.lua").Seed(3)
        came = [tuple(one.values()) for one in lua.globals().Fight("destroy").values()]
        self.assertEqual([when for when, _ in came], [390, 465, 540])
        for (_, size), wanted in zip(came, (1.4, 2.1, 2.8)):
            self.assertAlmostEqual(size, wanted)
        self.assertEqual(list(lua.globals().Fight("hold").values()), [], "that one is over by itself")
        usual, lua.globals().Waves = lua.globals().Waves / 2, 0
        lua.execute("Opponent.Asleep = 100")
        lua.globals().Fight("hold")
        self.assertEqual(lua.globals().Waves, usual - 2, "those at 40 and 72 seconds")

    def placed(self, enemy, act=5, stop=5):
        """Where the parts of a base go for a player at 100, 100 whose enemy is there."""
        lua, base = load("modules/sim/Base.lua")
        lua.execute("""
            Spots = {}
            Brain = { Army = 1, Nickname = 'One', GetArmyStartPos = function() return 100, 100 end, GetFactionIndex = function() return 1 end }
            function Brain:CreateUnitNearSpot(id, x, z) table.insert(Spots, { id, x, z }) return {} end
            function Brain:CreateResourceBuildingNearest() return {} end
        """)
        modules = lua.eval("import")("/mods/requiem/modules/sim/Modules.lua")
        modules.Reset(1)
        for module in entries("modules", "Modules"):
            modules.Give(1, module.id)
        base.Place(lua.globals().Brain, act, stop, lua.table_from(enemy))
        return [tuple(one.values()) for one in lua.globals().Spots.values()], lua.eval("import")("/mods/requiem/data/bases.lua")

    def test_the_defences_are_between_the_base_and_the_enemy(self):
        deposits = [(13, 0), (-13, 0), (0, 13), (0, -13), (-14, -14), (14, 14), (-21, 12)]
        for enemy, ahead in (((300, 100), (1, 0)), ((-100, 100), (-1, 0)), ((100, 300), (0, 1)), ((100, -100), (0, -1))):
            placed, data = self.placed(enemy)
            forward = lambda x, z: (x - 100) * ahead[0] + (z - 100) * ahead[1]
            by_part = {}
            for unit, x, z in placed:
                part = next(name for name, ending in data.Parts.items() if "ue" + ending == unit)
                by_part.setdefault(part, []).append(forward(x, z))
                near = 1 if part == "wall" else 2 if part in ("power", "pointDefence", "radar", "engineer") else 3
                for dx, dz in deposits:
                    if part != "engineer":
                        self.assertGreater(max(abs(x - 100 - dx), abs(z - 100 - dz)), near, (enemy, part, dx, dz))
            defences = min(min(by_part[part]) for part in ("pointDefence", "t2PointDefence", "antiAir", "shield", "missileDefence") if part in by_part)
            lives_on = max(max(by_part[part]) for part in ("power", "massStorage", "energyStorage", "landFactory", "airFactory") if part in by_part)
            self.assertGreater(defences, lives_on, enemy)
            self.assertGreater(min(by_part["wall"]), min(by_part["pointDefence"]), "and the walls are in front of them")

    def test_settlements(self):
        lua, civilians = load("modules/sim/Civilians.lua")
        lua.execute("""
            Built, Friends = {}, {}
            local function unit(id) return { SetReclaimable = function() end, SetDoNotTarget = function(self) self.spared = true end, SetCapturable = function() end, GetPosition = function() return { 1, 2, 3 } end, Destroy = function(self) self.gone = true end, id = id } end
            local brain = { CanBuildStructureAt = function() return Room end, CreateUnitNearSpot = function(_, id) local made = unit(id) table.insert(Built, made) return made end }
            Room = true
            function IsDestroyed(unit) return unit.gone end
            function GetSurfaceHeight() return 0 end
            local enemies = import('/mods/requiem/modules/sim/Enemies.lua')
            enemies.Spare = function(players) return players < 8 and { Brain = brain } or nil end
            enemies.NearestTo = function() return { Brain = brain } end
            enemies.Befriend = function(_, hostile) table.insert(Friends, hostile) end
            Places = { { 10, 10 }, { 20, 20 } }
        """)
        lua.eval("import")("/mods/requiem/modules/sim/Random.lua").Seed(5)
        places = lua.globals().Places

        def kinds(option, players=1, count=60):
            civilians.StartRun(option)
            found = []
            for _ in range(count):
                civilians.StartFight(places, players)
                found.append(civilians.KindHere())
            return found
        both = kinds("both")
        self.assertEqual(set(both), {None, "neutral", "hostile"})
        self.assertTrue(15 < both.count(None) < 45, "about half of the fights")
        self.assertEqual(set(kinds("neutral")), {None, "neutral"})
        self.assertEqual(set(kinds("hostile")), {None, "hostile"})
        self.assertEqual(set(kinds("none")), {None})
        self.assertEqual(set(kinds("anything")), {None, "neutral", "hostile"}, "as the lobby starts with")
        self.assertEqual(set(kinds("both", players=8)), {None, "hostile"}, "nobody is left to be neutral")
        civilians.StartRun("none")
        civilians.Force("neutral")
        civilians.StartFight(places, 1)
        self.assertEqual((civilians.KindHere(), civilians.Count()), ("neutral", (6, 6)))
        self.assertTrue(civilians.Target().spared, "only who's sent there fires at it")
        lua.globals().Room = False
        civilians.Force("neutral")
        civilians.StartFight(places, 1)
        self.assertIsNone(civilians.KindHere(), "nowhere to build it")
        civilians.Force("neutral")
        civilians.StartFight(lua.eval("{}"), 1)
        self.assertIsNone(civilians.KindHere(), "the campaign has none")

    def test_an_enemy_that_m28_commands_has_the_mass_of_its_waves(self):
        lua, generals = load("modules/sim/Generals.lua")
        lua.execute('''
            Given = {}
            categories = setmetatable({}, { __index = function(all) return all end, __add = function(all) return all end,
                __sub = function(all) return all end, __mul = function(all) return all end })
            local framework = import('/lua/scenarioframework.lua')
            framework.AddRestriction = function() table.insert(Given, 'closed') end
            framework.RemoveRestriction = function() table.insert(Given, 'open') end
            local function made() return { GetFractionComplete = function() return 1 end, AddUnitCallback = function(_, fn) Lose = Lose or fn end,
                Blueprint = { Economy = { BuildRate = 20 } }, SetBuildRate = function(_, rate) Rate = rate end } end
            Lose, Rate = false, 0
            import('/mods/requiem/modules/sim/M28.lua').Credit = function(_, mass) Credit = mass end
            local factory = made()
            More = made
            function IsDestroyed(unit) return unit.gone end
            function EntityCategoryContains() return true end
            Brain = { GetListOfUnits = function() return Units end, GetEconomyIncome = function() return Own / 10 end, GetEconomyStored = function() return 5 end,
                GiveResource = function(_, kind, amount) table.insert(Given, { kind, amount }) end, TakeResource = function(_, kind, amount) table.insert(Given, { kind, -amount }) end }
            Units, Own = { factory }, 4
            Opponent = { Army = 3, Brain = Brain, Wave = 1, Razed = 0, Limits = { { Of = { All = function() end, New = function() end }, More = 1, Full = false } } }
            Brain.GetCurrentUnits = function() return table.getn(Units) end
            Enlist = function(_, unit, holds) unit.RequiemEnlisted = holds end
        ''')
        g = lua.globals()
        generals.Fund(g.Opponent, 160, 32)
        self.assertFalse(g.Opponent.Due, "only every second wave")

        def second(sleeps=False):
            lua.execute("Given = {}")
            generals.Update(g.Opponent, g.Enlist, sleeps)
            return [one if isinstance(one, str) else tuple(one.values()) for one in g.Given.values()]
        self.assertEqual(second(), [("MASS", 160 * 2.4 / 32 - 4), ("ENERGY", 12 * (160 * 2.4 / 32 - 4))], "what its extractors don't make")
        self.assertEqual(g.Credit, 8, "and M28 knows")
        self.assertEqual(g.Rate, 20, "one T3 factory is fast enough for that")
        g.Opponent.Income = 80
        second()
        self.assertAlmostEqual(g.Rate, 20 * 80 * 0.75 / 18, msg="but not for ten times as much")
        g.Opponent.Income = 12
        lua.execute("Own = 20")
        self.assertEqual(second(), [("MASS", -5)], "no more than it has")
        lua.execute("Own = 0")
        self.assertEqual(second(True), [("MASS", 0)], "saboteurs")
        lua.execute("Own = 8 table.insert(Units, More())")
        self.assertIn("closed", second(), "one more factory than its base had")
        lua.execute("Lose() table.remove(Units, 1)")
        self.assertIn("open", second())
        self.assertEqual(g.Opponent.Razed, 1)

    def test_the_army_of_m28_gets_where_it_is_sent(self):
        lua, generals = load("modules/sim/Generals.lua")
        lua.execute('''
            Now, Left, Sent = 100, {}, 0
            categories = setmetatable({}, { __index = function(all) return all end, __sub = function(all) return all end, __mul = function(all) return all end })
            function GetGameTimeSeconds() return Now end
            function VDist2(x, z, x2, z2) return math.sqrt((x - x2) * (x - x2) + (z - z2) * (z - z2)) end
            function IsDestroyed() return false end
            function EntityCategoryContains() return true end
            function IssueClearCommands() end
            function IssueAggressiveMove(units) Sent = table.getn(units) end
            import('/mods/requiem/modules/sim/M28.lua').LeaveAlone = function(units, seconds) table.insert(Left, seconds) end
            Opponent = { Army = 3, At = { 0, 0 }, Alive = {} }
            function Add(count, holds)
                for _ = 1, count do table.insert(Opponent.Alive, { Unit = { IsUnitState = function() end }, Holds = holds }) end
            end
            Add(9, 'own') Add(5, true) Add(3, false)
        ''')
        g = lua.globals()
        far = lua.eval("{ 300, 20, 0 }")
        self.assertFalse(generals.Press(g.Opponent, far), "nine are too few, and guards and waves aren't its own")
        g.Add(1, "own")
        self.assertTrue(generals.Press(g.Opponent, far))
        self.assertEqual(g.Sent, 10)
        slowest = 2.5  # what T1 artillery does, about
        self.assertGreater(g.Left[1], 300 / slowest, "M28 would call them back before they're there")
        g.Now = 100 + 300 / slowest
        self.assertFalse(generals.Press(g.Opponent, far), "they're still at it")
        g.Now = 100 + g.Left[1] + 1
        self.assertTrue(generals.Press(g.Opponent, far))

    def test_the_waves_still_come_if_m28_commands(self):
        lua, enemies = load("modules/sim/Enemies.lua")
        lua.execute('''
            categories = setmetatable({}, { __index = function(all) return all end })
            __blueprints = setmetatable({}, { __index = function() return { Economy = { BuildCostMass = 50 } } end })
            Kept, Funded = 0, 0
            function IsDestroyed() return false end
            function EntityCategoryContains() return true end
            import('/lua/game.lua').IsRestricted = function() return false end
            local generals = import('/mods/requiem/modules/sim/Generals.lua')
            generals.Reserve = function() Kept = Kept + 1 end
            M28s = { Unit = {}, Holds = 'own' }
            generals.Fund = function() Funded = Funded + 1 end
            local style = import('/mods/requiem/data/opponents.lua').Styles[1]
            Opponent = { Army = 3, Commanded = true, Wave = 0, Faction = 1, Style = style, At = { 0, 0 }, Facing = { 1, 0 }, Factories = { {} }, Alive = {},
                Brain = { CreateUnitNearSpot = function() return { SetCapturable = function() end } end } }
        ''')
        g = lua.globals()
        lua.eval("import")("/mods/requiem/modules/sim/Random.lua").Seed(5)
        lua.execute("for _ = 1, 60 do table.insert(Opponent.Alive, M28s) end")

        def came():
            enemies.SendWave(g.Opponent, 1, 1, lua.eval("{}"))
            return [one.Holds for one in g.Opponent.Alive.values()].count(False)
        first = came()
        self.assertGreater(first, 0, "however many M28 has")
        self.assertEqual(g.Kept, first, "it leaves them alone, and they go by themselves")
        self.assertEqual(g.Funded, 1, "and M28 has its mass too")
        for _ in range(60):
            most = came()
        self.assertEqual(came(), most, "but the waves have a limit of their own")

    def test_whose_side_a_settlement_is_on(self):
        lua, enemies = load("modules/sim/Enemies.lua")
        lua.execute("""
            ArmyBrains = { { Name = 'ARMY_1' }, { Name = 'REQUIEM_1' }, { Name = 'REQUIEM_2' } }
            Sides = {}
            function SetAlliance(army, other, side) Sides[army] = other == 3 and side end
        """)
        for hostile, sides in ((True, ["Enemy", "Ally"]), (False, ["Neutral", "Enemy"])):
            enemies.Befriend(lua.eval("{ Army = 3 }"), hostile)
            self.assertEqual(list(lua.globals().Sides.values()), sides, "the player's, and the opponent's")

    def test_the_lobby_offers_every_kind_of_settlement(self):
        options = {option.key: option for option in load("lua/AI/LobbyOptions/lobbyoptions.lua")[1].AIOpts.values()}
        allowed = load("data/civilians.lua")[1].Allowed
        self.assertEqual({value.key for value in options["RequiemCivilians"]["values"].values()}, set(allowed))
        self.assertEqual({value.key for value in options["RequiemMaps"]["values"].values()}, {"series", "choose", "random"})
        self.assertEqual([value.key for value in options["RequiemCommander"]["values"].values()], ["mod", "m28"])

    def test_an_airlift_takes_its_time(self):
        lua, relics = load("modules/sim/Relics.lua")
        lua.execute("""
            Sent = {}
            local at = function(name) return import('/mods/requiem/modules/sim/' .. name .. '.lua') end
            at('Airlift').Send = function(army, faction, ids) table.insert(Sent, ids) end
            at('Commander').UnitIdOf = function() return 'uel0001' end
            at('Commander').IsAlive = function() return false end
            Brain = { GetFactionIndex = function() return 1 end, GetArmyStartPos = function() return 100, 100 end }
            Area = { x0 = 0, y0 = 0, x1 = 512, y1 = 512 }
        """)
        g = lua.globals()
        call = lambda: relics.CallAirlift(1, g.Brain, g.Area, lua.eval("{ 200, 200 }"), lua.eval("{ 400, 100 }"))
        relics.Reset(1)
        self.assertIsNone(relics.AirliftOf(1))
        self.assertFalse(call(), "not without the relic")
        relics.Give(1, "airlift")
        relics.OnSector(1, g.Brain)
        wait = relics.AirliftOf(1)
        self.assertGreater(wait, 0)
        for _ in range(wait):
            self.assertFalse(call())
            relics.Update(1, g.Brain)
        self.assertTrue(call())
        self.assertFalse(call(), "once")
        for _ in range(relics.AirliftOf(1)):
            relics.Update(1, g.Brain)
        relics.Improve(1, "airlift")
        self.assertTrue(call())
        units = load("data/enemies.lua")[1].Units
        kinds = [{next(name for name, by in units.items() if unit in by.values()) for unit in ids.values()} for ids in g.Sent.values()]
        self.assertEqual(kinds, [{"heavy_tank", "missiles", "flak"}, {"siege_bot", "heavy_artillery"}], "T2, and T3 from the workshop")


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

    def setUp(self):
        self.folders = sorted((REPO / "maps").iterdir())

    def markers(self, folder):
        """Every marker of a map by its name, with where it is."""
        save = (folder / f"{folder.name.split('.')[0]}_save.lua").read_text(encoding="utf-8")
        self.assertNotIn("['resource']", save, "the mod makes the deposits, or some would show where nobody can build")
        return {name: (float(x), float(z)) for name, x, z in
                re.findall(r"\['(\w+)'\] = \{ \['type'\].*?VECTOR3\(([\d.]+), [\d.]+, ([\d.]+)\) \}", save)}

    def test_every_series_has_a_map_for_every_act(self):
        acts = load("data/route.lua")[1].MostActs
        data = load("data/maps.lua")[1]
        self.assertGreater(len(list(data.Series)), 1)
        self.assertEqual(sorted(folder.name.split(".")[0][len("requiem_"):] for folder in self.folders), sorted(data.Maps), "nothing else, and none twice")
        for series in data.Series.values():
            self.assertEqual(sorted(there.act for there in data.Maps.values() if there.series == series.id), list(range(1, acts + 1)), series.name)
        folders = {folder.name.split(".")[0][len("requiem_"):]: folder for folder in self.folders}
        for key, there in data.Maps.items():
            folder = folders[key]
            scenario = (folder / f"requiem_{key}_scenario.lua").read_text(encoding="utf-8")
            info = self.info(folder)
            self.assertEqual((info.act, info.map), (there.act, key))
            self.assertIn(f'name = "Requiem act {there.act}: {data.TitleOf(key)}"', scenario, "the lobby's list has them in order")
            self.assertIn(f"/maps/{folder.name}/requiem_{key}.scmap", scenario)
            self.assertEqual(there.file, f"/maps/{folder.name}/requiem_{key}_scenario.lua")
            for number in range(1, 9):
                self.assertIn(f"ARMY_{number}", self.markers(folder), "where the lobby shows a player")
                self.assertTrue(f"'ARMY_{number}'" in scenario and f"REQUIEM_{number}" in scenario, (key, number))

    def info(self, folder, lua=None):
        """What a map's scenario file tells the mod."""
        lua = lua or game()
        lua.execute("function STRING(text) return text end")
        lua.execute((folder / f"{folder.name.split('.')[0]}_scenario.lua").read_text(encoding="utf-8"))
        return lua.globals().ScenarioInfo.requiem

    def test_every_sector_has_its_places(self):
        base = {"", "_H", *(f"_M{mass}" for mass in range(1, 7))}
        for folder in self.folders:
            markers, sectors = self.markers(folder), list(self.info(folder).sectors.values())
            covered = 0
            for number, sector in enumerate(sectors, 1):
                there = {name[3:]: at for name, at in markers.items() if name.startswith(f"S{number}_")}
                needed = {f"{side}{place}{part}" for side in "PE" for place in range(1, sector.places + 1) for part in base} | {"F1", "F2", "X1"}
                needed |= {f"Zone{group}" for group in range(1, sector.places // 4 + 1)} | {f"C{number}" for number in range(1, sector.places // 2 + 1)}
                self.assertLessEqual(needed, set(there), (folder.name, number))
                self.assertIn(sector.places, (4, 8))
                self.assertNotIn(f"P{sector.places + 1}", there)
                for name, (x, z) in there.items():
                    self.assertTrue(sector.x < x < sector.x + sector.width and sector.z < z < sector.z + sector.height, (folder.name, number, name))
                covered += sector.width * sector.height
            self.assertEqual(covered, 1024 * 1024, "nothing is left over, and none lie on each other")
            self.assertFalse([name for name in markers if name[0] == "S" and int(name[1]) > len(sectors)])

    def test_no_two_sectors_of_a_map_are_alike(self):
        """Different sizes, and different kinds of ground, with room for eight players in more than one."""
        shapes = set()
        for folder in self.folders:
            sectors = list(self.info(folder).sectors.values())
            self.assertGreaterEqual(len({(one.width, one.height) for one in sectors}), 2, folder.name)
            self.assertEqual(len({one.ground for one in sectors}), len(sectors), folder.name)
            self.assertGreaterEqual(sum(one.places == 8 for one in sectors), 2, folder.name)
            self.assertEqual(sectors[0].places, 8, "the lobby shows the players in the first")
            shapes |= {one.ground.split(",")[0] for one in sectors}
        self.assertGreaterEqual(len(shapes), 5)

    def places(self, folder):
        """modules/sim/Places.lua on a map, and the deposits it makes."""
        lua = game()
        lua.globals().Where = lua.table_from(
            {name: lua.table_from({"position": lua.table_from([x, 0, z])}) for name, (x, z) in self.markers(folder).items()})
        lua.execute("""
            Made = {}
            import('/lua/sim/scenarioutilities.lua').GetMarker = function(name) return Where[name] end
            function GetTerrainHeight() return 20 end
            function CreateResourceDeposit(kind, x, y, z) table.insert(Made, { kind, x, z }) end
            function CreatePropHPR() end
            function CreateSplat() end
        """)
        self.info(folder, lua)
        return lua, lua.eval("import")("/mods/requiem/modules/sim/Places.lua")

    def test_every_deposit_is_where_somebody_plays(self):
        for folder in self.folders:
            for players in (1, 3, 8):
                lua, places = self.places(folder)
                parts = places.PartsFor(players)
                areas = [places.AreaFor(part, players) for part in parts.values()]
                count = places.MakeDeposits(parts, players)
                made = [tuple(one.values()) for one in lua.globals().Made.values()]
                self.assertEqual(len(made), count)
                self.assertEqual(len(set(made)), count, "none twice")
                for _, x, z in made:
                    self.assertTrue(any(area.x0 < x < area.x1 and area.y0 < z < area.y1 for area in areas), (folder.name, x, z))
                for part in parts.values():
                    for player in range(1, players + 1):
                        for x, z in (places.OfPlayer(part, player).values(), places.OfOpponent(part, player).values()):
                            near = [kind for kind, mx, mz in made if abs(mx - x) < 26 and abs(mz - z) < 26]
                            self.assertGreaterEqual(near.count("Mass"), 6, (folder.name, player))
                            self.assertGreaterEqual(near.count("Hydrocarbon"), 1, (folder.name, player))

    def test_an_older_versions_map_is_known(self):
        lua, places = self.places(self.folders[0])
        self.assertTrue(places.AreHere())
        lua.execute("ScenarioInfo.requiem.sectors = nil")
        self.assertFalse(places.AreHere())

    def test_the_two_fights_of_a_sector_start_elsewhere(self):
        lua, places = self.places(self.folders[0])
        first, second = (lua.eval(f"{{ Sector = 1, Group = {group} }}") for group in (1, 2))
        starts = [[tuple(places.OfPlayer(here, player).values()) for player in range(1, 9)] for here in (first, second)]
        self.assertEqual(starts[0], starts[1][4:] + starts[1][:4], "the same eight places, from another one on")
        self.assertEqual(len(set(starts[0])), 8)

    def test_the_sides_of_a_fight_can_be_swapped(self):
        for folder in self.folders:
            lua, places = self.places(folder)
            for part in places.PartsFor(2).values():
                other = lua.table_from(dict(part.items()) | {"Flip": True})
                for player in (1, 2):
                    self.assertEqual(tuple(places.OfPlayer(part, player).values()), tuple(places.OfOpponent(other, player).values()))
                self.assertEqual(dict(places.AreaFor(part, 2).items()), dict(places.AreaFor(other, 2).items()), "over the same ground")


class Bases(unittest.TestCase):
    """What the enemy builds (modules/sim/Strongholds.lua)."""

    def setUp(self):
        self.lua, self.strongholds = load("modules/sim/Strongholds.lua")
        self.data = self.lua.eval("import")("/mods/requiem/data/strongholds.lua")
        self.units = self.lua.eval("import")("/mods/requiem/data/enemies.lua").Units
        self.lua.execute("""
            Now, Units = 0, {}
            function GetGameTimeSeconds() return Now end
            function IsDestroyed(unit) return unit.gone or false end
            function GetSurfaceHeight() return 0 end
            function SetArmyColor() end
            function SetIgnoreArmyUnitCap() end
            function SetAlliance() end
            function VDist2(ax, az, bx, bz) return math.sqrt((ax - bx) * (ax - bx) + (az - bz) * (az - bz)) end
            function Rect(a, b, c, d) return { a, b, c, d } end
            function Unit(id, x, z)
                local unit = { UnitId = id, Army = 5, at = { x, 0, z }, idle = true }
                unit.SetCapturable = function() end
                unit.GetPosition = function() return unit.at end
                unit.GetFractionComplete = function() return 1 end
                unit.IsIdleState = function() return unit.idle end
                table.insert(Units, unit)
                return unit
            end
            function GetUnitsInRect(rect)
                local found = {}
                for _, unit in ipairs(Units) do
                    local x, z = unit.at[1], unit.at[3]
                    if x >= rect[1] and z >= rect[2] and x <= rect[3] and z <= rect[4] then table.insert(found, unit) end
                end
                return found
            end
            Ordered = {}
            function IssueBuildMobile(builders, at, id) builders[1].idle = false table.insert(Ordered, { id, at[1], at[3], builders[1] }) end
            Deposits = {}
            local brain = { Name = 'REQUIEM_1', Army = 5 }
            function brain:CreateUnitNearSpot(id, x, z) return Unit(id, x, z) end
            function brain:CreateResourceBuildingNearest(id, x, z) return Unit(id, x + 13, z) end
            ArmyBrains = { brain }
            local places = import('/mods/requiem/modules/sim/Places.lua')
            places.Further = function() return Sites end
            places.OfPlayer = function() return { 300, 100 } end
        """)
        self.enemies = self.lua.eval("import")("/mods/requiem/modules/sim/Enemies.lua")
        self.lua.eval("import")("/mods/requiem/modules/sim/Random.lua").Seed(4)
        self.enemies.StartRun()

    def build(self, kind="camp", act=1, difficulty="normal", sites=((150, 100), (100, 160), (60, 60), (260, 100), (100, 40), (170, 60))):
        """A base at 100, 100, with the player at 300, 100. Returns what's there."""
        self.enemies.FightOnly(1)
        self.enemies.Settle(1, self.lua.eval("{ 100, 100 }"), self.lua.eval("{ 300, 100 }"))
        self.lua.globals().Sites = self.lua.table_from([self.lua.table_from(site) for site in sites])
        self.lua.execute(f"Setup = {{ Act = {act}, Difficulty = '{difficulty}', Here = {{}}, Area = {{}}, Humans = {{ 1 }} }}")
        self.strongholds.Build(kind, self.lua.globals().Setup)
        return [(unit.UnitId, unit.at[1], unit.at[3]) for unit in self.lua.globals().Units.values()]

    def outposts(self):
        return self.strongholds.OutpostsOf(self.enemies.Active()[1])

    def pass_time(self, start, end):
        """Every engineer finishes what it was told at once."""
        for second in range(start, end):
            self.strongholds.Update(second)
            self.lua.execute("for _, order in ipairs(Ordered) do Unit(order[1], order[2], order[3]) order[4].idle = true end Ordered = {}")

    def test_everything_in_a_base_is_known(self):
        lists = [kind.parts for kind in self.data.Kinds.values()] + list(self.data.Grows.values()) + list(self.data.Harder.values())
        parts = {part[1] for parts in lists for part in parts.values()} | {part for act in self.data.Outposts.values() for part in act.values()}
        self.assertLessEqual(parts | {name for act in self.data.Factories.values() for name in act.values()} | {"wall", "mex"}, set(self.units))
        self.assertLessEqual(parts - {"mex", "hydro"}, set(self.data.Spots))
        acts = load("data/route.lua")[1].MostActs
        for name in ("Grows", "Factories", "Outposts"):
            self.assertEqual(len(list(self.data[name])), acts, name)

    def test_bases_grow_with_the_acts_and_the_difficulty(self):
        for kind in self.data.Kinds:
            sizes = {difficulty: [len(list(self.strongholds.PartsOf(kind, act, difficulty))) for act in range(1, 6)] for difficulty in ("easy", "normal", "hard")}
            for one in sizes.values():
                self.assertEqual(one, sorted(set(one)), kind)
            self.assertTrue(all(a < b < c for a, b, c in zip(*sizes.values())), kind)
            self.assertGreaterEqual(len([part for part in self.strongholds.PartsOf(kind, 1, "easy").values() if part == "factory"]), 1)

    def test_the_defences_face_the_players(self):
        for act in range(1, 6):
            self.setUp()
            built = self.build("citadel", act, sites=())
            ids = {kind: self.units[kind][1] for kind in self.units}
            ahead = {kind: [x - 100 for unit, x, _ in built if unit == ids[kind]] for kind in ids}
            self.assertGreater(min(ahead["heavy_turret"]), 0)
            self.assertGreater(sorted(ahead["turret"])[2], max(ahead["power"]), "the power is behind them")
            self.assertGreater(max(ahead["wall"]), max(ahead["turret"]), "and walls in front")

    def test_outposts_are_on_their_own_side_nearest_first(self):
        self.build("works")
        mex = self.units.mex[1]
        orders = [(unit.at[1] - 13, unit.at[3]) for unit in self.lua.globals().Units.values() if unit.UnitId == mex][6:]
        self.assertEqual(orders, [(150, 100), (60, 60)], "two at the start, and 100, 160 is further than 60, 60")
        self.assertEqual(self.outposts(), 2)

    def test_engineers_add_outposts_that_make_waves_bigger(self):
        counts = {}
        for difficulty in ("easy", "normal", "hard"):
            self.setUp()
            self.build(difficulty=difficulty)
            first = self.outposts()
            opponent = self.enemies.Active()[1]
            weak = self.strongholds.StrengthOf(opponent)
            self.pass_time(1, 600)
            counts[difficulty] = self.outposts()
            self.assertEqual(first, 1)
            self.assertEqual(counts[difficulty], min(self.data.Expansion.most[difficulty], 5), "260, 100 is the player's")
            self.assertGreater(self.strongholds.StrengthOf(opponent), weak)
        self.assertLess(counts["easy"], counts["normal"])

    def test_what_is_lost_is_put_up_again_only_so_often(self):
        self.build(sites=())
        turret = self.units.turret[1]
        for round in range(1, 8):
            self.lua.execute(f"for _, unit in ipairs(Units) do if unit.UnitId == '{turret}' then unit.Dead = true end end")
            self.pass_time(round * 100, round * 100 + 90)
        built = [unit for unit in self.lua.globals().Units.values() if unit.UnitId == turret]
        self.assertEqual(len(built), 3 + self.data.Expansion.rebuilds.normal)

    def test_without_a_factory_nobody_new_comes(self):
        self.build()
        factory, engineer = self.units.factory[1], self.units.engineer[1]
        self.lua.execute(f"for _, unit in ipairs(Units) do if unit.UnitId == '{factory}' or unit.UnitId == '{engineer}' then unit.Dead = true end end")
        self.pass_time(1, 400)
        self.assertEqual(self.outposts(), 1)


class OwnUnits(unittest.TestCase):
    """The units this mod adds: their blueprints name files, bones and sounds that nothing else checks."""

    def setUp(self):
        lua = lua51.LuaRuntime()
        lua.execute("""
            function UnitBlueprint(blueprint) Found = blueprint end
            ProjectileBlueprint = UnitBlueprint
            function Sound(sound) return sound end
        """)
        self.lua = lua

    def blueprint(self, path):
        self.lua.execute(path.read_text(encoding="utf-8"))
        return self.lua.eval("Found")

    def unit(self, unit):
        return self.blueprint(MOD / "units" / unit / f"{unit}_unit.bp")

    def bones(self, mesh):
        """The names of a mesh's bones, which are the first thing in the file after its header."""
        data = mesh.read_bytes()
        self.assertEqual(data[:4], b"MODL", mesh.name)
        at = data.index(b"NAME") + 4
        return {name.decode() for name in data[at:data.index(b"SKEL")].rstrip(b"\xc5").split(b"\0") if name}

    def test_every_file_a_unit_needs_is_there(self):
        for kind, ending in (("units", "unit"), ("projectiles", "proj")):
            for folder in (MOD / kind).iterdir():
                name = folder.name
                files = [f"{name}_{ending}.bp", f"{name}_script.lua", f"{name}_lod0.scm"]
                levels = self.unit(name).Display.Mesh.LODs.values() if kind == "units" else []
                borrowed = {level[texture] for level in levels for texture in ("AlbedoName", "NormalsName", "SpecularName")
                            if (level[texture] or "").startswith("/mods/requiem/")}
                for path in borrowed:
                    self.assertTrue((REPO / path.lstrip("/")).is_file(), path)
                if not borrowed:
                    files += [f"{name}_albedo.dds", f"{name}_normalsTS.dds", f"{name}_specTeam.dds"]
                if kind == "units":
                    files.append(f"{name}_lod1.scm")
                    self.assertTrue((MOD / "icons/units" / f"{name.lower()}_icon.dds").is_file(), name)
                for file in files:
                    self.assertTrue((folder / file).is_file(), file)

    def test_weapons_and_effects_use_bones_the_mesh_has(self):
        for unit in our_units():
            blueprint = self.unit(unit)
            bones = self.bones(MOD / "units" / unit / f"{unit}_lod0.scm")
            self.assertEqual(bones, self.bones(MOD / "units" / unit / f"{unit}_lod1.scm"), unit)
            used = set()
            for weapon in (blueprint.Weapon or {}).values():
                used |= {weapon.TurretBoneYaw, weapon.TurretBonePitch, weapon.TurretBoneMuzzle}
                for rack in (weapon.RackBones or {}).values():
                    used |= {rack.RackBone, *rack.MuzzleBones.values()}
            if blueprint.General.BuildBones:
                used |= set(blueprint.General.BuildBones.BuildEffectBones.values())
            used.add(blueprint.Display.BuildAttachBone)
            for kind in ("MovementEffects", "IdleEffects", "MotionChangeEffects"):
                for layer in (blueprint.Display[kind] or {}).values():
                    for effect in (layer.Effects or {}).values():
                        used |= set(effect.Bones.values())
            for upgrade in (blueprint.Enhancements or {}).values():
                used |= set((upgrade.ShowBones or {}).values())
            script = (MOD / "units" / unit / f"{unit}_script.lua").read_text(encoding="utf-8")
            used |= set(re.findall(r"(?:Spin|Hinge|CreateSlider|CreateRotator)\(self, '(\w+)'", script))
            used |= set(re.findall(r"HideBone\('(\w+)',", script)) | set(re.findall(r"bone = '(\w+)'", script))
            used |= set(re.findall(r"\{ '(\w+)', -?[\d.]+ \}", script)) | set(re.findall(r"'([A-Z]\w*_\d)'", script))
            used |= set(re.findall(r"Outgrown\(.*'(\w+)'\)", self.script(blueprint.General.UpgradesFrom)))
            self.assertLessEqual(used - {None, 0}, bones, unit)

    def script(self, unit):
        path = MOD / "units" / (unit or "").upper() / f"{(unit or '').upper()}_script.lua"
        return path.read_text(encoding="utf-8") if path.is_file() else ""

    def pose(self, mesh):
        """Where each bone rests, against its parent."""
        data = mesh.read_bytes(); at, count = struct.unpack_from("<i", data, 8)[0], struct.unpack_from("<i", data, 44)[0]
        rests = {}
        for i in range(count):
            x, y, z, *_, name = struct.unpack_from("<3f4fi", data, at + 108 * i + 64)
            rests[data[name:data.index(b"\0", name)].decode()] = (x, y, z)
        return rests

    def test_an_upgrade_ends_as_the_new_factory(self):
        """The T1 factory's animation has to start as its own mesh and end as the T2 factory's, or it jumps."""
        upgrades = 0
        for unit in our_units():
            for new, path in (self.unit(unit).Display.AnimationUpgradeTable or {}).items():
                upgrades += 1
                self.assertEqual(self.unit(new.upper()).General.UpgradesFrom, unit.lower())
                data = (REPO / path.lstrip("/")).read_bytes()
                frames, _, bones, names, links, first, size = struct.unpack_from("<if5i", data, 8)
                names = [name.decode() for name in data[names:links].split(b"\0")[:bones]]
                for frame, mesh in ((0, unit), (frames - 1, new.upper())):
                    at = first + 28 + frame * size + 8
                    moved = {name: struct.unpack_from("<3f", data, at + 28 * i) for i, name in enumerate(names)}
                    for name, rest in self.pose(MOD / "units" / mesh / f"{mesh}_lod0.scm").items():
                        if name in moved:       # the root is called after the unit
                            for a, b in zip(moved[name], rest):
                                self.assertAlmostEqual(a, b, 3, (mesh, name))
        self.assertGreater(upgrades, 0)

    def test_what_outgrows_another_ends_at_rest(self):
        """A T2 building that comes up round its T1 one has to end as its own mesh, or it jumps when it's done."""
        grown = 0
        for unit in our_units():
            blueprint = self.unit(unit)
            path, old = blueprint.Display.AnimationGrow, blueprint.General.UpgradesFrom
            self.assertEqual(bool(path), "Outgrown(" in self.script(old), unit)
            if path:
                grown += 1
                before = self.unit(old.upper())
                self.assertEqual(before.General.UpgradesTo, unit.lower())
                self.assertIn(unit.lower(), before.Economy.BuildableCategory.values())
                self.assertEqual(before.Physics.SkirtSizeX, blueprint.Physics.SkirtSizeX, "it has to fit where the old one stood")
                data = (REPO / path.lstrip("/")).read_bytes()
                frames, _, bones, names, links, first, size = struct.unpack_from("<if5i", data, 8)
                names = [name.decode() for name in data[names:links].split(b"\0")[:bones]]
                at = first + 28 + (frames - 1) * size + 8
                rests = self.pose(MOD / "units" / unit / f"{unit}_lod0.scm")
                for i, name in enumerate(names):
                    if name in rests:
                        for a, b in zip(struct.unpack_from("<3f", data, at + 28 * i), rests[name]):
                            self.assertAlmostEqual(a, b, 3, (unit, name))
        self.assertEqual(grown, 3)

    def test_their_wrecks_are_poor_pickings(self):
        """FAF gives a ship without a `Wreckage` one of its own, worth 0.9."""
        for unit in our_units():
            blueprint = self.unit(unit)
            if "COMMAND" not in blueprint.Categories.values():      # that one goes up in an explosion
                self.assertAlmostEqual(blueprint.Wreckage.MassMult, 0.6, msg=unit)

    def test_aircraft_can_be_sent_to_a_pad(self):
        """`RULEUCC_Dock` shows the order. Landing on one needs `RULEUCC_CallTransport` as well."""
        for unit in our_units():
            caps = self.unit(unit).General.CommandCaps
            if caps and caps.RULEUCC_Dock:
                self.assertTrue(caps.RULEUCC_CallTransport, unit)

    def test_a_loft_shows_every_missile_it_stores(self):
        pigeons = re.findall(r"'(Bird|Pigeon_\d)'", self.script("rcb2108").split("RCB2108 =")[0])
        self.assertGreaterEqual(len(pigeons), self.unit("RCB2108").Weapon[1].MaxProjectileStorage)

    def test_transports_carry_what_they_say(self):
        """The game hangs a unit on every bone with "attachpoint" in its name, so a spare one is a place too many."""
        for unit in our_units():
            blueprint = self.unit(unit)
            if "TRANSPORTATION" in blueprint.Categories.values():
                points = [bone for bone in self.bones(MOD / "units" / unit / f"{unit}_lod0.scm") if "attachpoint" in bone.lower()]
                small = [bone for bone in points if "_Med_" not in bone and "_Lrg_" not in bone]
                self.assertEqual(len(small), blueprint.Transport.Class1Capacity, unit)

    def test_the_wiki_has_every_unit_as_it_is(self):
        """docs/wiki gives each unit's numbers in a table under its name. They're worked out again here."""
        def weapons(unit):
            return [weapon for weapon in (unit.Weapon or {}).values() if weapon.Damage and weapon.Label != "DeathImpact"]

        def hit(weapon):
            shots = weapon.MuzzleSalvoSize if weapon.MuzzleSalvoDelay else len(weapon.RackBones[1].MuzzleBones)
            return shots * ((weapon.InitialDamage or 0) + weapon.Damage * (weapon.DoTPulses or 1))

        numbers = {
            "Mass": lambda unit: unit.Economy.BuildCostMass,
            "Energy": lambda unit: unit.Economy.BuildCostEnergy,
            "Health": lambda unit: unit.Defense.MaxHealth,
            "Speed": lambda unit: unit.Air and unit.Air.MaxAirspeed or unit.Physics.MaxSpeed,
            "Build rate": lambda unit: unit.Economy.BuildRate,
            "Damage/s": lambda unit: hit(weapons(unit)[0]) * weapons(unit)[0].RateOfFire,
            "Damage a run": lambda unit: hit(weapons(unit)[-1]),
            "Range": lambda unit: weapons(unit)[0].MaxRadius,
            "Splash": lambda unit: weapons(unit)[0].DamageRadius,
            "Vision": lambda unit: unit.Intel.VisionRadius,
            "Radar": lambda unit: unit.Intel.RadarRadius,
            "Sonar": lambda unit: unit.Intel.SonarRadius,
            "T1 units": lambda unit: unit.Transport.Class1Capacity,
            "Mass/s": lambda unit: unit.Economy.ProductionPerSecondMass,
            "Energy/s": lambda unit: unit.Economy.ProductionPerSecondEnergy or -unit.Economy.MaintenanceConsumptionPerSecondEnergy,
            "Shield": lambda unit: unit.Defense.Shield.ShieldMaxHealth,
            "Shield size": lambda unit: unit.Defense.Shield.ShieldSize,
            "Stealth": lambda unit: unit.Intel.RadarStealthFieldRadius,
            "Damage a shot": lambda unit: weapons(unit)[0].Damage,
            "Stores missiles": lambda unit: weapons(unit)[0].MaxProjectileStorage,
            "Reach": lambda unit: unit.Economy.MaxBuildDistance,
            "Lifts": lambda unit: unit.Transport.DockingSlots,
            "Stores mass": lambda unit: unit.Economy.StorageMass,
            "Stores energy": lambda unit: unit.Economy.StorageEnergy,
        }

        def check(id, column, value):
            value = float(value.replace(",", "").replace("+", "").replace("\N{MINUS SIGN}", "-"))
            self.assertAlmostEqual(value, numbers[column](self.unit(id)), 2, f"{column} of {id} in docs/wiki")

        found = set()
        for page in (REPO / "docs/wiki").glob("*.md"):
            for section in re.split(r"^#+ ", page.read_text(encoding="utf-8"), flags=re.M):
                id = re.search(r"\*\* \u00b7 `(\w+)`", section)
                if id:
                    found.add(id[1])
                    names, _, values = re.findall(r"^\| (.+) \|$|^(\|[-|]+)$", section, re.M)
                    for column, value in zip(names[0].split(" | "), values[0].split(" | ")):
                        check(id[1], column, value)
        self.assertEqual(found, set(our_units()))

        rows = re.findall(r"\| `(\w+)` \| ([\d,]*) ?\| ([\d,]+) \|", (REPO / "docs/wiki/All-units.md").read_text(encoding="utf-8"))
        self.assertEqual({id for id, *_ in rows}, set(our_units()))
        for id, mass, health in rows:
            check(id, "Health", health)
            if mass:        # the commander has none: nobody builds it
                check(id, "Mass", mass)

    def test_projectiles_exist(self):
        for unit in our_units():
            for weapon in (self.unit(unit).Weapon or {}).values():
                path = weapon.ProjectileId or ""
                if path.startswith("/mods/requiem/"):
                    self.assertTrue((REPO / path.lstrip("/")).is_file(), path)

    def test_they_are_nobody_elses(self):
        """FAF's UEF factories would list them if they were UEF. The name has to be one FAF knows, or its
        own unit view fails: see MAINTAINING.md."""
        for unit in our_units():
            blueprint = self.unit(unit)
            categories = set(blueprint.Categories.values())
            self.assertIn("RECLAIMED", categories, unit)
            self.assertFalse(categories & {"UEF", "AEON", "CYBRAN", "SERAPHIM"}, unit)
            self.assertEqual(blueprint.General.FactionName, "UEF", unit)

    def test_somebody_can_build_them(self):
        """Every unit but the commander is on the list of one of our own builders."""
        blueprints = {unit: self.unit(unit) for unit in our_units()}
        offers = [set(offer.split()) for blueprint in blueprints.values() for offer in (blueprint.Economy.BuildableCategory or {}).values()]
        for unit, blueprint in blueprints.items():
            categories = set(blueprint.Categories.values())
            self.assertTrue("COMMAND" in categories or any(offer <= categories for offer in offers), unit)

    def test_our_commander_can_be_a_boss(self):
        gun = next(relic for relic in entries("relics", "Relics") if relic.id == "gun")
        for unit in our_units():
            blueprint = self.unit(unit)
            if "COMMAND" in blueprint.Categories.values():
                self.assertIn(gun.item[unit.lower()], set(blueprint.Enhancements), unit)

    def test_enemies_are_units_we_have(self):
        ours = {unit.lower() for unit in our_units()}
        for ids in load("data/enemies.lua")[1].Units.values():
            self.assertLessEqual({unit for unit in ids.values() if unit.startswith("rc")}, ours)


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

    def test_functions_the_original_game_has(self):
        """RTS Core Engine has all of these and the original game none: it stops at the first one that's called.

        `ForgedAlliance.exe` doesn't have the names. v0.3.0 used `xpcall`, and no run got past its first second there.
        """
        missing = "|".join((
            r"(?<![\w.:])(?:xpcall|select|newproxy|require|module|load|rawlen|typeof)\s*\(",
            r"(?<![\w.:])(?:os|io|package|bit32|buffer|utf8|vector)\.\w",
            r"(?<![\w.:])math\.(?:fmod|huge|modf|sign|noise|map|lerp|isnan|isinf|isfinite)\b",
            r"(?<![\w.:])table\.(?:maxn|create|freeze|isfrozen|clone|move|pack|unpack)\b",
            r"(?<![\w.:])coroutine\.(?:close|isyieldable|running)\b",
            r"[.:](?:gmatch|match|reverse|packsize)\s*\(",
        ))
        for path in [*MOD.rglob("*.lua"), *(REPO / "maps").rglob("*.lua")]:
            code = re.sub(r"--\[\[.*?\]\]|--[^\n]*|'(?:\\.|[^'\\\n])*'|\"(?:\\.|[^\"\\\n])*\"", "''", path.read_text(encoding="utf-8"), flags=re.S)
            self.assertEqual(re.findall(missing, code), [], path.relative_to(REPO))

    def test_an_error_is_logged_and_nothing_else_stops(self):
        lua, log = load("modules/sim/Log.lua")
        self.assertEqual(log.Guard("adding", lua.eval("function(a, b, c) return a + b + c end"), 1, 2, 3), (True, 6))
        self.assertFalse(log.Guard("breaking", lua.eval("function() error('broken') end"))[0])
        self.assertIn("breaking: ", "".join(str(text) for text in lua.globals().Warnings.values()))
        self.assertIn("broken", "".join(str(text) for text in lua.globals().Warnings.values()))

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

    def test_the_wikis_links_lead_somewhere(self):
        wiki = REPO / "docs/wiki"
        pages = {page.stem: page.read_text(encoding="utf-8") for page in wiki.glob("*.md")}
        headings = {name: {re.sub(r"[^\w -]", "", heading.lower()).replace(" ", "-") for heading in re.findall(r"^#+ (.+)$", text, re.M)}
                    for name, text in pages.items()}
        for name, text in pages.items():
            for link in re.findall(r'(?:\]\(|src=")([^)"]+)', text):
                if link.startswith("images/"):
                    self.assertTrue((wiki / link).is_file(), f"{name}: {link}")
                elif not link.startswith("https:"):
                    page, _, heading = link.partition("#")
                    self.assertIn(page or name, pages, f"{name}: {link}")
                    if heading:
                        self.assertIn(heading, headings[page or name], f"{name}: {link}")

    def test_every_icon_there_is_a_name_for_exists(self):
        icons = {path.stem for path in (MOD / "textures/icons").iterdir()}
        self.assertLessEqual(set(load("data/route.lua")[1].Kinds), icons)
        self.assertLessEqual(set(load("modules/sim/Goods.lua")[1].Kinds) | {"coins"}, icons)
        own = {f"{kind}_{thing.id}" for kind, name in (("tech", "Technologies"), ("relic", "Relics")) for thing in entries(f"{kind}s".replace("techs", "tech"), name)}
        self.assertEqual({icon for icon in icons if "_" in icon}, own, "one for each, and no others")
        for path in (MOD / "modules/sim").glob("*.lua"):
            self.assertLessEqual(set(re.findall(r"Icon = '(\w+)'", path.read_text(encoding="utf-8"))), icons, path.name)

    def test_every_faction_has_a_style_and_says_the_same_things(self):
        factions = entries("factions", "Factions")
        self.assertEqual([faction.name for faction in factions], list(COMMANDERS.values()))
        used = set()
        for path in MOD.rglob("*.lua"):
            text = path.read_text(encoding="utf-8")
            used |= set(re.findall(r"Says\(army, '(\w+)'\)", text)) | set(re.findall(r"\bsays\.(\w+)", text))
        for faction in factions:
            self.assertEqual(set(faction.says), used, faction.name)
            for colour in ("accent", "dark", "card", "over", "off", "line"):
                self.assertRegex(faction[colour], r"^[0-9a-f]{8}$", faction.name)

    def test_nobody_reads_of_requisition_any_more(self):
        """The run's money is Coalition Coins, CC for short."""
        for path in [*MOD.rglob("*.lua"), *(REPO / "dev").glob("*"), *REPO.glob("*.md")]:
            if path.is_file() and path.name != "CHANGELOG.md":
                self.assertNotRegex(path.read_text(encoding="utf-8"), r"\bRQ\b|Requisition \(", path.name)

    def test_players_get_debugging_off(self):
        """And the installer for developers finds the line it switches."""
        options = list(load("lua/AI/LobbyOptions/lobbyoptions.lua")[1].AIOpts.values())
        debugging = next(option for option in options if option.key == "RequiemDebug")
        self.assertEqual(debugging["values"][debugging.default].key, "off")
        script = (REPO / "dev" / "requiem.ps1").read_text(encoding="utf-8")
        line, switched = re.search(r"Set-Default '(default[^']+debugging)' '([^']+)'", script).groups()
        text = (MOD / "lua/AI/LobbyOptions/lobbyoptions.lua").read_text(encoding="utf-8")
        self.assertEqual((text.count(line), switched), (1, line.replace("1", "2")))
        modes = re.search(r"^\$modes = (.+)$", script, re.M)[1]
        self.assertEqual(re.findall(r"'(\w+)'", modes), [value.key for value in options[0]["values"].values()], "play.bat starts any mode")
        self.assertEqual(text.count(re.search(r"Set-Default '(default[^']+mode)'", script)[1]), 1)

    def test_the_map_scripts_know_the_mod(self):
        name = re.search(r'^name = "([^"]+)"', (MOD / "mod_info.lua").read_text(encoding="utf-8"), re.M)[1]
        for path in (REPO / "maps").rglob("*_script.lua"):
            self.assertIn(f"mod.name == '{name}'", path.read_text(encoding="utf-8"), path.name)

    def test_every_debug_button_does_something(self):
        panel = (MOD / "modules/ui/Debug.lua").read_text(encoding="utf-8")
        buttons = set(re.findall(r"^    \{ '[^']+', '(\w+)' \},$", panel, re.M)) | set(re.findall(r"Gifts\(\w+, '(\w+)'\)", panel))
        sim = (MOD / "modules/sim/Debug.lua").read_text(encoding="utf-8")
        kinds = " ".join(re.findall(r"for _, kind in ipairs\(\{ (.+?) \}\) do", sim))
        commands = set(re.findall(r"^function Commands\.(\w+)", sim, re.M)) | set(re.findall(r"'(\w+)'", kinds))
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
                if unit.upper() not in our_units():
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
