-- What it costs a player to lose their commander while a teammate's lives. How much is data: `Deaths`
-- in /mods/requiem/data/route.lua.

local Costs = import('/mods/requiem/data/route.lua').Deaths
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

--- Takes what a death costs, and tells the player.
---@param army number
---@param difficulty 'easy' | 'normal' | 'hard'
---@param title string
---@return table screen
function Screen(army, difficulty, title)
    local cost = Costs[difficulty]
    local lines = { "You miss this sector's rewards." }
    local coins = math.floor(Wallet.Of(army) * cost.coins)
    if coins > 0 then
        Wallet.Pay(army, coins)
        table.insert(lines, 'You lose ' .. coins .. ' Coalition Coins.')
    end
    for _ = 1, cost.relics do
        local id = Relics.TakeNewest(army)
        if id then
            table.insert(lines, 'You lose a relic: ' .. Relics.Find(id).name .. '.')
        end
    end
    table.insert(lines, 'A new commander arrives with you at the next gate.')
    Log.Info('army ' .. army .. ' lost its commander: ' .. table.concat(lines, ' '))
    return {
        Title = title,
        Text = table.concat(lines, '\n'),
        Choices = { { Button = true, Name = 'Continue' } },
        OnPick = function() end,
    }
end
