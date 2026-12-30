-- What The Reclaimed's buildings share: smoking chimneys, factories whose cranes work, T2 factories, T1
-- buildings that their T2 version grows round, and stations that build.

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

--- A T1 building whose T2 version comes up round it as it upgrades, and then takes its place. FAF keeps the new
--- building out of sight until it's done; this one is in sight from the start, playing its `AnimationGrow` by how
--- far it is.
---@param Base StructureUnit the class it extends
---@param swap number how far along the old building goes, from 0 to 1
---@param later? string a bone of the new building that's only there from then on, with what hangs from it
function Outgrown(Base, swap, later)
    local Upgrading = Base.UpgradingState

    local function Grow(self, new)
        -- The engine shows what's half built as a hologram.
        new:SetMesh(new.Blueprint.Display.MeshBlueprint, true)
        new:ShowBone(0, true)
        if later then
            new:HideBone(later, true)
        end
        new.Growing = CreateAnimator(new):PlayAnim(new.Blueprint.Display.AnimationGrow):SetRate(0)
        new.Trash:Add(new.Growing)

        while not self.Dead and not IsDestroyed(new) and new:GetFractionComplete() < 1 do
            local done = new:GetFractionComplete()
            new.Growing:SetAnimationFraction(done)
            if done >= swap and not self.Gone then
                self.Gone = true
                self:HideBone(0, true)
                if later then
                    new:ShowBone(later, true)
                end
            end
            WaitTicks(1)
        end
    end

    return ClassUnit(Base) {
        UpgradingState = State(Upgrading) {
            Main = function(self)
                local new = self.UnitBeingBuilt
                Upgrading.Main(self)
                Grow(self, new)
            end,

            OnStopBuild = function(self, unitBuilding, order)
                if unitBuilding.Growing and unitBuilding:GetFractionComplete() == 1 then
                    unitBuilding.Growing:Destroy()
                end
                Upgrading.OnStopBuild(self, unitBuilding, order)
            end,

            OnFailedToBuild = function(self)
                if self.Gone then
                    self.Gone = nil
                    self:ShowBone(0, true)
                end
                Upgrading.OnFailedToBuild(self)
            end,
        },
    }
end

--- A mass extractor whose `AnimationOpen` runs for as long as it works.
---@param Base MassCollectionUnit the class it extends
function Pumping(Base)
    return ClassUnit(Base) {
        OnStopBeingBuilt = function(self, builder, layer)
            Base.OnStopBeingBuilt(self, builder, layer)
            self.Pump = CreateAnimator(self):PlayAnim(self.Blueprint.Display.AnimationOpen, true)
            self.Trash:Add(self.Pump)
        end,

        OnProductionPaused = function(self)
            Base.OnProductionPaused(self)
            if self.Pump then
                self.Pump:SetRate(0)
            end
        end,

        OnProductionUnpaused = function(self)
            Base.OnProductionUnpaused(self)
            if self.Pump then
                self.Pump:SetRate(1)
            end
        end,
    }
end

-- How long a sonar's bell stays down and up, in seconds.
local Dip = 4

--- A sonar whose `Bell` goes down to listen and comes up again.
---@param Base SonarUnit the class it extends
---@param deep number how far down, in the game's units
function Dipping(Base, deep)
    local function Listen(self)
        local bell = CreateSlider(self, 'Bell', 0, 0, 0, deep / Dip * 2.5, true)
        self.Trash:Add(bell)
        while not self.Dead do
            bell:SetGoal(0, -deep, 0)
            WaitSeconds(Dip)
            bell:SetGoal(0, 0, 0)
            WaitSeconds(Dip)
        end
    end

    return ClassUnit(Base) {
        OnStopBeingBuilt = function(self, builder, layer)
            Base.OnStopBeingBuilt(self, builder, layer)
            self:ForkThread(Listen)
        end,
    }
end

--- A building that builds, mends and salvages what's in reach. FAF only has the Cybrans' one, with its flying
--- robots, and the UEF's, with its drone.
---@param Base StructureUnit the class it extends
---@param Busy fun(unit: Unit, busy: boolean) moves its arms, or puts them away
function Station(Base, Busy)
    local Effects = import('/lua/effectutilities.lua')

    return ClassUnit(Base) {
        OnCreate = function(self)
            Base.OnCreate(self)
            self.BuildEffectBones = self.Blueprint.General.BuildBones.BuildEffectBones
            self.BuildEffectsBag = TrashBag()
        end,

        CreateBuildEffects = function(self, unitBeingBuilt, order)
            if unitBeingBuilt.BuildingCube then
                Effects.CreateUEFBuildSliceBeams(self, unitBeingBuilt, self.BuildEffectBones, self.BuildEffectsBag)
            else
                Effects.CreateDefaultBuildBeams(self, unitBeingBuilt, self.BuildEffectBones, self.BuildEffectsBag)
            end
        end,

        OnStartBuild = function(self, unitBeingBuilt, order)
            Base.OnStartBuild(self, unitBeingBuilt, order)
            self.Making, self.Order = unitBeingBuilt, order
            Busy(self, true)
        end,

        OnStopBuild = function(self, unitBeingBuilt, order)
            Base.OnStopBuild(self, unitBeingBuilt, order)
            self.Making = nil
            Busy(self, false)
        end,

        OnFailedToBuild = function(self)
            Base.OnFailedToBuild(self)
            self.Making = nil
            Busy(self, false)
        end,

        OnPaused = function(self)
            Base.OnPaused(self)
            if self.Making then
                self:StopBuildingEffects(self.Making)
                Busy(self, false)
            end
        end,

        OnUnpaused = function(self)
            Base.OnUnpaused(self)
            if self.Making and not IsDestroyed(self.Making) then
                self:StartBuildingEffects(self.Making, self.Order)
                Busy(self, true)
            end
        end,
    }
end
