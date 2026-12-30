-- What the opponents build: their bases, their outposts on the mass around them, and what their engineers do while the
-- fight goes on. What's in them is data: /mods/requiem/data/strongholds.lua. Who the opponents are, and what they send, is
-- in modules/sim/Enemies.lua.

local Civilians = import('/mods/requiem/modules/sim/Civilians.lua')
local Data = import('/mods/requiem/data/strongholds.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Units = import('/mods/requiem/data/enemies.lua').Units

-- Mass is an opponent's for an outpost if its base is this much nearer than the nearest player's.
local TheirsWithin = 0.8

-- How far from a settlement: a turret would tear a neutral one down at once.
local FromSettlement = 60

-- What engineers put up again.
local Rebuilt = { mex = true, turret = true, heavy_turret = true, anti_air = true }

-- How near to its place a finished building is, and how long an engineer gets for one before another may have a go.
local FoundWithin, MostSeconds = 2.5, 90

-- By opponent, for this fight: Works ({ Kind, At, Unit, Outpost, Until }: everything that should stand, in the order it's
-- built in, and until when somebody is at it), Sites (mass for more outposts, nearest first), Open (how many outposts
-- were begun), Next (when it begins another), Rebuilds (how many it has left). One that M28 commands builds what it
-- likes: its Own are the extractors outside its base, by entity ({ Id, Unit, At }).
local Holdings = {}

-- How many outposts the enemy has lost in this fight.
local Fallen = 0

-- From this far from the middle of a base on, an extractor is an outpost.
local OutpostFrom = 45

-- This fight's act and difficulty.
local Act, Difficulty

--- Every part of a base in a fight, one entry for each.
---@param kind string one of data/strongholds.lua's
---@param act number
---@param difficulty string
---@param more? number how many more factories it has than usual
---@return string[]
function PartsOf(kind, act, difficulty, more)
    local lists = { Data.Kinds[kind].parts, { { 'factory', more or 0 } } }
    for step = 1, act do
        table.insert(lists, Data.Grows[step])
    end
    table.insert(lists, Data.Harder[difficulty])
    local parts, factories = {}, Data.Factories[act]
    local count = 0
    for _, list in ipairs(lists) do
        for _, part in ipairs(list) do
            for _ = 1, part[2] do
                if part[1] == 'factory' then
                    count = count + 1
                    table.insert(parts, factories[math.min(count, table.getn(factories))])
                else
                    table.insert(parts, part[1])
                end
            end
        end
    end
    return parts
end

local function IsAlive(unit)
    return unit and not IsDestroyed(unit) and not unit.Dead
end

--- A place so far from another towards the players, and so far to the side.
local function Ahead(opponent, at, forward, side)
    local ahead, across = opponent.Facing[1], opponent.Facing[2]
    return { at[1] + ahead * forward - across * side, at[2] + across * forward + ahead * side }
end

--- Notes that something should stand here.
local function Want(holding, kind, at, unit, outpost)
    table.insert(holding.Works, { Kind = kind, At = at, Unit = unit, Outpost = outpost })
end

--- What an outpost has besides its extractor, and where.
local function PlanOutpost(opponent, holding, site)
    local number = holding.Open + 1
    holding.Open = number
    Want(holding, 'mex', site, nil, number)
    for i, kind in ipairs(Data.Outposts[Act]) do
        local spot = Data.OutpostSpots[i]
        Want(holding, kind, Ahead(opponent, site, spot[1], spot[2]), nil, number)
    end
end

--- Puts a building on its place at once. Extractors go on the deposit there.
local function PutUp(opponent, work)
    local unit
    if work.Kind == 'mex' then
        unit = opponent.Brain:CreateResourceBuildingNearest(Units.mex[opponent.Faction], work.At[1], work.At[2])
        if unit then
            Enemies.Enlist(opponent, unit, true)
        end
    else
        unit = Enemies.Place(opponent, work.Kind, work.At, true)
    end
    work.Unit = unit
    if unit then
        -- Where it fitted.
        local at = unit:GetPosition()
        work.At = { at[1], at[3] }
    end
end

--- Builds an opponent's base.
---@param more number as for `PartsOf`
local function PlaceBase(opponent, holding, kind, more)
    local counts, at = {}, opponent.At
    for _, part in ipairs(PartsOf(kind, Act, Difficulty, more)) do
        local spots = Data.Spots[part] or Data.Spots.factory
        local place = Data.Spots[part] and part or 'factory'
        if part == 'mex' or part == 'hydro' then
            local unit = opponent.Brain:CreateResourceBuildingNearest(Units[part][opponent.Faction], at[1], at[2])
            if unit then
                Enemies.Enlist(opponent, unit, true)
                local where = unit:GetPosition()
                Want(holding, part, { where[1], where[3] }, unit)
            end
        else
            counts[place] = (counts[place] or 0) + 1
            local spot = spots[math.min(counts[place], table.getn(spots))]
            local work = { Kind = part, At = Ahead(opponent, at, spot[1], spot[2]) }
            if part == 'engineer' then
                Enemies.Place(opponent, part, work.At, 'builds')
            else
                PutUp(opponent, work)
                if work.Unit then
                    table.insert(holding.Works, work)
                end
                for _, wall in ipairs(work.Unit and Data.Walled[part] and Data.Walls or {}) do
                    local where = Ahead(opponent, work.At, wall[1], wall[2])
                    opponent.Brain:CreateUnitNearSpot(Units.wall[opponent.Faction], where[1], where[2])
                end
            end
        end
    end
end

--- Shares out the mass on the enemy's side: the opponents take turns, each with what's nearest to it.
local function ShareSites(here, area, players)
    local opponents = Enemies.Active()
    local settlement = Civilians.PlaceHere()
    local free = {}
    for _, site in ipairs(Places.Further(here, area)) do
        local theirs, ours
        for number, opponent in ipairs(opponents) do
            local player = Places.OfPlayer(here, math.min(number, players))
            theirs = math.min(theirs or 10000, VDist2(site[1], site[2], opponent.At[1], opponent.At[2]))
            ours = math.min(ours or 10000, VDist2(site[1], site[2], player[1], player[2]))
        end
        if theirs < ours * TheirsWithin and not (settlement and VDist2(site[1], site[2], settlement[1], settlement[2]) < FromSettlement) then
            table.insert(free, site)
        end
    end
    while free[1] and opponents[1] do
        for _, opponent in ipairs(opponents) do
            local nearest, best
            for number, site in ipairs(free) do
                local distance = VDist2(site[1], site[2], opponent.At[1], opponent.At[2])
                if not best or distance < best then
                    nearest, best = number, distance
                end
            end
            if nearest then
                table.insert(Holdings[opponent.Army].Sites, table.remove(free, nearest))
            end
        end
    end
end

--- Builds the bases of every opponent in a fight, and the outposts they have already.
---@param kind string one of data/strongholds.lua's
---@param setup { Act: number, Difficulty: string, Here: table, Area: table, Humans: number[] }
---@param more number how many more factories the bases have that M28 commands
function Build(kind, setup, more)
    Act, Difficulty = setup.Act, setup.Difficulty
    Holdings = {}
    Fallen = 0
    for _, opponent in ipairs(Enemies.Active()) do
        Holdings[opponent.Army] = { Works = {}, Own = {}, Sites = {}, Open = 0, Next = Data.Expansion.first[Difficulty], Rebuilds = Data.Expansion.rebuilds[Difficulty] }
        PlaceBase(opponent, Holdings[opponent.Army], kind, opponent.Commanded and more or 0)
    end
    ShareSites(setup.Here, setup.Area, table.getn(setup.Humans))
    for _, opponent in ipairs(Enemies.Active()) do
        local holding = Holdings[opponent.Army]
        for _ = 1, Data.Kinds[kind].outposts do
            local site = table.remove(holding.Sites, 1)
            if site then
                local first = table.getn(holding.Works) + 1
                PlanOutpost(opponent, holding, site)
                for i = first, table.getn(holding.Works) do
                    PutUp(opponent, holding.Works[i])
                end
            end
        end
        Log.Info('opponent ' .. opponent.Army .. ' has a ' .. kind .. ' of ' .. table.getn(holding.Works) .. ' buildings, with ' .. OutpostsOf(opponent)
            .. ' outposts and room for ' .. table.getn(holding.Sites) .. ' more')
    end
end

--- The outposts of an opponent that stand: those whose extractor does.
local function StandingOf(opponent)
    local standing = {}
    local holding = Holdings[opponent.Army] or { Works = {}, Own = {} }
    for number, work in ipairs(holding.Works) do
        if work.Outpost and work.Kind == 'mex' and IsAlive(work.Unit) then
            table.insert(standing, { Id = opponent.Army * 1000 + number, At = work.Unit:GetPosition() })
        end
    end
    for _, own in ipairs(holding.Own) do
        table.insert(standing, { Id = own.Id, At = own.At })
    end
    return standing
end

---@return number
function OutpostsOf(opponent)
    return table.getn(StandingOf(opponent))
end

--- Every outpost of the enemy that stands.
---@return { Id: number | string, At: Vector }[]
function Outposts()
    local all = {}
    for _, opponent in ipairs(Enemies.Active()) do
        for _, outpost in ipairs(StandingOf(opponent)) do
            table.insert(all, outpost)
        end
    end
    return all
end

--- How many outposts the enemy has lost in this fight. One that's built again and lost again counts again.
---@return number
function CountFallen()
    return Fallen
end

--- How many more an opponent has mass for.
---@return number
function RoomOf(opponent)
    return table.getn(Holdings[opponent.Army].Sites)
end

--- What an opponent's waves are multiplied by for its outposts.
---@return number
function StrengthOf(opponent)
    -- M28 has more of them than the mod's own would.
    return 1 + Data.Expansion.stronger * math.min(OutpostsOf(opponent), Data.Expansion.most[Difficulty])
end

--- Looks for what an engineer has finished.
local function FindBuilt(opponent, work)
    local x, z = work.At[1], work.At[2]
    local id = Units[work.Kind][opponent.Faction]
    for _, unit in ipairs(GetUnitsInRect(Rect(x - FoundWithin, z - FoundWithin, x + FoundWithin, z + FoundWithin)) or {}) do
        if unit.Army == opponent.Army and unit.UnitId == id and IsAlive(unit) and unit:GetFractionComplete() == 1 then
            work.Unit, work.Until = unit, nil
            Enemies.Enlist(opponent, unit, true)
            return
        end
    end
end

--- The next thing to build: what's planned and was never there, and then what was lost.
local function NextWork(holding, seconds)
    local lost
    for _, work in ipairs(holding.Works) do
        if not (work.Until and work.Until > seconds) then
            if not work.Unit then
                return work
            elseif not lost and Rebuilt[work.Kind] and not IsAlive(work.Unit) then
                lost = work
            end
        end
    end
    if lost and holding.Rebuilds > 0 then
        holding.Rebuilds = holding.Rebuilds - 1
        lost.Unit = nil
        return lost
    end
end

--- What M28 has built outside of an opponent's base, and what it has lost of that.
local function LookAround(opponent, holding)
    local own = {}
    for _, outpost in ipairs(holding.Own) do
        if IsAlive(outpost.Unit) then
            table.insert(own, outpost)
        elseif not outpost.Unit.RequiemUpgraded then
            Fallen = Fallen + 1
        end
    end
    for _, unit in ipairs(opponent.Brain:GetListOfUnits(categories.MASSEXTRACTION, false)) do
        local at = unit:GetPosition()
        if not unit.RequiemOutpost and unit:GetFractionComplete() == 1 and VDist2(at[1], at[3], opponent.At[1], opponent.At[2]) > OutpostFrom then
            unit.RequiemOutpost = true
            table.insert(own, { Id = unit.EntityId, Unit = unit, At = at })
        end
    end
    holding.Own = own
end

--- Counts the outposts that an opponent of the mod's own has lost, once each.
local function CountLosses(holding)
    for _, work in ipairs(holding.Works) do
        if work.Outpost and work.Kind == 'mex' and work.Unit then
            if IsAlive(work.Unit) then
                work.Counted = nil
            elseif not work.Counted then
                work.Counted = true
                Fallen = Fallen + 1
            end
        end
    end
end

--- One second for an opponent's engineers.
local function Expand(opponent, holding, seconds, every, most)
    local builders = Enemies.BuildersOf(opponent)
    for _, work in ipairs(holding.Works) do
        if work.Until then
            FindBuilt(opponent, work)
        end
    end
    if seconds >= holding.Next then
        holding.Next = seconds + every
        if Enemies.FactoriesOf(opponent) > 0 then
            if not builders[1] then
                Enemies.Place(opponent, 'engineer', opponent.At, 'builds')
            end
            if holding.Open < most and holding.Sites[1] then
                PlanOutpost(opponent, holding, table.remove(holding.Sites, 1))
                Log.Debug('opponent ' .. opponent.Army .. ' sets out for outpost ' .. holding.Open)
            end
        end
    end
    for _, builder in ipairs(builders) do
        if builder:IsIdleState() then
            local work = NextWork(holding, seconds)
            if not work then
                break
            end
            work.Until = seconds + MostSeconds
            IssueBuildMobile({ builder }, { work.At[1], GetSurfaceHeight(work.At[1], work.At[2]), work.At[2] }, Units[work.Kind][opponent.Faction], {})
        end
    end
end

--- Once a second: the engineers build. M28 has its own plans for those it commands.
---@param seconds number since the fight began
function Update(seconds)
    local every, most = Data.Expansion.every[Difficulty], Data.Expansion.most[Difficulty]
    for _, opponent in ipairs(Enemies.Active()) do
        local holding = Holdings[opponent.Army]
        if opponent.Commanded then
            LookAround(opponent, holding)
        else
            CountLosses(holding)
            Expand(opponent, holding, seconds, every, most)
        end
    end
end
