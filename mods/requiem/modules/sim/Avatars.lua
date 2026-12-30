-- Avatars: the commanders a player has made. They're kept in the player's record (modules/sim/Record.lua),
-- which checks them with `Clean`. What they can be made of is data: /mods/requiem/data/commanders.lua.
--
-- An avatar is { Name, Icon, Relic, Tech }: what players see, and two ids.

local Data = import('/mods/requiem/data/commanders.lua').Avatars
local Goods = import('/mods/requiem/modules/sim/Goods.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

local function Contains(list, value)
    for _, other in ipairs(list) do
        if other == value then
            return true
        end
    end
    return false
end

--- A name as a player may have typed it, made fit to show: no control characters, no more letters than
--- there's room for, and no spaces around it.
---@param text any
---@return string? name nil if nothing is left of it
function CleanName(text)
    if type(text) ~= 'string' then
        return
    end
    -- "<" would start one of the game's own texts.
    text = string.gsub(text, '[%c<>]', '')
    text = string.gsub(text, '^ +', '')
    -- A letter can be several bytes, of which the first says so. Those after it are 128 to 191.
    local letters, last = 0, 0
    for i = 1, string.len(text) do
        local byte = string.byte(text, i)
        if byte < 128 or byte > 191 then
            letters = letters + 1
            if letters > Data.letters then
                break
            end
        end
        last = i
    end
    text = string.gsub(string.sub(text, 1, last), ' +$', '')
    return text ~= '' and text or nil
end

---@param icon any
---@return string? icon if it's one that a commander can have
function CleanIcon(icon)
    for _, emblem in ipairs(Data.emblems) do
        if emblem.icon == icon then
            return icon
        end
    end
end

--- The avatars in a player's profile that make sense.
---@param saved any
---@return table[]
function Clean(saved)
    local avatars = {}
    for _, avatar in ipairs(type(saved) == 'table' and saved or {}) do
        if type(avatar) == 'table' and table.getn(avatars) < Data.most then
            local name, icon = CleanName(avatar.Name), CleanIcon(avatar.Icon)
            if name and icon and Contains(Data.relics, avatar.Relic) and Contains(Data.techs, avatar.Tech) then
                table.insert(avatars, { Name = name, Icon = icon, Relic = avatar.Relic, Tech = avatar.Tech })
            end
        end
    end
    return avatars
end

--- What a card says about a relic and a technology.
---@return string
function Describe(relic, tech)
    relic, tech = Relics.Find(relic), Tech.Find(tech)
    return relic.name .. ': ' .. relic.text .. '\n\n' .. tech.name .. ': ' .. tech.text
end

local function Card(avatar, tag)
    return { Icon = avatar.Icon, Tag = tag, Name = avatar.Name, Text = Describe(avatar.Relic, avatar.Tech) }
end

-- That file imports this one, so it can't be asked for any earlier.
local function Record()
    return import('/mods/requiem/modules/sim/Record.lua')
end

---@return table[]
function Of(army)
    return Record().Of(army).Avatars
end

--- One of a list of relics or technologies, with a way back.
---@param kind string 'relic' or 'tech'
---@param ids string[]
---@param find fun(id: string): table
---@param chosen string? the one it is now
local function BasicScreen(title, kind, ids, find, chosen, pick, back)
    local choices = {}
    for _, id in ipairs(ids) do
        local thing = find(id)
        table.insert(choices, { Icon = Goods.IconOf(kind, id), Name = thing.name, Text = thing.text, Chosen = id == chosen })
    end
    table.insert(choices, { Button = true, Name = 'Back' })
    return {
        Title = title,
        Text = 'Better ones are out there. This is what your avatar has from the start.',
        Choices = choices,
        OnPick = function(army, choice)
            if ids[choice] then
                return pick(ids[choice])
            end
            return back()
        end,
    }
end

--- Makes an avatar, or changes one: a name and an emblem, a relic, and a technology.
---@param army number
---@param draft table what's chosen so far
---@param number number? which avatar it replaces
---@param back fun(): table the screen it was opened from
---@return table screen
local function MakeScreen(army, draft, number, back)
    local choices = {}
    for _, emblem in ipairs(Data.emblems) do
        table.insert(choices, { Icon = emblem.icon, Name = emblem.name, Text = '', Chosen = emblem.icon == draft.Icon })
    end
    local emblems = table.getn(choices)
    if number then
        table.insert(choices, { Button = true, Name = 'Delete this avatar' })
    end
    table.insert(choices, { Button = true, Name = 'Back' })

    local function Here()
        return MakeScreen(army, draft, number, back)
    end
    local function Keep(tech)
        draft.Tech = tech
        Record().Change(army, function(record)
            if number then
                record.Avatars[number] = draft
            else
                table.insert(record.Avatars, draft)
            end
        end)
        Log.Info('army ' .. army .. ' made the avatar ' .. draft.Name .. ', with ' .. draft.Relic .. ' and ' .. draft.Tech)
        return back()
    end
    local function ChooseRelic()
        return BasicScreen('One basic relic', 'relic', Data.relics, Relics.Find, draft.Relic, function(relic)
            draft.Relic = relic
            return BasicScreen('One basic technology', 'tech', Data.techs, Tech.Find, draft.Tech, Keep, ChooseRelic)
        end, Here)
    end
    return {
        Title = number and 'Change ' .. draft.Name or 'Make an avatar',
        Text = 'Name your commander, then pick an emblem.',
        Input = { Text = draft.Name or ArmyBrains[army].Nickname, Most = Data.letters },
        Choices = choices,
        Take = 'Choose',
        OnPick = function(picker, choice, text)
            draft.Name = CleanName(text) or draft.Name or CleanName(ArmyBrains[army].Nickname) or 'Avatar'
            if choice <= emblems then
                draft.Icon = Data.emblems[choice].icon
                return ChooseRelic()
            elseif number and choice == emblems + 1 then
                Record().Change(army, function(record) table.remove(record.Avatars, number) end)
                Log.Info('army ' .. army .. ' deleted an avatar')
            end
            return back()
        end,
    }
end

--- Which avatar to change.
local function ChangeScreen(army, back)
    local choices = {}
    for _, avatar in ipairs(Of(army)) do
        table.insert(choices, Card(avatar))
    end
    table.insert(choices, { Button = true, Name = 'Back' })
    return {
        Title = 'Change which one?',
        Text = 'Its name, its emblem, and what it starts with.',
        Choices = choices,
        Take = 'Change',
        OnPick = function(picker, choice)
            local avatar = Of(army)[choice]
            if avatar then
                -- A copy, so that going back changes nothing.
                return MakeScreen(army, { Name = avatar.Name, Icon = avatar.Icon, Relic = avatar.Relic, Tech = avatar.Tech }, choice, back)
            end
            return back()
        end,
    }
end

--- A player's avatars, to send one of them or make another.
---@param army number
---@param send fun(avatar: table): table? what happens when one is chosen
---@param back fun(): table
---@return table screen
function Screen(army, send, back)
    local function Here()
        return Screen(army, send, back)
    end
    local avatars = Of(army)
    local count = table.getn(avatars)
    local choices, does = {}, {}
    for _, avatar in ipairs(avatars) do
        local avatar = avatar
        table.insert(choices, Card(avatar, 'Your avatar'))
        table.insert(does, function() return send(avatar) end)
    end
    table.insert(choices, { Button = true, Name = 'Make an avatar', Off = count >= Data.most })
    table.insert(does, function() return MakeScreen(army, {}, nil, Here) end)
    if count > 0 then
        table.insert(choices, { Button = true, Name = 'Change an avatar' })
        table.insert(does, function() return ChangeScreen(army, Here) end)
    end
    table.insert(choices, { Button = true, Name = 'Back' })
    table.insert(does, back)
    return {
        Title = 'Your avatars',
        Text = count == 0 and 'Commanders of your own, for any faction. You have none yet.'
            or 'Commanders of your own, for any faction. You have ' .. count .. ' of ' .. Data.most .. '.',
        Choices = choices,
        Take = 'Send',
        OnPick = function(picker, choice)
            return does[choice]()
        end,
    }
end
