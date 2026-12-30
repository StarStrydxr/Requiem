-- The panel at the top: where the player is in the run, and what they have to do. It can be made small,
-- to a line with only the goal, and it's gone while the camera shows something (modules/ui/Camera.lua).

local Bitmap = import('/lua/maui/bitmap.lua').Bitmap
local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local LazyVar = import('/lua/lazyvar.lua')
local Data = import('/mods/requiem/data/route.lua')
local Prefs = import('/lua/user/prefs.lua')
local Style = import('/mods/requiem/modules/ui/Style.lua')
local Tooltip = import('/lua/ui/game/tooltip.lua')
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

-- Below the game's own tabs.
local Top = 82
local Width, Height = 470, 94
local SmallWidth, SmallHeight = 390, 16

-- How far the border of a panel reaches beyond it, with some room.
local Border = 38

-- What the player's profile remembers it by.
local SmallKey = 'RequiemPanelSmall'

local Names = { roguelike = 'Roguelike', expedition = 'Expedition', campaign = 'Campaign' }

-- The whole panel, and the small one.
local Panel, Small

-- Whether the player wants the small one, and whether the camera is showing something.
local IsSmall, IsFilming = false, false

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

--- Shows the one of the two panels that should be there, or neither.
local function Refresh()
    if IsFilming or IsSmall then
        Panel:Hide()
    else
        Panel:Show()
    end
    if IsFilming or not IsSmall then
        Small:Hide()
    else
        Small:Show()
    end
end

--- How far down the screen the panel reaches, or will when it's back. A LazyVar, so that what's below it
--- moves with it.
Below = LazyVar.Create(0)

local function Resize(small)
    IsSmall = small
    Below:Set(Top + Border + (small and SmallHeight or Height))
end

--- Makes the panel small, or whole again.
---@param small boolean
function SetSmall(small)
    Resize(small)
    Prefs.SetToCurrentProfile(SmallKey, small)
    SavePreferences()
    Refresh()
end

--- Takes the panel away for as long as the camera shows something.
---@param filming boolean
function SetFilming(filming)
    IsFilming = filming
    if Panel then
        Refresh()
    end
end

--- A small square button: a line to make the panel small, or a cross for the whole one.
local function CreateSizeButton(panel, small)
    local theme = Style.Theme()
    local button = Bitmap(panel)
    button:SetSolidColor(theme.card)
    local frame = Style.Frame(button, theme.line)
    Layouter(Style.Block(button, theme.accent, 3)):AtCenterIn(button):Width(8):Height(2):End()
    if not small then
        Layouter(Style.Block(button, theme.accent, 3)):AtCenterIn(button):Width(2):Height(8):End()
    end
    button.HandleEvent = function(self, event)
        if event.Type == 'MouseEnter' then
            self:SetSolidColor(theme.over)
            Style.Recolour(frame, theme.accent)
        elseif event.Type == 'MouseExit' then
            self:SetSolidColor(theme.card)
            Style.Recolour(frame, theme.line)
        elseif event.Type == 'ButtonPress' then
            PlaySound(Sound({ Bank = 'Interface', Cue = 'UI_Menu_MouseDown_Sml' }))
            Tooltip.DestroyMouseoverDisplay()
            SetSmall(small)
        else
            return false
        end
        return true
    end
    Tooltip.AddControlTooltip(button, small and { text = 'Minimise', body = 'Leaves a line with your goal.' } or { text = 'Show everything', body = 'Where you are in the run, the bonus goal, and what comes next.' })
    return button
end

local function CreateBack(parent, width, height)
    local panel = Style.Panel(parent)
    Layouter(panel):AtTopCenterIn(parent, Top):Width(width):Height(height):Over(parent, 10):End()
    panel.HandleEvent = OnClick
    local back = Style.Block(panel, Style.Theme().dark, 1)
    back:SetAlpha(0.75)
    Layouter(back):Fill(panel):End()
    return panel
end

local function CreateSmall(parent)
    local panel = CreateBack(parent, SmallWidth, SmallHeight)
    Layouter(Style.Emblem(panel, 20)):AtLeftIn(panel, 2):AtVerticalCenterIn(panel):End()
    panel.Goal = UIUtil.CreateText(panel, '', 14, UIUtil.bodyFont, true)
    Layouter(panel.Goal):AtCenterIn(panel):Over(panel, 5):DisableHitTest():End()
    Layouter(CreateSizeButton(panel, false)):AtRightIn(panel, 0):AtVerticalCenterIn(panel):Width(16):Height(16):Over(panel, 6):End()
    return panel
end

local function CreatePanel(parent)
    local theme = Style.Theme()
    local panel = CreateBack(parent, Width, Height)
    Layouter(Style.Emblem(panel, 34)):AtLeftTopIn(panel, 2, -4):End()
    Layouter(CreateSizeButton(panel, true)):AtRightTopIn(panel, 0, -2):Width(16):Height(16):Over(panel, 6):End()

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
    Small.Goal:SetText(goal)
    Small.Goal:SetColor(colour)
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

function Phases.vote(run, player)
    Set('Everyone votes. A tie is broken at random.', player and not player.Screen and Waiting(run) or 'Choose the next map', Style.Green)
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

--- Which panel is on screen, for tests/engine.
---@return 'whole' | 'small' | nil
function Shown()
    return Panel and (not Panel:IsHidden() and 'whole' or not Small:IsHidden() and 'small') or nil
end

--- The text on the whole panel, for tests/engine.
---@return string
function Text()
    return Panel and Panel.Name:GetText() .. ' | ' .. Panel.Goal:GetText() .. ' | ' .. Panel.Rest:GetText() .. ' | ' .. Panel.Coins:GetText() or ''
end

function Show(parent, run, player)
    if not Panel then
        Panel = CreatePanel(parent)
        Small = CreateSmall(parent)
        Resize(Prefs.GetFromCurrentProfile(SmallKey) == true)
        Refresh()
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
        if run.Fight.Help then
            table.insert(rest, 'Reinforcements in ' .. run.Fight.Help)
        end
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
