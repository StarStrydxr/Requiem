-- Which map the run goes on to after each act: the next of the same series, one that the players vote for, or
-- any. The maps are data: /mods/requiem/data/maps.lua. Which map a game is on is the lobby's to say, so
-- this only names the next one. The interface then has the lobby ready for it (modules/ui/Saves.lua).

local Data = import('/mods/requiem/data/maps.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')
local Random = import('/mods/requiem/modules/sim/Random.lua')
local Route = import('/mods/requiem/modules/sim/Route.lua')

local Ways = { series = true, choose = true, random = true }

-- This game's map, and how the next one is found: one of the lobby option's keys.
local Here, Way = 'act1', 'series'

-- army -> the map it voted for, as a number in the act's list
local Votes = {}

---@param map any the name in the scenario file. Maps without one are from before there were series
---@param act number
---@param way any the lobby's option, or a saved run's
function StartRun(map, act, way)
    Here = Data.Maps[map] and map or Data.OfAct(act)[1]
    SetWay(way)
    Votes = {}
end

function SetWay(way)
    Way = Ways[way] and way or 'series'
end

---@return string way
function WayNow()
    return Way
end

---@return string map
function MapHere()
    return Here
end

--- The map that a run like this one starts on.
---@return string map
function FirstMap()
    for _, id in ipairs(Data.OfAct(1)) do
        if Data.Maps[id].series == Data.Maps[Here].series then
            return id
        end
    end
end

--- Whether the campaign can be played here: it's told on the first series.
function IsFirstSeries()
    return Data.Maps[Here].series == Data.Series[1].id
end

--- The map after this one, or nil if the players have to vote on it first.
---@param act number the next act
---@param campaign boolean
---@return string? map
function Next(act, campaign)
    local maps = Data.OfAct(act)
    if campaign or Way == 'series' then
        for _, id in ipairs(maps) do
            if Data.Maps[id].series == Data.Maps[Here].series then
                return id
            end
        end
    elseif Way == 'random' then
        return maps[Random.Whole(table.getn(maps))]
    end
end

--- What a player is asked when they choose the next map.
---@param act number the next act
---@return table screen
function Screen(act)
    local choices = {}
    for _, id in ipairs(Data.OfAct(act)) do
        local map = Data.Maps[id]
        local series = Data.SeriesOf(map.series)
        table.insert(choices, { Icon = 'home', Tag = series.name, Name = map.name, Text = map.text .. '\n\n' .. series.text })
    end
    return {
        Title = 'Where to for act ' .. act .. '?',
        Text = 'Everyone votes. A tie is broken at random.',
        Choices = choices,
        Take = 'Go here',
        Vote = true,
        OnPick = function(picker, choice)
            Votes[picker] = choice
        end,
    }
end

--- Counts the votes.
---@param act number the next act
---@param armies number[]
---@return string map
function Decide(act, armies)
    local maps = Data.OfAct(act)
    local map = maps[Route.Elect(Votes, armies, table.getn(maps)) or Random.Whole(table.getn(maps))]
    Votes = {}
    Log.Info('act ' .. act .. ' will be on ' .. map)
    return map
end
