-- The merchant. Every player has their own stock, rolled when they arrive.

local Data = import('/mods/requiem/data/route.lua').Shop
local Goods = import('/mods/requiem/modules/sim/Goods.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

local GiftSize = 25

local function Stock(army)
    local stock = {}
    for _, part in ipairs(Data.stock) do
        for _, id in ipairs(Goods.Roll(army, part[1], part[2])) do
            table.insert(stock, { Kind = part[1], Id = id })
        end
    end
    return stock
end

--- The merchant's screen.
---@param army number
---@param others number[] the players RQ can be given to
---@param visit? { Stock: table, Restock: number } what's left of this visit
---@return table screen
function Screen(army, others, visit)
    visit = visit or { Stock = Stock(army), Restock = Data.restock }
    local money = Wallet.Of(army)
    local choices, does = {}, {}

    local function Add(choice, action)
        table.insert(choices, choice)
        table.insert(does, action)
    end

    for _, item in ipairs(visit.Stock) do
        local item = item
        local card = Goods.Card(army, item.Kind, item.Id)
        card.Price = Goods.Kinds[item.Kind].Describe(army, item.Id).price
        card.Sold = item.Sold
        card.Off = item.Sold or money < card.Price
        Add(card, function()
            if Wallet.Pay(army, card.Price) then
                item.Sold = true
                Goods.Kinds[item.Kind].Give(army, item.Id)
                Log.Info('army ' .. army .. ' bought ' .. item.Id .. ' for ' .. card.Price .. ' RQ')
            end
        end)
    end
    Add({ Button = true, Name = 'New stock: ' .. visit.Restock .. ' RQ', Off = money < visit.Restock }, function()
        if Wallet.Pay(army, visit.Restock) then
            visit.Stock = Stock(army)
            visit.Restock = visit.Restock + Data.restockMore
        end
    end)
    for _, other in ipairs(others) do
        local other = other
        if other ~= army then
            Add({ Button = true, Name = 'Give ' .. ArmyBrains[other].Nickname .. ' ' .. GiftSize .. ' RQ', Off = money < GiftSize }, function()
                Wallet.Give(army, other, GiftSize)
            end)
        end
    end
    Add({ Button = true, Name = 'Leave' }, false)

    return {
        Title = 'The merchant',
        Text = 'You have ' .. money .. ' RQ.',
        Choices = choices,
        OnPick = function(picker, choice)
            if does[choice] then
                does[choice]()
                return Screen(army, others, visit)
            end
        end,
    }
end
