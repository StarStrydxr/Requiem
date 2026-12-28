-- Saved runs. The sim packs the run into a plain table, the interface keeps it in the player's
-- profile (modules/ui/Saves.lua), and to continue it's sent back and unpacked here. Players can edit
-- their profile, so anything in it can be wrong: a run that isn't possible is refused.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Events = import('/mods/requiem/modules/sim/Events.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

-- Raise it when the table changes, so that older saves are refused instead of misread.
local Format = 1
local MostRq = 100000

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
---@param act number
---@param armies number[] the players', in order
---@param done boolean the act is over, and the next one starts afresh
---@return table
function Pack(act, armies, done)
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
            Rq = Wallet.Of(army),
        }
    end
    return {
        Format = Format,
        Act = done and act + 1 or act,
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

--- Puts a saved run back. Everyone starts with nothing before this.
---@param act number the act this map is for
---@param armies number[]
---@param saved any
---@return string? problem why it can't be continued here, or nil
function Unpack(act, armies, saved)
    if type(saved) ~= 'table' or saved.Format ~= Format or type(saved.Players) ~= 'table' or type(saved.Act) ~= 'number' then
        return 'There is no saved run, or it is from another version of the mod.'
    end
    if saved.Act ~= act then
        return 'This run goes on in act ' .. saved.Act .. '. Start it on that map.'
    end
    if table.getn(saved.Players) ~= table.getn(armies) then
        return 'This run has ' .. table.getn(saved.Players) .. ' player(s). Continue it with as many, in the same order.'
    end
    local broken = 'This saved run is damaged.'
    for number, army in ipairs(armies) do
        local player = saved.Players[number]
        if type(player) ~= 'table' or type(player.Commander) ~= 'table' then
            return broken
        end
        if player.Commander.UnitId ~= Commander.UnitIdOf(army) then
            return ArmyBrains[army].Nickname .. ' played another faction in this run.'
        end
        if type(player.Rq) ~= 'number' or player.Rq < 0 or player.Rq > MostRq or player.Rq ~= math.floor(player.Rq) then
            return broken
        end
        -- The commander's items come with its own part, so relics find them given already.
        if not Commander.Unpack(army, player.Commander) or not GiveAll(Tech, army, player.Tech, {})
            or not GiveAll(Relics, army, player.Relics, player.BetterRelics)
            or not GiveAll(Modules, army, player.Modules, player.BetterModules) then
            return broken
        end
        Wallet.Set(army, player.Rq)
    end
    if saved.Route and not Route.Unpack(act, saved.Route) or not Random.Restore(saved.Random) then
        return broken
    end
    Events.StartRun(type(saved.Pressure) == 'number' and math.max(0, math.min(2, saved.Pressure)) or 0)
end
