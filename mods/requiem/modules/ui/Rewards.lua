-- The reward screen: up to three cards, one of which the player takes.

local Bitmap = import('/lua/maui/bitmap.lua').Bitmap
local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local Style = import('/mods/requiem/modules/ui/Style.lua')
local TextArea = import('/lua/ui/controls/textarea.lua').TextArea
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

local CardWidth, CardHeight, Gap = 220, 150, 12
local CardColour, OverColour = 'cc1c2a30', 'cc35505c'

local Panel

-- The cards on screen, from the left. Only tests/engine reads it from outside.
Cards = {}

-- The offer on screen, or the one just answered: the sim may send it once more before it hears.
local Shown

local function CreateCard(panel, number, choice, i)
    local card = Bitmap(panel)
    card:SetSolidColor(CardColour)

    local name = UIUtil.CreateText(card, choice.Name, 17, UIUtil.titleFont, true)
    Layouter(name):AtTopCenterIn(card, 14):Over(card, 5):DisableHitTest():End()

    local text = TextArea(card, CardWidth - 28, 80)
    Layouter(text):AtTopCenterIn(card, 46):Over(card, 5):DisableHitTest():End()
    text:SetFont(UIUtil.bodyFont, 14)
    text:SetColors(Style.Grey, '00000000', Style.Grey, '00000000')
    text:SetText(choice.Text)

    local take = UIUtil.CreateText(card, 'Take', 14, UIUtil.titleFont, true)
    Layouter(take):AtBottomCenterIn(card, 10):Over(card, 5):DisableHitTest():Color(Style.Yellow):End()

    card.HandleEvent = function(self, event)
        if event.Type == 'MouseEnter' then
            self:SetSolidColor(OverColour)
            PlaySound(Sound({ Bank = 'Interface', Cue = 'UI_Menu_Rollover_Sml' }))
        elseif event.Type == 'MouseExit' then
            self:SetSolidColor(CardColour)
        elseif event.Type == 'ButtonPress' then
            PlaySound(Sound({ Bank = 'Interface', Cue = 'UI_Menu_MouseDown_Sml' }))
            SimCallback({ Func = 'RequiemPick', Args = { Number = number, Choice = i } })
            Close()
        else
            return false
        end
        return true
    end
    return card
end

local function CreatePanel(parent, offer, owned)
    local count = table.getn(offer.Choices)
    local panel = Style.Panel(parent)
    Layouter(panel):AtCenterIn(parent, -40)
        :Width(count * CardWidth + (count + 1) * Gap):Height(CardHeight + 84):Over(parent, 50):End()

    local title = UIUtil.CreateText(panel, offer.Title, 22, UIUtil.titleFont, true)
    Layouter(title):AtTopCenterIn(panel, 0):Over(panel, 5):DisableHitTest():End()

    Cards = {}
    for i, choice in ipairs(offer.Choices) do
        Cards[i] = CreateCard(panel, offer.Number, choice, i)
        Layouter(Cards[i])
            :AtLeftTopIn(panel, Gap + (i - 1) * (CardWidth + Gap), 38)
            :Width(CardWidth):Height(CardHeight):Over(panel, 5):End()
    end

    local have = 'You have: ' .. (table.getn(owned) == 0 and 'nothing yet' or table.concat(owned, ', '))
    local list = TextArea(panel, count * CardWidth, 40)
    Layouter(list):AtBottomCenterIn(panel, -2):Over(panel, 5):DisableHitTest():End()
    list:SetFont(UIUtil.bodyFont, 13)
    list:SetColors(Style.Grey, '00000000', Style.Grey, '00000000')
    list:SetText(have)
    return panel
end

function Close()
    if Panel then
        Panel:Destroy()
        Panel = nil
        Cards = {}
    end
end

---@param offer table? what `Describe` in modules/sim/Rewards.lua returns
---@param owned string[]? the names of what the player has
function Show(parent, offer, owned)
    if not offer then
        Close()
    elseif offer.Number ~= Shown then
        Close()
        Shown = offer.Number
        Panel = CreatePanel(parent, offer, owned)
    end
end
