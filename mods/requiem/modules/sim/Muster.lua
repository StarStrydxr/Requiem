-- What's asked before the first fight of a run: who goes, what an expedition takes along, and which
-- burdens are carried. Each is a screen that leads to the next (modules/sim/Screens.lua).

local Avatars = import('/mods/requiem/modules/sim/Avatars.lua')
local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Commanders = import('/mods/requiem/data/commanders.lua').Commanders
local Expedition = import('/mods/requiem/modules/sim/Expedition.lua')
local Levels = import('/mods/requiem/data/service.lua').Levels
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Record = import('/mods/requiem/modules/sim/Record.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Rewards = import('/mods/requiem/modules/sim/Rewards.lua')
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
    screen.OnPick = function(army, choice, text)
        return Then(OnPick(army, choice, text), after) or after()
    end
    return screen
end

--- Makes somebody the player's commander, with what they bring.
local function Send(army, name, icon, relic, tech)
    Commander.Introduce(army, name, icon)
    Relics.Give(army, relic)
    Tech.Give(army, tech)
    Log.Info('army ' .. army .. ' goes as ' .. name)
end

--- Who a player goes as: one of their faction's commanders, or one of their own.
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
        local here = commander.level <= level
        table.insert(choices, {
            Icon = 'commander',
            Tag = here and 'Brings a relic and a technology' or 'Service level ' .. commander.level,
            Name = commander.name,
            Text = commander.text .. '\n\n' .. Avatars.Describe(commander.relic, commander.tech),
            Off = not here,
        })
    end
    local made = table.getn(Avatars.Of(army))
    table.insert(choices, { Button = true, Name = made == 0 and 'Make your own' or 'Your avatars (' .. made .. ')' })
    local needed = Levels[level + 1]
    return {
        Title = title,
        Text = faction .. ' service level ' .. level .. (needed and ': ' .. points .. ' of ' .. needed .. ' for the next. Fights you win count towards it, in every run.' or ', the highest there is.'),
        Choices = choices,
        Take = 'Send',
        OnPick = function(picker, choice)
            local commander = Commanders[faction][choice]
            if commander then
                return Send(picker, commander.name, 'commander', commander.relic, commander.tech)
            end
            return Avatars.Screen(picker, function(avatar)
                Send(picker, avatar.Name, avatar.Icon, avatar.Relic, avatar.Tech)
            end, function() return CommanderScreen(picker, title) end)
        end,
    }
end

--- Everyone starts an act with a relic. This comes after whatever else is asked before it.
---@param army number
---@param act number
---@param before? table a screen
---@return table? screen
function WithRelic(army, act, before)
    local function Relic()
        return Rewards.Screen(army, { 'relic' }, 'Act ' .. act .. ' begins. Take one along.')
    end
    return Then(before, Relic) or Relic()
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
