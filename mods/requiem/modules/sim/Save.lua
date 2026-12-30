-- Saved runs. The sim packs the run into a plain table, the interface keeps it in the player's
-- profile (modules/ui/Saves.lua), and to continue it's sent back and unpacked here. Players can edit
-- their profile, so anything in it can be wrong: a run that isn't possible is refused.

local Atlas = import('/mods/requiem/modules/sim/Atlas.lua')
local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Events = import('/mods/requiem/modules/sim/Events.lua')
local Expedition = import('/mods/requiem/modules/sim/Expedition.lua')
local MapData = import('/mods/requiem/data/maps.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local RouteData = import('/mods/requiem/data/route.lua')
local Story = import('/mods/requiem/modules/sim/Story.lua')
local Strength = import('/mods/requiem/data/opponents.lua').Strength
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

-- Raise it when the table changes, so that older saves are refused instead of misread.
local Format = 3
local MostCoins = 100000
local MostLoad = 100000

local Modes = { roguelike = true, expedition = true, campaign = true }

local function ImprovedOf(owner, army)
    local improved = {}
    for _, id in ipairs(owner.OwnedBy(army)) do
        if owner.IsImproved(army, id) then
            table.insert(improved, id)
        end
    end
    return improved
end

--- The run as it is between two stops.
---@param run { Act: number, From: number, Mode: string, Difficulty: string } modules/sim/Run.lua's own
---@param armies number[] the players', in order
---@param done boolean the act is over, and the next one starts afresh
---@param map? string the map it goes on on, if that's another one
---@return table
function Pack(run, armies, done, map)
    local acts, length = Route.Shape()
    local players = {}
    for number, army in ipairs(armies) do
        Commander.Remember(army)
        players[number] = {
            Commander = Commander.Pack(army),
            Tech = Tech.OwnedBy(army),
            Relics = Relics.OwnedBy(army),
            BetterRelics = ImprovedOf(Relics, army),
            Modules = Modules.OwnedBy(army),
            BetterModules = ImprovedOf(Modules, army),
            Coins = Wallet.Of(army),
        }
    end
    return {
        Format = Format,
        Mode = run.Mode,
        Difficulty = run.Difficulty,
        From = run.From,
        Burdens = Burdens.Pack(),
        Load = Expedition.LoadNow(),
        Flags = Story.Pack(),
        Act = done and run.Act + 1 or run.Act,
        Map = map or Atlas.MapHere(),
        Way = Atlas.WayNow(),
        Acts = acts,
        Length = length,
        Route = not done and Route.Pack() or nil,
        Random = Random.State(),
        Pressure = Events.PressureNow(),
        Players = players,
    }
end

--- Gives back a list of things that all have to exist.
local function GiveAll(owner, army, ids, improved)
    if type(ids) ~= 'table' or type(improved) ~= 'table' then
        return false
    end
    for _, id in ipairs(ids) do
        if type(id) ~= 'string' or not owner.Find(id) then
            return false
        end
        owner.Give(army, id)
    end
    for _, id in ipairs(improved) do
        if type(id) ~= 'string' or not owner.Has(army, id) or not owner.Find(id).better then
            return false
        end
        owner.Improve(army, id)
    end
    return true
end

--- What a saved run is like as a whole, or nil if it can't be read.
---@param saved any
---@return number? length how many stops an act has
---@return number? acts
function ShapeOf(saved)
    if type(saved) ~= 'table' or saved.Format ~= Format or type(saved.Players) ~= 'table' or type(saved.Act) ~= 'number'
        or type(saved.Mode) ~= 'string' or not Modes[saved.Mode]
        or type(saved.Difficulty) ~= 'string' or not Strength.difficulty[saved.Difficulty]
        or type(saved.From) ~= 'number' or saved.From ~= math.floor(saved.From) or saved.From < 1 or saved.From > saved.Act
        or saved.Act ~= math.floor(saved.Act) or saved.Act > RouteData.MostActs
        or type(saved.Length) ~= 'number' or not RouteData.Routes[saved.Length]
        or type(saved.Acts) ~= 'number' or saved.Acts ~= math.floor(saved.Acts) or saved.Acts < 1 or saved.Acts > RouteData.MostActs then
        return
    end
    return saved.Length, saved.Acts
end

--- Puts a saved run back, one that `ShapeOf` could read. Everyone starts with nothing before this.
---@param act number the act this map is for
---@param armies number[]
---@param saved any
---@return string? problem why it can't be continued here, or nil
function Unpack(act, armies, saved)
    -- Runs saved in v0.3.0 don't say which map they're on. There was only one for each act.
    local map = MapData.Maps[saved.Map] and saved.Map or MapData.OfAct(saved.Act)[1]
    if saved.Act ~= act or map ~= Atlas.MapHere() then
        return 'This run goes on in act ' .. saved.Act .. ', on ' .. MapData.TitleOf(map) .. '. Start it on that map.'
    end
    Atlas.SetWay(saved.Way)
    if table.getn(saved.Players) ~= table.getn(armies) then
        return 'This run has ' .. table.getn(saved.Players) .. ' player(s), bots included. Continue it with as many, in the same order.'
    end
    local broken = 'This saved run is damaged.'
    -- Burdens come first: they change what kind of place some of the route is.
    if not Burdens.StartRun(saved.Burdens) or not Story.StartRun(saved.Flags) then
        return broken
    end
    Expedition.StartRun(type(saved.Load) == 'number' and math.max(0, math.min(MostLoad, saved.Load)) or 0)
    for number, army in ipairs(armies) do
        local player = saved.Players[number]
        if type(player) ~= 'table' or type(player.Commander) ~= 'table' then
            return broken
        end
        if player.Commander.UnitId ~= Commander.UnitIdOf(army) then
            return ArmyBrains[army].Nickname .. ' played another faction in this run.'
        end
        if type(player.Coins) ~= 'number' or player.Coins < 0 or player.Coins > MostCoins or player.Coins ~= math.floor(player.Coins) then
            return broken
        end
        -- The commander's items come with its own part, so relics find them given already.
        if not Commander.Unpack(army, player.Commander) or not GiveAll(Tech, army, player.Tech, {})
            or not GiveAll(Relics, army, player.Relics, player.BetterRelics)
            or not GiveAll(Modules, army, player.Modules, player.BetterModules) then
            return broken
        end
        Wallet.Set(army, player.Coins)
    end
    if saved.Route and not Route.Unpack(act, saved.Route, Places.PartsFor(table.getn(armies))) or not Random.Restore(saved.Random) then
        return broken
    end
    Events.StartRun(type(saved.Pressure) == 'number' and math.max(0, math.min(2, saved.Pressure)) or 0)
end
