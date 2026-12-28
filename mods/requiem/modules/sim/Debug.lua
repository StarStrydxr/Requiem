-- Debugging: the commands behind the debug panel, and checks of every gate. Only used in games
-- started with the "Requiem debugging" option on. Its panel is modules/ui/Debug.lua.

local Base = import('/mods/requiem/modules/sim/Base.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

-- A commander takes 2.5 seconds to show and get its upgrades.
local CheckAfterSeconds = 4

local function UpgradesOn(unit)
    local upgrades = {}
    for upgrade in pairs(unit.Blueprint.Enhancements) do
        if unit:HasEnhancement(upgrade) then
            table.insert(upgrades, upgrade)
        end
    end
    table.sort(upgrades)
    return upgrades
end

--- What should be on a new commander: the last starting upgrade in each slot.
local function UpgradesExpected(army, unit)
    local bySlot = {}
    for _, upgrade in ipairs(Commander.StartingUpgrades(army, unit.Blueprint.Enhancements)) do
        bySlot[unit.Blueprint.Enhancements[upgrade].Slot] = upgrade
    end
    local upgrades = {}
    for _, upgrade in pairs(bySlot) do
        table.insert(upgrades, upgrade)
    end
    table.sort(upgrades)
    return upgrades
end

local function CheckArmy(army, number)
    local problems = {}
    local function Expect(what, got, expected)
        if got ~= expected then
            table.insert(problems, what .. ' is ' .. tostring(got) .. ', not ' .. tostring(expected))
        end
    end

    local unit = Commander.UnitOf(army)
    Expect('its commander alive', Commander.IsAlive(army), true)
    if Commander.IsAlive(army) then
        Expect("its commander's upgrades", table.concat(UpgradesOn(unit), ' '), table.concat(UpgradesExpected(army, unit), ' '))
        Expect("its commander's health", unit:GetHealth(), unit:GetMaxHealth())
    end

    local area = Sector.AreaOf(Sector.Get(number), ScenarioInfo.size)
    local units, outside = 0, 0
    for _, other in ipairs(ArmyBrains[army]:GetListOfUnits(categories.ALLUNITS - categories.COMMAND, false)) do
        units = units + 1
        local at = other:GetPosition()
        if at[1] < area.x0 or at[1] > area.x1 or at[3] < area.y0 or at[3] > area.y1 then
            outside = outside + 1
        end
    end
    Expect('its units outside the sector', outside, 0)
    local base = table.getn(Base.PartsAt(Run.State().Act, number))
    if units < base then
        Expect('its number of units', units, base)
    end

    if table.getn(problems) == 0 then
        Log.Debug('checked army ' .. army .. ' after gating in: all well')
    else
        Log.Error('army ' .. army .. ' after gating in: ' .. table.concat(problems, '; '))
    end
end

--- Checks each player once they have gated in: the rules in MAINTAINING.md hold in the game too.
---@param armies number[]
---@param number number the sector
function CheckLater(armies, number)
    ForkThread(function()
        local arrival = Run.State().Arrivals
        WaitSeconds(CheckAfterSeconds)
        if Run.State().Arrivals == arrival and Run.State().Phase == 'sector' then
            for _, army in ipairs(armies) do
                Log.Guard('checking army ' .. army, CheckArmy, army, number)
            end
        end
    end)
end

--- Writes everything about the run to the log.
function Dump()
    local run = Run.State()
    local lines = {
        'act ' .. run.Act .. ', sector ' .. run.Sector .. ', phase ' .. run.Phase .. ', seed ' .. run.Seed .. ', errors ' .. Log.Errors,
        'goal: ' .. Sector.Describe().Goal .. '; wave ' .. Sector.Describe().Wave .. ', enemies alive ' .. Enemies.CountAlive(),
    }
    for _, army in ipairs(Run.Players()) do
        local brain = ArmyBrains[army]
        local unit = Commander.UnitOf(army)
        local health = Commander.IsAlive(army) and math.floor(unit:GetHealth()) .. '/' .. unit:GetMaxHealth() or 'dead'
        local upgrades = Commander.IsAlive(army) and table.concat(UpgradesOn(unit), ' ') or ''
        table.insert(lines, 'army ' .. army .. ' (' .. brain.Nickname .. '): commander ' .. health .. ' [' .. upgrades .. ']'
            .. ', mass ' .. math.floor(brain:GetEconomyStored('MASS')) .. ', energy ' .. math.floor(brain:GetEconomyStored('ENERGY'))
            .. ', units ' .. table.getn(brain:GetListOfUnits(categories.ALLUNITS, false)))
        table.insert(lines, 'army ' .. army .. ' technologies: ' .. table.concat(Tech.OwnedBy(army), ' '))
        table.insert(lines, 'army ' .. army .. ' relics: ' .. table.concat(Relics.OwnedBy(army), ' '))
    end
    for _, line in ipairs(lines) do
        LOG('Requiem state: ' .. line)
    end
    Log.Info('wrote the state of the run to the log')
end

-- What the panel's buttons do. `id` is only for those that need to know which.
local Commands = {}

function Commands.win()
    Run.EndSector('won')
end

function Commands.lose()
    Run.EndSector('lost')
end

function Commands.gate()
    Run.GoTo(math.min(Run.State().Sector + 1, Sector.Count()))
end

function Commands.again()
    Run.GoTo(Run.State().Sector)
end

function Commands.skip()
    Sector.Skip(30)
end

function Commands.wave()
    Sector.SendWave()
end

function Commands.kill()
    Enemies.KillAll()
end

function Commands.resources(army)
    ArmyBrains[army]:GiveResource('MASS', 100000)
    ArmyBrains[army]:GiveResource('ENERGY', 100000)
end

function Commands.safe(army)
    local unit = Commander.UnitOf(army)
    unit:SetCanTakeDamage(not unit.CanTakeDamage)
    Log.Info('army ' .. army .. "'s commander can" .. (unit.CanTakeDamage and '' or "'t") .. ' take damage')
end

function Commands.hurt(army)
    local unit = Commander.UnitOf(army)
    unit:SetHealth(unit, unit:GetMaxHealth() * 0.2)
end

function Commands.dump()
    Dump()
end

function Commands.tech(army, id)
    if Tech.Find(id) then
        Tech.Give(army, id)
    end
end

function Commands.relic(army, id)
    if Relics.Find(id) then
        Relics.Give(army, id)
    end
end

-- These end or leave the sector, so they work only while one is being played.
local NeedsSector = { win = true, lose = true, gate = true, again = true, skip = true, wave = true, kill = true }

--- Runs one of the panel's commands.
---@param army number whose player asked
---@param command any
---@param id any
---@return boolean done
function Do(army, command, id)
    local phase = Run.State() and Run.State().Phase
    if not Log.Debugging or not Commands[command] or not phase or (NeedsSector[command] and phase ~= 'sector') then
        return false
    end
    if not Commander.IsAlive(army) then
        Log.Debug('no debug commands without a commander')
        return false
    end
    Log.Debug('army ' .. army .. ' asked for ' .. command .. (id and ' ' .. tostring(id) or ''))
    return (Log.Guard('debug command ' .. command, Commands[command], army, id))
end
