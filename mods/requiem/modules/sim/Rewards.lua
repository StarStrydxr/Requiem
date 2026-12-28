-- What each player is offered after a sector: one of three technologies, then one of three relics.

local Log = import('/mods/requiem/modules/sim/Log.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Relics = import('/mods/requiem/modules/sim/Relics.lua')
local Tech = import('/mods/requiem/modules/sim/Tech.lua')

local ChoicesPerOffer = 3

local Kinds = {
    tech = {
        Title = 'Choose a technology',
        Available = function(army) return Tech.Available(army, Relics.Has) end,
        Find = Tech.Find,
        Give = Tech.Give,
    },
    relic = {
        Title = 'Choose a relic',
        Available = Relics.Available,
        Find = Relics.Find,
        Give = Relics.Give,
    },
}

-- army -> { Left (the kinds still to come), Kind, Ids }
local Offers = {}

-- Counts every offer of the run, so that a pick that arrives late can't be taken for the next one.
local Number = 0

local function Next(army)
    local offer = Offers[army]
    while table.getn(offer.Left) > 0 do
        local kind = table.remove(offer.Left, 1)
        local ids = Random.Some(Kinds[kind].Available(army), ChoicesPerOffer)
        if table.getn(ids) > 0 then
            Number = Number + 1
            offer.Number = Number
            offer.Kind = kind
            offer.Ids = ids
            Log.Info('army ' .. army .. ' is offered ' .. table.concat(ids, ', '))
            return
        end
    end
    Offers[army] = nil
end

function StartRun()
    Offers = {}
    Number = 0
end

--- Starts offering a player what a sector pays.
---@param kinds string[]
function Offer(army, kinds)
    Offers[army] = { Left = {} }
    for _, kind in ipairs(kinds) do
        table.insert(Offers[army].Left, kind)
    end
    Next(army)
end

--- A player's pick, which came from their interface: anything in it could be wrong.
---@param number any the offer it's for
---@param choice any 1 for the first
---@return boolean taken
function Pick(army, number, choice)
    local offer = Offers[army]
    if not offer or number ~= offer.Number or not offer.Ids[choice] then
        Log.Debug('army ' .. tostring(army) .. ' made a pick that is not on offer')
        return false
    end
    Kinds[offer.Kind].Give(army, offer.Ids[choice])
    Next(army)
    return true
end

--- Withdraws whatever is still on offer.
function Cancel()
    Offers = {}
end

---@param armies number[]
---@return boolean
function AllPicked(armies)
    for _, army in ipairs(armies) do
        if Offers[army] then
            return false
        end
    end
    return true
end

--- What the interface shows a player, if they have something to pick.
function Describe(army)
    local offer = Offers[army]
    if not offer then
        return
    end
    local choices = {}
    for _, id in ipairs(offer.Ids) do
        local entry = Kinds[offer.Kind].Find(id)
        table.insert(choices, { Name = entry.name, Text = entry.text })
    end
    return { Number = offer.Number, Title = Kinds[offer.Kind].Title, Choices = choices }
end
