-- What each player and bot has lost in this fight. The rear guard relic brings some of it back, and two bonus goals are
-- about it (modules/sim/Bonuses.lua).

-- army -> the blueprints of the units it lost in this fight, in order, of each kind of `Kinds`
local Lost = {}

--- What counts as what. Scouts, engineers and transports aren't for fighting, and nobody gets an experimental back.
local Kinds = {
    Fighters = function() return categories.MOBILE * (categories.LAND + categories.AIR + categories.NAVAL)
        - categories.COMMAND - categories.ENGINEER - categories.SCOUT - categories.TRANSPORTFOCUS - categories.EXPERIMENTAL - categories.INSIGNIFICANTUNIT end,
    Extractors = function() return categories.MASSEXTRACTION end,
}

---@param armies number[]
function StartFight(armies)
    Lost = {}
    for _, army in ipairs(armies) do
        Lost[army] = { Fighters = {}, Extractors = {} }
    end
end

--- Counts a unit once it's killed. One that's upgraded, given away or left behind at a gate isn't.
local function Watch(army, unit, kind)
    local lost = Lost[army][kind]
    unit:AddUnitCallback(function(self)
        if self:GetFractionComplete() == 1 then
            table.insert(lost, self.UnitId)
        end
    end, 'OnKilled')
end

--- Once a second: looks for units that are new.
function Update()
    for army in ipairs(ArmyBrains) do
        if Lost[army] then
            for kind, category in pairs(Kinds) do
                for _, unit in ipairs(ArmyBrains[army]:GetListOfUnits(category(), false)) do
                    if not unit.RequiemWatched and not unit.Dead then
                        unit.RequiemWatched = true
                        Watch(army, unit, kind)
                    end
                end
            end
        end
    end
end

--- What an army has lost, oldest first.
---@param kind 'Fighters' | 'Extractors'
---@return string[] blueprints
function Of(army, kind)
    return Lost[army] and Lost[army][kind] or {}
end
