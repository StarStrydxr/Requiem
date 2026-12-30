-- The maps, in series: each has one for every act of a run, in places that belong together. dev/maps.py makes
-- them, and what's here has to be in its `SERIES` and `MAPS_OF` too (tests/run.py checks it).
--
--   Series   in the order players see them. The campaign is played on the first
--   Maps     by a permanent name, which saved runs have: the series, the act, what players call it, one
--            sentence for choosing it, and its scenario file

Series = {
    { id = 'road', name = 'The Long Road', text = 'From green hills to the ice, each act on another world.' },
    { id = 'red', name = 'The Red Line', text = 'Mining colonies in red dust, dug up and left.' },
    { id = 'quiet', name = 'The Quiet Land', text = 'Farmland that somebody lived on until lately.' },
}

Maps = {
    act1 = { series = 'road', act = 1, name = 'The Verge', text = 'Green hills, and the last ones for a while.', file = '/maps/requiem_act1.v0003/requiem_act1_scenario.lua' },
    act2 = { series = 'road', act = 2, name = 'The Shelf', text = 'Desert, in steps of rock.', file = '/maps/requiem_act2.v0003/requiem_act2_scenario.lua' },
    act3 = { series = 'road', act = 3, name = 'The Furnace', text = 'Red ground that has been burning.', file = '/maps/requiem_act3.v0003/requiem_act3_scenario.lua' },
    act4 = { series = 'road', act = 4, name = 'The Hollow', text = 'Dark rock with crystal in it.', file = '/maps/requiem_act4.v0003/requiem_act4_scenario.lua' },
    act5 = { series = 'road', act = 5, name = 'The Crown', text = 'Ice, all the way up.', file = '/maps/requiem_act5.v0003/requiem_act5_scenario.lua' },
    red1 = { series = 'red', act = 1, name = 'The Digs', text = 'Where the first claims were staked.', file = '/maps/requiem_red1.v0001/requiem_red1_scenario.lua' },
    red2 = { series = 'red', act = 2, name = 'The Tailings', text = 'What the mines had no use for, in dunes.', file = '/maps/requiem_red2.v0001/requiem_red2_scenario.lua' },
    red3 = { series = 'red', act = 3, name = 'The Basin', text = 'Red mud around a lake that nobody drinks from.', file = '/maps/requiem_red3.v0001/requiem_red3_scenario.lua' },
    red4 = { series = 'red', act = 4, name = 'The Kiln', text = 'The ground is still warm.', file = '/maps/requiem_red4.v0001/requiem_red4_scenario.lua' },
    red5 = { series = 'red', act = 5, name = 'The Pit', text = 'As deep as anybody dug.', file = '/maps/requiem_red5.v0001/requiem_red5_scenario.lua' },
    quiet1 = { series = 'quiet', act = 1, name = 'The Ford', text = 'Meadows, and shallow water to cross.', file = '/maps/requiem_quiet1.v0001/requiem_quiet1_scenario.lua' },
    quiet2 = { series = 'quiet', act = 2, name = 'The Orchard', text = 'Early autumn. Nobody picked anything.', file = '/maps/requiem_quiet2.v0001/requiem_quiet2_scenario.lua' },
    quiet3 = { series = 'quiet', act = 3, name = 'The Cloister', text = 'High, bare and very still.', file = '/maps/requiem_quiet3.v0001/requiem_quiet3_scenario.lua' },
    quiet4 = { series = 'quiet', act = 4, name = 'The Quarry', text = 'Grey stone, cut and never fetched.', file = '/maps/requiem_quiet4.v0001/requiem_quiet4_scenario.lua' },
    quiet5 = { series = 'quiet', act = 5, name = 'First Snow', text = 'Winter, and still nobody home.', file = '/maps/requiem_quiet5.v0001/requiem_quiet5_scenario.lua' },
}

--- A series by its id.
function SeriesOf(id)
    for _, series in ipairs(Series) do
        if series.id == id then
            return series
        end
    end
end

--- The names of an act's maps, one of each series, in their order.
---@param act number
---@return string[]
function OfAct(act)
    local found = {}
    for _, series in ipairs(Series) do
        for id, map in pairs(Maps) do
            if map.series == series.id and map.act == act then
                table.insert(found, id)
            end
        end
    end
    return found
end

--- What players call a map, with its series.
---@param id string
---@return string
function TitleOf(id)
    return Maps[id].name .. ' (' .. SeriesOf(Maps[id].series).name .. ')'
end
