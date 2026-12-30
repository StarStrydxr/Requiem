-- Shows how hard the fights of an act are: one of the mod's own bots (modules/sim/Bots.lua) plays each of
-- them once for every player, and the result is logged. People play better than this.
--
--   rts-core-engine --mod <uid> --map /maps/requiem_act1.v0003/requiem_act1_scenario.lua --armies 1
--       --player 1 --no-ai --victory sandbox --headless --ticks 90000 --log balance.log --script dev/balance.lua
--
-- Then look for "Requiem balance" in the log. With --armies 4 there are four of these players, another --map is
-- another act, and another --seed is another run. The enemy is as strong as it is after all the stops before (`Strength` in
-- data/opponents.lua), and the players have what they would have found by then. As a guide: on Normal it
-- should win about half of the ordinary fights, and few elites and bosses.

local Bots = import('/mods/requiem/modules/sim/Bots.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/sectors.lua')
local Goods = import('/mods/requiem/modules/sim/Goods.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')

local Longest = 900 -- seconds

local Act = Run.State().Act
local Players = Run.Players()

-- What players find on the way, for every stop: a run of three acts with nine stops each had about this.
local PerStop = { tech = 0.5, relic = 0.5, module = 0.25 }

-- army -> kind -> how many it was given
local Given = {}

--- Gives a player what they would have after this many stops: the dearest of three, each time.
local function Equip(army, passed)
    Given[army] = Given[army] or {}
    for _, kind in ipairs({ 'tech', 'relic', 'module' }) do
        -- And a relic at the start of every act.
        local due = math.floor(passed * PerStop[kind] + 0.5) + (kind == 'relic' and Act - 1 or 0)
        for _ = (Given[army][kind] or 0) + 1, due do
            local best
            for _, id in ipairs(Goods.Roll(army, kind, 3)) do
                if not best or Goods.PriceOf(army, kind, id) > Goods.PriceOf(army, kind, best) then
                    best = id
                end
            end
            if best then
                Goods.Kinds[kind].Give(army, best)
            end
        end
        Given[army][kind] = math.max(due, Given[army][kind] or 0)
    end
end

local function Fight(fight, stop, place)
    local route = Route.Pack()
    route.Rolled[stop][place] = fight.id
    route.Stop, route.Place = 1, 1
    Route.Unpack(Act, route, Places.PartsFor(table.getn(Players)))
    for _, army in ipairs(Players) do
        Equip(army, (Act - 1) * table.getn(Route.StopsHere()) + stop - 1)
    end
    Screens.CloseAll()
    Run.State().Phase = 'sector'
    Run.GoTo(stop, place)
    WaitSeconds(5)
    local start, lowest = GetGameTimeSeconds(), 1
    while Run.State().Phase == 'sector' and GetGameTimeSeconds() - start < Longest do
        for _, army in ipairs(Players) do
            if Commander.IsAlive(army) then
                Bots.Play(army, Sector.State(), Act)
                local commander = Commander.UnitOf(army)
                lowest = math.min(lowest, commander:GetHealth() / commander:GetMaxHealth())
            end
        end
        WaitSeconds(1)
    end
    local phase = Run.State().Phase
    local rewarded = false
    for _, army in ipairs(Players) do
        local screen = Screens.Describe(army)
        rewarded = rewarded or Commander.IsAlive(army) and screen ~= nil and not screen.Map
    end
    local result = phase == 'lost' and 'LOST' or phase == 'sector' and 'no end' or rewarded and 'won' or 'failed'
    LOG(string.format('Requiem balance: act %d, %s at strength %.2f: %s after %d s, lowest commander at %d%%. %s', Act, fight.id, Sector.State().Strength, result,
        GetGameTimeSeconds() - start, lowest * 100, Sector.Describe().Goal))
end

ForkThread(function()
    -- Everyone goes as the first commander there is.
    while Run.State().Phase ~= 'sector' do
        for _, army in ipairs(Players) do
            local screen = Screens.Describe(army)
            if screen then
                Screens.Pick(army, screen.Number, 1)
            end
        end
        WaitSeconds(0.5)
    end
    WaitSeconds(1)
    -- As if the run had come here through all the acts before.
    Run.State().From = 1
    -- The boss of this act in a longer run, and the one it has as a run's last act.
    local last = Data.Bosses[table.getn(Data.Bosses)]
    local bosses = Act < table.getn(Data.Bosses) and { Data.Bosses[Act], last } or { last }
    for _, fight in ipairs(Data.Fights) do
        Fight(fight, 2, 2)
    end
    for _, fight in ipairs(Data.Elites) do
        Fight(fight, 3, 1)
    end
    for _, boss in ipairs(bosses) do
        Fight(boss, table.getn(Route.StopsHere()), 1)
    end
    LOG('Requiem balance: done')
end)
