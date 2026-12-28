-- The route through an act, and the players' votes on it. The shape is data: /mods/requiem/data/route.lua.

local Data = import('/mods/requiem/data/route.lua')
local Fights = import('/mods/requiem/data/sectors.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')

-- Which fight each place has, by its stop and its number from the top.
local Rolled = {}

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

--- Decides which fight every place of an act has. No fight comes twice while there are others.
function StartAct(act)
    Stop, Place = 1, 1
    Votes = {}
    Rolled = {}
    local bags = {}
    for stop, places in ipairs(Data.Stops) do
        Rolled[stop] = {}
        for number, place in ipairs(places) do
            local from = place.kind == 'fight' and Fights.Fights or place.kind == 'elite' and Fights.Elites
            if from then
                if not bags[place.kind] or table.getn(bags[place.kind]) == 0 then
                    bags[place.kind] = Random.Some(from, table.getn(from))
                end
                Rolled[stop][number] = table.remove(bags[place.kind]).id
            elseif place.kind == 'boss' then
                Rolled[stop][number] = Fights.Bosses[act].id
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
    return Data.Stops[Stop][Place].kind
end

---@return number the map's sector for the fight here
function SectorHere()
    return Data.SectorOfStop[Stop]
end

---@return table? the fight here, from data/sectors.lua
function FightHere()
    local id = Rolled[Stop][Place]
    return id and (Find(Fights.Fights, id) or Find(Fights.Elites, id) or Find(Fights.Bosses, id))
end

---@return boolean
function AtEnd()
    return Stop == table.getn(Data.Stops)
end

--- What a player is shown when the group decides where to go next.
---@param army number
---@param voted fun() called after every vote
---@return table screen
function Screen(army, voted)
    local reachable = {}
    for _, number in ipairs(Data.Stops[Stop][Place].to) do
        reachable[number] = true
    end
    local choices = {}
    for number, place in ipairs(Data.Stops[Stop + 1]) do
        local fight = Rolled[Stop + 1][number]
        fight = fight and (Find(Fights.Fights, fight) or Find(Fights.Elites, fight) or Find(Fights.Bosses, fight))
        table.insert(choices, {
            Name = Data.Kinds[place.kind].name .. (fight and ': ' .. fight.name or ''),
            Text = (fight and fight.text .. ' ' or '') .. Data.Kinds[place.kind].text .. '.',
            Off = not reachable[number],
        })
    end
    return {
        Title = 'Where next?',
        Text = 'Stop ' .. Stop + 1 .. ' of ' .. table.getn(Data.Stops),
        Choices = choices,
        Take = 'Go here',
        Map = true,
        OnPick = function(picker, choice)
            Votes[picker] = choice
            voted()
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
    for number = 1, table.getn(Data.Stops[Stop + 1]) do
        if counts[number] and counts[number] == most then
            table.insert(best, number)
        end
    end
    Votes = {}
    -- Without a single vote, everyone who could have voted has left.
    Stop, Place = Stop + 1, best[Random.Whole(math.max(1, table.getn(best)))] or Data.Stops[Stop][Place].to[1]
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
    return { Stop = Stop, Place = Place, Votes = votes }
end

---@return table for a saved run
function Pack()
    return { Stop = Stop, Place = Place, Rolled = Rolled }
end

--- Takes what `Pack` returned, once it's been through a player's profile.
---@return boolean fine
function Unpack(act, saved)
    if type(saved) ~= 'table' or type(saved.Rolled) ~= 'table' then
        return false
    end
    StartAct(act)
    for stop, places in ipairs(Data.Stops) do
        for number, place in ipairs(places) do
            local id = type(saved.Rolled[stop]) == 'table' and saved.Rolled[stop][number]
            if Rolled[stop][number] then
                if not (Find(Fights.Fights, id) or Find(Fights.Elites, id) or Find(Fights.Bosses, id)) then
                    return false
                end
                Rolled[stop][number] = id
            end
        end
    end
    if type(saved.Stop) ~= 'number' or not Data.Stops[saved.Stop] or not Data.Stops[saved.Stop][saved.Place] then
        return false
    end
    Stop, Place = saved.Stop, saved.Place
    return true
end
