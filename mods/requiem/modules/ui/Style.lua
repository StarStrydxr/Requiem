-- What the mod's screens share.

local NinePatch = import('/lua/ui/controls/ninepatch.lua')

White, Grey, Yellow, Green, Red = 'ffffffff', 'ffb4c0c4', 'ffffcc33', 'ff66dd77', 'ffff6655'

--- A panel with the border of FAF's own small panels, in the player's faction style.
---@class RequiemPanel : NinePatch
Panel = ClassUI(NinePatch.NinePatch) {
    __init = function(self, parent)
        NinePatch.InitStd(self, parent, '/game/filter-ping-list-panel/panel')
    end,
}
