-- What players see of a gate, the way FAF's co-op missions show that a mission goes on somewhere else:
-- the playable area grows by the next part of the map, the computer says so, and the camera flies over it
-- (modules/ui/Camera.lua). Then everyone arrives, with a ping on where they are and one on their enemy.

local Civilians = import('/mods/requiem/modules/sim/Civilians.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local ScenarioFramework = import('/lua/scenarioframework.lua')
local SimPing = import('/lua/simping.lua')

-- For how long, and how much of it, players see of an enemy base when they arrive.
local GlimpseSeconds, GlimpseRadius = 12, 34

-- The markers on enemy bases, settlements and goals, as FAF's pings have them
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
    for _, marker in ipairs(Markers) do
        if marker.ID then
            SimPing.UpdateMarker({ Action = 'delete', ID = marker.ID, Owner = marker.Owner })
        end
    end
    Markers = {}
    Arrivals = {}
end

--- Puts a marker with a name on the map, for one player.
local function Marker(army, name, colour, at)
    local marker = {
        Owner = army - 1, Type = 'Marker', Lifetime = 1, Marker = true, Name = name, Color = colour, Location = PositionOf(at),
        Ring = '/game/marker/ring_red02-blur.dds', ArrowColor = 'red',
    }
    table.insert(Markers, marker)
    SimPing.SpawnPing(marker)
end

--- Puts a marker with a name on the map for these players, for as long as the fight goes on.
---@param armies number[]
---@param colour string
---@param at { [1]: number, [2]: number }
function Point(armies, name, colour, at)
    for _, army in ipairs(armies) do
        Marker(army, name, colour, at)
    end
end

--- Pings a place where something is about to happen.
---@param armies number[]
---@param at { [1]: number, [2]: number }
function Alert(armies, at)
    for number, army in ipairs(armies) do
        SimPing.SpawnSpecialPing({
            Owner = army - 1, Type = 'Alert', Lifetime = 8, Mesh = 'alert_marker', Location = PositionOf(at),
            Ring = '/game/marker/ring_yellow02-blur.dds', ArrowColor = 'yellow', Sound = number == 1 and 'Cybran_Select_Radar' or nil,
        })
    end
end

--- Shows every player where they arrived, where their enemy's base is, and where a settlement is.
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
        Marker(army, 'Enemy base', 'ffff4030', enemy)
        if Civilians.KindHere() then
            local hostile = Civilians.KindHere() == 'hostile'
            Marker(army, hostile and 'Hostile settlement' or 'Settlement', hostile and 'ffff9040' or 'ff80d0ff', Civilians.PlaceHere())
        end
        ScenarioFramework.CreateVisibleAreaLocation(GlimpseRadius, PositionOf(enemy), GlimpseSeconds, ArmyBrains[army])
        Log.Debug('army ' .. army .. ' arrived at ' .. at[1] .. ', ' .. at[2] .. ', its enemy is at ' .. enemy[1] .. ', ' .. enemy[2])
    end
end

--- For the interface: where a player arrived and where their enemy is.
---@return { At: Vector, Enemy: Vector }?
function ArrivalOf(army)
    return Arrivals[army]
end
