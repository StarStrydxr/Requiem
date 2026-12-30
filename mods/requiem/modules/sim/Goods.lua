-- Everything a player can be given, whether it's a reward, bought, or from an event:
-- technologies, relics, base modules and blueprints. For each kind:
--
--   Available(army)    the ids that player could be offered now
--   Describe(id)       { name, text, price }: what it costs without any burdens
--   Give(army, id)

local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Modules = import('/mods/requiem/modules/sim/Modules.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Shop = import('/mods/requiem/data/route.lua').Shop
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

Kinds = {
    tech = {
        Tag = 'Technology',
        Title = 'Choose a technology',
        Available = function(army) return Tech.Available(army, Relics.Has) end,
        Describe = function(army, id) return Tech.Find(id) end,
        Give = Tech.Give,
    },
    relic = {
        Tag = 'Relic',
        Title = 'Choose a relic',
        Available = Relics.Available,
        Describe = function(army, id) return Relics.Find(id) end,
        Give = Relics.Give,
    },
    module = {
        Tag = 'Base module',
        Title = 'Choose a base module',
        Available = Modules.Available,
        Describe = function(army, id) return Modules.Find(id) end,
        Give = Modules.Give,
    },
    blueprint = {
        Tag = 'Blueprint',
        Title = 'Choose a blueprint',
        Available = Commander.BlueprintsFor,
        Describe = function(army, id)
            return {
                name = Commander.NameOf(army, id),
                text = 'Your commander can build this during a sector, at its normal cost. The next gate strips it.',
                price = Shop.blueprint,
            }
        end,
        Give = Commander.GiveBlueprint,
    },
}

--- Up to `count` different ones a player could be offered.
---@return string[]
function Roll(army, kind, count)
    return Random.Some(Kinds[kind].Available(army), count)
end

--- What one of them costs this player's run.
---@return number
function PriceOf(army, kind, id)
    return math.ceil(Kinds[kind].Describe(army, id).price * Burdens.Of('prices', 1))
end

--- What one of them is drawn as: a file in textures/icons. Technologies and relics have one each (dev/icons.py).
---@return string
function IconOf(kind, id)
    return (kind == 'tech' or kind == 'relic') and kind .. '_' .. id or kind
end

--- One of them as a choice on a screen.
---@return table
function Card(army, kind, id)
    local good = Kinds[kind].Describe(army, id)
    return { Icon = IconOf(kind, id), Tag = Kinds[kind].Tag, Name = good.name, Text = good.text }
end
