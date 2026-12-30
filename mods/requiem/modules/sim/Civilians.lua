-- The settlement of a fight, if it has one: who it belongs to, and what's left of it. What it's made of is
-- data: /mods/requiem/data/civilians.lua. The bonus goals about it are in modules/sim/Bonuses.lua.
--
-- A neutral one has the army of an opponent that nobody needs, the last one. With eight players and bots
-- there is none to spare, and then every settlement is hostile, in the army of the opponent it's nearest to.

local Data = import('/mods/requiem/data/civilians.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Units = import('/mods/requiem/data/enemies.lua').Units

-- Which kinds this game can have.
local Allowed = Data.Allowed.both

-- For debugging: the kind that the next fight has for sure.
local Forced

-- The settlement here: Kind, At, Buildings (units), Total (how many there were).
local Now

---@param option any one of the lobby's
function StartRun(option)
    Allowed = Data.Allowed[option] or Data.Allowed.both
    Now, Forced = nil, nil
end

--- For debugging: makes sure that the next fight has one.
---@param kind 'neutral' | 'hostile'
function Force(kind)
    Forced = kind
end

local function IsAlive(unit)
    return not IsDestroyed(unit) and not unit.Dead
end

--- What's left of it.
---@return Unit[]
local function Standing()
    local standing = {}
    for _, unit in ipairs(Now and Now.Buildings or {}) do
        if IsAlive(unit) then
            table.insert(standing, unit)
        end
    end
    return standing
end

--- Maybe puts one down for the fight that's starting.
---@param places { [1]: number, [2]: number }[] where one can be
---@param players number how many players and bots there are
function StartFight(places, players)
    local sure = Forced
    Now, Forced = nil, nil
    local spare = Enemies.Spare(players)
    local kinds = {}
    for _, allowed in ipairs(sure and { sure } or Allowed) do
        if spare or allowed == 'hostile' then
            table.insert(kinds, allowed)
        end
    end
    if not places[1] or not kinds[1] or not sure and Random.Next() >= Data.Chance then
        return
    end
    local at = places[Random.Whole(table.getn(places))]
    local kind = kinds[Random.Whole(table.getn(kinds))]
    local faction = Random.Whole(table.getn(Data.Prefixes))
    local owner = spare or Enemies.NearestTo(at)
    if spare then
        Enemies.Befriend(spare, kind == 'hostile')
    end
    local buildings = {}
    for i, ending in ipairs(Data.Buildings) do
        local id = Data.Prefixes[faction] .. ending
        local x, z = at[1] + Data.Spots[i][1], at[2] + Data.Spots[i][2]
        if owner.Brain:CanBuildStructureAt(id, { x, GetSurfaceHeight(x, z), z }) then
            local unit = owner.Brain:CreateUnitNearSpot(id, x, z)
            if unit then
                table.insert(buildings, unit)
            end
        end
    end
    if table.getn(buildings) < Data.Least then
        for _, unit in ipairs(buildings) do
            unit:Destroy()
        end
        Log.Info('no room for a settlement at ' .. at[1] .. ', ' .. at[2])
        return
    end
    for _, unit in ipairs(buildings) do
        Enemies.LeaveOut(unit)
        unit:SetReclaimable(false)
        -- The enemy's artillery would have a neutral one down in a minute. It's for its units to go there (`Target`).
        if kind == 'neutral' then
            unit:SetDoNotTarget(true)
        end
    end
    if kind == 'hostile' then
        for _, turret in ipairs(Data.Turrets) do
            local id = Units[turret[1]][faction]
            local unit = owner.Brain:CreateUnitNearSpot(id, at[1] + turret[2], at[2] + turret[3])
            if unit then
                Enemies.LeaveOut(unit)
                unit:SetCapturable(false)
            end
        end
    end
    Now = { Kind = kind, At = at, Buildings = buildings, Total = table.getn(buildings) }
    Log.Info('a ' .. kind .. ' settlement of ' .. Now.Total .. ' buildings at ' .. at[1] .. ', ' .. at[2])
end

---@return string? kind 'neutral' or 'hostile', or nil without one
function KindHere()
    return Now and Now.Kind
end

---@return { [1]: number, [2]: number }?
function PlaceHere()
    return Now and Now.At
end

---@return number standing
---@return number total
function Count()
    return table.getn(Standing()), Now and Now.Total or 0
end

--- What the enemy could tear down: a building of a neutral one, or nil.
---@return Unit?
function Target()
    local standing = Now and Now.Kind == 'neutral' and Standing() or {}
    return standing[1] and standing[Random.Whole(table.getn(standing))]
end

--- The players leave. What's left of it goes with everything else (`Enemies.Clear`).
function Clear()
    Now = nil
end
