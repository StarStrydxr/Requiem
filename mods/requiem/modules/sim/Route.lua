-- The route through an act, and the players' votes on it. Its shape is data: /mods/requiem/data/route.lua,
-- or /mods/requiem/data/campaign.lua in the campaign, where every stop has one place.

local Burdens = import('/mods/requiem/modules/sim/Burdens.lua')
local Data = import('/mods/requiem/data/route.lua')
local Fights = import('/mods/requiem/data/sectors.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Places = import('/mods/requiem/modules/sim/Places.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')

-- The stops of this run's acts: one of the routes in the data.
local Length = Data.DefaultLength
local Stops = Data.Routes[Length]

-- Which fight each place has, by its stop and its number from the top.
local Rolled = {}

-- Which part of the map each of those is in, the same way: { Sector, Group, Flip }, as modules/sim/Places.lua has it.
local Grounds = {}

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

--- Decides which part of the map every fight of an act is in. The places of a stop are all somewhere else, and nobody
--- fights in the same sector twice in a row if there are others. No part comes again before all have been used, and
--- then it's from the other side. A boss has the most room there is.
---@param parts { Sector: number, Group: number }[] those of the map that have room for the players
local function RollGrounds(parts)
    Grounds = {}
    local flips = {}
    local bag = {}
    local function Fill()
        for _, part in ipairs(Random.Some(parts, table.getn(parts))) do
            local key = part.Sector * 10 + part.Group
            if flips[key] == nil then
                flips[key] = Random.Next() < 0.5
            else
                flips[key] = not flips[key]
            end
            table.insert(bag, { Sector = part.Sector, Group = part.Group, Flip = flips[key] })
        end
    end
    local before = {}
    for stop, places in ipairs(Stops) do
        local here = {}
        Grounds[stop] = {}
        for number, place in ipairs(places) do
            if HasFight[place.kind] then
                if table.getn(bag) == 0 then
                    Fill()
                end
                local best, worth
                for i, part in ipairs(bag) do
                    local score = (here[part.Sector] and 0 or 4) + (before[part.Sector] and 0 or 2)
                        + (place.kind == 'boss' and Places.SizeOf(part) / 1000000 or 0)
                    if not worth or score > worth then
                        best, worth = i, score
                    end
                end
                local part = table.remove(bag, best)
                here[part.Sector] = true
                Grounds[stop][number] = part
            end
        end
        if next(here) then
            before = here
        end
    end
end

--- The boss of an act. The last one is always the same.
local function BossOf(act)
    local last = table.getn(Fights.Bosses)
    return Fights.Bosses[act == LastAct and last or math.min(act, last - 1)]
end

--- Decides which fight every place of an act has, and where. No fight comes twice while there are others.
---@param act number
---@param parts { Sector: number, Group: number }[] those of the map that have room for the players
function StartAct(act, parts)
    Stop, Place = 1, 1
    Votes = {}
    Rolled = {}
    Stops = Data.StopsOf(Length, Campaign and act)
    RollGrounds(parts)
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

---@return { Sector: number, Group: number, Flip: boolean } the part of the map that the fight here is in
function PartHere()
    return Grounds[Stop][Place]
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

--- For debugging: makes the fight here another one.
---@param id string
---@return boolean there is one with that id
function Replace(id)
    if not FindAny(id) then
        return false
    end
    Rolled[Stop][Place] = id
    return true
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
            Text = place.event and place.text .. '.' or (text and text .. ' ' or '') .. Data.Kinds[kind].text .. '.'
                .. (fight and '\n\n' .. Places.GroundOf(Grounds[Stop + 1][number]) .. '.' or ''),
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

--- What most of the votes are for. A tie is broken at random.
---@param votes table<number, number> army -> choice
---@param armies number[]
---@param choices number how many there are
---@return number? choice nil without a single vote
function Elect(votes, armies, choices)
    local counts, most, best = {}, 0, {}
    for _, army in ipairs(armies) do
        local vote = votes[army]
        if vote then
            counts[vote] = (counts[vote] or 0) + 1
            most = math.max(most, counts[vote])
        end
    end
    for number = 1, choices do
        if counts[number] and counts[number] == most then
            table.insert(best, number)
        end
    end
    return best[Random.Whole(math.max(1, table.getn(best)))]
end

--- Counts the votes and goes there.
---@param armies number[]
function Decide(armies)
    -- Without a vote, everyone who could have voted has left.
    local place = Elect(Votes, armies, table.getn(Stops[Stop + 1])) or Stops[Stop][Place].to[1]
    Votes = {}
    Stop, Place = Stop + 1, place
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
    return { Stop = Stop, Place = Place, Rolled = Rolled, Grounds = Grounds }
end

--- Takes what `Pack` returned, once it's been through a player's profile. Runs saved in v0.3.0 don't say where their
--- fights are, and a map can change: a fight whose ground isn't there gets another.
---@param act number
---@param saved any
---@param parts { Sector: number, Group: number }[] as for `StartAct`
---@return boolean fine
function Unpack(act, saved, parts)
    if type(saved) ~= 'table' or type(saved.Rolled) ~= 'table' then
        return false
    end
    StartAct(act, parts)
    local grounds = type(saved.Grounds) == 'table' and saved.Grounds or {}
    for stop, places in ipairs(Stops) do
        for number in ipairs(places) do
            if Rolled[stop][number] then
                local id = type(saved.Rolled[stop]) == 'table' and saved.Rolled[stop][number]
                if not FindAny(id) then
                    return false
                end
                Rolled[stop][number] = id
                local ground = type(grounds[stop]) == 'table' and grounds[stop][number]
                for _, part in ipairs(parts) do
                    if type(ground) == 'table' and ground.Sector == part.Sector and ground.Group == part.Group then
                        Grounds[stop][number] = { Sector = part.Sector, Group = part.Group, Flip = ground.Flip == true }
                    end
                end
            end
        end
    end
    if type(saved.Stop) ~= 'number' or not Stops[saved.Stop] or not Stops[saved.Stop][saved.Place] then
        return false
    end
    Stop, Place = saved.Stop, saved.Place
    return true
end
