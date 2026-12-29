-- The route through an act, and the players' votes on it. Its shape is data: /mods/requiem/data/route.lua,
-- or /mods/requiem/data/campaign.lua in the campaign, where every stop has one place.

local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Data = import('/mods/requiem/data/route.lua')
local Fights = import('/mods/requiem/data/sectors.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')

-- The stops of this run's acts: one of the routes in the data.
local Length = Data.DefaultLength
local Stops = Data.Routes[Length]

-- Which fight each place has, by its stop and its number from the top.
local Rolled = {}

-- The map's four sectors in the order this act goes through them.
local Order = { 1, 2, 3, 4 }

-- The run's last act, which has the last boss.
local LastAct = Data.DefaultActs

-- Whether it's the campaign's route.
local Campaign = false

-- Where the players are.
local Stop, Place = 1, 1

-- army -> the place they voted for
local Votes = {}

local function Find(list, id)
    for _, fight in ipairs(list) do
        if fight.id == id then
            return fight
        end
    end
end

local function FindAny(id)
    return Find(Fights.Fights, id) or Find(Fights.Elites, id) or Find(Fights.Bosses, id)
end

--- What kind of place it is. A burden can close the workshops.
local function KindOf(place)
    return place.kind == 'workshop' and Burdens.Of('noWorkshops', 0) == 1 and 'event' or place.kind
end

--- A run, new or saved: how many stops its acts have, and how many acts there are.
---@param length number one of the routes in the data
---@param acts number
---@param campaign? boolean it's the campaign, which has stops of its own
function StartRun(length, acts, campaign)
    Length = length
    LastAct = acts
    Campaign = campaign or false
    Stops = Data.StopsOf(length, campaign and 1)
    Stop, Place = 1, 1
end

--- How many stops have a place of one of these kinds, up to `last` if that's given.
local function Count(stops, kinds, last)
    local count = 0
    for stop = 1, last or table.getn(stops) do
        for _, place in ipairs(stops[stop]) do
            if kinds[place.kind] then
                count = count + 1
                break
            end
        end
    end
    return count
end

--- How many fragments of first-stage RAS it takes in this run.
---@return number
function FragmentsForRas()
    local elites = 0
    for act = 1, LastAct do
        elites = elites + Count(Data.StopsOf(Length, Campaign and act), { elite = true })
    end
    return math.max(Data.Fragments.least, math.ceil(elites * Data.Fragments.share))
end

local HasFight = { fight = true, elite = true, boss = true }

--- Which part of the map the fight of a stop is in. Every one of them is somewhere else: first the four
--- sectors, and then the other half of each.
local function PartOf(stop)
    local visit = Count(Stops, HasFight, stop)
    return { Sector = Order[math.mod(visit - 1, 4) + 1], Group = visit > 4 and 2 or 1 }
end

--- Every part of the map that a route can go to, before it's known in which order.
---@param stops? table[] the route's, or nil for any
---@return { Sector: number, Group: number }[]
function Parts(stops)
    local both = not stops or Count(stops, HasFight) > 4
    local parts = {}
    for group = 1, both and 2 or 1 do
        for sector = 1, 4 do
            table.insert(parts, { Sector = sector, Group = group })
        end
    end
    return parts
end

--- The boss of an act. The last one is always the same.
local function BossOf(act)
    local last = table.getn(Fights.Bosses)
    return Fights.Bosses[act == LastAct and last or math.min(act, last - 1)]
end

--- Decides which fight every place of an act has. No fight comes twice while there are others.
function StartAct(act)
    Stop, Place = 1, 1
    Votes = {}
    Rolled = {}
    Stops = Data.StopsOf(Length, Campaign and act)
    Order = Random.Some({ 1, 2, 3, 4 }, 4)
    local bags = {}
    for stop, places in ipairs(Stops) do
        Rolled[stop] = {}
        for number, place in ipairs(places) do
            local from = place.kind == 'fight' and Fights.Fights or place.kind == 'elite' and Fights.Elites
            if place.fight then
                Rolled[stop][number] = place.fight
            elseif from then
                if not bags[place.kind] or table.getn(bags[place.kind]) == 0 then
                    bags[place.kind] = Random.Some(from, table.getn(from))
                end
                Rolled[stop][number] = table.remove(bags[place.kind]).id
            elseif place.kind == 'boss' then
                Rolled[stop][number] = BossOf(act).id
            end
        end
    end
end

---@return number stop
---@return number place
function Where()
    return Stop, Place
end

function GoTo(stop, place)
    Stop, Place = stop, place
end

---@return string kind
function KindHere()
    return KindOf(Stops[Stop][Place])
end

---@return table place where the players are, from the data
function PlaceHere()
    return Stops[Stop][Place]
end

---@return { Sector: number, Group: number } the part of the map that the fight here is in
function PartHere()
    return PartOf(Stop)
end

---@return table[] the stops of this run's acts, from the data
function StopsHere()
    return Stops
end

---@return number act the run's last one
---@return number length how many stops each has
function Shape()
    return LastAct, Length
end

---@return table? the fight here, from data/sectors.lua
function FightHere()
    local id = Rolled[Stop][Place]
    return id and FindAny(id)
end

---@return boolean
function AtEnd()
    return Stop == table.getn(Stops)
end

--- What a player is shown when the group decides where to go next.
---@param army number
---@param title string
---@param buttons { Name: string, Open: fun(): table }[] other screens to visit first
---@return table screen
function Screen(army, title, buttons)
    local reachable = {}
    for _, number in ipairs(Stops[Stop][Place].to) do
        reachable[number] = true
    end
    local choices = {}
    for number, place in ipairs(Stops[Stop + 1]) do
        local fight = Rolled[Stop + 1][number]
        fight = fight and FindAny(fight)
        local kind = KindOf(place)
        local name, text = place.name or fight and fight.name, place.text or fight and fight.text
        -- A story event says what it is. Anything else, what it pays.
        table.insert(choices, {
            Name = Data.Kinds[kind].name .. (name and ': ' .. name or ''),
            Text = place.event and place.text .. '.' or (text and text .. ' ' or '') .. Data.Kinds[kind].text .. '.',
            Icon = kind,
            Off = not reachable[number],
        })
    end
    local places = table.getn(choices)
    for _, button in ipairs(buttons) do
        table.insert(choices, { Button = true, Name = button.Name })
    end
    return {
        Title = title,
        Text = 'Stop ' .. Stop + 1 .. ' of ' .. table.getn(Stops),
        Choices = choices,
        Take = 'Go here',
        Map = true,
        OnPick = function(picker, choice)
            if choice > places then
                return buttons[choice - places].Open()
            end
            Votes[picker] = choice
        end,
    }
end

--- Counts the votes and goes there. A tie is broken at random.
---@param armies number[]
function Decide(armies)
    local counts, most, best = {}, 0, {}
    for _, army in ipairs(armies) do
        local vote = Votes[army]
        if vote then
            counts[vote] = (counts[vote] or 0) + 1
            most = math.max(most, counts[vote])
        end
    end
    for number = 1, table.getn(Stops[Stop + 1]) do
        if counts[number] and counts[number] == most then
            table.insert(best, number)
        end
    end
    Votes = {}
    -- Without a single vote, everyone who could have voted has left.
    Stop, Place = Stop + 1, best[Random.Whole(math.max(1, table.getn(best)))] or Stops[Stop][Place].to[1]
    Log.Info('going to stop ' .. Stop .. ': ' .. KindHere() .. (Rolled[Stop][Place] and ' (' .. Rolled[Stop][Place] .. ')' or ''))
end

--- For the interface: the whole route, where the group is, and how many voted for what.
function Describe(armies)
    local votes = {}
    for _, army in ipairs(armies) do
        if Votes[army] then
            votes[Votes[army]] = (votes[Votes[army]] or 0) + 1
        end
    end
    return { Stop = Stop, Place = Place, Votes = votes, Length = Length, Campaign = Campaign, Closed = Burdens.Of('noWorkshops', 0) == 1 }
end

---@return table for a saved run
function Pack()
    return { Stop = Stop, Place = Place, Rolled = Rolled, Order = Order }
end

--- Takes what `Pack` returned, once it's been through a player's profile.
---@return boolean fine
function Unpack(act, saved)
    if type(saved) ~= 'table' or type(saved.Rolled) ~= 'table' or type(saved.Order) ~= 'table' then
        return false
    end
    StartAct(act)
    local found = {}
    for i = 1, 4 do
        local sector = saved.Order[i]
        if type(sector) ~= 'number' or not Order[sector] or found[sector] then
            return false
        end
        found[sector] = true
    end
    Order = { saved.Order[1], saved.Order[2], saved.Order[3], saved.Order[4] }
    for stop, places in ipairs(Stops) do
        for number, place in ipairs(places) do
            local id = type(saved.Rolled[stop]) == 'table' and saved.Rolled[stop][number]
            if Rolled[stop][number] then
                if not FindAny(id) then
                    return false
                end
                Rolled[stop][number] = id
            end
        end
    end
    if type(saved.Stop) ~= 'number' or not Stops[saved.Stop] or not Stops[saved.Stop][saved.Place] then
        return false
    end
    Stop, Place = saved.Stop, saved.Place
    return true
end
