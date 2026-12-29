-- What The Reclaimed's buildings share: smoking chimneys, factories whose cranes work, and T2 factories.

local Smoke = '/effects/emitters/hydrocarbon_smoke_01_emit.bp'

--- Smoke from chimneys, until `bag` is emptied.
---@param unit Unit
---@param chimneys { [1]: string, [2]: number }[] each chimney's bone, and how much smoke
---@param bag TrashBag
function Chimneys(unit, chimneys, bag)
    for _, chimney in ipairs(chimneys) do
        bag:Add(CreateAttachedEmitter(unit, chimney[1], unit.Army, Smoke):ScaleEmitter(chimney[2]))
    end
end

-- How long a crane stays where it goes, in seconds.
local Stay = 2

--- Sends every moving part to one of its places, or back to where it rests.
local function Send(self, moves, step)
    for number, move in ipairs(moves) do
        local goal = step and move.goals[math.mod(step, table.getn(move.goals)) + 1]
        if move.turn then
            self.Moving[number]:SetGoal(goal or 0)
        else
            goal = goal or { 0, 0, 0 }
            self.Moving[number]:SetGoal(goal[1], goal[2], goal[3])
        end
    end
end

local function Work(self, moves)
    local step = 0
    while not self.Dead do
        Send(self, moves, step)
        step = step + 1
        WaitSeconds(Stay)
    end
end

--- A factory whose cranes and arms move and whose chimneys smoke while it builds.
---@param Base FactoryUnit the class it extends
---@param moves { bone: string, turn?: 'x' | 'y' | 'z', speed: number, goals: table }[] with `turn` the goals
---  are angles, without it they're places, { x, y, z } from where the part rests, in the game's units
---@param chimneys { [1]: string, [2]: number }[]
function Working(Base, moves, chimneys)
    local function Start(self)
        if self.Dead or self.Working then
            return
        end
        if not self.Moving then
            self.Moving = {}
            for number, move in ipairs(moves) do
                if move.turn then
                    self.Moving[number] = CreateRotator(self, move.bone, move.turn, 0, move.speed, move.speed * 2)
                else
                    self.Moving[number] = CreateSlider(self, move.bone, 0, 0, 0, move.speed, true)
                end
                self.Trash:Add(self.Moving[number])
            end
            self.WorkingSmoke = self.Trash:Add(TrashBag())
        end
        Chimneys(self, chimneys, self.WorkingSmoke)
        self.Working = self:ForkThread(Work, moves)
    end

    local function Stop(self)
        if self.Dead or not self.Working then
            return
        end
        KillThread(self.Working)
        self.Working = nil
        self.WorkingSmoke:Destroy()
        Send(self, moves)
    end

    return ClassUnit(Base) {
        OnStartBuild = function(self, unitBeingBuilt, order)
            Base.OnStartBuild(self, unitBeingBuilt, order)
            if order ~= 'Upgrade' then
                Start(self)
            end
        end,

        OnStopBuild = function(self, unitBeingBuilt, order)
            Base.OnStopBuild(self, unitBeingBuilt, order)
            Stop(self)
        end,

        OnFailedToBuild = function(self)
            Base.OnFailedToBuild(self)
            Stop(self)
        end,

        OnPaused = function(self)
            Base.OnPaused(self)
            Stop(self)
        end,

        OnUnpaused = function(self)
            Base.OnUnpaused(self)
            if self:IsUnitState('Building') then
                Start(self)
            end
        end,
    }
end

--- The support factories an HQ allows.
local function Unlocks(hq)
    return categories.RECLAIMED * categories.SUPPORTFACTORY * categories[hq.Blueprint.LayerCategory]
end

--- A T2 HQ. FAF only allows support factories for the four factions it knows, so this does it for ours. FAF
--- does count it as an HQ, a UEF one, by its `FactionName`.
---@param Base FactoryUnit the class it extends
function Headquarters(Base)
    return ClassUnit(Base) {
        OnStopBeingBuilt = function(self, builder, layer)
            Base.OnStopBeingBuilt(self, builder, layer)
            RemoveBuildRestriction(self.Army, Unlocks(self))
        end,

        OnDestroy = function(self)
            Base.OnDestroy(self)
            local blueprint = self.Blueprint
            if self.Brain:CountHQs(blueprint.FactionCategory, blueprint.LayerCategory, 'TECH2') < 1 then
                AddBuildRestriction(self.Army, Unlocks(self))
            end
        end,
    }
end

local Dust = { '/effects/emitters/dust_cloud_02_emit.bp', '/effects/emitters/dust_cloud_04_emit.bp' }

--- A support factory. It's smaller than the T1 factory it was a moment ago, and dust covers that.
---@param Base FactoryUnit the class it extends
function Support(Base)
    return ClassUnit(Base) {
        OnStopBeingBuilt = function(self, builder, layer)
            Base.OnStopBeingBuilt(self, builder, layer)
            for _, dust in ipairs(Dust) do
                CreateEmitterAtEntity(self, self.Army, dust):ScaleEmitter(3)
            end
        end,
    }
end
