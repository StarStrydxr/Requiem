-- One sector, from the moment the players have gated in until its goal is done or lost.
-- What the sectors are is data: /mods/requiem/data/sectors.lua.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/sectors.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Relics = import('/mods/requiem/data/relics.lua').Relics

-- The sector being played: Data (its entry in sectors.lua), Faction (the enemy's, rolled when the
-- first enemy is placed), Seconds (since the start), Wave (how many have come), NextWave (when the next does), and what its goal needs: Goal
-- (the units it's about), Total (how many there were).
local Now

--- The part of the map a sector is played on.
---@return { x0: number, y0: number, x1: number, y1: number }
function AreaOf(sector, size)
    return {
        x0 = math.max(0, sector.at[1] - Data.Reach),
        y0 = math.max(0, sector.at[2] - Data.Reach),
        x1 = math.min(size[1], sector.at[1] + Data.Reach),
        y1 = math.min(size[2], sector.at[2] + Data.Reach),
    }
end

-- For each kind of goal:
--   Start(sector, owner)   places what it's about. `owner` is the brain that gets what's protected
--   Second(sector)         what happens as time passes, if anything does
--   Outcome(sector)        'won', 'lost' or nil
--   Text(sector)           what the player still has to do
local Goals = {}

local function Faction()
    if not Now.Faction then
        Now.Faction = Random.Whole(4)
        Log.Info('the enemy is faction ' .. Now.Faction)
    end
    return Now.Faction
end

local function CountGoal()
    local alive = 0
    for _, unit in ipairs(Now.Goal) do
        if not IsDestroyed(unit) and not unit.Dead then
            alive = alive + 1
        end
    end
    return alive
end

local function Clock(seconds)
    seconds = math.max(0, seconds)
    return string.format('%d:%02d', math.floor(seconds / 60), math.mod(seconds, 60))
end

local function HealthOf(unit)
    return math.ceil(100 * unit:GetHealth() / unit:GetMaxHealth()) .. '%'
end

Goals.hold = {
    Start = function()
    end,
    Outcome = function(sector)
        return Now.Seconds >= sector.time and 'won'
    end,
    Text = function(sector)
        return 'Hold out: ' .. Clock(sector.time - Now.Seconds)
    end,
}

Goals.destroy = {
    Start = function(sector)
        for _, part in ipairs(sector.base) do
            for _ = 1, part[2] do
                local unit = Enemies.Place(part[1], Faction(), sector.entries[1], true)
                if unit and part[1] == 'factory' then
                    table.insert(Now.Goal, unit)
                end
            end
        end
    end,
    Outcome = function()
        return CountGoal() == 0 and 'won'
    end,
    Text = function()
        return 'Factories left: ' .. CountGoal() .. ' of ' .. Now.Total
    end,
}

Goals.hunt = {
    Start = function(sector)
        local target = sector.target
        local unit = Enemies.Place(target.unit, Faction(), sector.entries[1], true)
        if not unit then
            return
        end
        unit:SetMaxHealth(unit:GetMaxHealth() * target.health)
        unit:SetHealth(unit, unit:GetMaxHealth())
        for _, relic in ipairs(Relics) do
            if relic.id == target.upgrade then
                unit:CreateEnhancement(relic.item[unit.UnitId])
            end
        end
        for _, guard in ipairs(target.guards) do
            for _ = 1, guard[2] do
                Enemies.Place(guard[1], Faction(), sector.entries[1], true)
            end
        end
        table.insert(Now.Goal, unit)
    end,
    Second = function(sector)
        if Now.Seconds == sector.target.comes then
            Log.Info('the target is coming')
            Enemies.SendAll()
        end
    end,
    Outcome = function()
        return CountGoal() == 0 and 'won'
    end,
    Text = function(sector)
        if CountGoal() == 0 then
            return 'Target destroyed'
        end
        local text = 'Target: ' .. HealthOf(Now.Goal[1]) .. ' health'
        if Now.Seconds < sector.target.comes then
            return text .. ', comes for you in ' .. Clock(sector.target.comes - Now.Seconds)
        end
        return text .. ', coming for you'
    end,
}

Goals.protect = {
    Start = function(sector, owner)
        local id = import('/mods/requiem/data/enemies.lua').Units.gate[owner:GetFactionIndex()]
        local unit = owner:CreateUnitNearSpot(id, sector.at[1], sector.at[2])
        if unit then
            unit:SetReclaimable(false)
            unit:SetCapturable(false)
            table.insert(Now.Goal, unit)
        end
    end,
    Outcome = function(sector)
        if CountGoal() == 0 then
            return 'lost'
        end
        return Now.Seconds >= sector.time and 'won'
    end,
    Text = function(sector)
        if CountGoal() == 0 then
            return 'The gate is lost'
        end
        return 'Protect the gate: ' .. Clock(sector.time - Now.Seconds) .. ', ' .. HealthOf(Now.Goal[1]) .. ' health'
    end,
}

---@return number
function Count()
    return table.getn(Data.Sectors)
end

---@return table the sector's entry in data/sectors.lua
function Get(number)
    return Data.Sectors[number]
end

--- Starts a sector whose players and bases are in place.
---@param number number
---@param owner AIBrain who gets what's to be protected
function Start(number, owner)
    local sector = Data.Sectors[number]
    Now = {
        Data = sector,
        Seconds = 0,
        Wave = 0,
        NextWave = sector.first,
        Goal = {},
    }
    Log.Info('sector ' .. number .. ' (' .. sector.id .. ') starts')
    Goals[sector.goal].Start(sector, owner)
    Now.Total = table.getn(Now.Goal)
    if Now.Total == 0 and sector.goal ~= 'hold' then
        Log.Error('the goal of ' .. sector.id .. ' could not be placed')
    end
end

---@return table the sector's own state
function State()
    return Now
end

--- What enemies go for: what's to be protected, or the commanders.
---@param humans number[] the players' armies
---@return Unit[]
local function Targets(humans)
    local targets = {}
    if Now.Data.goal == 'protect' then
        for _, unit in ipairs(Now.Goal) do
            if not IsDestroyed(unit) and not unit.Dead then
                table.insert(targets, unit)
            end
        end
    end
    for _, army in ipairs(humans) do
        if Commander.IsAlive(army) then
            table.insert(targets, Commander.UnitOf(army))
        end
    end
    return targets
end

--- Sends the next wave now.
function SendWave()
    Now.Wave = Now.Wave + 1
    Now.NextWave = Now.Seconds + Now.Data.every
    Enemies.SendWave(Now.Data, Now.Wave, Faction())
end

local function PassSecond()
    Now.Seconds = Now.Seconds + 1
    local second = Goals[Now.Data.goal].Second
    if second then
        second(Now.Data)
    end
end

--- Once a second.
---@param humans number[] the players' armies
---@return 'won' | 'lost' | nil
function Update(humans)
    PassSecond()
    local outcome = Goals[Now.Data.goal].Outcome(Now.Data)
    if outcome then
        return outcome
    end
    if Now.Seconds >= Now.NextWave then
        SendWave()
    end
    Enemies.Update(Targets(humans))
end

--- Moves the sector's clock forward, for debugging.
function Skip(seconds)
    for _ = 1, seconds do
        PassSecond()
    end
end

--- What the interface shows.
function Describe()
    local place
    for _, unit in ipairs(Now.Goal) do
        if not place and not IsDestroyed(unit) and not unit.Dead then
            place = unit:GetPosition()
        end
    end
    return {
        Name = Now.Data.name,
        Text = Now.Data.text,
        Goal = Goals[Now.Data.goal].Text(Now.Data),
        Place = place and { place[1], place[2], place[3] },
        Wave = Now.Wave,
        NextWave = Clock(Now.NextWave - Now.Seconds),
    }
end
