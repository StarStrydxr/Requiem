-- Whether M28 plays as somebody's teammate: it's in the second slot (tests/engine.py --m28). In every fight it has to have a base
-- that grows and an army, all of it where the fight is, and the run has to go on afterwards.

local Bots = import('/mods/requiem/modules/sim/Bots.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local M28 = import('/mods/requiem/modules/sim/M28.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')

local FightSeconds, Fights = 150, 4

local failures = 0

local function Check(what, passed)
    LOG('Requiem test: ' .. (passed and 'ok: ' or 'FAILED: ') .. what)
    failures = failures + (passed and 0 or 1)
end

local function Phase()
    return Run.State().Phase
end

--- The first player takes the first of everything.
local function Answer()
    local screen = Screens.Describe(1)
    local choice
    for number, one in ipairs(screen and screen.Choices or {}) do
        choice = choice or not one.Off and not (screen.Map and one.Button) and number
    end
    if choice then
        Screens.Pick(1, screen.Number, choice)
    end
end

ForkThread(function()
    local brain = ArmyBrains[2]
    Check('M28 is in the game', M28.Plays(brain) and brain.M28AI and Bots.IsBot(brain))
    for fight = 1, Fights do
        while Phase() ~= 'sector' do
            Answer()
            WaitSeconds(0.5)
        end
        Commander.UnitOf(1):SetCanTakeDamage(false)
        Commander.UnitOf(2):SetCanTakeDamage(false)
        -- Nobody helps it here.
        Sector.State().Strength = 0.5
        WaitSeconds(2)
        local had, army = brain:GetCurrentUnits(categories.STRUCTURE), 0
        for _ = 1, FightSeconds do
            if Phase() == 'sector' then
                army = math.max(army, brain:GetCurrentUnits(categories.MOBILE * categories.LAND - categories.ENGINEER - categories.COMMAND))
                WaitSeconds(1)
            end
        end
        local area, outside = Run.State().Area, 0
        for _, unit in ipairs(brain:GetListOfUnits(categories.ALLUNITS, false)) do
            local at = unit:GetPosition()
            if at[1] < area.x0 or at[1] > area.x1 or at[3] < area.y0 or at[3] > area.y1 then
                outside = outside + 1
            end
        end
        local buildings = brain:GetCurrentUnits(categories.STRUCTURE)
        if Phase() == 'sector' then
            Check('fight ' .. fight .. ': it built ' .. buildings - had .. ' more buildings', buildings > had)
            Check('and had an army of ' .. army, army >= 4)
            Check('with ' .. outside .. ' units outside of the fight', outside <= 2)
            Run.EndSector('won')
        end
        for _ = 1, 60 do
            if Phase() ~= 'sector' then
                break
            end
            WaitSeconds(1)
        end
    end
    LOG('Requiem test: finished with ' .. failures .. ' failures')
end)
