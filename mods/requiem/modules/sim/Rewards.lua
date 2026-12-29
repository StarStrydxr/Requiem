-- What a player chooses from after winning: one of three technologies, relics or base modules.

local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Goods = import('/mods/requiem/modules/sim/Goods.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')

local ChoicesPerOffer = 3

--- The screen for the first of these kinds that has anything to offer. The rest follow it.
---@param army number
---@param kinds string[]
---@param note string what the player is told above the choices
---@param first? number where in `kinds` to start
---@return table? screen
function Screen(army, kinds, note, first)
    for i = first or 1, table.getn(kinds) do
        local kind = kinds[i]
        local ids = Goods.Roll(army, kind, ChoicesPerOffer - Burdens.Of('fewerChoices', 0))
        if table.getn(ids) > 0 then
            Log.Info('army ' .. army .. ' is offered ' .. table.concat(ids, ', '))
            local choices = {}
            for _, id in ipairs(ids) do
                table.insert(choices, Goods.Card(army, kind, id))
            end
            return {
                Title = Goods.Kinds[kind].Title,
                Text = note,
                Choices = choices,
                OnPick = function(picker, choice)
                    Goods.Kinds[kind].Give(picker, ids[choice])
                    return Screen(picker, kinds, note, i + 1)
                end,
            }
        end
    end
end
