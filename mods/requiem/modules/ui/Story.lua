-- What's said during a fight of the campaign: a line at a time, under the panel at the top. The sim
-- decides which and for how long (modules/sim/Story.lua).

local Hud = import('/mods/requiem/modules/ui/Hud.lua')
local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local Style = import('/mods/requiem/modules/ui/Style.lua')
local TextArea = import('/lua/ui/controls/textarea.lua').TextArea
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

local Width = 470
local LettersInLine, LineHeight = 62, 18

-- FOREMAN isn't anybody's faction, so it has a colour of its own: rust.
local Colours = { FOREMAN = 'ffe08a4a' }

local Panel

-- The line on screen: its number, and for tests/engine, what it says.
local Shown
Text = ''

---@param line { Number: number, Who: string, Text: string }?
function Show(parent, line)
    if Shown == (line and line.Number) then
        return
    end
    Shown = line and line.Number
    Text = line and line.Who .. ': ' .. line.Text or ''
    if Panel then
        Panel:Destroy()
        Panel = nil
    end
    if not line then
        return
    end
    local theme = Style.Theme()
    local colour = Colours[line.Who] or theme.accent
    local height = math.ceil(string.len(line.Text) / LettersInLine) * LineHeight + 24
    Panel = Style.Panel(parent)
    -- Over the cards (modules/ui/Screens.lua), which reach up to here on a small screen.
    Layouter(Panel):AtHorizontalCenterIn(parent):Width(Width):Height(height):Over(parent, 70):DisableHitTest():End()
    Panel.Top:Set(function() return parent.Top() + LayoutHelpers.ScaleNumber(Hud.Below()) end)
    local back = Style.Block(Panel, theme.dark, 1)
    back:SetAlpha(0.85)
    Layouter(back):Fill(Panel):End()
    Layouter(Style.Block(Panel, colour, 3)):AtLeftTopIn(Panel, 2, 2):AtBottomIn(Panel, 2):Width(3):End()
    local who = UIUtil.CreateText(Panel, line.Who, 13, UIUtil.titleFont, true)
    Layouter(who):AtLeftTopIn(Panel, 14, 0):Over(Panel, 5):DisableHitTest():Color(colour):End()
    local text = TextArea(Panel, Width - 28, height - 20)
    text:SetFont(UIUtil.bodyFont, 14)
    text:SetColors(Style.White, '00000000', Style.White, '00000000')
    text:SetText(line.Text)
    Layouter(text):AtLeftTopIn(Panel, 14, 18):Over(Panel, 5):DisableHitTest():End()
    PlaySound(Sound({ Bank = 'Interface', Cue = 'UI_Tab_Rollover_02' }))
end
