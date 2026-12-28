-- The panel at the top: where the player is in the run, and what they have to do.

local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local Kinds = import('/mods/requiem/data/route.lua').Kinds
local Stops = import('/mods/requiem/data/route.lua').Stops
local Style = import('/mods/requiem/modules/ui/Style.lua')
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

-- Below the game's own tabs.
local Top = 82
local Width = 440

local Panel

-- Where the fight's goal is, if it's somewhere.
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
    Layouter(panel):AtTopCenterIn(parent, Top):Width(Width):Height(92):Over(parent, 10):End()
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
    panel.Bonus = Line(12, UIUtil.bodyFont)
    panel.Rest = Line(12, UIUtil.bodyFont)
    panel.Text:SetColor(Style.Grey)
    panel.Rest:SetColor(Style.Grey)
    return panel
end

local function Set(text, goal, colour, bonus, bonusColour)
    Panel.Text:SetText(text)
    Panel.Goal:SetText(goal)
    Panel.Goal:SetColor(colour)
    Panel.Bonus:SetText(bonus or '')
    Panel.Bonus:SetColor(bonusColour or Style.Grey)
end

--- What to say while the others are still choosing. Alone, that's only for a moment.
local function Waiting(run)
    local count = 0
    for _ in run.Players do
        count = count + 1
    end
    return count > 1 and 'Waiting for the others' or 'Moving on'
end

local Phases = {}

function Phases.sector(run, player)
    local fight = run.Fight
    local colour = fight.BonusState == 'done' and Style.Green or fight.BonusState == 'failed' and Style.Red or Style.Grey
    local text = player and player.Fallen and 'Your commander fell. Your team can still win this.' or fight.Text
    Set(text .. (Place and '  (Click to see where.)' or ''), fight.Goal, Style.Yellow, fight.Bonus, colour)
end

function Phases.stop(run, player)
    Set(player and player.Fallen and 'A new commander arrives at the next gate.' or 'Your commander is safe.', player and not player.Screen and Waiting(run) or Kinds[run.Kind].name, Style.Green)
end

function Phases.route(run, player)
    Set('Everyone votes. A tie is broken at random.', player and not player.Screen and Waiting(run) or 'Choose where to go', Style.Green)
end

function Phases.gate(run)
    Set('Your upgrades and your base stay behind.', 'Gating out in ' .. run.Seconds, Style.Green)
end

function Phases.waiting(run)
    Set('', 'Waiting for the saved run', Style.Yellow)
end

function Phases.won(run)
    Set(run.Result, run.LastAct and 'You won' or 'Act complete', Style.Green)
end

function Phases.lost(run)
    Set(run.Result, 'Run lost', Style.Red)
end

function Phases.refused(run)
    Set(run.Result, "This run can't be continued here", Style.Red)
end

--- The text on screen, for tests/engine.
---@return string
function Text()
    return Panel and Panel.Name:GetText() .. ' | ' .. Panel.Goal:GetText() .. ' | ' .. Panel.Rest:GetText() or ''
end

function Show(parent, run, player)
    if not Panel then
        Panel = CreatePanel(parent)
    end
    local show = Phases[run.Phase]
    if not show then
        return
    end
    Place = run.Phase == 'sector' and run.Fight.Place or nil
    local where = 'Act ' .. run.Act .. ', stop ' .. run.Route.Stop .. ' of ' .. table.getn(Stops)
    Panel.Name:SetText(where .. (run.Phase == 'sector' and ': ' .. run.Fight.Name or ''))
    show(run, player)

    local rest = {}
    if run.Phase == 'sector' then
        table.insert(rest, run.Fight.Fighting > 0 and 'Next wave in ' .. run.Fight.NextWave or 'No more waves')
        if run.Fight.Opponents > 1 then
            table.insert(rest, run.Fight.Fighting .. ' of ' .. run.Fight.Opponents .. ' opponents left')
        end
    end
    if player then
        table.insert(rest, player.Rq .. ' RQ')
        if player.Fragments > 0 then
            table.insert(rest, 'RAS fragments: ' .. player.Fragments .. ' of 3')
        end
    end
    Panel.Rest:SetText(table.concat(rest, '   '))
end
