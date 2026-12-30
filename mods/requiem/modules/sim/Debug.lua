-- Debugging: the commands behind the debug panel, and checks of every gate. Only used in games
-- started with the "Requiem debugging" option on. Its panel is modules/ui/Debug.lua.

local Base = import('/mods/requiem/modules/sim/Base.lua')
local Civilians = import('/mods/requiem/modules/sim/Civilians.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Goods = import('/mods/requiem/modules/sim/Goods.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Record = import('/mods/requiem/modules/sim/Record.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')
local Factions = import('/mods/requiem/data/enemies.lua').Factions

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
    for _, upgrade in ipairs(Commander.StartingUpgrades(army)) do
        bySlot[unit.Blueprint.Enhancements[upgrade].Slot] = upgrade
    end
    local upgrades = {}
    for _, upgrade in pairs(bySlot) do
        table.insert(upgrades, upgrade)
    end
    table.sort(upgrades)
    return upgrades
end

local function CheckArmy(army, area)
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

    local units, outside = 0, 0
    for _, other in ipairs(ArmyBrains[army]:GetListOfUnits(categories.ALLUNITS - categories.COMMAND, false)) do
        units = units + 1
        local at = other:GetPosition()
        if at[1] < area.x0 or at[1] > area.x1 or at[3] < area.y0 or at[3] > area.y1 then
            outside = outside + 1
        end
    end
    Expect('its units outside the sector', outside, 0)
    local base = table.getn(Base.PartsOf(army, Run.State().Act, (Route.Where())))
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
---@param area table the sector's part of the map
function CheckLater(armies, area)
    ForkThread(function()
        local arrival = Run.State().Arrivals
        WaitSeconds(CheckAfterSeconds)
        if Run.State().Arrivals == arrival and Run.State().Phase == 'sector' then
            for _, army in ipairs(armies) do
                Log.Guard('checking army ' .. army, CheckArmy, army, area)
            end
        end
    end)
end

--- Writes everything about the run to the log.
function Dump()
    local run = Run.State()
    local stop, place = Route.Where()
    local lines = {
        run.Mode .. ', act ' .. run.Act .. ', stop ' .. stop .. ' (' .. Route.KindHere() .. ', place ' .. place .. '), phase ' .. run.Phase
            .. ', ' .. run.Difficulty .. ', seed ' .. run.Seed .. ', errors ' .. Log.Errors,
    }
    local fight = Sector.Describe()
    if fight then
        table.insert(lines, 'fight: ' .. fight.Name .. '. ' .. fight.Goal .. '. ' .. fight.Bonus .. '. Strength ' .. Sector.State().Strength)
    end
    for _, opponent in ipairs(Enemies.Active()) do
        table.insert(lines, 'opponent ' .. opponent.Army .. ': ' .. Enemies.NameOf(opponent) .. ', wave ' .. opponent.Wave
            .. ', factories ' .. Enemies.FactoriesOf(opponent) .. ', units ' .. table.getn(opponent.Alive))
    end
    for _, army in ipairs(Run.Players()) do
        local brain = ArmyBrains[army]
        local unit = Commander.UnitOf(army)
        local alive = Commander.IsAlive(army)
        local name = 'army ' .. army .. ' (' .. brain.Nickname .. ')'
        table.insert(lines, name .. ': commander ' .. (alive and math.floor(unit:GetHealth()) .. '/' .. unit:GetMaxHealth() .. ' [' .. table.concat(UpgradesOn(unit), ' ') .. ']' or 'dead')
            .. ', mass ' .. math.floor(brain:GetEconomyStored('MASS')) .. ', energy ' .. math.floor(brain:GetEconomyStored('ENERGY'))
            .. ', units ' .. table.getn(brain:GetListOfUnits(categories.ALLUNITS, false)) .. ', CC ' .. Wallet.Of(army)
            .. ', fragments ' .. Commander.Pack(army).Fragments)
        local level, points = Record.LevelOf(army)
        table.insert(lines, name .. ': service level ' .. level .. ' (' .. points .. '), burdens it may carry ' .. Record.Of(army).Weight)
        table.insert(lines, name .. ' has: ' .. table.concat(Tech.OwnedBy(army), ' ') .. ' | ' .. table.concat(Relics.OwnedBy(army), ' ')
            .. ' | ' .. table.concat(Modules.OwnedBy(army), ' ') .. ' | ' .. table.concat(Commander.Pack(army).Blueprints, ' '))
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

--- To the next stop's fight, the first of them from the top.
function Commands.gate()
    local stops = Route.StopsHere()
    for stop = Route.Where() + 1, table.getn(stops) do
        for place, there in ipairs(stops[stop]) do
            if there.kind == 'fight' or there.kind == 'boss' then
                return Run.GoTo(stop, place)
            end
        end
    end
end

function Commands.again()
    Run.GoTo(Route.Where())
end

--- Makes the fight here another one, and starts it.
function Commands.fight(_, id)
    if Route.Replace(id) then
        Run.GoTo(Route.Where())
    end
end

--- Every opponent is The Reclaimed from here on, or any faction again. Starts the fight over.
function Commands.reclaimed()
    local theirs = table.getn(Factions)
    Enemies.FightOnly(Enemies.FightsOnly() ~= theirs and theirs or nil)
    Run.GoTo(Route.Where())
end

--- Starts the fight over with a settlement.
for _, kind in ipairs({ 'neutral', 'hostile' }) do
    local kind = kind
    Commands[kind] = function()
        Civilians.Force(kind)
        Run.GoTo(Route.Where())
    end
end

function Commands.skip()
    Sector.Skip(30)
end

function Commands.wave()
    Sector.SendWaves()
end

function Commands.help()
    Sector.Reinforce()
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

function Commands.coins(army)
    Wallet.Earn(army, 200)
end

function Commands.fragment(army)
    Commander.GiveRasFragment(army)
end

--- What winning a boss fight is worth to the faction, and one more burden.
function Commands.service(army)
    Record.Serve(army, 'boss')
    Record.CarryMore(army, Record.Of(army).Weight)
end

--- Gives a technology, a relic and so on: which of them is in the command's name.
for _, kind in ipairs({ 'tech', 'relic', 'module' }) do
    local kind = kind
    Commands[kind] = function(army, id)
        if type(id) == 'string' and Goods.Kinds[kind].Describe(army, id) then
            Goods.Kinds[kind].Give(army, id)
        end
    end
end

-- These end or leave the sector, so they work only while one is being played.
local NeedsSector = { win = true, lose = true, gate = true, again = true, reclaimed = true, skip = true, wave = true, help = true, kill = true, neutral = true, hostile = true, fight = true }

local NeedsCommander = { safe = true, hurt = true }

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
    if NeedsCommander[command] and not Commander.IsAlive(army) then
        return false
    end
    Log.Debug('army ' .. army .. ' asked for ' .. command .. (id and ' ' .. tostring(id) or ''))
    return (Log.Guard('debug command ' .. command, Commands[command], army, id))
end
