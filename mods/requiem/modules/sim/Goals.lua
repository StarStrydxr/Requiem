-- What a fight is about: its main goal. The one on the side is in modules/sim/Bonuses.lua.
--
-- `fight` is the fight being played (modules/sim/Sector.lua): Act, Difficulty, Data (its entry in data/sectors.lua),
-- Time (how long a goal with a time takes here), Seconds (since it started), Humans (the armies of the
-- players and their bots), Here (which part of the map), Area, Units (what the goal is about), Total (how many of them
-- there were), Rings (what marks places on the ground). A goal keeps the rest of what it needs there too:
--
--   Held       seize, capture, domination: for how many seconds, or how many points
--   Stood      hunt: where the targets were a moment ago
--   Convoy     convoy: From, Way (where the trucks go), Each (how many at a time), Trucks (all that set out), Escaped,
--              Allowed (how many may)
--   Captured   capture: the archive, once it's a player's
--   Way, Next, Length   escort: where the carrier goes, which of those places is next, and how far it is in all
--   Hills      domination: { At, Held }
--   Crew       repair: how much is at work on the gate, nil until somebody was

local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Gate = import('/mods/requiem/modules/sim/Gate.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Posts = import('/mods/requiem/data/sectors.lua').Posts
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Relics = import('/mods/requiem/data/relics.lua').Relics
local Special = import('/mods/requiem/data/enemies.lua').Special
local Units = import('/mods/requiem/data/enemies.lua').Units

-- How close to the middle counts as holding it.
local HoldRadius = 18

-- The same for each of three places, and for the archive's guards and the beacons.
local HillRadius = 15

-- A truck has got away once it's this near to where it's going. Convoys start and end this far from the enemy's bases at
-- least, and this is about how far they go.
local EscapeRadius, FromBases, RoadWay = 9, 50, 300

-- About how long a convoy takes, and its guards stay with it.
local GuardSeconds = 120

-- How near somebody has to be for the carrier to move, how near an enemy stops it, how fast it is next to what it
-- could be, how far ahead of the first player's base it starts, and about how far it should have to go.
local CarrierRadius, CarrierStops, CarrierSpeed, CarrierAhead, CarrierWay = 15, 20, 0.7, 24, 170

-- How near to the broken gate somebody has to be to work on it, what each kind of unit is worth, what one of those
-- does in a second (as a share of its health), and how many count at most.
local CrewRadius, CrewShare, MostCrew = 18, 0.0016, 9
local CrewWorth = { { function() return categories.COMMAND end, 4 }, { function() return categories.TECH3 + categories.SUBCOMMANDER end, 3 }, { function() return categories.TECH2 end, 2 } }

-- How healthy the gate is before anybody works on it.
local BrokenHealth = 0.4

-- What a beacon adds to every wave of the enemy's, for as long as it stands.
local BeaconAdds = 0.1

-- How often a hunted unit that's on its way is looked at, and how far it goes if it has stood still.
local PushSeconds, PushDistance = 15, 16

function Clock(seconds)
    seconds = math.max(0, seconds)
    return string.format('%d:%02d', math.floor(seconds / 60), math.mod(seconds, 60))
end

local function Living(units)
    local living = {}
    for _, unit in ipairs(units) do
        if not IsDestroyed(unit) and not unit.Dead then
            table.insert(living, unit)
        end
    end
    return living
end

--- Which share of their health these units have left between them.
local function ShareOf(units)
    local health, most = 0, 0
    for _, unit in ipairs(units) do
        health = health + unit:GetHealth()
        most = most + unit:GetMaxHealth()
    end
    return health / math.max(1, most)
end

local function HealthOf(units)
    return math.ceil(100 * ShareOf(units)) .. '%'
end

--- How much is left of what has to be hunted down in this fight, or nil if it isn't that kind.
---@return number?
function HealthLeft(fight)
    return fight.Data.goal == 'hunt' and ShareOf(Living(fight.Units)) * table.getn(Living(fight.Units)) / math.max(1, fight.Total) or nil
end

local function Toughen(unit, multiplier)
    unit:SetMaxHealth(unit:GetMaxHealth() * multiplier)
    unit:SetHealth(unit, unit:GetMaxHealth())
end

local function PositionOf(place)
    return { place[1], GetSurfaceHeight(place[1], place[2]), place[2] }
end

local function Distance(a, b)
    return VDist2(a[1], a[2], b[1], b[2])
end

--- A ring on the ground. It goes when the sector does (`Finish` in modules/sim/Sector.lua).
function Encircle(fight, at, radius)
    -- A splat couldn't be taken away again, and a later fight may be in the same place.
    table.insert(fight.Rings, CreateDecal(PositionOf(at), 0, '/env/common/splats/hydrocarbon_marker.dds', '', 'Albedo', radius * 2, radius * 2, 600, 0, -1, 0))
end

--- What the players and bots have of these units near a place.
---@param at { [1]: number, [2]: number }
---@return Unit[]
function OursNear(fight, at, radius, category)
    local near = {}
    for _, army in ipairs(fight.Humans) do
        for _, unit in ipairs(ArmyBrains[army]:GetListOfUnits(category, false)) do
            local where = unit:GetPosition()
            if not unit.Dead and unit:GetFractionComplete() == 1 and VDist2(where[1], where[3], at[1], at[2]) < radius then
                table.insert(near, unit)
            end
        end
    end
    return near
end

--- What can hold a place: ground units, without engineers.
local function Holders()
    return categories.LAND * categories.MOBILE - categories.ENGINEER + categories.COMMAND
end

--- Whether the players hold a place, or would if there was no enemy in it.
---@return boolean held
---@return boolean contested
local function IsHeld(fight, at, radius, category)
    local ours = OursNear(fight, at, radius, category)[1] ~= nil
    local held = ours and not Enemies.AnyNear(at[1], at[2], radius)
    return held, ours and not held
end

--- The enemy's guards around a place, which don't leave it.
---@param times? number how many posts
local function PlacePost(fight, at, times)
    local opponent = Enemies.NearestTo(at)
    local count, number = 0, 0
    for _, part in ipairs(Posts[fight.Act]) do
        count = count + part[2] * (times or 1)
    end
    for _, part in ipairs(Posts[fight.Act]) do
        for _ = 1, part[2] * (times or 1) do
            local turn = 2 * math.pi * number / count
            number = number + 1
            Enemies.Place(opponent, part[1], { at[1] + 9 * math.cos(turn), at[2] + 9 * math.sin(turn) }, true)
        end
    end
end

--- The one of these places that's about as far from the players as from the enemy.
local function Fairest(fight, places)
    local home, enemy = Places.OfPlayer(fight.Here, 1), Places.OfOpponent(fight.Here, 1)
    local best, least
    for _, at in ipairs(places) do
        local unfair = math.abs(Distance(at, home) - Distance(at, enemy))
        if not least or unfair < least then
            best, least = at, unfair
        end
    end
    return best
end

-- For each kind of goal:
--   Start(fight)     places what it's about
--   Second(fight)    what happens as time passes, if anything does
--   Outcome(fight)   'won', 'failed' (the players move on without a reward) or nil
--   Text(fight)      what the players still have to do
--   Place(fight)     where to go for it. Without one, it's where the first of its Units is
--   Front(fight)     where an army should go for it, if that's somewhere else
--   Lures(fight)     where half of the enemy's units go, if they do for this one
--   Waves(fight)     what the enemy's waves are multiplied by, if anything
--   Far              it needs the places that a settlement could be on
--   Timed            it's over after some time anyway, so the enemy gets no reinforcements
--   NeedsUnits       it can't be played without what it places
Main = {}

local function FirstOf(fight)
    local unit = Living(fight.Units)[1]
    return unit and unit:GetPosition()
end

-- Once no opponent can send anything any more, there's nothing left to hold out against.
Main.hold = {
    Timed = true,
    Outcome = function(fight)
        return (fight.Seconds >= fight.Time or Enemies.CountFighting() == 0) and 'won'
    end,
    Text = function(fight)
        return 'Hold out: ' .. Clock(fight.Time - fight.Seconds) .. ', or destroy every factory'
    end,
}

Main.destroy = {
    Outcome = function()
        return Enemies.CountFactories() == 0 and 'won'
    end,
    Text = function()
        local standing, built = Enemies.CountFactories()
        return 'Factories left: ' .. standing .. ' of ' .. built
    end,
    Place = function()
        for _, opponent in ipairs(Enemies.Active()) do
            local factory = Living(opponent.Factories)[1]
            if factory then
                return factory:GetPosition()
            end
        end
    end,
}

--- Makes hunted units that stood still go on towards the nearest commander. Shots don't get over every
--- hill, so one could stay behind it for good, firing at somebody on the other side.
local function Push(fight)
    local stood = fight.Stood or {}
    fight.Stood = {}
    for _, unit in ipairs(Living(fight.Units)) do
        local at = unit:GetPosition()
        local before = stood[unit.EntityId]
        fight.Stood[unit.EntityId] = { at[1], at[3] }
        local goal, distance
        for _, army in ipairs(fight.Humans) do
            if Commander.IsAlive(army) then
                local to = Commander.UnitOf(army):GetPosition()
                local far = VDist2(at[1], at[3], to[1], to[3])
                if not distance or far < distance then
                    goal, distance = to, far
                end
            end
        end
        if before and goal and distance > PushDistance and VDist2(at[1], at[3], before[1], before[2]) < 3 then
            local share = PushDistance / distance
            local x, z = at[1] + (goal[1] - at[1]) * share, at[3] + (goal[3] - at[3]) * share
            IssueClearCommands({ unit })
            IssueMove({ unit }, { x, GetSurfaceHeight(x, z), z })
        end
    end
end

Main.hunt = {
    NeedsUnits = true,
    Start = function(fight)
        local target = fight.Data.target
        local opponents = Enemies.Active()
        for number = 1, math.ceil(table.getn(opponents) / 2) * (target.each or 1) do
            local opponent = opponents[math.mod(number - 1, table.getn(opponents)) + 1]
            local unit = Enemies.Place(opponent, target.unit, opponent.At, true)
            if unit then
                Toughen(unit, target.health[fight.Act] * fight.Toughness * Burdens.Of('health', 1))
                -- Whoever kills it shouldn't lose the run to its explosion.
                unit:SetDeathWeaponEnabled(false)
                for _, relic in ipairs(Relics) do
                    if relic.id == target.upgrade then
                        unit:CreateEnhancement(relic.item[unit.UnitId])
                    end
                end
                for _, guard in ipairs(target.guards or target.guardsIn[fight.Act]) do
                    for _ = 1, guard[2] do
                        Enemies.Place(opponent, guard[1], opponent.At, true)
                    end
                end
                table.insert(fight.Units, unit)
            end
        end
    end,
    Second = function(fight)
        if fight.Seconds == fight.Data.target.comes then
            Log.Info('the targets are coming')
            Enemies.SendAll()
        elseif fight.Seconds > fight.Data.target.comes and math.mod(fight.Seconds, PushSeconds) == 0 then
            Push(fight)
        end
    end,
    Outcome = function(fight)
        return table.getn(Living(fight.Units)) == 0 and 'won'
    end,
    Text = function(fight)
        local living = Living(fight.Units)
        local count = table.getn(living)
        if count == 0 then
            return 'Target destroyed'
        end
        local comes = fight.Data.target.comes - fight.Seconds
        return (fight.Total == 1 and 'Target: ' or count .. ' of ' .. fight.Total .. ' targets: ') .. HealthOf(living) .. ' health, '
            .. (comes > 0 and 'coming for you in ' .. Clock(comes) or 'coming for you')
    end,
}

Main.protect = {
    NeedsUnits = true,
    Timed = true,
    Lures = FirstOf,
    Start = function(fight)
        local owner = ArmyBrains[fight.Humans[1]]
        local at = Places.OfPlayer(fight.Here, 1)
        local unit = owner:CreateUnitNearSpot(Units.gate[owner:GetFactionIndex()], at[1], at[2])
        if unit then
            -- Every opponent goes for this one gate.
            Toughen(unit, fight.Data.health * (1 + (table.getn(fight.Humans) - 1) / 2))
            unit:SetReclaimable(false)
            unit:SetCapturable(false)
            table.insert(fight.Units, unit)
        end
    end,
    Outcome = function(fight)
        if table.getn(Living(fight.Units)) == 0 then
            return 'failed'
        end
        return (fight.Seconds >= fight.Time or Enemies.CountFighting() == 0) and 'won'
    end,
    Text = function(fight)
        local living = Living(fight.Units)
        if table.getn(living) == 0 then
            return 'The gate is lost'
        end
        return 'Protect the gate: ' .. Clock(fight.Time - fight.Seconds) .. ', ' .. HealthOf(living) .. ' health'
    end,
}

Main.seize = {
    Start = function(fight)
        local middle = Places.Middle(fight.Here)
        fight.Held = 0
        Encircle(fight, middle, HoldRadius)
    end,
    Second = function(fight)
        fight.Holding, fight.Contested = IsHeld(fight, Places.Middle(fight.Here), HoldRadius, categories.LAND * categories.MOBILE - categories.ENGINEER)
        if fight.Holding then
            fight.Held = fight.Held + 1
        end
    end,
    Outcome = function(fight)
        return fight.Held >= fight.Time and 'won'
    end,
    Text = function(fight)
        return 'Hold the middle: ' .. Clock(fight.Held) .. ' of ' .. Clock(fight.Time)
            .. (fight.Contested and ', the enemy is in it' or not fight.Holding and ', nobody is there' or '')
    end,
    Place = function(fight) return PositionOf(Places.Middle(fight.Here)) end,
}
Main.seize.Lures = Main.seize.Place

--- Where a convoy starts and where it gets away: at the sides of the sector, with the middle on the way and the bases not.
local function PlanRoad(fight)
    local middle = Places.Middle(fight.Here)
    local players = table.getn(fight.Humans)
    local ends = {}
    for _, at in ipairs(Places.Flanks(fight.Here, fight.Area, players)) do
        local free = Distance(at, middle) > 40
        for number = 1, players do
            free = free and Distance(at, Places.OfOpponent(fight.Here, number)) > FromBases
        end
        if free then
            table.insert(ends, at)
        end
    end
    local best, from, to
    for i, one in ipairs(ends) do
        for j, other in ipairs(ends) do
            local straight = Distance(one, other)
            local way = Distance(one, middle) + Distance(middle, other)
            local score = -math.abs(way - RoadWay) - 2 * (way - straight)
            if i < j and (not best or score > best) then
                best, from, to = score, one, other
            end
        end
    end
    if not from then
        -- A sector without room for that: out of the enemy's base, and past the middle.
        from, to = Places.OfOpponent(fight.Here, 1), Fairest(fight, Places.OfSettlements(fight.Here))
    elseif Random.Next() < 0.5 then
        from, to = to, from
    end
    return from, { middle, to }
end

--- Sends the next trucks on their way, with somebody to look after them.
local function SendConvoy(fight, number)
    local convoy, data = fight.Convoy, fight.Data
    local opponents = Enemies.Active()
    local opponent = opponents[math.mod(number - 1, table.getn(opponents)) + 1]
    local trucks, guards = {}, {}
    for _ = 1, convoy.Each do
        local truck = Enemies.Place(opponent, 'truck', convoy.From, 'goal')
        if truck then
            Toughen(truck, data.health[fight.Act] * fight.Toughness)
            truck:SetReclaimable(false)
            table.insert(trucks, truck)
            table.insert(convoy.Trucks, truck)
        end
    end
    for _, guard in ipairs(data.guards[fight.Act]) do
        for _ = 1, guard[2] do
            table.insert(guards, Enemies.Place(opponent, guard[1], convoy.From))
        end
    end
    for _, at in ipairs(convoy.Way) do
        IssueMove(trucks, PositionOf(at))
    end
    if trucks[1] then
        IssueGuard(guards, trucks[1])
        Enemies.KeepBusy(opponent, guards, GuardSeconds)
    end
    Gate.Alert(fight.Humans, convoy.From)
    Log.Info('convoy ' .. number .. ' of ' .. data.convoys .. ' sets out: ' .. table.getn(trucks) .. ' trucks from ' .. math.floor(convoy.From[1]) .. ', ' .. math.floor(convoy.From[2]))
end

--- How many trucks were stopped.
local function CountStopped(convoy)
    return table.getn(convoy.Trucks) - table.getn(Living(convoy.Trucks)) - convoy.Escaped
end

Main.convoy = {
    Timed = true,
    Start = function(fight)
        local data = fight.Data
        local from, way = PlanRoad(fight)
        local each = data.trucks + math.floor((table.getn(fight.Humans) - 1) / 2)
        fight.Convoy = { From = from, Way = way, Each = each, Trucks = {}, Escaped = 0, Allowed = math.floor(data.convoys * each * data.escape[fight.Difficulty]) }
        Encircle(fight, way[2], EscapeRadius)
        Gate.Point(fight.Humans, 'Convoys come from here', 'ffff9040', from)
        Gate.Point(fight.Humans, 'and get away here', 'ffff4030', way[2])
    end,
    Second = function(fight)
        local convoy, data = fight.Convoy, fight.Data
        local since = fight.Seconds - data.first
        if since >= 0 and math.mod(since, data.every) == 0 and since / data.every < data.convoys then
            SendConvoy(fight, since / data.every + 1)
        end
        local out = convoy.Way[2]
        for _, truck in ipairs(Living(convoy.Trucks)) do
            local at = truck:GetPosition()
            if VDist2(at[1], at[3], out[1], out[2]) < EscapeRadius then
                convoy.Escaped = convoy.Escaped + 1
                truck:Destroy()
            elseif truck:IsIdleState() then
                IssueMove({ truck }, PositionOf(out))
            end
        end
    end,
    Outcome = function(fight)
        local convoy = fight.Convoy
        if convoy.Escaped > convoy.Allowed then
            return 'failed'
        end
        return CountStopped(convoy) >= fight.Data.convoys * convoy.Each - convoy.Allowed and 'won'
    end,
    Text = function(fight)
        local convoy, data = fight.Convoy, fight.Data
        local needed = data.convoys * convoy.Each - convoy.Allowed
        local text = 'Trucks stopped: ' .. math.min(CountStopped(convoy), needed) .. ' of ' .. needed
            .. ', got away: ' .. convoy.Escaped .. ' of ' .. convoy.Allowed + 1
        for number = 1, data.convoys do
            local comes = data.first + (number - 1) * data.every
            if comes > fight.Seconds then
                return text .. ', the next in ' .. Clock(comes - fight.Seconds)
            end
        end
        return text
    end,
    Place = function(fight)
        local truck = Living(fight.Convoy.Trucks)[1]
        return truck and truck:GetPosition() or PositionOf(Places.Middle(fight.Here))
    end,
}

Main.capture = {
    NeedsUnits = true,
    Far = true,
    Start = function(fight)
        local at = Fairest(fight, Places.OfSettlements(fight.Here))
        local opponent = Enemies.NearestTo(at)
        local archive = opponent.Brain:CreateUnitNearSpot(Special.archive, at[1], at[2])
        fight.Held = 0
        if archive then
            Enemies.LeaveOut(archive)
            table.insert(fight.Units, archive)
            -- It's no use to anybody in pieces.
            archive:SetCanTakeDamage(false)
            archive:SetDoNotTarget(true)
            archive:SetReclaimable(false)
        end
        PlacePost(fight, at)
        Encircle(fight, at, HillRadius)
        Gate.Point(fight.Humans, 'The archive', 'ffffcc33', at)
    end,
    Second = function(fight)
        if fight.Captured then
            fight.Held = fight.Held + 1
            return
        end
        -- A building that's captured is a new one, in the army of whoever did it. Nobody can build one.
        for _, army in ipairs(fight.Humans) do
            local unit = ArmyBrains[army]:GetListOfUnits(categories.CIVILIAN * categories.STRUCTURE, false)[1]
            if unit and not unit.Dead then
                Toughen(unit, fight.Data.health[fight.Act] * (1 + (table.getn(fight.Humans) - 1) / 2))
                unit:SetReclaimable(false)
                unit:SetCapturable(false)
                fight.Captured = unit
                fight.Units = { unit }
                -- They want it back.
                fight.NextWave = math.min(fight.NextWave, fight.Seconds + 5)
                Log.Info('army ' .. army .. ' captured the archive')
                return
            end
        end
    end,
    Outcome = function(fight)
        if not fight.Captured then
            return
        elseif table.getn(Living(fight.Units)) == 0 then
            return 'failed'
        end
        return fight.Held >= fight.Time and 'won'
    end,
    Text = function(fight)
        if not fight.Captured then
            return 'Capture the archive with an engineer or your commander'
        elseif table.getn(Living(fight.Units)) == 0 then
            return 'The archive is lost'
        end
        return 'Keep the archive: ' .. Clock(fight.Time - fight.Held) .. ', ' .. HealthOf(fight.Units) .. ' health'
    end,
    Lures = function(fight) return fight.Captured and FirstOf(fight) end,
}

--- How far the carrier still has to go.
local function WayLeft(fight, at)
    local left, last = 0, { at[1], at[3] }
    for number = fight.Next, table.getn(fight.Way) do
        left = left + Distance(last, fight.Way[number])
        last = fight.Way[number]
    end
    return left
end

Main.escort = {
    NeedsUnits = true,
    Far = true,
    Lures = FirstOf,
    Start = function(fight)
        local home, middle = Places.OfPlayer(fight.Here, 1), Places.Middle(fight.Here)
        local ahead = CarrierAhead / math.max(1, Distance(home, middle))
        local start = { home[1] + (middle[1] - home[1]) * ahead, home[2] + (middle[2] - home[2]) * ahead }
        local places = Places.OfSettlements(fight.Here)
        local best
        fight.Next = 1
        for _, way in ipairs({ { middle }, { places[1] }, { places[2] }, { middle, places[1] }, { middle, places[2] } }) do
            fight.Way = way
            local off = math.abs(WayLeft(fight, PositionOf(start)) - CarrierWay)
            if not best or off < best.Off then
                best = { Way = way, Off = off }
            end
        end
        fight.Way = best.Way
        local goal = fight.Way[table.getn(fight.Way)]
        local carrier = ArmyBrains[fight.Humans[1]]:CreateUnitNearSpot(Special.carrier, start[1], start[2])
        if carrier then
            -- Nobody fires at it, and nobody gives it orders: it's about the ground around it.
            carrier:SetCanTakeDamage(false)
            carrier:SetDoNotTarget(true)
            carrier:SetReclaimable(false)
            carrier:SetCapturable(false)
            carrier:SetUnSelectable(true)
            carrier:SetSpeedMult(CarrierSpeed)
            table.insert(fight.Units, carrier)
            fight.Length = WayLeft(fight, carrier:GetPosition())
        end
        for _, at in ipairs(fight.Way) do
            PlacePost(fight, at)
        end
        Encircle(fight, goal, HillRadius)
        Gate.Point(fight.Humans, 'The carrier has to get here', 'ff66dd77', goal)
    end,
    Second = function(fight)
        local carrier = Living(fight.Units)[1]
        if not carrier then
            return
        end
        local at = carrier:GetPosition()
        local place = { at[1], at[3] }
        -- It's a land unit of the first player's too.
        fight.Alone = table.getn(OursNear(fight, place, CarrierRadius, Holders())) < 2
        fight.Contested = Enemies.AnyNear(at[1], at[3], CarrierStops)
        local next = fight.Way[fight.Next]
        if next and Distance(place, next) < 7 then
            fight.Next = fight.Next + 1
            next = fight.Way[fight.Next]
            IssueClearCommands({ carrier })
        end
        if not next or fight.Alone or fight.Contested then
            if not carrier:IsIdleState() then
                IssueClearCommands({ carrier })
            end
        elseif carrier:IsIdleState() then
            IssueMove({ carrier }, PositionOf(next))
        end
    end,
    Outcome = function(fight)
        if table.getn(Living(fight.Units)) == 0 then
            return 'failed'
        end
        return not fight.Way[fight.Next] and 'won'
    end,
    -- Ahead of it, when somebody is in its way.
    Front = function(fight)
        return fight.Contested and fight.Way[fight.Next] and PositionOf(fight.Way[fight.Next]) or nil
    end,
    Text = function(fight)
        local at = FirstOf(fight)
        if not at then
            return 'The carrier is lost'
        end
        local share = math.floor(100 * (1 - WayLeft(fight, at) / math.max(1, fight.Length)))
        return 'The carrier: ' .. math.max(0, math.min(100, share)) .. '% of the way'
            .. (fight.Contested and ', the enemy is near' or fight.Alone and ', nobody is with it' or '')
    end,
}

Main.domination = {
    Far = true,
    Start = function(fight)
        fight.Held = 0
        fight.Hills = {}
        -- With more players, more of them are held at once.
        fight.Time = math.floor(fight.Time * (1 + (table.getn(fight.Humans) - 1) / 5))
        local places = Places.OfSettlements(fight.Here)
        for number, at in ipairs({ Places.Middle(fight.Here), places[1], places[2] }) do
            table.insert(fight.Hills, { At = at, Held = false })
            PlacePost(fight, at)
            Encircle(fight, at, HillRadius)
            Gate.Point(fight.Humans, 'Point ' .. string.sub('ABC', number, number), 'ffffcc33', at)
        end
    end,
    Second = function(fight)
        for _, hill in ipairs(fight.Hills) do
            hill.Held = IsHeld(fight, hill.At, HillRadius, Holders())
            fight.Held = fight.Held + (hill.Held and 1 or 0)
        end
    end,
    Outcome = function(fight)
        return fight.Held >= fight.Time and 'won'
    end,
    Text = function(fight)
        local held = ''
        for number, hill in ipairs(fight.Hills) do
            held = held .. (hill.Held and ' ' .. string.sub('ABC', number, number) or '')
        end
        return 'Points: ' .. math.min(fight.Held, fight.Time) .. ' of ' .. fight.Time .. (held == '' and ', you hold none of the places' or ', you hold' .. held)
    end,
    --- The first that isn't held.
    Place = function(fight)
        for _, hill in ipairs(fight.Hills) do
            if not hill.Held then
                return PositionOf(hill.At)
            end
        end
        return PositionOf(fight.Hills[1].At)
    end,
    Lures = function(fight)
        local held = {}
        for _, hill in ipairs(fight.Hills) do
            if hill.Held then
                table.insert(held, hill)
            end
        end
        return PositionOf(held[1] and held[Random.Whole(table.getn(held))].At or fight.Hills[1].At)
    end,
}

Main.beacons = {
    NeedsUnits = true,
    Far = true,
    Start = function(fight)
        local places = Places.OfSettlements(fight.Here)
        for _, at in ipairs({ Places.Middle(fight.Here), places[1], places[2] }) do
            local beacon = Enemies.Place(Enemies.NearestTo(at), 'beacon', at, true)
            if beacon then
                beacon:SetReclaimable(false)
                beacon:SetMaxHealth(fight.Data.health[fight.Act] * fight.Toughness * (1 + (table.getn(fight.Humans) - 1) / 3))
                beacon:SetHealth(beacon, beacon:GetMaxHealth())
                table.insert(fight.Units, beacon)
            end
            PlacePost(fight, at, fight.Data.posts)
            Gate.Point(fight.Humans, 'A beacon', 'ffff9040', at)
        end
    end,
    Outcome = function(fight)
        return table.getn(Living(fight.Units)) == 0 and 'won'
    end,
    Text = function(fight)
        local living = Living(fight.Units)
        return 'Beacons left: ' .. table.getn(living) .. ' of ' .. fight.Total .. (living[1] and ', ' .. HealthOf(living) .. ' health' or '')
    end,
    Waves = function(fight) return 1 + BeaconAdds * table.getn(Living(fight.Units)) end,
}

--- What's at work on the gate: engineers and commanders beside it, the better ones for more.
local function CrewAt(fight, at)
    local crew = 0
    for _, unit in ipairs(OursNear(fight, at, CrewRadius, categories.ENGINEER * categories.MOBILE + categories.COMMAND + categories.SUBCOMMANDER)) do
        local worth = 1
        for i = table.getn(CrewWorth), 1, -1 do
            worth = EntityCategoryContains(CrewWorth[i][1](), unit) and CrewWorth[i][2] or worth
        end
        crew = crew + worth
    end
    return crew
end

Main.repair = {
    NeedsUnits = true,
    Start = function(fight)
        local owner = ArmyBrains[fight.Humans[1]]
        local middle = Places.Middle(fight.Here)
        local gate = owner:CreateUnitNearSpot(Units.gate[owner:GetFactionIndex()], middle[1], middle[2])
        if gate then
            Toughen(gate, fight.Data.health[fight.Act] * (1 + (table.getn(fight.Humans) - 1) / 2))
            gate:SetHealth(gate, gate:GetMaxHealth() * BrokenHealth)
            gate:SetReclaimable(false)
            gate:SetCapturable(false)
            -- Until somebody comes for it, the enemy doesn't care about it either.
            gate:SetCanTakeDamage(false)
            gate:SetDoNotTarget(true)
            table.insert(fight.Units, gate)
        end
        PlacePost(fight, middle)
        Encircle(fight, middle, CrewRadius)
        Gate.Point(fight.Humans, 'The broken gate', 'ff66dd77', middle)
    end,
    Second = function(fight)
        local gate = Living(fight.Units)[1]
        if not gate then
            return
        end
        local at = gate:GetPosition()
        local crew = CrewAt(fight, { at[1], at[3] })
        if crew > 0 and not fight.Crew then
            gate:SetCanTakeDamage(true)
            gate:SetDoNotTarget(false)
            Log.Info('somebody is at the gate')
        end
        fight.Crew = (crew > 0 or fight.Crew) and crew or nil
        local players = table.getn(fight.Humans)
        gate:SetHealth(gate, math.min(gate:GetMaxHealth(), gate:GetHealth() + gate:GetMaxHealth() * CrewShare * math.min(crew / (1 + (players - 1) / 3), MostCrew)))
    end,
    Outcome = function(fight)
        local living = Living(fight.Units)
        if not living[1] then
            return 'failed'
        end
        return ShareOf(living) > 0.995 and 'won'
    end,
    Text = function(fight)
        local living = Living(fight.Units)
        if not living[1] then
            return 'The gate is lost'
        end
        return 'The gate is at ' .. HealthOf(living) .. ((fight.Crew or 0) == 0 and ', no engineer is beside it' or ', keep your engineers beside it')
    end,
    Lures = function(fight) return fight.Crew and FirstOf(fight) end,
}

--- Where to go for the goal, for the interface and the bots.
---@return Vector?
function PlaceOf(fight)
    local goal = Main[fight.Data.goal]
    local at = goal.Place and goal.Place(fight) or FirstOf(fight)
    return at and { at[1], at[2], at[3] }
end

--- Where an army should go for the goal: the bots do.
---@return Vector?
function FrontOf(fight)
    local front = Main[fight.Data.goal].Front
    return front and front(fight) or PlaceOf(fight)
end

--- Where half of the enemy's units go, or nil when they have nothing to go for but the players.
---@return Vector?
function LureOf(fight)
    local lures = Main[fight.Data.goal].Lures
    local at = lures and lures(fight)
    return at and { at[1], at[2], at[3] } or nil
end

--- What the enemy's waves are multiplied by for the goal of this fight.
---@return number
function WavesOf(fight)
    local waves = Main[fight.Data.goal].Waves
    return waves and waves(fight) or 1
end
