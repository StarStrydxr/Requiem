-- The debug panel: a window of buttons for modules/sim/Debug.lua, with the last lines of Requiem's
-- log. It opens with the small "Debug" button beside the panel at the top.

local Bitmap = import('/lua/maui/bitmap.lua').Bitmap
local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local Style = import('/mods/requiem/modules/ui/Style.lua')
local UIUtil = import('/lua/ui/uiutil.lua')
local Window = import('/lua/maui/window.lua').Window
local Layouter = LayoutHelpers.ReusedLayoutFor

local Modules = import('/mods/requiem/data/modules.lua').Modules
local Relics = import('/mods/requiem/data/relics.lua').Relics
local Technologies = import('/mods/requiem/data/tech.lua').Technologies

local ButtonColour, OverColour = 'cc22333a', 'cc4a6a78'
local ColumnWidth, RowHeight, Gap = 142, 18, 2
local LogLines, LogWidth = 8, 100

-- What the first column's buttons say, and the command each sends.
Commands = {
    { 'Win this fight', 'win' },
    { 'Lose the run', 'lose' },
    { 'Go to the next fight', 'gate' },
    { 'Restart this fight', 'again' },
    { 'The Reclaimed on/off', 'reclaimed' },
    { 'Skip 30 seconds', 'skip' },
    { 'Everyone sends a wave', 'wave' },
    { 'Kill every enemy', 'kill' },
    { 'Fill mass and energy', 'resources' },
    { 'Commander safe on/off', 'safe' },
    { 'Commander to 20%', 'hurt' },
    { '200 Coalition Coins', 'coins' },
    { 'A RAS fragment', 'fragment' },
    { 'Service and a burden', 'service' },
    { 'Write state to the log', 'dump' },
}

local Panel, OpenButton

-- The panel's buttons, by their command and id. Only tests/engine reads it from outside.
Rows = {}

local function CreateRow(parent, label, command, id)
    local row = Bitmap(parent)
    row:SetSolidColor(ButtonColour)
    local text = UIUtil.CreateText(row, label, 12, UIUtil.bodyFont)
    Layouter(text):AtLeftCenterIn(row, 5):Over(row, 5):DisableHitTest():End()
    row.HandleEvent = function(self, event)
        if event.Type == 'MouseEnter' then
            self:SetSolidColor(OverColour)
        elseif event.Type == 'MouseExit' then
            self:SetSolidColor(ButtonColour)
        elseif event.Type == 'ButtonPress' then
            SimCallback({ Func = 'RequiemDebug', Args = { Command = command, Id = id } })
        else
            return false
        end
        return true
    end
    return row
end

local function CreatePanel(parent)
    local rows = math.max(table.getn(Commands), table.getn(Technologies), table.getn(Relics), table.getn(Modules)) + 1
    local width = 4 * ColumnWidth + 5 * 6 + 14
    local height = rows * (RowHeight + Gap) + (LogLines + 1) * 14 + 58
    -- Beside the minimap. It can be dragged, and opens where it was left.
    local left, top = 250, 180
    local window = Window(GetFrame(0), 'Requiem debugging', nil, false, false, true, false, 'requiem_debug',
        { Left = left, Top = top, Right = left + width, Bottom = top + height })
    LayoutHelpers.DepthOverParent(window, parent, 60)
    window.OnClose = function(self)
        self:Hide()
    end
    local group = window:GetClientGroup()

    local function Column(number, title, entries)
        local x = 6 + (number - 1) * (ColumnWidth + 6)
        local heading = UIUtil.CreateText(group, title, 12, UIUtil.titleFont, true)
        Layouter(heading):AtLeftTopIn(group, x, 4):Over(group, 5):DisableHitTest():Color(Style.Grey):End()
        for i, entry in ipairs(entries) do
            local row = CreateRow(group, entry[1], entry[2], entry[3])
            Rows[entry[2] .. (entry[3] or '')] = row
            Layouter(row)
                :AtLeftTopIn(group, x, 4 + i * (RowHeight + Gap)):Width(ColumnWidth):Height(RowHeight):Over(group, 5):End()
        end
    end
    local function Gifts(list, command)
        local entries = {}
        for _, item in ipairs(list) do
            table.insert(entries, { item.name, command, item.id })
        end
        return entries
    end
    Column(1, 'Run', Commands)
    Column(2, 'Give a technology', Gifts(Technologies, 'tech'))
    Column(3, 'Give a relic', Gifts(Relics, 'relic'))
    Column(4, 'Give a base module', Gifts(Modules, 'module'))

    local function Line(number)
        local line = UIUtil.CreateText(group, '', 11, UIUtil.bodyFont)
        Layouter(line):AtLeftTopIn(group, 8, 10 + rows * (RowHeight + Gap) + number * 14)
            :Over(group, 5):DisableHitTest():Color(Style.Grey):End()
        return line
    end
    window.Counts = Line(0)
    window.Lines = {}
    for i = 1, LogLines do
        window.Lines[i] = Line(i)
    end
    window:Hide()
    return window
end

local function CreateOpenButton(parent)
    local button = Bitmap(parent)
    button:SetSolidColor(ButtonColour)
    Layouter(button):AtTopCenterIn(parent, 74, -290):Width(90):Height(20):Over(parent, 20):End()
    button.Label = UIUtil.CreateText(button, 'Debug', 12, UIUtil.bodyFont)
    Layouter(button.Label):AtCenterIn(button):Over(button, 5):DisableHitTest():End()
    button.HandleEvent = function(self, event)
        if event.Type == 'ButtonPress' then
            Toggle()
            return true
        end
        return false
    end
    return button
end

function Toggle()
    if Panel:IsHidden() then
        Panel:Show()
    else
        Panel:Hide()
    end
end

---@param info { Lines: string[], Errors: number, Enemies: number }
function Show(parent, info)
    if not Panel then
        Panel = CreatePanel(parent)
        OpenButton = CreateOpenButton(parent)
    end
    OpenButton.Label:SetText(info.Errors == 0 and 'Debug' or 'Debug: ' .. info.Errors .. ' errors')
    OpenButton.Label:SetColor(info.Errors == 0 and Style.Grey or Style.Red)
    Panel.Counts:SetText(info.Enemies .. ' enemies alive, ' .. info.Errors .. ' errors. The last lines of the log:')
    local skipped = math.max(0, table.getn(info.Lines) - LogLines)
    for i, line in ipairs(Panel.Lines) do
        line:SetText(string.sub(info.Lines[i + skipped] or '', 1, LogWidth))
    end
end
