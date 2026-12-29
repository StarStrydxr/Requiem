-- What players see of a gate, the way FAF's co-op missions show that a mission goes on somewhere else:
-- the playable area grows by the next part of the map, the computer says so, and the camera flies over it
-- (modules/ui/Camera.lua). Then everyone arrives, with a ping on where they are and one on their enemy.

local Log = import('/mods/requiem/modules/sim/Log.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local ScenarioFramework = import('/lua/scenarioframework.lua')
local SimPing = import('/lua/simping.lua')

-- For how long, and how much of it, players see of an enemy base when they arrive.
local GlimpseSeconds, GlimpseRadius = 12, 34

-- army -> the marker on its enemy's base, as FAF's pings have it
local Markers = {}

-- army -> { At, Enemy }: where it arrived, and the base of the opponent that came for it
local Arrivals = {}

--- Opens the way to the next part of the map, with the old one still there.
---@param area { x0: number, y0: number, x1: number, y1: number } the next part
function Open(area)
    local x0, y0, x1, y1 = unpack(ScenarioInfo.MapData.PlayableRect)
    ScenarioFramework.SetPlayableArea({
        x0 = math.min(x0, area.x0), y0 = math.min(y0, area.y0), x1 = math.max(x1, area.x1), y1 = math.max(y1, area.y1),
    }, true)
end

--- Makes an area all there is to play on.
function Close(area)
    ScenarioFramework.SetPlayableArea({ x0 = area.x0, y0 = area.y0, x1 = area.x1, y1 = area.y1 }, false)
end

local function PositionOf(place)
    return { place[1], GetSurfaceHeight(place[1], place[2]), place[2] }
end

--- Takes away what `Mark` put on the map.
function Clear()
    for army, marker in pairs(Markers) do
        if marker.ID then
            SimPing.UpdateMarker({ Action = 'delete', ID = marker.ID, Owner = marker.Owner })
        end
    end
    Markers = {}
    Arrivals = {}
end

--- Shows every player where they arrived and where their enemy's base is.
---@param here { Sector: number, Group: number }
---@param armies number[] in the order of their places
function Mark(here, armies)
    for number, army in ipairs(armies) do
        local at, enemy = Places.OfPlayer(here, number), Places.OfOpponent(here, number)
        Arrivals[army] = { At = PositionOf(at), Enemy = PositionOf(enemy) }
        SimPing.SpawnSpecialPing({
            Owner = army - 1, Type = 'Move', Lifetime = 6, Mesh = 'move', Location = PositionOf(at),
            Ring = '/game/marker/ring_blue02-blur.dds', ArrowColor = 'blue', Sound = number == 1 and 'Cybran_Select_Radar' or nil,
        })
        SimPing.SpawnSpecialPing({
            Owner = army - 1, Type = 'Attack', Lifetime = 8, Mesh = 'attack_marker', Location = PositionOf(enemy),
            Ring = '/game/marker/ring_red02-blur.dds', ArrowColor = 'red',
        })
        Markers[army] = {
            Owner = army - 1, Type = 'Marker', Lifetime = 1, Marker = true, Name = 'Enemy base', Color = 'ffff4030', Location = PositionOf(enemy),
            Ring = '/game/marker/ring_red02-blur.dds', ArrowColor = 'red',
        }
        SimPing.SpawnPing(Markers[army])
        ScenarioFramework.CreateVisibleAreaLocation(GlimpseRadius, PositionOf(enemy), GlimpseSeconds, ArmyBrains[army])
        Log.Debug('army ' .. army .. ' arrived at ' .. at[1] .. ', ' .. at[2] .. ', its enemy is at ' .. enemy[1] .. ', ' .. enemy[2])
    end
end

--- For the interface: where a player arrived and where their enemy is.
---@return { At: Vector, Enemy: Vector }?
function ArrivalOf(army)
    return Arrivals[army]
end
