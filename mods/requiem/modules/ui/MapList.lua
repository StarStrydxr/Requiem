-- What the lobby's list of maps shows of the mod's own: those for act 1, and for each saved run the one it
-- goes on on. The others are for later. It runs in the lobby, which reads the mod's options
-- (lua/AI/LobbyOptions/lobbyoptions.lua) before it makes the list.

local Data = import('/mods/requiem/data/maps.lua')
local Prefs = import('/lua/user/prefs.lua')
local RunKeys = import('/mods/requiem/modules/ui/Saves.lua').RunKeys

--- The maps that saved runs go on on.
---@return table<string, boolean>
local function GoingOn()
    local maps = {}
    for _, key in pairs(RunKeys) do
        local saved = Prefs.GetFromCurrentProfile(key)
        if type(saved) == 'table' then
            local map = Data.Maps[saved.Map] and saved.Map or Data.OfAct(saved.Act)[1]
            if map then
                maps[map] = true
            end
        end
    end
    return maps
end

--- A list of scenarios without those of the mod's that no run can be played on now: maps of other acts, and
--- those of older versions that somebody still has, which don't say what sectors they have.
---@param scenarios table[]
---@return table[]
function Filter(scenarios)
    local goingOn = GoingOn()
    local shown = {}
    for _, scenario in ipairs(scenarios) do
        local ours = scenario.requiem
        if not ours or ours.sectors and (ours.act == 1 or goingOn[ours.map]) then
            if ours and goingOn[ours.map] then
                scenario.name = scenario.name .. ' - your run'
            end
            table.insert(shown, scenario)
        end
    end
    return shown
end

--- Puts the filter between the game's files and the lobby's list, once.
function Install()
    local MapUtil = import('/lua/ui/maputil.lua')
    -- Reading what isn't there would be an error, as with any global.
    if rawget(MapUtil, 'RequiemEnumerate') then
        return
    end
    local enumerate = MapUtil.EnumerateSkirmishScenarios
    MapUtil.RequiemEnumerate = enumerate
    MapUtil.EnumerateSkirmishScenarios = function(nameFilter, sortFunc)
        local scenarios = enumerate(nameFilter, sortFunc)
        local ok, shown = pcall(Filter, scenarios)
        return ok and shown or scenarios
    end
end
