-- One fight, from the moment the players have gated in until its goal is done or lost.
-- What fights there are is data: /mods/requiem/data/sectors.lua.

local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/sectors.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Goals = import('/mods/requiem/modules/sim/Goals.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Waves = import('/mods/requiem/data/opponents.lua').Waves

-- The fight being played. modules/sim/Goals.lua says what goals keep in it. Besides that: Name, Text, Act,
-- Strength (of its waves), Area, NextWave (when it comes), Bonus (its bonus goal), BonusState.
local Now

---@return table? the fight's own state
function State()
    return Now
end

--- Starts a fight. The players and their bases are in place.
---@param data table the fight, from data/sectors.lua
---@param setup { Act: number, Here: { Sector: number, Group: number }, Humans: number[], Strength: number, Area: table, Name: string?, Text: string? }
function Start(data, setup)
    Now = {
        Data = data,
        Name = setup.Name or data.name,
        Text = setup.Text or data.text,
        Act = setup.Act,
        Here = setup.Here,
        Humans = setup.Humans,
        Strength = setup.Strength,
        Area = setup.Area,
        Seconds = 0,
        NextWave = math.floor(Waves[setup.Act].first * Burdens.Of('haste', 1)),
        Units = {},
    }
    Log.Info('fight ' .. data.id .. ' starts in sector ' .. setup.Here.Sector .. ', places from ' .. (setup.Here.Group == 1 and 1 or 5) .. ', strength ' .. string.format('%.2f', setup.Strength))
    for number in ipairs(setup.Humans) do
        Enemies.Settle(number, Places.OfOpponent(setup.Here, number), Places.OfPlayer(setup.Here, number), data.base)
    end
    local start = Goals.Main[data.goal].Start
    if start then
        start(Now)
    end
    Now.Total = table.getn(Now.Units)
    if Now.Total == 0 and (data.goal == 'hunt' or data.goal == 'protect') then
        Log.Error('the goal of ' .. data.id .. ' could not be placed')
    end

    local fitting = {}
    for _, bonus in ipairs(Data.Bonuses) do
        for _, goal in ipairs(bonus.with) do
            if goal == data.goal then
                table.insert(fitting, bonus)
            end
        end
    end
    Now.Bonus = fitting[Random.Whole(table.getn(fitting))]
end

local function CheckBonus()
    if not Now.BonusState then
        Now.BonusState = Goals.Bonus[Now.Bonus.id].Check(Now, Now.Bonus) or nil
        if Now.BonusState then
            Log.Info('bonus goal ' .. Now.Bonus.id .. ' ' .. Now.BonusState)
        end
    end
end

--- Whether the bonus goal is done, now that the fight is won.
---@return boolean
function BonusDone()
    return Now.BonusState == 'done' or not Now.BonusState and Goals.Bonus[Now.Bonus.id].AtEnd == true
end

--- Every opponent sends its next wave now.
function SendWaves()
    Now.NextWave = Now.Seconds + math.floor(Waves[Now.Act].every * Burdens.Of('haste', 1))
    local flanks = Places.Flanks(Now.Here, Now.Area, table.getn(Now.Humans))
    for _, opponent in ipairs(Enemies.Active()) do
        Enemies.SendWave(opponent, Now.Act, Now.Strength, flanks)
    end
end

local function PassSecond()
    Now.Seconds = Now.Seconds + 1
    local second = Goals.Main[Now.Data.goal].Second
    if second then
        second(Now)
    end
end

--- Once a second.
---@return 'won' | 'failed' | nil
function Update()
    PassSecond()
    CheckBonus()
    local outcome = Goals.Main[Now.Data.goal].Outcome(Now)
    if outcome then
        return outcome
    end
    if Now.Seconds >= Now.NextWave then
        SendWaves()
    end
    local commanders = {}
    for _, army in ipairs(Now.Humans) do
        if Commander.IsAlive(army) then
            table.insert(commanders, Commander.UnitOf(army))
        end
    end
    local goal = Now.Data.goal
    Enemies.Update({ Commanders = commanders, Goal = (goal == 'protect' or goal == 'seize') and Goals.PlaceOf(Now) or nil })
end

--- The fight is over: takes down what marks its goal.
function Finish()
    if Now and Now.Splat then
        Now.Splat:Destroy()
        Now.Splat = nil
    end
end

--- Moves the fight's clock forward, for debugging.
function Skip(seconds)
    for _ = 1, seconds do
        PassSecond()
    end
end

--- What the interface shows.
function Describe()
    if not Now then
        return
    end
    local bonus = Goals.Bonus[Now.Bonus.id]
    local state = Now.BonusState or bonus.Text and bonus.Text(Now, Now.Bonus)
    return {
        Name = Now.Name,
        Text = Now.Text,
        Goal = Goals.Main[Now.Data.goal].Text(Now),
        Bonus = 'Bonus: ' .. Now.Bonus.text .. (state and ' (' .. state .. ')' or ''),
        BonusState = Now.BonusState,
        Place = Goals.PlaceOf(Now),
        NextWave = Goals.Clock(Now.NextWave - Now.Seconds),
        Fighting = Enemies.CountFighting(),
        Opponents = table.getn(Enemies.Active()),
    }
end
