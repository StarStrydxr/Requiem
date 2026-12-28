-- Goes through a whole run in the real engine, without fighting: it wins every sector with the debug
-- commands, picks every reward, and gates on. tests/engine.py starts it and reads the log.
--
-- Debugging is on, so the mod itself checks each commander and base after every gate (Debug.lua).

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Debug = import('/mods/requiem/modules/sim/Debug.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Rewards = import('/mods/requiem/modules/sim/Rewards.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

local Army = Run.Players()[1]
local Failed = 0

local function Check(what, ok)
    if not ok then
        Failed = Failed + 1
    end
    LOG('Requiem test: ' .. (ok and 'ok: ' or 'FAILED: ') .. what)
end

local function Phase()
    return Run.State().Phase
end

local function CountOwn(category)
    return table.getn(ArmyBrains[Army]:GetListOfUnits(category, false))
end

--- Spoils everything a gate has to put right.
local function Spoil(number)
    local unit = Commander.UnitOf(Army)
    unit:CreateEnhancement(unit.UnitId == 'uel0001' and 'Shield' or 'Teleporter')
    unit:SetHealth(unit, 1000)
    unit:AddVetExperience(3000, true)
    CreateUnitHPR('uel0201', ArmyBrains[Army].Name, Sector.Get(number).at[1] + 30, 20, Sector.Get(number).at[2], 0, 0, 0)
end

local function PlaySector(number)
    WaitSeconds(6)
    Check('sector ' .. number .. ' is being played', Phase() == 'sector' and Run.State().Sector == number)
    local levels = Commander.UnitOf(Army).VetLevel
    Check('veterancy carried over', number == 1 and levels == 0 or number > 1 and levels > 0)
    Check('the enemy is there', Sector.Get(number).goal == 'hold' or Sector.Describe().Place ~= nil)
    Spoil(number)
    if number == 1 then
        Debug.Do(Army, 'relic', 'gun')
        Debug.Do(Army, 'relic', 'engineering')
    elseif number == 2 then
        Debug.Do(Army, 'relic', 'nano_repair')
        Debug.Do(Army, 'relic', 'vanguard')
    end
    Debug.Do(Army, 'dump')
    Debug.Do(Army, 'wave')
    WaitSeconds(3)
    Debug.Do(Army, 'win')
    if number == Sector.Count() then
        return
    end
    for _, kind in ipairs(Sector.Get(number).rewards) do
        WaitSeconds(2)
        local offer = Rewards.Describe(Army)
        Check('a ' .. kind .. ' is offered', Phase() == 'reward' and offer and table.getn(offer.Choices) == 3)
        Check('a pick for an old offer is refused', not Rewards.Pick(Army, offer.Number - 1, 1))
        Check('a pick that is not offered is refused', not Rewards.Pick(Army, offer.Number, 4))
        Check('a pick is taken', Rewards.Pick(Army, offer.Number, 1))
    end
    Check('nothing more is offered', Rewards.Describe(Army) == nil)
    WaitSeconds(8)
end

ForkThread(function()
    Check('debugging is on', import('/mods/requiem/modules/sim/Log.lua').Debugging)
    for number = 1, Sector.Count() do
        PlaySector(number)
    end
    Check('four technologies', table.getn(Tech.OwnedBy(Army)) == 4)
    Check('four relics besides those given', table.getn(Relics.OwnedBy(Army)) >= 7)
    WaitSeconds(3)
    Check('the run is won', Phase() == 'won')
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
