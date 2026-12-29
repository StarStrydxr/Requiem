-- Expedition: what one player takes from their vault into a run, and what they bring home.
--
-- What's taken leaves the vault, and is lost with the run. After every act the player goes home or goes
-- on. At home they keep a few of the things they have by then. Numbers: /mods/requiem/data/expedition.lua.

local Data = import('/mods/requiem/data/expedition.lua')
local Goods = import('/mods/requiem/modules/sim/Goods.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Record = import('/mods/requiem/modules/sim/Record.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

local Owners = { { 'tech', Tech }, { 'relic', Relics }, { 'module', Modules } }

local CardsOnPage = 8

-- What the things taken along are worth, in CC. The enemy is stronger for it.
local Load = 0

---@param load? number
function StartRun(load)
    Load = load or 0
end

---@return number
function LoadNow()
    return Load
end

---@param load number
---@return number
local function StrengthFor(load)
    return 1 + Data.Strength * load / 100
end

--- What the enemy's strength is multiplied by.
---@return number
function Strength()
    return StrengthFor(Load)
end

local function PriceOf(item)
    for _, owner in ipairs(Owners) do
        if owner[1] == item.Kind then
            return owner[2].Find(item.Id).price
        end
    end
end

local function Contains(ids, id)
    for _, other in ipairs(ids) do
        if other == id then
            return true
        end
    end
    return false
end

--- Choosing any number of things, a page of cards at a time. A pick puts one in or takes it out again.
---@param army number
---@param items { Kind: string, Id: string, In: boolean? }[] `In` is changed here
---@param page number
---@param asks { Title: string, Text: fun(): string, Fits: fun(item: table): boolean, Foot: fun(item: table): string, Done: fun(): string, OnDone: fun(): table? }
---@return table screen
local function Picker(army, items, page, asks)
    local pages = math.max(1, math.ceil(table.getn(items) / CardsOnPage))
    local choices, does = {}, {}
    for number, item in ipairs(items) do
        local item = item
        if math.ceil(number / CardsOnPage) == page then
            local card = Goods.Card(army, item.Kind, item.Id)
            card.Chosen = item.In
            card.Off = not item.In and not asks.Fits(item)
            card.Foot = asks.Foot(item)
            table.insert(choices, card)
            table.insert(does, function() item.In = not item.In or nil end)
        end
    end
    if pages > 1 then
        table.insert(choices, { Button = true, Name = 'Page ' .. page .. ' of ' .. pages })
        table.insert(does, function() page = math.mod(page, pages) + 1 end)
    end
    table.insert(choices, { Button = true, Name = asks.Done() })
    return {
        Title = asks.Title,
        Text = asks.Text(),
        Choices = choices,
        OnPick = function(picker, choice)
            if does[choice] then
                does[choice]()
                return Picker(army, items, page, asks)
            end
            return asks.OnDone()
        end,
    }
end

--- How much a player can take along.
---@return number
function HoldOf(army)
    return Data.Hold.first + Data.Hold.perAct * Record.Of(army).Depth
end

--- What's taken along: chosen from the vault, up to what the hold can take.
---@param army number
---@return table screen
function HoldScreen(army)
    -- One that never came home and wasn't lost either was left behind: a crash, or somebody quit.
    Record.Change(army, function(record)
        for _, owner in ipairs(Owners) do
            for _, id in ipairs(record.Out[owner[1]]) do
                if not Contains(record.Vault[owner[1]], id) then
                    table.insert(record.Vault[owner[1]], id)
                end
            end
            record.Out[owner[1]] = {}
        end
    end)
    local items = {}
    for _, owner in ipairs(Owners) do
        for _, id in ipairs(Record.Of(army).Vault[owner[1]]) do
            -- Whoever goes may have brought one like it, or can't use it.
            if not owner[2].Has(army, id) and (owner[1] ~= 'relic' or Relics.Suits(army, id)) then
                table.insert(items, { Kind = owner[1], Id = id })
            end
        end
    end
    local hold = HoldOf(army)
    local function Used()
        local used = 0
        for _, item in ipairs(items) do
            used = used + (item.In and PriceOf(item) or 0)
        end
        return used
    end
    return Picker(army, items, 1, {
        Title = 'Your vault',
        Text = function()
            return 'Take what the hold can carry: ' .. Used() .. ' of ' .. hold .. '. What you take is lost if you are.'
                .. (Used() > 0 and ' The enemy is ' .. math.floor(100 * StrengthFor(Used()) - 100 + 0.5) .. '% stronger for it.' or '')
        end,
        Fits = function(item) return Used() + PriceOf(item) <= hold end,
        Foot = function(item) return (item.In and 'Taken: ' or 'Take: ') .. PriceOf(item) end,
        Done = function() return Used() == 0 and 'Go with nothing' or 'Go' end,
        OnDone = function()
            Load = Used()
            local taken = {}
            for _, item in ipairs(items) do
                if item.In then
                    table.insert(taken, item)
                    Goods.Kinds[item.Kind].Give(army, item.Id)
                end
            end
            Record.Change(army, function(record)
                for _, item in ipairs(taken) do
                    local kept = {}
                    for _, id in ipairs(record.Vault[item.Kind]) do
                        if id ~= item.Id then
                            table.insert(kept, id)
                        end
                    end
                    record.Vault[item.Kind] = kept
                    table.insert(record.Out[item.Kind], item.Id)
                end
            end)
            Log.Info('army ' .. army .. ' leaves with ' .. table.getn(taken) .. ' things from the vault, worth ' .. Load)
        end,
    })
end

--- Unpacking at home: what the player has and the vault doesn't, up to a number of things.
---@param army number
---@param most number
---@param title string
---@param text string
---@param done fun(kept: number) what happens then
---@return table screen
local function UnpackScreen(army, most, title, text, done)
    local items = {}
    for _, owner in ipairs(Owners) do
        for _, id in ipairs(owner[2].OwnedBy(army)) do
            if not Contains(Record.Of(army).Vault[owner[1]], id) then
                table.insert(items, { Kind = owner[1], Id = id })
            end
        end
    end
    local function Count()
        local count = 0
        for _, item in ipairs(items) do
            count = count + (item.In and 1 or 0)
        end
        return count
    end
    return Picker(army, items, 1, {
        Title = title,
        Text = function()
            return text .. (table.getn(items) == 0 and ' There is nothing that your vault does not have.' or ' ' .. Count() .. ' of ' .. most .. ' chosen.')
        end,
        Fits = function() return Count() < most end,
        Foot = function(item) return item.In and 'Kept' or Count() < most and 'Keep' or '' end,
        Done = function() return 'Done' end,
        OnDone = function()
            Record.Change(army, function(record)
                for _, item in ipairs(items) do
                    if item.In then
                        table.insert(record.Vault[item.Kind], item.Id)
                    end
                end
                for _, owner in ipairs(Owners) do
                    record.Out[owner[1]] = {}
                end
            end)
            Log.Info('army ' .. army .. ' kept ' .. Count() .. ' things')
            done(Count())
        end,
    })
end

---@param acts number how many are beaten
---@return number
function BringsHome(acts)
    return Data.Home.first + acts
end

--- The player comes home.
---@param acts number how many are beaten
---@param done fun(kept: number)
---@return table screen
function HomeScreen(army, acts, done)
    Record.Change(army, function(record) record.Depth = math.max(record.Depth, acts) end)
    return UnpackScreen(army, BringsHome(acts), 'Home', 'What do you keep in your vault? The rest is sold for the fuel.', done)
end

--- The commander died, and the run with it.
---@param done fun(kept: number)
---@return table screen
function WreckScreen(army, done)
    return UnpackScreen(army, Data.Home.lost, 'The expedition is lost', 'A beacon can be sent home with one thing.', done)
end

--- After an act that isn't the last: home, or on.
---@param act number which one it was
---@param acts number how many are beaten
---@param home fun(): table? what happens when the player goes home, and the next screen
---@param on fun(): table? the same for going on
---@return table screen
function CrossroadsScreen(act, acts, home, on)
    local function Things(count)
        return count .. (count == 1 and ' thing' or ' things')
    end
    return {
        Title = 'Home, or further?',
        Text = 'Act ' .. act .. ' is behind you.',
        Choices = {
            { Icon = 'home', Name = 'Go home', Text = 'The expedition ends here. Keep ' .. Things(BringsHome(acts)) .. ' of what you have.' },
            {
                Icon = 'fight', Name = 'Go on',
                Text = 'Act ' .. act + 1 .. ' next. Beat it and you can keep ' .. Things(BringsHome(acts + 1)) .. '. Lose, and only ' .. Things(Data.Home.lost) .. ' can be saved.',
            },
        },
        Take = 'Choose',
        OnPick = function(picker, choice)
            return (choice == 1 and home or on)()
        end,
    }
end
