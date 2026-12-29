-- What's asked before the first fight of a run: who goes, what an expedition takes along, and which
-- burdens are carried. Each is a screen that leads to the next (modules/sim/Screens.lua).

local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Commanders = import('/mods/requiem/data/commanders.lua').Commanders
local Expedition = import('/mods/requiem/modules/sim/Expedition.lua')
local Levels = import('/mods/requiem/data/service.lua').Levels
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Record = import('/mods/requiem/modules/sim/Record.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

--- The first of these steps that has something to ask. Each is told how to go on to the rest.
---@param steps fun(after: fun(): table?): table?[]
---@return table? screen
local function FirstOf(steps, number)
    local step = steps[number]
    if step then
        local function After()
            return FirstOf(steps, number + 1)
        end
        return step(After) or After()
    end
end

--- Adds what comes after a screen to it: its own `OnPick` decides when it's done, by returning nothing.
local function Then(screen, after)
    if not screen then
        return
    end
    local OnPick = screen.OnPick
    screen.OnPick = function(army, choice)
        return Then(OnPick(army, choice), after) or after()
    end
    return screen
end

--- Who a player goes as.
---@param army number
---@param title string
---@return table? screen nil for a faction that has nobody to choose from
function CommanderScreen(army, title)
    local faction = Record.FactionOf(army)
    if not faction then
        return
    end
    local level, points = Record.LevelOf(army)
    local choices = {}
    for _, commander in ipairs(Commanders[faction]) do
        local relic, tech = Relics.Find(commander.relic), Tech.Find(commander.tech)
        local here = commander.level <= level
        table.insert(choices, {
            Icon = 'commander',
            Tag = here and 'Brings a relic and a technology' or 'Service level ' .. commander.level,
            Name = commander.name,
            Text = commander.text .. '\n\n' .. relic.name .. ': ' .. relic.text .. '\n\n' .. tech.name .. ': ' .. tech.text,
            Off = not here,
        })
    end
    local needed = Levels[level + 1]
    return {
        Title = title,
        Text = faction .. ' service level ' .. level .. (needed and ': ' .. points .. ' of ' .. needed .. ' for the next. Fights you win count towards it, in every run.' or ', the highest there is.'),
        Choices = choices,
        Take = 'Send',
        OnPick = function(picker, choice)
            local commander = Commanders[faction][choice]
            Relics.Give(picker, commander.relic)
            Tech.Give(picker, commander.tech)
            Log.Info('army ' .. picker .. ' goes as ' .. commander.name)
        end,
    }
end

--- Everything a player is asked before a new run.
---@param army number
---@param title string how the player's faction asks who goes
---@param setup { Expedition: boolean, First: boolean, Hard: boolean }
---@return table? screen
function Screen(army, title, setup)
    return FirstOf({
        function(after) return Then(CommanderScreen(army, title), after) end,
        function(after) return setup.Expedition and Then(Expedition.HoldScreen(army), after) end,
        function(after)
            local most = Record.Of(army).Weight
            return setup.First and setup.Hard and most > 0 and Then(Burdens.Screen(army, most), after)
        end,
    }, 1)
end
