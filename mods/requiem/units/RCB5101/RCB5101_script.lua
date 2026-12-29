-- The Reclaimed's wall section, the Barricade. It looks one of three ways, and lies along its neighbours.

local TWallStructureUnit = import('/lua/terranunits.lua').TWallStructureUnit

local Looks = 3

--- Which way it looks, from where it stands, so that it's the same in everyone's game.
local function LookOf(self)
    local x, _, z = self:GetPositionXYZ()
    return math.mod(math.floor(x) * 2 + math.floor(z), Looks) + 1
end

RCB5101 = ClassUnit(TWallStructureUnit) {
    OnCreate = function(self)
        TWallStructureUnit.OnCreate(self)
        self:ShowOne()
    end,

    --- FAF hides a building and shows it again when its construction starts.
    ShowBone = function(self, bone, children)
        TWallStructureUnit.ShowBone(self, bone, children)
        self:ShowOne()
    end,

    ShowOne = function(self)
        local look = LookOf(self)
        for number = 1, Looks do
            if number ~= look then
                self:HideBone('Look_' .. number, true)
            end
        end
    end,

    OnAdjacentTo = function(self, adjacentUnit, triggerUnit)
        TWallStructureUnit.OnAdjacentTo(self, adjacentUnit, triggerUnit)
        if self.Turned or not EntityCategoryContains(categories.WALL, adjacentUnit) then
            return
        end
        local x, _, z = self:GetPositionXYZ()
        local otherX, _, otherZ = adjacentUnit:GetPositionXYZ()
        if math.abs(otherZ - z) > math.abs(otherX - x) then
            self.Turned = CreateRotator(self, 'Turn', 'y', 90, 9999)
            self.Trash:Add(self.Turned)
        end
    end,
}

TypeClass = RCB5101
