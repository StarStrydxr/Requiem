-- Ends each kind of sector the way a fight would: the clock runs out, or what the goal is about
-- dies. Then the commander dies, which loses the run. tests/engine.py starts it and reads the log.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Debug = import('/mods/requiem/modules/sim/Debug.lua')
local Run = import('/mods/requiem/modules/sim/Run.lua')
local Sector = import('/mods/requiem/modules/sim/Sector.lua')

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

local function KillEnemies(category)
    for _, brain in ipairs(ArmyBrains) do
        if brain.Name == 'REQUIEM' then
            for _, unit in ipairs(brain:GetListOfUnits(category, false)) do
                unit:Kill()
            end
        end
    end
end

local Finish = {
    hold = function(sector)
        Sector.Skip(sector.time - 10)
        WaitSeconds(3)
        Check('holding out takes the whole time', Phase() == 'sector')
        WaitSeconds(6)
    end,
    destroy = function()
        KillEnemies(categories.STRUCTURE - categories.FACTORY)
        WaitSeconds(3)
        Check('only the factories count', Phase() == 'sector')
        KillEnemies(categories.FACTORY)
        WaitSeconds(3)
    end,
    hunt = function(sector)
        KillEnemies(categories.TECH1)
        WaitSeconds(3)
        Check('only the target counts', Phase() == 'sector')
        KillEnemies(categories.COMMAND + categories.SUBCOMMANDER)
        WaitSeconds(3)
    end,
    protect = function(sector)
        Sector.Skip(sector.time - 3)
        WaitSeconds(5)
    end,
}

ForkThread(function()
    for number = 1, Sector.Count() do
        if number > 1 then
            Run.GoTo(number)
        end
        WaitSeconds(5)
        local sector = Sector.Get(number)
        Finish[sector.goal](sector)
        Check(sector.id .. ' is won', Phase() == (number == Sector.Count() and 'won' or 'reward'))
        Check(sector.id .. ' left the commander alive', Commander.IsAlive(Army))
        if number == Sector.Count() - 1 then
            -- Before the boss, see that both ways to lose do lose.
            Run.GoTo(number)
            WaitSeconds(3)
            for _, unit in ipairs(ArmyBrains[Army]:GetListOfUnits(categories.GATE, false)) do
                unit:Kill()
            end
            WaitSeconds(2)
            Check('losing the gate loses the run', Phase() == 'lost')
            Run.GoTo(1)
            WaitSeconds(3)
            Commander.UnitOf(Army):Kill()
            WaitSeconds(2)
            Check('losing the commander loses the run', Phase() == 'lost')
        end
    end
    LOG('Requiem test: finished with ' .. Failed .. ' failure(s)')
end)
