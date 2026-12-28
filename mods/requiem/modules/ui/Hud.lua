-- The panel at the top: where the player is in the run, and what they have to do.

local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local Style = import('/mods/requiem/modules/ui/Style.lua')
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

-- Below the game's own tabs.
local Top = 82
local Width = 400

local Panel

-- Where the sector's goal is, if it's somewhere.
local Place

local function OnClick(self, event)
    if event.Type == 'ButtonPress' and Place then
        local camera = GetCamera('WorldCamera')
        camera:MoveTo(Place, { camera:SaveSettings().Heading, 1.2, 0 }, 90, 0.5)
        return true
    end
    return false
end

local function CreatePanel(parent)
    local panel = Style.Panel(parent)
    Layouter(panel):AtTopCenterIn(parent, Top):Width(Width):Height(74):Over(parent, 10):End()
    panel.HandleEvent = OnClick

    local above
    local function Line(size, font)
        local line = UIUtil.CreateText(panel, '', size, font, true)
        local layout = Layouter(line):AtHorizontalCenterIn(panel):Over(panel, 5):DisableHitTest()
        if above then
            layout:AnchorToBottom(above, 3):End()
        else
            layout:AtTopIn(panel, -4):End()
        end
        above = line
        return line
    end
    panel.Name = Line(17, UIUtil.titleFont)
    panel.Text = Line(12, UIUtil.bodyFont)
    panel.Goal = Line(16, UIUtil.bodyFont)
    panel.Wave = Line(12, UIUtil.bodyFont)
    panel.Text:SetColor(Style.Grey)
    panel.Wave:SetColor(Style.Grey)
    return panel
end

local function Set(name, text, goal, colour, wave)
    Panel.Name:SetText(name)
    Panel.Text:SetText(text)
    Panel.Goal:SetText(goal)
    Panel.Goal:SetColor(colour)
    Panel.Wave:SetText(wave)
end

local Phases = {}

function Phases.sector(run, name)
    local sector = run.Sector
    local wave = sector.Wave == 0 and 'First wave in ' or 'Wave ' .. sector.Wave .. ' sent, next in '
    Set(name, sector.Text .. (Place and '  (Click to see where.)' or ''), sector.Goal, Style.Yellow, wave .. sector.NextWave)
end

function Phases.reward(run, name)
    Set(name, 'Your commander is safe.', 'Sector won', Style.Green, 'The gate opens when everyone has chosen.')
end

function Phases.gate(run, name)
    Set(name, 'Your upgrades and your base stay behind.', 'Gating out in ' .. run.Seconds, Style.Green, '')
end

function Phases.won(run, name)
    Set(name, 'You beat the last sector.', 'Run complete', Style.Green, '')
end

function Phases.lost(run, name)
    Set(name, 'You reached sector ' .. run.Number .. ' of ' .. run.Count .. '.', 'Run lost', Style.Red, '')
end

--- The text on screen, for tests/engine.
---@return string
function Text()
    return Panel and Panel.Name:GetText() .. ' | ' .. Panel.Goal:GetText() or ''
end

function Show(parent, run)
    if not Panel then
        Panel = CreatePanel(parent)
    end
    local show = Phases[run.Phase]
    if show then
        Place = run.Phase == 'sector' and run.Sector.Place or nil
        show(run, 'Sector ' .. run.Number .. ' of ' .. run.Count .. ': ' .. run.Sector.Name)
    end
end
