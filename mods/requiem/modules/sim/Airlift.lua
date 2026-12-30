-- Units that come by air: transports arrive from an edge of the playable area with everybody aboard, set
-- them down somewhere, and leave the way they came. The enemy's reinforcements come like this
-- (modules/sim/Enemies.lua), and what a player calls in with the airlift relic (modules/sim/Relics.lua).

local Log = import('/mods/requiem/modules/sim/Log.lua')
local ScenarioFramework = import('/lua/scenarioframework.lua')
local Transports = import('/mods/requiem/data/enemies.lua').Units.transport

-- How far inside the edge of the area they come in, and how far apart.
local FromEdge, Apart = 6, 9

-- After this long a transport lets go of its cargo wherever it is, and goes.
local MostSeconds = 90

-- Every transport on its way: Unit, Cargo, From (where it came in), Seconds (since then), Empty (whether
-- it's on its way back), and OnLanded.
local Flights = {}

function StartRun()
    Flights = {}
end

--- The ground at the edge of an area behind a base, seen from somewhere else.
---@param area { x0: number, y0: number, x1: number, y1: number }
---@param base { [1]: number, [2]: number }
---@param front { [1]: number, [2]: number } what's in front of it
---@return { [1]: number, [2]: number }
function Behind(area, base, front)
    local dx, dz = base[1] - front[1], base[2] - front[2]
    -- Straight back, to the side of the area that it's nearest to that way.
    if math.abs(dx) >= math.abs(dz) then
        return { dx >= 0 and area.x1 - FromEdge or area.x0 + FromEdge, base[2] }
    end
    return { base[1], dz >= 0 and area.y1 - FromEdge or area.y0 + FromEdge }
end

local function PositionOf(place)
    return { place[1], GetSurfaceHeight(place[1], place[2]), place[2] }
end

--- How many units of a kind one transport takes.
---@param transport string
---@param unitId string
---@return number
function RoomFor(transport, unitId)
    local slots = __blueprints[transport].Transport
    local class = __blueprints[unitId].Transport.TransportClass or 1
    return class == 3 and slots.SlotsLarge or class == 2 and slots.SlotsMedium or slots.SlotsSmall or slots.Class1Capacity
end

--- Sends units somewhere by air.
---@param army number whose they are
---@param faction number a column of data/enemies.lua, for whose transports they come in
---@param ids string[] land units
---@param from { [1]: number, [2]: number }
---@param to { [1]: number, [2]: number }
---@param onLanded? fun(units: Unit[]) called for every transport that set somebody down, with who's alive
---@return Unit[] transports
function Send(army, faction, ids, from, to, onLanded)
    local transport = Transports[faction]
    local loads, free = { {} }, 1
    for _, id in ipairs(ids) do
        local share = 1 / RoomFor(transport, id)
        if free < share - 0.001 then
            table.insert(loads, {})
            free = 1
        end
        table.insert(loads[table.getn(loads)], id)
        free = free - share
    end
    -- Beside each other, across the way they fly.
    local dx, dz = to[1] - from[1], to[2] - from[2]
    local length = math.max(1, math.sqrt(dx * dx + dz * dz))
    local heading = math.atan2(dx, dz)
    local sent = {}
    for number, load in ipairs(loads) do
        if table.getn(load) > 0 then
            local side = math.floor(number / 2) * Apart * (math.mod(number, 2) == 0 and 1 or -1)
            local start = PositionOf({ from[1] - dz / length * side, from[2] + dx / length * side })
            local goal = PositionOf({ to[1] - dz / length * side, to[2] + dx / length * side })
            local carrier = CreateUnitHPR(transport, army, start[1], start[2] + __blueprints[transport].Physics.Elevation, start[3], 0, heading, 0)
            carrier:SetReclaimable(false)
            carrier:SetCapturable(false)
            carrier:SetUnSelectable(true)
            local cargo = {}
            for _, id in ipairs(load) do
                table.insert(cargo, CreateUnitHPR(id, army, start[1], start[2], start[3], 0, heading, 0))
            end
            ScenarioFramework.AttachUnitsToTransports(cargo, { carrier })
            IssueTransportUnload({ carrier }, goal)
            table.insert(Flights, { Unit = carrier, Cargo = cargo, From = start, Seconds = 0, OnLanded = onLanded })
            table.insert(sent, carrier)
        end
    end
    return sent
end

local function IsAlive(unit)
    return not IsDestroyed(unit) and not unit.Dead
end

--- Who's still alive of a flight's cargo, and whether anybody is still aboard.
local function LookAt(flight)
    local alive, aboard = {}, false
    for _, unit in ipairs(flight.Cargo) do
        if IsAlive(unit) then
            table.insert(alive, unit)
            aboard = aboard or unit:IsUnitState('Attached')
        end
    end
    return alive, aboard
end

--- Once a second.
function Update()
    local flying = {}
    for _, flight in ipairs(Flights) do
        flight.Seconds = flight.Seconds + 1
        local here = IsAlive(flight.Unit)
        if not flight.Empty then
            local alive, aboard = LookAt(flight)
            if here and aboard and flight.Seconds == MostSeconds then
                Log.Info('a transport of army ' .. flight.Unit.Army .. ' never got to where it was going')
                IssueClearCommands({ flight.Unit })
                IssueTransportUnload({ flight.Unit }, flight.Unit:GetPosition())
            end
            if not aboard or not here then
                flight.Empty = true
                flight.Seconds = 0
                if table.getn(alive) > 0 and flight.OnLanded then
                    flight.OnLanded(alive)
                end
                if here then
                    IssueClearCommands({ flight.Unit })
                    IssueMove({ flight.Unit }, flight.From)
                end
            end
        elseif here then
            local at = flight.Unit:GetPosition()
            if VDist2(at[1], at[3], flight.From[1], flight.From[3]) < 12 or flight.Seconds >= MostSeconds then
                flight.Unit:Destroy()
                here = false
            end
        end
        if here then
            table.insert(flying, flight)
        end
    end
    Flights = flying
end

--- How many units are still in the air with somebody's transports.
---@param army number
---@return number
function CountAboard(army)
    local count = 0
    for _, flight in ipairs(Flights) do
        if not flight.Empty and IsAlive(flight.Unit) and flight.Unit.Army == army then
            count = count + table.getn((LookAt(flight)))
        end
    end
    return count
end

--- Kills an army's transports, and everybody aboard.
---@param army number
function Kill(army)
    for _, flight in ipairs(Flights) do
        if IsAlive(flight.Unit) and flight.Unit.Army == army then
            for _, unit in ipairs(flight.Empty and {} or flight.Cargo) do
                if IsAlive(unit) then
                    unit:Kill()
                end
            end
            flight.Unit:Kill()
        end
    end
end

--- The players leave the sector. What was in the air is gone with everything else.
function Clear()
    Flights = {}
end
