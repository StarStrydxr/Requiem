-- Trading between two stops: technologies, relics and coins, for the same or for nothing. Relics of one faction
-- stay with it, and so does what the owner still needs for something else. One player makes an offer, the
-- other takes it or doesn't, and only then does anything change hands.
--
-- What a side of a trade is: { Kind = 'tech' | 'relic' | 'coins', Id, Coins }, or nil for nothing.

local Bots = import('/mods/requiem/modules/sim/Bots.lua')
local Goods = import('/mods/requiem/modules/sim/Goods.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Screens = import('/mods/requiem/modules/sim/Screens.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

local Owners = { tech = Tech, relic = Relics }

-- How many coins can be put into a trade at once.
local Sums = { 25, 50, 100, 200 }

-- What a workshop's work on a relic adds to what a bot thinks it's worth.
local ImprovedWorth = 1.5

-- How many cards a screen has before there's another page.
local OnPage = 8

local function Has(army, id)
    return Tech.Has(army, id) or Relics.Has(army, id)
end

--- Whether a player has a technology that's no use without this. Every technology takes any one of its needs.
local function IsNeeded(army, id)
    for _, owned in ipairs(Tech.OwnedBy(army)) do
        local uses, others = false, false
        for _, need in ipairs(Tech.Find(owned).needs or {}) do
            uses = uses or need == id
            others = others or need ~= id and Has(army, need)
        end
        if uses and not others then
            return true
        end
    end
    return false
end

local function Contains(list, value)
    for _, other in ipairs(list) do
        if other == value then
            return true
        end
    end
    return false
end

--- Whether somebody could give this to somebody else now.
---@param from number
---@param to number
---@param side table?
---@return boolean
function CanGive(from, to, side)
    if not side then
        return true
    elseif side.Kind == 'coins' then
        return Wallet.Of(from) >= side.Coins
    end
    local owner = Owners[side.Kind]
    return owner.Has(from, side.Id) and not owner.Find(side.Id).faction and not IsNeeded(from, side.Id)
        and Contains(Goods.Kinds[side.Kind].Available(to), side.Id)
end

--- Everything one player could give another.
---@return table[] sides
local function OfferedBy(from, to)
    local sides = {}
    for _, kind in ipairs({ 'tech', 'relic' }) do
        for _, id in ipairs(Owners[kind].OwnedBy(from)) do
            local side = { Kind = kind, Id = id }
            if CanGive(from, to, side) then
                table.insert(sides, side)
            end
        end
    end
    return sides
end

local function NameOf(army)
    return ArmyBrains[army].Nickname
end

--- What a side is called: with a "+" if a workshop improved it.
local function TitleOf(from, side)
    if not side then
        return 'nothing'
    elseif side.Kind == 'coins' then
        return side.Coins .. ' CC'
    end
    return Owners[side.Kind].Find(side.Id).name .. (Owners[side.Kind].IsImproved(from, side.Id) and '+' or '')
end

local function CardOf(from, side, tag)
    if side.Kind == 'coins' then
        return { Icon = 'coins', Tag = tag, Name = TitleOf(from, side), Text = 'Coalition Coins.' }
    end
    local card = Goods.Card(from, side.Kind, side.Id)
    if Owners[side.Kind].IsImproved(from, side.Id) then
        card.Name, card.Text = card.Name .. '+', Relics.Find(side.Id).better.text
    end
    card.Tag = tag or card.Tag
    return card
end

local function WorthOf(from, side)
    if not side then
        return 0
    elseif side.Kind == 'coins' then
        return side.Coins
    end
    return Owners[side.Kind].Find(side.Id).price * (Owners[side.Kind].IsImproved(from, side.Id) and ImprovedWorth or 1)
end

--- Gives one side of a trade to its new owner.
local function Hand(from, to, side)
    if not side then
        return
    elseif side.Kind == 'coins' then
        Wallet.Give(from, to, side.Coins)
        return
    end
    local owner = Owners[side.Kind]
    local improved = owner.Take(from, side.Id)
    owner.Give(to, side.Id)
    if improved then
        owner.Improve(to, side.Id)
    end
end

--- Does the whole trade, or nothing of it if something has changed since it was offered.
---@return boolean done
function Do(from, to, give, ask)
    if not CanGive(from, to, give) or not CanGive(to, from, ask) then
        return false
    end
    Log.Info('army ' .. from .. ' gives army ' .. to .. ' ' .. TitleOf(from, give) .. ' for ' .. TitleOf(to, ask))
    -- What it needs may only be there before its own side is gone, so both are looked at above.
    Hand(from, to, give)
    Hand(to, from, ask)
    return true
end

--- Shows a player something at once. What was on their screen comes back after it, as it is by then.
local function Interrupt(army, screen)
    local under = Screens.Current(army)
    local OnPick = screen.OnPick
    screen.OnPick = function(picker, choice)
        OnPick(picker, choice)
        return under and under.Again and under.Again() or under
    end
    Screens.Show(army, screen)
end

--- How an offer went, for whoever made it.
local function ResultOf(from, to, give, ask, taken, done)
    local name = NameOf(to)
    if not taken then
        return 'No deal', name .. " doesn't want to."
    elseif not done then
        return 'Too late', name .. ' would have, but one of you no longer has it.'
    elseif not ask then
        return 'A gift', name .. ' has your ' .. TitleOf(to, give) .. ' now.'
    end
    return 'You have a deal', name .. ' gave you ' .. TitleOf(from, ask) .. (give and ' for ' .. TitleOf(to, give) or '') .. '.'
end

--- What an offer says to whoever gets it.
local function TextOf(from, to, give, ask)
    if not ask then
        return 'You get ' .. TitleOf(from, give) .. ". It's a gift."
    elseif not give then
        return NameOf(from) .. ' asks for ' .. TitleOf(to, ask) .. ', for nothing.'
    end
    return 'You get ' .. TitleOf(from, give) .. ', and give ' .. TitleOf(to, ask) .. '.'
end

--- Puts an offer to somebody. A bot takes every one that isn't to its loss.
local function Propose(from, to, give, ask)
    local function Answer(taken)
        local done = taken and Do(from, to, give, ask)
        local title, text = ResultOf(from, to, give, ask, taken, done)
        Interrupt(from, { Title = title, Text = text, Choices = { { Button = true, Name = 'Very well' } }, OnPick = function() end })
    end
    if Bots.IsBot(ArmyBrains[to]) then
        return Answer(WorthOf(from, give) >= WorthOf(to, ask))
    end
    local choices = {}
    if give then
        table.insert(choices, CardOf(from, give, 'You get'))
    end
    if ask then
        table.insert(choices, CardOf(to, ask, 'You give'))
    end
    table.insert(choices, { Button = true, Name = 'Agree' })
    table.insert(choices, { Button = true, Name = 'No, thank you' })
    Interrupt(to, {
        Title = NameOf(from) .. ' offers you a trade',
        Text = TextOf(from, to, give, ask),
        Choices = choices,
        Take = 'Agree',
        OnPick = function(picker, choice)
            Answer(choice < table.getn(choices))
        end,
    })
end

--- One side of an offer: things to choose from, sums of coins, or nothing.
---@param from number whose things they are
---@param to number who'd get them
---@param title string
---@param text string
---@param nothing string
---@param pick fun(side: table?): table?
---@param back fun(): table
---@param page? number
local function SideScreen(from, to, title, text, nothing, pick, back, page)
    local choices, does = {}, {}
    local offered = OfferedBy(from, to)
    local pages = math.max(1, math.ceil(table.getn(offered) / OnPage))
    page = math.min(page or 1, pages)
    for number = (page - 1) * OnPage + 1, math.min(page * OnPage, table.getn(offered)) do
        local side = offered[number]
        table.insert(choices, CardOf(from, side))
        table.insert(does, function() return pick(side) end)
    end
    local function Again(number)
        return SideScreen(from, to, title, text, nothing, pick, back, number or page)
    end
    if pages > 1 then
        table.insert(choices, { Button = true, Name = 'More (' .. page .. ' of ' .. pages .. ')' })
        table.insert(does, function() return Again(math.mod(page, pages) + 1) end)
    end
    for _, sum in ipairs(Sums) do
        local side = { Kind = 'coins', Coins = sum }
        table.insert(choices, { Button = true, Name = sum .. ' CC', Off = not CanGive(from, to, side) })
        table.insert(does, function() return pick(side) end)
    end
    table.insert(choices, { Button = true, Name = nothing })
    table.insert(does, function() return pick(nil) end)
    table.insert(choices, { Button = true, Name = 'Back' })
    table.insert(does, back)
    return {
        Title = title,
        Text = text,
        Choices = choices,
        Take = 'This',
        Again = Again,
        OnPick = function(picker, choice)
            return does[choice]()
        end,
    }
end

--- A trade with one of the others, from what the player gives to what they want for it.
---@param back fun(news: string?): table
local function WithScreen(army, other, back)
    local name = NameOf(other)
    return SideScreen(army, other, 'What do you give ' .. name .. '?', "Only what they can use is here, and nothing that's only for one faction.", 'Nothing', function(give)
        return SideScreen(other, army, 'What do you want for it?', 'You give ' .. TitleOf(army, give) .. '.', "Nothing: it's a gift", function(ask)
            if not give and not ask then
                return back()
            end
            Propose(army, other, give, ask)
            -- A bot has answered by now, and its answer comes first.
            local answer = Screens.Current(army)
            if answer then
                answer.OnPick = function() return back() end
            end
            return answer or back('Your offer is on the screen of ' .. name .. '. ')
        end, function() return WithScreen(army, other, back) end)
    end, back)
end

--- Who to trade with.
---@param army number
---@param others number[] everyone who's playing
---@param back fun(): table the screen it was opened from
---@param news? string what has just happened
---@return table screen
function Screen(army, others, back, news)
    local function Again(news)
        return Screen(army, others, back, news)
    end
    local choices, partners = {}, {}
    for _, other in ipairs(others) do
        if other ~= army then
            local names = {}
            for _, side in ipairs(OfferedBy(other, army)) do
                table.insert(names, TitleOf(other, side))
            end
            table.insert(choices, {
                Icon = 'trade', Tag = Bots.IsBot(ArmyBrains[other]) and 'A bot' or 'A player', Name = NameOf(other),
                Text = 'Has ' .. Wallet.Of(other) .. ' CC' .. (names[1] and ', and for you: ' .. table.concat(names, ', ') or ', and nothing else that you can use') .. '.',
            })
            table.insert(partners, other)
        end
    end
    table.insert(choices, { Button = true, Name = 'Back' })
    return {
        Title = 'Trade with whom?',
        Text = (news or '') .. 'Technologies, relics and coins. Nothing changes hands until they agree.',
        Choices = choices,
        Take = 'Trade',
        Again = Again,
        OnPick = function(picker, choice)
            if partners[choice] then
                return WithScreen(army, partners[choice], Again)
            end
            return back()
        end,
    }
end
