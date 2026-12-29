-- The campaign: what the player reads and hears, what they've decided, and how it changes what follows.
-- The story is data: /mods/requiem/data/campaign.lua.

local Data = import('/mods/requiem/data/campaign.lua')
local Enemies = import('/mods/requiem/data/enemies.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

-- How long a line stays: this long, and longer for more letters.
local LeastSeconds, LettersInSecond = 4, 15

-- The flags that are set: name -> true.
local Flags = {}

-- The lines still to be said, in order, the one being said, and for how much longer.
local Waiting = {}
local Line, Left

-- Counts them, so that the interface knows a new one.
local Number = 0

-- The place whose fight is being played, and which of its lines were said.
local Place
local Said = {}

---@param flags any a list, which can come from a player's profile
---@return boolean fine
function StartRun(flags)
    Flags, Waiting, Line, Place, Said, Number = {}, {}, nil, nil, {}, 0
    if type(flags) ~= 'table' then
        return false
    end
    for _, flag in ipairs(flags) do
        if type(flag) ~= 'string' then
            return false
        end
        Flags[flag] = true
    end
    return true
end

---@return string[] flags sorted, because this goes into a saved run
function Pack()
    local flags = {}
    for flag in pairs(Flags) do
        table.insert(flags, flag)
    end
    table.sort(flags)
    return flags
end

function Set(flag)
    Flags[flag] = true
    Log.Info('from now on: ' .. flag)
end

--- A value of the data, which can depend on a flag.
---@param value any
---@return any
function Settle(value)
    if type(value) == 'table' and value.flag then
        if Flags[value.flag] then
            return value.yes
        end
        return value.no
    end
    return value
end

local function Applies(thing)
    return (not thing.with or Flags[thing.with]) and not (thing.without and Flags[thing.without])
end

---@return number
function CountChapters()
    return table.getn(Data.Chapters)
end

--- Gives a player what they'd have if they had played the chapters before this one.
function GiveKit(army, act)
    local kit = Data.Chapters[act].kit
    for _, owner in ipairs({ { Tech, kit.tech }, { Relics, kit.relic }, { Modules, kit.module } }) do
        for _, id in ipairs(owner[2]) do
            owner[1].Give(army, id)
        end
    end
    Wallet.Set(army, kit.coins)
end

--- What's read before a chapter.
---@return table screen
function BriefingScreen(act)
    local chapter = Data.Chapters[act]
    return {
        Title = 'Chapter ' .. act .. ': ' .. chapter.name,
        Text = chapter.text,
        Choices = { { Button = true, Name = 'Go through the gate' } },
        OnPick = function() end,
    }
end

local function ReadScreen(title, text, button, done)
    return {
        Title = title,
        Text = text,
        Choices = { { Button = true, Name = button } },
        OnPick = function() done(title) end,
    }
end

--- What's read after a chapter, and after the last one, what the player does.
---@param done fun(ending: string)
---@return table screen
function AfterScreen(act, done)
    local after = Data.Chapters[act].after
    if after then
        return ReadScreen(after[1], after[2], 'Continue', done)
    end
    local choices, endings = {}, {}
    for _, ending in ipairs(Data.Last.endings) do
        if Applies(ending) then
            table.insert(choices, { Icon = 'event', Name = ending.label, Text = ending.text })
            table.insert(endings, ending)
        end
    end
    return {
        Title = Data.Last.title,
        Text = Data.Last.text,
        Choices = choices,
        Take = 'Choose',
        OnPick = function(picker, choice)
            local ending = endings[choice]
            Log.Info('the campaign ends: ' .. ending.title)
            return ReadScreen(ending.title, Settle(ending.result), 'The end', done)
        end,
    }
end

--- The commander died. In a story, that isn't the end of it.
---@param again fun()
---@param leave fun()
---@return table screen
function RetryScreen(again, leave)
    return {
        Title = 'Your commander is lost',
        Text = "You can fight this one again as you were when you arrived. If you leave, Continue in the lobby's options takes you back to the last choice of route.",
        Choices = { { Button = true, Name = 'Try again' }, { Button = true, Name = 'Leave' } },
        OnPick = function(picker, choice)
            (choice == 1 and again or leave)()
        end,
    }
end

--- Sorrel's faction, which is never the player's: the next of FAF's four after it.
---@return number
local function RivalOf(army)
    return math.mod(ArmyBrains[army]:GetFactionIndex(), 4) + 1
end

--- Who a player fights in a place of the campaign, as a name in data/enemies.lua.
---@param army number
---@param place table
---@return string
function EnemyOf(army, place)
    local enemy = Settle(place.enemy)
    return enemy == 'rival' and Enemies.Factions[RivalOf(army)] or enemy
end

--- What Sorrel lends a player in a place of the campaign.
---@return string? unitId
---@return number? count
function HelpOf(army, place)
    local brings = Settle(place.brings)
    if brings then
        return Enemies.Units[brings[1]][RivalOf(army)], brings[2]
    end
end

local function Say(line)
    table.insert(Waiting, line)
end

--- Says every line there is for a moment that hasn't been said yet.
local function SayAll(isNow)
    for number, line in ipairs(Place and Place.says or {}) do
        if not Said[number] and Applies(line) and isNow(line) then
            Said[number] = true
            Say(line)
        end
    end
end

--- A fight of the campaign begins.
---@param place table
function StartFight(place)
    Place, Said, Waiting, Line = place, {}, {}, nil
end

--- What's heard at this second of the fight.
---@param seconds number since it began
---@param health number? the share that the targets have left, if there are any
function DuringFight(seconds, health)
    SayAll(function(line) return line.at and line.at <= seconds end)
    if health and health <= 0.5 then
        SayAll(function(line) return line.half end)
    end
end

--- What's heard once it's won, at once. Whatever was still waiting to be said is too late.
function AfterFight()
    Waiting = {}
    SayAll(function(line) return line.won end)
    if Waiting[1] then
        Line = nil
    end
end

--- Once a second: on to the next line, when this one has been up for long enough.
function Update()
    if Line then
        Left = Left - 1
        if Left <= 0 then
            Line = nil
        end
    end
    if not Line and Waiting[1] then
        Line = table.remove(Waiting, 1)
        Left = LeastSeconds + math.ceil(string.len(Line[2]) / LettersInSecond)
        Number = Number + 1
        Log.Info(Line[1] .. ': ' .. Line[2])
    end
end

--- For the interface: what's being said, if anything is.
---@return { Number: number, Who: string, Text: string }?
function Describe()
    return Line and { Number = Number, Who = Line[1], Text = Line[2] }
end
