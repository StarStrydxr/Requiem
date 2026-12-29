-- What the mod's screens share: colours, panels and icons, in the style of the player's faction.
-- What each faction's style is, is data: /mods/requiem/data/factions.lua.

local Bitmap = import('/lua/maui/bitmap.lua').Bitmap
local Factions = import('/mods/requiem/data/factions.lua')
local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local NinePatch = import('/lua/ui/controls/ninepatch.lua')
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

White, Grey, Yellow, Green, Red = 'ffffffff', 'ffb4c0c4', 'ffffcc33', 'ff66dd77', 'ffff6655'

--- The style of whoever is playing here. A replay's viewer gets the UEF's.
---@return table one of the entries in data/factions.lua
function Theme()
    local army = GetArmiesTable().armiesTable[GetFocusArmy()]
    return Factions.Of(army and army.faction and army.faction + 1 or 1)
end

--- A panel with a border of FAF's own, which has one for each faction.
---@class RequiemPanel : NinePatch
Panel = ClassUI(NinePatch.NinePatch) {
    __init = function(self, parent, border)
        NinePatch.InitStd(self, parent, border or '/game/filter-ping-list-panel/panel')
    end,
}

--- One of the mod's icons (dev/icons.py), in a colour.
---@param name string a file in textures/icons
function Icon(parent, name, colour, size)
    local icon = Bitmap(parent, '/mods/requiem/textures/icons/' .. name .. '.dds')
    icon:SetColorMask(colour)
    Layouter(icon):Width(size):Height(size):Over(parent, 3):DisableHitTest():End()
    return icon
end

--- The emblem of the player's faction.
function Emblem(parent, size)
    local emblem = Bitmap(parent, UIUtil.UIFile('/faction_icon-lg/' .. Theme().icon .. '_ico.dds'))
    Layouter(emblem):Width(size):Height(size):Over(parent, 3):DisableHitTest():End()
    return emblem
end

--- A plain rectangle.
function Block(parent, colour, over)
    local block = Bitmap(parent)
    block:SetSolidColor(colour)
    Layouter(block):Over(parent, over or 1):DisableHitTest():End()
    return block
end

--- Four thin lines around something.
---@return Bitmap[] sides
function Frame(parent, colour)
    local sides = {}
    for i = 1, 4 do
        sides[i] = Block(parent, colour, 2)
    end
    Layouter(sides[1]):AtLeftTopIn(parent):AtRightIn(parent):Height(1):End()
    Layouter(sides[2]):AtLeftBottomIn(parent):AtRightIn(parent):Height(1):End()
    Layouter(sides[3]):AtLeftTopIn(parent):AtBottomIn(parent):Width(1):End()
    Layouter(sides[4]):AtRightTopIn(parent):AtBottomIn(parent):Width(1):End()
    return sides
end

function Recolour(blocks, colour)
    for _, block in ipairs(blocks) do
        block:SetSolidColor(colour)
    end
end
