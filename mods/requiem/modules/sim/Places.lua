-- Where things are on an act's map, and its deposits. dev/maps.py puts a marker on each place and
-- explains the names.
--
-- A map is cut into sectors of different sizes, which its scenario file names:
--
--   x, z, width, height   where it is
--   places                how many players it has room for: 8, or 4 in a small one
--   ground                what it's to fight over, in a few words
--
-- `here` is which part of the map a fight is in: { Sector, Group, Flip }. A sector with eight places has room for two
-- fights of small groups: Group 1 starts at its places 1 to 4, and 2 at its places 5 to 8. With Flip, the players are
-- where the enemy would be, and the enemy where they would.

local ScenarioUtils = import('/lua/sim/scenarioutilities.lua')

local PlacesInGroup = 4

-- How much ground there is around the outermost places of a sector, and the least there is of it. Both
-- are in dev/maps.py too, which checks that everyone can reach everything inside.
local Margin, Least = 88, 224

-- How close to the edge a deposit can be: there has to be room to build on it.
local FromEdge = 8

local function At(here, name)
    local marker = ScenarioUtils.GetMarker('S' .. here.Sector .. '_' .. name)
    return marker and { marker.position[1], marker.position[3] }
end

--- The sector that a part of the map is in.
local function SectorOf(here)
    return ScenarioInfo.requiem.sectors[here.Sector]
end

--- Whether this map is one of this version's. The scenario files of older versions don't name their sectors.
---@return boolean
function AreHere()
    return type(ScenarioInfo.requiem.sectors) == 'table' and At({ Sector = 1 }, 'C1') ~= nil
end

--- Every part of this map that as many players can fight in.
---@param players number
---@return { Sector: number, Group: number }[]
function PartsFor(players)
    local parts = {}
    for number, sector in ipairs(ScenarioInfo.requiem.sectors) do
        if sector.places >= players then
            -- With more than fit into one group, both start at the same places.
            for group = 1, players <= PlacesInGroup and sector.places / PlacesInGroup or 1 do
                table.insert(parts, { Sector = number, Group = group })
            end
        end
    end
    return parts
end

--- What a part of the map is to fight over, for the players.
---@return string
function GroundOf(here)
    return SectorOf(here).ground
end

--- How big a part's sector is.
---@return number
function SizeOf(here)
    return SectorOf(here).width * SectorOf(here).height
end

--- Which of a sector's places somebody gets.
local function NumberOf(here, number)
    return math.mod(number - 1 + (here.Group - 1) * PlacesInGroup, SectorOf(here).places) + 1
end

--- Where a player gates in.
---@param here { Sector: number, Group: number }
---@param number number 1 for the first player
---@return { [1]: number, [2]: number }
function OfPlayer(here, number)
    return At(here, (here.Flip and 'E' or 'P') .. NumberOf(here, number))
end

--- Where an opponent has its base.
function OfOpponent(here, number)
    return At(here, (here.Flip and 'P' or 'E') .. NumberOf(here, number))
end

--- What's fought over between them.
function Middle(here)
    return At(here, 'Zone' .. here.Group)
end

--- The part of the map that's played on: as much as this many players need.
---@return { x0: number, y0: number, x1: number, y1: number }
function AreaFor(here, players)
    local low, high = {}, {}
    for number = 1, players do
        for _, place in ipairs({ OfPlayer(here, number), OfOpponent(here, number) }) do
            for axis = 1, 2 do
                low[axis] = math.min(low[axis] or place[axis], place[axis])
                high[axis] = math.max(high[axis] or place[axis], place[axis])
            end
        end
    end
    local sector = SectorOf(here)
    local first, last = { sector.x, sector.z }, { sector.x + sector.width, sector.z + sector.height }
    for axis = 1, 2 do
        local short = math.max(0, Least - (high[axis] - low[axis] + 2 * Margin)) / 2
        low[axis] = math.max(first[axis], low[axis] - Margin - short)
        high[axis] = math.min(last[axis], high[axis] + Margin + short)
    end
    return { x0 = low[1], y0 = low[2], x1 = high[1], y1 = high[2] }
end

local function IsInside(place, area, margin)
    return place[1] > area.x0 + margin and place[1] < area.x1 - margin and place[2] > area.y0 + margin and place[2] < area.y1 - margin
end

--- The mass further out than the bases, inside an area.
---@return { [1]: number, [2]: number }[]
function Further(here, area)
    local found = {}
    local number = 1
    local place = At(here, 'X1')
    while place do
        if IsInside(place, area, FromEdge) then
            table.insert(found, place)
        end
        number = number + 1
        place = At(here, 'X' .. number)
    end
    return found
end

--- The places on the way that waves can come from, inside an area and away from these players.
function Flanks(here, area, players)
    local flanks = {}
    local number = 1
    local place = At(here, 'F1')
    while place do
        local far = IsInside(place, area, 8)
        for player = 1, players do
            local at = OfPlayer(here, player)
            far = far and VDist2(place[1], place[2], at[1], at[2]) > 72
        end
        if far then
            table.insert(flanks, place)
        end
        number = number + 1
        place = At(here, 'F' .. number)
    end
    return flanks
end

--- Where a settlement can be in a fight here.
---@param here { Sector: number, Group: number }
---@return { [1]: number, [2]: number }[]
function OfSettlements(here)
    local places = {}
    for number = 1, 2 do
        table.insert(places, At(here, 'C' .. (here.Group - 1) * 2 + number))
    end
    return places
end

-- What a deposit looks like, as FAF's own CreateResources has it.
local Kinds = {
    Mass = { size = 1, prop = '/env/common/props/massDeposit01_prop.bp', splat = '/env/common/splats/mass_marker.dds', across = 2, seen = 100 },
    Hydrocarbon = { size = 3, prop = '/env/common/props/hydrocarbonDeposit01_prop.bp', splat = '/env/common/splats/hydrocarbon_marker.dds', across = 6, seen = 200 },
}

local function MakeDeposit(kind, at)
    local looks = Kinds[kind]
    local y = GetTerrainHeight(at[1], at[2])
    CreateResourceDeposit(kind, at[1], y, at[2], looks.size)
    CreatePropHPR(looks.prop, at[1], y, at[2], 0, 0, 0)
    CreateSplat({ at[1], y, at[2] }, 0, looks.splat, looks.across, looks.across, looks.seen, 0, -1, 0)
end

--- Makes the deposits of a run on this map: those of every base that's used, and those further out in
--- the parts of the map that are played on. No others: anything outside those parts would show on the
--- map, and nobody could build on it. It has to be done as the game starts,
--- because RTS Core Engine tells its interface about deposits only once.
---@param parts { Sector: number, Group: number }[] where the run can go: `PartsFor` these players
---@param players number
---@return number made
function MakeDeposits(parts, players)
    local made, count = {}, 0
    for _, here in ipairs(parts) do
        local here = here
        local area = AreaFor(here, players)
        local function Make(name, kind)
            local at = At(here, name)
            local key = here.Sector .. name
            if at and not made[key] and IsInside(at, area, FromEdge) then
                made[key] = true
                count = count + 1
                MakeDeposit(kind, at)
            end
            return at
        end
        for number = 1, players do
            for _, side in ipairs({ 'P', 'E' }) do
                local base = side .. NumberOf(here, number)
                for mass = 1, 6 do
                    Make(base .. '_M' .. mass, 'Mass')
                end
                Make(base .. '_H', 'Hydrocarbon')
            end
        end
        for _, further in ipairs({ { 'X', 'Mass' }, { 'Y', 'Hydrocarbon' } }) do
            local number = 1
            while Make(further[1] .. number, further[2]) do
                number = number + 1
            end
        end
    end
    return count
end
