-- The button for the airlift relic, beside the panel at the top: how long until one can be called, and
-- once it can, a click on it and then one on the ground call it there.

local Bitmap = import('/lua/maui/bitmap.lua').Bitmap
local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local Style = import('/mods/requiem/modules/ui/Style.lua')
local Tooltip = import('/lua/ui/game/tooltip.lua')
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

local Aim

-- The button. Only tests/engine reads it from outside.
Button = false

local Ready = false

--- Stops waiting for a click on the ground.
local function StopAiming()
    if Aim then
        Aim:Destroy()
        Aim = nil
        GetCursor():Reset()
    end
end

--- Asks the sim for one.
---@param at Vector
function Call(at)
    SimCallback({ Func = 'RequiemAirlift', Args = { Location = at } })
    PlaySound(Sound({ Bank = 'Interface', Cue = 'UI_Menu_MouseDown_Sml' }))
end

--- Waits for a click on the ground. The left button says where, and the right one never mind.
local function StartAiming()
    -- On the view of the world, so that what isn't a click still gets there.
    local view = import('/lua/ui/game/worldview.lua').viewLeft or GetFrame(0)
    Aim = Bitmap(view)
    Aim:SetSolidColor('00000000')
    Layouter(Aim):Fill(view):Over(view, 1):End()
    local help = UIUtil.CreateText(Aim, 'Click where it should land. Right-click to leave it.', 16, UIUtil.bodyFont, true)
    Layouter(help):AtHorizontalCenterIn(Aim):FromBottomIn(Aim, 0.25):Color(Style.Theme().accent):DisableHitTest():End()
    Aim.HandleEvent = function(self, event)
        if event.Type == 'MouseEnter' or event.Type == 'MouseMotion' then
            GetCursor():SetTexture(UIUtil.GetCursor('RULEUCC_Transport'))
            return true
        elseif event.Type == 'ButtonPress' then
            local at = event.Modifiers.Left and GetMouseWorldPos()
            StopAiming()
            if at then
                Call(at)
            end
            return true
        end
        return false
    end
end

local function CreateButton(parent)
    local theme = Style.Theme()
    local button = Bitmap(parent)
    button:SetSolidColor(theme.card)
    Layouter(button):AtTopCenterIn(parent, 74, 300):Width(112):Height(24):Over(parent, 20):End()
    button.Frame = Style.Frame(button, theme.line)
    Layouter(Style.Icon(button, 'airlift', theme.accent, 18)):AtLeftIn(button, 5):AtVerticalCenterIn(button):End()
    button.Label = UIUtil.CreateText(button, '', 13, UIUtil.bodyFont, true)
    Layouter(button.Label):AtLeftIn(button, 28):AtVerticalCenterIn(button):Over(button, 5):DisableHitTest():End()
    button.HandleEvent = function(self, event)
        if event.Type == 'MouseEnter' and Ready then
            self:SetSolidColor(theme.over)
        elseif event.Type == 'MouseExit' then
            self:SetSolidColor(theme.card)
        elseif event.Type == 'ButtonPress' then
            if Aim then
                StopAiming()
            elseif Ready then
                StartAiming()
            end
        else
            return false
        end
        return true
    end
    Tooltip.AddControlTooltip(button, { text = 'Airlift', body = 'Click here, and then where the transport should land.' })
    return button
end

--- Takes the button away for as long as the camera shows something.
---@param filming boolean
function SetFilming(filming)
    if Button and filming then
        Button:Hide()
        StopAiming()
    elseif Button then
        Button:Show()
    end
end

--- Whether the next click on the ground calls one, for tests/engine.
---@return boolean
function IsAiming()
    return Aim ~= nil
end

--- What's on the button, for tests/engine.
---@return string
function Text()
    return Button and Button.Label:GetText() or ''
end

---@param parent Control
---@param seconds number? until the next one can be called, or nil without the relic, or where there's no fight
function Show(parent, seconds)
    if not seconds then
        StopAiming()
        if Button then
            Tooltip.DestroyMouseoverDisplay()
            Button:Destroy()
            Button = false
        end
        return
    end
    Button = Button or CreateButton(parent)
    Ready = seconds == 0
    Button.Label:SetText(Ready and 'Airlift' or string.format('%d:%02d', math.floor(seconds / 60), math.mod(seconds, 60)))
    Button.Label:SetColor(Ready and Style.Theme().accent or Style.Grey)
    Style.Recolour(Button.Frame, Ready and Style.Theme().accent or Style.Theme().line)
end
