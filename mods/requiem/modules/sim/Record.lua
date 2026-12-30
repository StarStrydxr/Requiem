-- What stays with a player when a run is over: service to each faction, how many burdens they may carry,
-- the vault of their expeditions, and the avatars they've made.
--
-- It lives in the player's profile. Their interface sends it as the game starts, everything in it is
-- checked here, and it goes back whenever it changes (modules/ui/Saves.lua). Players can edit their own
-- profile, and then have what they gave themselves. It must never break a game.

local Avatars = import('/mods/requiem/modules/sim/Avatars.lua')
local Burdens = import('/mods/requiem/data/burdens.lua').Burdens
local Commanders = import('/mods/requiem/data/commanders.lua').Commanders
local Expedition = import('/mods/requiem/data/expedition.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local RouteData = import('/mods/requiem/data/route.lua')
local Service = import('/mods/requiem/data/service.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

local Format = 1
local MostService = 10000

-- What can be in a vault, and who knows whether there is such a thing.
local Owners = { { 'tech', Tech }, { 'relic', Relics }, { 'module', Modules } }

-- army -> its record:
--   Format
--   Service   faction -> points
--   Weight    how many burdens the player may carry
--   Vault     'tech', 'relic' or 'module' -> ids, oldest first
--   Out       the same for what's on an expedition now
--   Depth     how many acts were beaten before the furthest homecoming
--   Avatars   those the player has made (modules/sim/Avatars.lua)
local Records = {}

-- army -> true once its record came from the player's profile. Until then nothing may go back, or it
-- would replace what's there.
local Arrived = {}

-- army -> true if it changed since the interface last heard.
local Changed = {}

local function WholeNumber(value, most)
    if type(value) ~= 'number' or value ~= value then
        return 0
    end
    return math.max(0, math.min(most, math.floor(value)))
end

--- Those of a list of things that exist, each once.
local function Known(owner, ids)
    local known, seen = {}, {}
    for _, id in ipairs(type(ids) == 'table' and ids or {}) do
        if type(id) == 'string' and not seen[id] and owner.Find(id) then
            seen[id] = true
            table.insert(known, id)
        end
    end
    return known
end

local function KnownThings(things)
    local known = {}
    for _, owner in ipairs(Owners) do
        known[owner[1]] = Known(owner[2], type(things) == 'table' and things[owner[1]])
    end
    return known
end

--- A record with only what makes sense in it. What's missing or wrong is as a new player has it.
---@param saved any
---@return table
local function Clean(saved)
    if type(saved) ~= 'table' or saved.Format ~= Format then
        saved = { Vault = Expedition.Starters }
    end
    local service = {}
    for faction in pairs(Commanders) do
        service[faction] = WholeNumber(type(saved.Service) == 'table' and saved.Service[faction], MostService)
    end
    return {
        Format = Format,
        Service = service,
        Weight = WholeNumber(saved.Weight, table.getn(Burdens)),
        Vault = KnownThings(saved.Vault),
        Out = KnownThings(saved.Out),
        Depth = WholeNumber(saved.Depth, RouteData.MostActs),
        Avatars = Avatars.Clean(saved.Avatars),
    }
end

--- A new game: nobody's record is here yet.
---@param armies number[]
function StartRun(armies)
    Records, Arrived, Changed = {}, {}, {}
    for _, army in ipairs(armies) do
        Records[army] = Clean()
    end
end

--- Takes a player's record from their interface. Only the first one counts.
---@param army number
---@param saved any `false` from somebody who has none
function Load(army, saved)
    if not Records[army] or Arrived[army] then
        return
    end
    Records[army] = Clean(saved)
    Arrived[army] = true
    Log.Info('army ' .. army .. "'s record is here")
end

---@param armies number[]
---@return boolean
function AllHere(armies)
    for _, army in ipairs(armies) do
        if not Arrived[army] then
            return false
        end
    end
    return true
end

---@return table? record not to be changed from outside
function Of(army)
    return Records[army]
end

--- Changes a record, by a function that's given it.
function Change(army, change)
    change(Records[army])
    Changed[army] = true
end

--- What the interface has to keep now, if there's anything new. It's asked once for every message to it.
---@return table?
function News(army)
    if Changed[army] and Arrived[army] then
        Changed[army] = nil
        return Records[army]
    end
end

---@param army number
---@return string? faction the player's, or nil for one without commanders of its own here
function FactionOf(army)
    local faction = import('/mods/requiem/data/factions.lua').Factions[ArmyBrains[army]:GetFactionIndex()]
    return faction and faction.name
end

--- How far a player's service to the faction they're playing has come.
---@return number level
---@return number points
function LevelOf(army)
    local record, faction = Records[army], FactionOf(army)
    local points = record and faction and record.Service[faction] or 0
    return Service.LevelOf(points), points
end

--- A player was there when a fight was won.
---@param kind 'fight' | 'elite' | 'boss'
---@return string? news what it opened, if it did
function Serve(army, kind)
    local faction = FactionOf(army)
    if not faction then
        return
    end
    local before = LevelOf(army)
    Change(army, function(record)
        record.Service[faction] = math.min(MostService, record.Service[faction] + Service.Pays[kind])
    end)
    local after = LevelOf(army)
    if after == before then
        return
    end
    Log.Info('army ' .. army .. ' reached service level ' .. after .. ' with ' .. faction)
    for _, commander in ipairs(Commanders[faction]) do
        if commander.level == after then
            return 'Service level ' .. after .. ': ' .. commander.name .. ' will answer your next call.'
        end
    end
    for _, relic in ipairs(import('/mods/requiem/data/relics.lua').Relics) do
        if relic.faction == faction and relic.level == after then
            return 'Service level ' .. after .. ': from now on you can find ' .. relic.name .. '.'
        end
    end
end

--- A run was won on Hard, with as many burdens as this.
---@return string? news
function CarryMore(army, carried)
    if carried >= Records[army].Weight and carried < table.getn(Burdens) then
        Change(army, function(record) record.Weight = carried + 1 end)
        return 'On Hard you can carry ' .. (carried + 1 == 1 and 'a burden' or carried + 1 .. ' burdens') .. ' now.'
    end
end
