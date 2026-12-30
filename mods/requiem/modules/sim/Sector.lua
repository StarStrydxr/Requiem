-- One fight, from the moment the players have gated in until its goal is done or lost.
-- What fights there are is data: /mods/requiem/data/sectors.lua.

local Airlift = import('/mods/requiem/modules/sim/Airlift.lua')
local Bonuses = import('/mods/requiem/modules/sim/Bonuses.lua')
local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Civilians = import('/mods/requiem/modules/sim/Civilians.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Data = import('/mods/requiem/data/sectors.lua')
local Enemies = import('/mods/requiem/modules/sim/Enemies.lua')
local Generals = import('/mods/requiem/modules/sim/Generals.lua')
local Goals = import('/mods/requiem/modules/sim/Goals.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Strongholds = import('/mods/requiem/modules/sim/Strongholds.lua')
local Opponents = import('/mods/requiem/data/opponents.lua')
local Reinforcements, Waves = Opponents.Reinforcements, Opponents.Waves

-- The fight being played. modules/sim/Goals.lua says what goals keep in it. Besides that: Name, Text, Act,
-- Strength (of its waves), Toughness (of what's hunted), Area, NextWave (when it comes), Help (when reinforcements come next, if they
-- do in this fight), Helped (how often they came), Bonus (its bonus goal), BonusState, Aside (what the bonus goal
-- remembers).
local Now

---@return table? the fight's own state
function State()
    return Now
end

--- The bonus goals that this fight could have.
local function BonusesHere()
    local settlement = Civilians.KindHere()
    if settlement then
        return Data.Settlements[settlement]
    end
    local fitting = {}
    for _, bonus in ipairs(Data.Bonuses) do
        local possible = Bonuses.Bonus[bonus.id].Possible
        for _, with in ipairs(bonus.with) do
            if with == Now.Data.goal and (not possible or possible(Now, bonus)) then
                table.insert(fitting, bonus)
            end
        end
    end
    return fitting
end

--- Gives the fight a bonus goal.
---@param bonus table one of data/sectors.lua's
function SetBonus(bonus)
    Now.Bonus, Now.BonusState, Now.Aside = bonus, nil, {}
    local start = Bonuses.Bonus[bonus.id].Start
    if start then
        start(Now, bonus)
    end
    Log.Info('bonus goal: ' .. bonus.id)
end

--- Starts a fight. The players and their bases are in place.
---@param data table the fight, from data/sectors.lua
---@param setup { Act: number, Here: table, Humans: number[], Strength: number, Toughness: number, Difficulty: string, Area: table, Settlements: boolean, Name: string?, Text: string? }
function Start(data, setup)
    local goal = Goals.Main[data.goal]
    Now = {
        Data = data,
        Name = setup.Name or data.name,
        Text = setup.Text or data.text,
        Act = setup.Act,
        Difficulty = setup.Difficulty,
        Here = setup.Here,
        Humans = setup.Humans,
        Strength = setup.Strength,
        Toughness = setup.Toughness,
        Area = setup.Area,
        Seconds = 0,
        Time = data.time and data.time[setup.Difficulty],
        Help = not goal.Timed and math.floor(Reinforcements.after[setup.Difficulty] * Burdens.Of('haste', 1)) or nil,
        Helped = 0,
        NextWave = math.floor(Waves[setup.Act].first * Burdens.Of('haste', 1)),
        Units = {},
        Rings = {},
    }
    Log.Info('fight ' .. data.id .. ' starts in sector ' .. setup.Here.Sector .. ', places from ' .. (setup.Here.Group == 1 and 1 or 5) .. (setup.Here.Flip and ' on the other side' or '') .. ', strength ' .. string.format('%.2f', setup.Strength))
    for number, army in ipairs(setup.Humans) do
        Enemies.Settle(number, Places.OfOpponent(setup.Here, number), Places.OfPlayer(setup.Here, number), setup)
    end
    -- Before the bases: outposts keep away from it.
    Civilians.StartFight(setup.Settlements and not goal.Far and Places.OfSettlements(setup.Here) or {}, table.getn(setup.Humans))
    Strongholds.Build(data.base, setup, data.goal ~= 'destroy' and Generals.MoreFactories or 0)
    for number, army in ipairs(setup.Humans) do
        Enemies.PutToSleep(number, Relics.SabotageOf(army), Now.NextWave)
    end
    if goal.Start then
        goal.Start(Now)
    end
    Now.Total = table.getn(Now.Units)
    if Now.Total == 0 and goal.NeedsUnits then
        Log.Error('the goal of ' .. data.id .. ' could not be placed')
    end
    local bonuses = BonusesHere()
    SetBonus(bonuses[Random.Whole(table.getn(bonuses))])
end

local function CheckBonus()
    if not Now.BonusState then
        Now.BonusState = Bonuses.Bonus[Now.Bonus.id].Check(Now, Now.Bonus) or nil
        if Now.BonusState then
            Log.Info('bonus goal ' .. Now.Bonus.id .. ' ' .. Now.BonusState)
        end
    end
end

--- Whether the bonus goal is done, now that the fight is won.
---@return boolean
function BonusDone()
    return Now.BonusState == 'done' or not Now.BonusState and Bonuses.Bonus[Now.Bonus.id].AtEnd == true
end

--- Every opponent sends its next wave now.
function SendWaves()
    Now.NextWave = Now.Seconds + math.floor(Waves[Now.Act].every * Burdens.Of('haste', 1))
    local flanks = Places.Flanks(Now.Here, Now.Area, table.getn(Now.Humans))
    local strength = Now.Strength * Goals.WavesOf(Now)
    for _, opponent in ipairs(Enemies.Active()) do
        if Now.Seconds >= opponent.Asleep then
            Enemies.SendWave(opponent, Now.Act, strength * Strongholds.StrengthOf(opponent), flanks)
        end
    end
end

--- The enemy's reinforcements come, more of them every time.
function Reinforce()
    Now.Helped = Now.Helped + 1
    if Now.Help then
        Now.Help = Now.Seconds + math.floor(Reinforcements.every * Burdens.Of('haste', 1))
    end
    local size = Reinforcements.size + Reinforcements.more * (Now.Helped - 1)
    for _, opponent in ipairs(Enemies.Active()) do
        Enemies.Reinforce(opponent, Now.Act, Now.Strength * size, Now.Area)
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
    if Now.Help and Now.Seconds >= Now.Help then
        Reinforce()
    end
    Airlift.Update()
    Strongholds.Update(Now.Seconds)
    local commanders = {}
    for _, army in ipairs(Now.Humans) do
        if Commander.IsAlive(army) then
            table.insert(commanders, Commander.UnitOf(army))
        end
    end
    Enemies.Update({ Commanders = commanders, Goal = Goals.LureOf(Now), Settlement = Civilians.Target() }, Now.Seconds)
end

--- The fight is over: takes down what marks its goal.
function Finish()
    for _, ring in ipairs(Now and Now.Rings or {}) do
        ring:Destroy()
    end
    if Now then
        Now.Rings = {}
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
    local bonus = Bonuses.Bonus[Now.Bonus.id]
    local state = Now.BonusState or bonus.Text and bonus.Text(Now, Now.Bonus)
    return {
        Name = Now.Name,
        Text = Now.Text,
        Goal = Goals.Main[Now.Data.goal].Text(Now),
        Bonus = 'Bonus: ' .. Now.Bonus.text .. (state and ' (' .. state .. ')' or ''),
        BonusState = Now.BonusState,
        Place = Goals.PlaceOf(Now),
        NextWave = Goals.Clock(Now.NextWave - Now.Seconds),
        Help = Now.Help and (Now.Helped > 0 or Now.Help - Now.Seconds <= Reinforcements.warning) and Goals.Clock(Now.Help - Now.Seconds) or nil,
        Fighting = Enemies.CountFighting(),
        Opponents = table.getn(Enemies.Active()),
    }
end
