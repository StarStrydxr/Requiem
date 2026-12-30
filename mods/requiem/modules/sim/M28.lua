-- M28AI (https://github.com/maudlin27/M28AI) as a teammate or as the enemy. An M28 AI in one of the players' slots plays
-- as itself, and not as a bot of the mod's own (modules/sim/Bots.lua). With `RequiemCommander` in the lobby, M28 commands the
-- opponents too (modules/sim/Generals.lua).
--
-- M28 plans for a game on one piece of land, from one start to the end. Its code for campaign missions copes with a
-- playable area that changes, so this has it take a run for one, and tells it at every gate where everybody
-- is now, which it only looks up as a game starts. The mod works without M28, and with it but no M28 AI in the
-- game: everything here checks first. Nothing of M28's is in this mod.

local Commander = import('/mods/requiem/modules/sim/Commander.lua')
local Log = import('/mods/requiem/modules/sim/Log.lua')

local Folder = '/mods/M28AI/lua/AI/'

-- M28's own files, once they're needed: Map, Overseer, Team, ACU, Micro, UnitInfo, Economy.
local M28

--- Whether a lobby AI is one of M28's.
---@param personality? string its key in the lobby
---@return boolean
function IsKey(personality)
    return string.sub(string.lower(personality or ''), 1, 3) == 'm28'
end

--- Whether M28AI is one of the mods in this game.
---@return boolean
function IsHere()
    for _, mod in ipairs(__active_mods or {}) do
        if string.lower(mod.location or '') == '/mods/m28ai' then
            return true
        end
    end
    return false
end

--- Whether M28 should command one of the computer's own armies: it's one of the opponents that this many players and bots
--- have, and that's what the lobby says. The others are free for settlements (modules/sim/Civilians.lua).
---@param name string
---@return boolean
function Commands(name)
    local _, _, number = string.find(name, '^REQUIEM_(%d+)$')
    if not number or ScenarioInfo.Options.RequiemCommander ~= 'm28' or not IsHere() then
        return false
    end
    local players = 0
    for other, setup in pairs(ScenarioInfo.ArmySetup) do
        if not setup.Civilian and not string.find(other, '^REQUIEM_') then
            players = players + 1
        end
    end
    return tonumber(number) <= players
end

--- Whether an army is played by M28.
---@param brain AIBrain
---@return boolean
function Plays(brain)
    local setup = ScenarioInfo.ArmySetup[brain.Name]
    return setup and setup.RequiemM28 or false
end

--- Whether a unit is the one land factory that an M28 has.
local function IsOnlyFactory(unit)
    local factories = categories.FACTORY * categories.STRUCTURE * categories.LAND
    return not unit.Dead and Plays(unit.Brain) and EntityCategoryContains(factories, unit) and unit.Brain:GetCurrentUnits(factories) < 2
end

--- Before M28 looks at the map: an M28 AI is in the game.
function Prepare()
    if M28 then
        return
    end
    M28 = {}
    for _, name in ipairs({ 'Map', 'Overseer', 'Team', 'ACU', 'Micro', 'UnitInfo', 'Economy' }) do
        M28[name] = import(Folder .. 'M28' .. name .. '.lua')
    end
    M28.Map.bIsCampaignMap = true
    -- What everyone may build changes all the time.
    M28.Overseer.bUnitRestrictionsArePresent = true

    -- It sets how many units everyone may have to what the lobby says. An opponent has fewer (modules/sim/Generals.lua).
    local BaseRefresh = M28.Overseer.RefreshMaxUnitCap
    M28.Overseer.RefreshMaxUnitCap = function(brain)
        BaseRefresh(brain)
        if brain.RequiemUnitCap then
            SetArmyUnitCap(brain.Army, brain.RequiemUnitCap)
        end
    end

    -- It checks the game's list of upgrades that nobody may have, and not each player's.
    local BasePath = M28.ACU.GetUpgradePathForACU
    M28.ACU.GetUpgradePathForACU = function(unit, snipe)
        BasePath(unit, snipe)
        local wanted = unit[M28.ACU.reftPreferredUpgrades]
        if wanted and Plays(unit.Brain) then
            local allowed = {}
            for _, upgrade in ipairs(wanted) do
                if Commander.MayBuild(unit, upgrade) then
                    table.insert(allowed, upgrade)
                end
            end
            unit[M28.ACU.reftPreferredUpgrades] = allowed
        end
    end

    -- With T2 unlocked it begins by upgrading the only factory it has, and has no army for half of the fight.
    local BaseUpgrade = M28.UnitInfo.GetUnitUpgradeBlueprint
    M28.UnitInfo.GetUnitUpgradeBlueprint = function(unit, support)
        if IsOnlyFactory(unit) then
            return nil
        end
        return BaseUpgrade(unit, support)
    end
    local BaseStart = M28.Economy.UpgradeUnit
    M28.Economy.UpgradeUnit = function(unit, track, wait)
        if not IsOnlyFactory(unit) then
            return BaseStart(unit, track, wait)
        end
    end
end

--- Everyone is about to be somewhere else: tells M28 where, before the first of their units is there.
---@param places table<number, { [1]: number, [2]: number }> army -> where its base is, for players and opponents
function Move(places)
    if not M28 then
        return
    end
    local Map, Team = M28.Map, M28.Team
    for army, brain in ipairs(ArmyBrains) do
        if places[army] then
            local x, z = places[army][1], places[army][2]
            if brain.M28AI and Map.PlayerStartPoints[army] and brain.M28Team then
                -- Where it was is no base any more.
                local _, before = Map.GetLandOrWaterZoneData(Map.PlayerStartPoints[army], true, brain.M28Team)
                if before then
                    before[Map.subrefLZbCoreBase] = nil
                    before[Map.subrefbCoreBaseOverride] = nil
                end
                local plateau, zone = Map.GetClosestPlateauOrZeroAndZoneToPosition(Map.PlayerStartPoints[army])
                local cores = Team.tTeamData[brain.M28Team][Team.reftiCoreZonesByPlateau]
                if cores and plateau and zone and cores[plateau] then
                    cores[plateau][zone] = nil
                    if table.empty(cores[plateau]) then
                        cores[plateau] = nil
                    end
                end
            end
            Map.PlayerStartPoints[army] = { x, GetSurfaceHeight(x, z), z }
            brain[Map.refbIgnoreForNearestPlayerIndexByTeam] = nil
        end
    end
    -- This waits for M28 to have looked at the map, if it's still at that.
    ForkThread(LookAgain)
end

--- What M28 works out from where everybody is.
function LookAgain()
    local Map, Team = M28.Map, M28.Team
    local teams = {}
    for _, brain in ipairs(ArmyBrains) do
        if brain.M28AI and brain.M28Team then
            brain[M28.Overseer.refoNearestEnemyBrain] = nil
            Map.UpdateNewPrimaryEnemyBaseLocation(brain, true)
            if not teams[brain.M28Team] then
                teams[brain.M28Team] = true
                -- Its missions start with the player's units going to M28.
                Team.tTeamData[brain.M28Team][Team.refbAlreadyCheckedForUnitsToShare] = true
                Map.RecordClosestAllyAndEnemyBaseForEachLandZone(brain.M28Team)
                Map.RecordClosestAllyAndEnemyBaseForEachWaterZone(brain.M28Team, true)
            end
        end
    end
end

--- An M28 player's commander arrived: M28 takes it over.
function TakeOver(brain, commander)
    if M28 and Plays(brain) then
        brain[M28.ACU.refoPrimaryACU] = commander
        ForkThread(M28.ACU.ManageACU, brain, commander)
    end
end

--- Tells M28 that an opponent makes this much beside what its buildings do. It plans for what it thinks it makes, and would
--- only spend the rest once its storage is full.
---@param mass number a second
---@param energy number a second
function Credit(brain, mass, energy)
    local Economy = M28.Economy
    local before = brain.RequiemCredit or { 0, 0 }
    -- M28 counts by the tick, and adds and takes away as buildings come and go.
    brain.RequiemCredit = { mass / 10, energy / 10 }
    for i, income in ipairs({ Economy.refiGrossMassBaseIncome, Economy.refiGrossEnergyBaseIncome }) do
        brain[income] = math.max(0, (brain[income] or 0) + brain.RequiemCredit[i] - before[i])
    end
end

--- Keeps M28 from giving these units orders for some time.
---@param units Unit[]
---@param seconds number
function LeaveAlone(units, seconds)
    for _, unit in ipairs(units) do
        M28.Micro.TrackTemporaryUnitMicro(unit, seconds)
    end
end
