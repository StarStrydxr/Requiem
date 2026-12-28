-- The workshop: improves one relic or base module a player owns, for nothing.

local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')

local MostChoices = 8

---@return table screen
function Screen(army)
    local choices, does = {}, {}
    for _, owner in ipairs({ { Relics, 'Relic' }, { Modules, 'Base module' } }) do
        local owner = owner
        for _, id in ipairs(owner[1].Improvable(army)) do
            local id = id
            if table.getn(choices) < MostChoices then
                local item = owner[1].Find(id)
                table.insert(choices, { Tag = owner[2], Name = item.name, Text = 'Now: ' .. item.text .. '\n\nImproved: ' .. item.better.text })
                table.insert(does, function() owner[1].Improve(army, id) end)
            end
        end
    end
    local text = table.getn(choices) > 0 and 'Improve one of these.' or 'You own nothing that can be improved.'
    table.insert(choices, { Button = true, Name = 'Leave' })
    return {
        Title = 'The workshop',
        Text = text,
        Choices = choices,
        Take = 'Improve',
        OnPick = function(picker, choice)
            if does[choice] then
                does[choice]()
            end
        end,
    }
end
