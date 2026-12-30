-- Where Coalition Coins are spent: at the merchant, and on supplies on the way to every stop. Every
-- player has their own stock. How much there is of what is data: `Shop` in /mods/requiem/data/route.lua.

local Data = import('/mods/requiem/data/route.lua').Shop
local Goods = import('/mods/requiem/modules/sim/Goods.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

local GiftSize = 25

local function Stock(army, parts)
    local stock = {}
    for _, part in ipairs(parts) do
        for _, id in ipairs(Goods.Roll(army, part[1], part[2])) do
            table.insert(stock, { Kind = part[1], Id = id })
        end
    end
    return stock
end

--- What somebody finds on offer.
---@param army number
---@param what 'stock' | 'supplies' which part of the data
---@return { Stock: table, Restock: number }
function NewVisit(army, what)
    return { Stock = Stock(army, Data[what]), Restock = Data.restock }
end

--- A screen of things to buy, with buttons under them. It comes back after every pick, until one of the
--- buttons leads somewhere else.
---@param army number
---@param title string
---@param visit table from `NewVisit`
---@param again fun(): table this screen once more
---@param buttons { Name: string, Off: boolean?, Do: fun() }[]
---@param leave { Name: string, Do: fun(): table? }
local function Offer(army, title, visit, again, buttons, leave)
    local money = Wallet.Of(army)
    local choices, does = {}, {}
    for _, item in ipairs(visit.Stock) do
        local item = item
        local card = Goods.Card(army, item.Kind, item.Id)
        card.Price = Goods.PriceOf(army, item.Kind, item.Id)
        card.Sold = item.Sold
        card.Off = item.Sold or money < card.Price
        table.insert(choices, card)
        table.insert(does, function()
            if Wallet.Pay(army, card.Price) then
                item.Sold = true
                Goods.Kinds[item.Kind].Give(army, item.Id)
                Log.Info('army ' .. army .. ' bought ' .. item.Id .. ' for ' .. card.Price .. ' CC')
            end
        end)
    end
    for _, button in ipairs(buttons) do
        table.insert(choices, { Button = true, Name = button.Name, Off = button.Off })
        table.insert(does, button.Do)
    end
    table.insert(choices, { Button = true, Name = leave.Name })
    return {
        Title = title,
        Text = 'You have ' .. money .. ' Coalition Coins.' .. (table.getn(visit.Stock) == 0 and ' There is nothing here that you do not own.' or ''),
        Choices = choices,
        Again = again,
        OnPick = function(picker, choice)
            if does[choice] then
                does[choice]()
                return again()
            end
            return leave.Do()
        end,
    }
end

--- The merchant's screen.
---@param army number
---@param title string
---@param others number[] the players that coins can be given to
---@param visit? table what's left of this visit
---@return table screen
function Screen(army, title, others, visit)
    visit = visit or NewVisit(army, 'stock')
    local money = Wallet.Of(army)
    local buttons = {
        {
            Name = 'New stock: ' .. visit.Restock .. ' CC',
            Off = money < visit.Restock,
            Do = function()
                if Wallet.Pay(army, visit.Restock) then
                    visit.Stock = Stock(army, Data.stock)
                    visit.Restock = visit.Restock + Data.restockMore
                end
            end,
        },
    }
    for _, other in ipairs(others) do
        local other = other
        if other ~= army then
            table.insert(buttons, {
                Name = 'Give ' .. ArmyBrains[other].Nickname .. ' ' .. GiftSize .. ' CC',
                Off = money < GiftSize,
                Do = function() Wallet.Give(army, other, GiftSize) end,
            })
        end
    end
    return Offer(army, title, visit, function() return Screen(army, title, others, visit) end, buttons, { Name = 'Leave', Do = function() end })
end

--- What can be bought between two stops.
---@param army number
---@param title string
---@param visit table from `NewVisit`, the same one until the next stop
---@param back fun(): table the screen it was opened from
---@return table screen
function Supplies(army, title, visit, back)
    return Offer(army, title, visit, function() return Supplies(army, title, visit, back) end, {}, { Name = 'Back to the route', Do = back })
end
