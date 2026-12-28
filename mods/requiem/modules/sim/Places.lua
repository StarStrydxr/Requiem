-- Where things are on an act's map. dev/maps.py puts a marker on each place and explains the names.

local ScenarioUtils = import('/lua/sim/scenarioutilities.lua')

-- A map has four sectors, each a quarter of it.
local SectorSize = 512

-- How much ground there is around the outermost places of a sector.
local Margin = 88

local function At(sector, name)
    local marker = ScenarioUtils.GetMarker('S' .. sector .. '_' .. name)
    return marker and { marker.position[1], marker.position[3] }
end

--- Where a player gates in.
---@param sector number
---@param number number 1 for the first player
---@return { [1]: number, [2]: number }
function OfPlayer(sector, number)
    return At(sector, 'P' .. number)
end

--- Where an opponent has its base.
function OfOpponent(sector, number)
    return At(sector, 'E' .. number)
end

--- What's fought over between them.
function Middle(sector)
    return At(sector, 'Zone')
end

--- The part of the map a sector is played on: as much as this many players need.
---@return { x0: number, y0: number, x1: number, y1: number }
function AreaFor(sector, players)
    local middle = Middle(sector)
    local area = { x0 = middle[1], y0 = middle[2], x1 = middle[1], y1 = middle[2] }
    for number = 1, players do
        for _, place in ipairs({ OfPlayer(sector, number), OfOpponent(sector, number) }) do
            area.x0 = math.min(area.x0, place[1])
            area.y0 = math.min(area.y0, place[2])
            area.x1 = math.max(area.x1, place[1])
            area.y1 = math.max(area.y1, place[2])
        end
    end
    local left = math.floor(middle[1] / SectorSize) * SectorSize
    local top = math.floor(middle[2] / SectorSize) * SectorSize
    area.x0 = math.max(left, area.x0 - Margin)
    area.y0 = math.max(top, area.y0 - Margin)
    area.x1 = math.min(left + SectorSize, area.x1 + Margin)
    area.y1 = math.min(top + SectorSize, area.y1 + Margin)
    return area
end

--- The places on the sides that waves can come from, inside an area.
function Flanks(sector, area)
    local flanks = {}
    for number = 1, 4 do
        local place = At(sector, 'F' .. number)
        if place[1] > area.x0 + 8 and place[1] < area.x1 - 8 and place[2] > area.y0 + 8 and place[2] < area.y1 - 8 then
            table.insert(flanks, place)
        end
    end
    return flanks
end
