-- The panel at the top: where the player is in the run, and what they have to do.

local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local Data = import('/mods/requiem/data/route.lua')
local Style = import('/mods/requiem/modules/ui/Style.lua')
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

-- Below the game's own tabs.
local Top = 82
local Width = 470

local Names = { roguelike = 'Roguelike', expedition = 'Expedition', campaign = 'Campaign' }

local Panel

-- Where a click on the panel goes: the fight's goal, or else the enemy's base.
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
    local theme = Style.Theme()
    local panel = Style.Panel(parent)
    Layouter(panel):AtTopCenterIn(parent, Top):Width(Width):Height(94):Over(parent, 10):End()
    panel.HandleEvent = OnClick

    local back = Style.Block(panel, theme.dark, 1)
    back:SetAlpha(0.75)
    Layouter(back):Fill(panel):End()
    Layouter(Style.Emblem(panel, 34)):AtLeftTopIn(panel, 2, -4):End()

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
    local rule = Style.Block(panel, theme.line, 3)
    Layouter(rule):AnchorToBottom(panel.Name, 1):AtLeftIn(panel, 44):AtRightIn(panel, 44):Height(1):End()
    panel.Text = Line(12, UIUtil.bodyFont)
    panel.Goal = Line(16, UIUtil.bodyFont)
    panel.Bonus = Line(12, UIUtil.bodyFont)
    panel.Rest = Line(12, UIUtil.bodyFont)
    panel.Name:SetColor(theme.accent)
    panel.Text:SetColor(Style.Grey)
    panel.Rest:SetColor(Style.White)
    Layouter(Style.Icon(panel, 'coins', theme.accent, 18)):AtLeftBottomIn(panel, 4, -2):End()
    panel.Coins = UIUtil.CreateText(panel, '', 13, UIUtil.bodyFont, true)
    Layouter(panel.Coins):AtLeftBottomIn(panel, 26, 0):Over(panel, 5):DisableHitTest():Color(theme.accent):End()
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

--- Which way somebody has to go, in words.
---@param from Vector
---@param to Vector
function Direction(from, to)
    local names = { 'east', 'south-east', 'south', 'south-west', 'west', 'north-west', 'north', 'north-east' }
    local angle = math.atan2(to[3] - from[3], to[1] - from[1])
    return names[math.mod(math.floor(angle / (math.pi / 4) + 0.5) + 8, 8) + 1]
end

--- Where the player is in the run. An act is a chapter in the campaign, which has a name.
local function Where(run)
    local stops = table.getn(Data.StopsOf(run.Route.Length, run.Route.Campaign and run.Act))
    local act = run.Mode == 'campaign' and 'Chapter ' or 'Act '
    return act .. run.Act .. ' of ' .. run.Acts .. ', stop ' .. run.Route.Stop .. ' of ' .. stops
end

local Phases = {}

function Phases.starting(run)
    Set('', 'Opening the gate', Style.Yellow)
end

function Phases.muster(run, player)
    Set(Names[run.Mode] .. (table.getn(run.Burdens) > 0 and '. Burdens: ' .. table.concat(run.Burdens, ', ') or ''),
        player and not player.Screen and Waiting(run) or 'Get ready', Style.Green)
end

function Phases.debrief(run)
    Set(Names[run.Mode], 'Your decision', Style.Yellow)
end

function Phases.sector(run, player)
    local fight = run.Fight
    local colour = fight.BonusState == 'done' and Style.Green or fight.BonusState == 'failed' and Style.Red or Style.Grey
    local text = player and player.Fallen and 'Your commander fell. Your team can still win this.' or fight.Text
    Set(text, fight.Goal, Style.Yellow, fight.Bonus, colour)
end

function Phases.stop(run, player)
    local says = Style.Theme().says
    Set(player and player.Fallen and 'A new commander arrives at the next gate.' or says.stop .. '. Your commander is safe.',
        player and not player.Screen and Waiting(run) or Data.Kinds[run.Kind].name, Style.Green)
end

function Phases.route(run, player)
    Set('Everyone votes. A tie is broken at random.', player and not player.Screen and Waiting(run) or 'Choose where to go', Style.Green)
end

function Phases.gate(run)
    Set('Your upgrades and your base stay behind.', Style.Theme().says.gate .. ' ' .. run.Seconds, Style.Green)
end

function Phases.waiting(run)
    Set('', 'Waiting for the saved run', Style.Yellow)
end

function Phases.won(run, player)
    Set(run.Result, run.Act == run.Acts and 'You won' or 'Act complete', Style.Green, player and player.News, Style.Yellow)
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
    return Panel and Panel.Name:GetText() .. ' | ' .. Panel.Goal:GetText() .. ' | ' .. Panel.Rest:GetText() .. ' | ' .. Panel.Coins:GetText() or ''
end

function Show(parent, run, player)
    if not Panel then
        Panel = CreatePanel(parent)
    end
    local show = Phases[run.Phase]
    if not show then
        return
    end
    local arrival = run.Phase == 'sector' and player and player.Arrival
    Place = run.Phase == 'sector' and (run.Fight.Place or arrival and arrival.Enemy) or nil
    Panel.Name:SetText(Where(run) .. (run.Phase == 'sector' and ': ' .. run.Fight.Name or ''))
    show(run, player)

    local rest = {}
    if run.Phase == 'sector' then
        if arrival then
            table.insert(rest, 'Enemy base: ' .. Direction(arrival.At, arrival.Enemy))
        end
        table.insert(rest, run.Fight.Fighting > 0 and 'Next wave in ' .. run.Fight.NextWave or 'No more waves')
        if run.Fight.Opponents > 1 then
            table.insert(rest, run.Fight.Fighting .. ' of ' .. run.Fight.Opponents .. ' opponents left')
        end
    end
    if player and player.Fragments > 0 then
        table.insert(rest, 'RAS fragments: ' .. player.Fragments .. ' of ' .. run.FragmentsForRas)
    end
    if table.getn(run.Burdens) > 0 and run.Phase ~= 'muster' then
        table.insert(rest, 'Burdens: ' .. table.getn(run.Burdens))
    end
    Panel.Rest:SetText(table.concat(rest, '    '))
    Panel.Coins:SetText(player and player.Coins .. ' CC' or '')
end
