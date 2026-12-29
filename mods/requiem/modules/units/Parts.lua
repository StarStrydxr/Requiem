-- What The Reclaimed's units share: wheels, fans, hinges, weapons that throw parts of the unit, and claws.

local EffectUtilities = import('/lua/effectutilities.lua')

--- Keeps a bone turning for as long as the unit exists.
---@param unit Unit
---@param bone string
---@param axis 'x' | 'y' | 'z' of the bone: x is its side, y up and z forward
---@param speed number degrees a second
---@return moho.RotateManipulator
function Spin(unit, bone, axis, speed)
    local rotator = CreateRotator(unit, bone, axis, nil, 0, math.abs(speed) / 2, speed)
    unit.Trash:Add(rotator)
    return rotator
end

--- A bone that swings to an angle when it's told to, and stays there.
---@param unit Unit
---@param bone string
---@param axis 'x' | 'y' | 'z'
---@return moho.RotateManipulator
function Hinge(unit, bone, axis)
    local rotator = CreateRotator(unit, bone, axis)
    unit.Trash:Add(rotator)
    return rotator
end

--- A unit whose wheels turn while it drives.
---@param Base Unit the class it extends
---@param wheels { [1]: string, [2]: number }[] each wheel's bone and its radius, in the game's units
function Wheeled(Base, wheels)
    return ClassUnit(Base) {
        OnMotionHorzEventChange = function(self, new, old)
            Base.OnMotionHorzEventChange(self, new, old)
            if self.Dead then
                return
            end
            if not self.WheelRotators then
                self.WheelRotators = {}
                for _, wheel in ipairs(wheels) do
                    table.insert(self.WheelRotators, CreateRotator(self, wheel[1], 'x', nil, 0, 720, 0))
                    self.Trash:Add(self.WheelRotators[table.getn(self.WheelRotators)])
                end
            end
            local speed = 0
            if new ~= 'Stopped' and new ~= 'Stopping' then
                speed = self.Blueprint.Physics.MaxSpeed
            end
            for number, wheel in ipairs(wheels) do
                self.WheelRotators[number]:SetTargetSpeed(speed / wheel[2] * 57.3)
            end
        end,
    }
end

--- A weapon whose shots are parts of the unit: `HideMuzzle` in its blueprint takes them away as they're
--- fired, and this puts them back.
---@param Base Weapon the class it extends
---@param bones string[]
---@param seconds number how long after the last one
function Reloading(Base, bones, seconds)
    local function Reload(unit)
        WaitSeconds(seconds)
        for _, bone in ipairs(bones) do
            unit:ShowBone(bone, true)
        end
    end

    return ClassWeapon(Base) {
        OnWeaponFired = function(self)
            Base.OnWeaponFired(self)
            self.unit.Trash:Add(ForkThread(Reload, self.unit))
        end,
    }
end

-- How much faster than another engineer theirs reclaim.
local ReclaimSpeed = 1.25

--- An engineer that reclaims fast, with the claw at `Claw_Tip`, and crosses water as it is.
---@param Base ConstructionUnit the class it extends
---@param Lean fun(unit: Unit, out: boolean) moves the claw out over what's reclaimed, or back
function Salvaging(Base, Lean)
    return ClassUnit(Base) {
        --- FAF's engineers fold their tracks away on water. These just float.
        TransformThread = function(self, water)
        end,

        GetReclaimCosts = function(self, target)
            local time, energy, mass = Base.GetReclaimCosts(self, target)
            return time / ReclaimSpeed, energy, mass
        end,

        OnStartReclaim = function(self, target)
            Base.OnStartReclaim(self, target)
            Lean(self, true)
        end,

        OnStopReclaim = function(self, target)
            Base.OnStopReclaim(self, target)
            if not self.Dead then
                Lean(self, false)
            end
        end,

        CreateReclaimEffects = function(self, target)
            EffectUtilities.PlayReclaimEffects(self, target, { 'Claw_Tip' }, self.ReclaimEffectsBag)
        end,
    }
end
