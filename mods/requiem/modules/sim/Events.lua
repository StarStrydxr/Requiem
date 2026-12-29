-- Events on the route. What they are is data: /mods/requiem/data/events.lua.

local Data = import('/mods/requiem/data/events.lua')
local Goods = import('/mods/requiem/modules/sim/Goods.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Story = import('/mods/requiem/modules/sim/Story.lua')
local Wallet = import('/mods/requiem/modules/sim/Wallet.lua')

-- How much stronger the next fight's enemy is.
local Pressure = 0

function StartRun(pressure)
    Pressure = pressure or 0
end

function PressureNow()
    return Pressure
end

--- The next fight's extra strength, which it uses up.
function TakePressure()
    local pressure = Pressure
    Pressure = 0
    return pressure
end

--- One event, for everyone.
function Roll()
    return Data.Events[Random.Whole(table.getn(Data.Events))]
end

--- Does what an option says.
---@return string? result what the player is told, or nil if they can't afford it
local function Do(army, option)
    local results = { option.result }
    if option.flag then
        Story.Set(option.flag)
    end
    if option.coins and option.coins < 0 then
        if not Wallet.Pay(army, -option.coins) then
            return
        end
    elseif option.coins then
        table.insert(results, 'You have ' .. Wallet.Earn(army, option.coins) .. ' CC more.')
    end
    if option.gamble then
        if Random.Next() < option.gamble[1] then
            table.insert(results, 'It works: ' .. Wallet.Earn(army, option.gamble[2]) .. ' CC.')
        else
            table.insert(results, 'Nothing comes back.')
        end
    end
    if option.give then
        local ids = Goods.Roll(army, option.give, 1)
        if ids[1] then
            Goods.Kinds[option.give].Give(army, ids[1])
            local card = Goods.Card(army, option.give, ids[1])
            table.insert(results, card.Tag .. ': ' .. card.Name .. '. ' .. card.Text)
        else
            table.insert(results, 'There is nothing in it that you do not have.')
        end
    end
    if option.pressure then
        Pressure = Pressure + option.pressure
        table.insert(results, 'The next enemy will be stronger for it.')
    end
    return table.concat(results, '\n\n')
end

---@param army number
---@param event table from `Roll`
---@return table screen
function Screen(army, event)
    local choices = {}
    for _, option in ipairs(event.options) do
        table.insert(choices, {
            Name = option.label,
            Text = option.text,
            Off = option.coins and option.coins < 0 and Wallet.Of(army) < -option.coins,
            Icon = option.give or option.coins and 'coins' or 'event',
        })
    end
    return {
        Title = event.name,
        Text = event.text,
        Choices = choices,
        Take = 'Choose',
        OnPick = function(picker, choice)
            local result = Do(army, event.options[choice])
            Log.Info('army ' .. army .. ' chose "' .. event.options[choice].label .. '" at ' .. event.id)
            return result and {
                Title = event.name,
                Text = result,
                Choices = { { Button = true, Name = 'Continue' } },
                OnPick = function() end,
            }
        end,
    }
end
