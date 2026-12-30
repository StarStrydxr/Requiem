-- What the player is being asked: cards to choose from, small buttons, and for the route, a map of
-- it. What's on them comes from the sim (modules/sim/Screens.lua).

local Bitmap = import('/lua/maui/bitmap.lua').Bitmap
local Edit = import('/lua/maui/edit.lua').Edit
local Group = import('/lua/maui/group.lua').Group
local RouteData = import('/mods/requiem/data/route.lua')
local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local Style = import('/mods/requiem/modules/ui/Style.lua')
local TextArea = import('/lua/ui/controls/textarea.lua').TextArea
local Tooltip = import('/lua/ui/game/tooltip.lua')
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

local CardWidth, Gap, CardsInRow = 224, 10, 4
local ButtonWidth, ButtonHeight = 200, 28
local InputWidth, InputHeight = 300, 26
local LineHeight, LettersInLine = 16, 26
local IconSize = 40

-- What the player has, below everything: how large its icons are, how high a line of it is, and about how wide a letter.
local OwnedIcon, OwnedHeight, OwnedLetter = 18, 22, 6.6

-- The map of the route: how much room it has, and the badge that a place is shown as.
local MapHeight, MapWidth, WidestStop = 186, 900, 150
local BadgeSize = 38

local Panel

-- The screen that's up, or the one just answered: the sim may send it once more before it hears.
local Shown

-- The choices on screen, in the sim's order, and where something can be typed, or false. Only
-- tests/engine reads them from outside.
Choices = {}
Input = false

-- What the player has, as it's listed below. Only tests/engine reads it from outside.
Owned = {}

local function Pick(number, choice)
    PlaySound(Sound({ Bank = 'Interface', Cue = 'UI_Menu_MouseDown_Sml' }))
    SimCallback({ Func = 'RequiemPick', Args = { Number = number, Choice = choice, Text = Input and Input:GetText() or nil } })
    Close()
end

--- Something that can be clicked, and lights up under the mouse.
---@param chosen? boolean it's been picked already, and stays lit
local function CreateClickable(parent, off, onClick, chosen)
    local theme = Style.Theme()
    local control = Bitmap(parent)
    local colour, edge = chosen and theme.over or theme.card, chosen and theme.accent or theme.line
    control:SetSolidColor(off and theme.off or colour)
    local frame = Style.Frame(control, edge)
    control.HandleEvent = function(self, event)
        if off then
            return event.Type == 'ButtonPress'
        elseif event.Type == 'MouseEnter' then
            self:SetSolidColor(theme.over)
            Style.Recolour(frame, theme.accent)
            PlaySound(Sound({ Bank = 'Interface', Cue = 'UI_Menu_Rollover_Sml' }))
        elseif event.Type == 'MouseExit' then
            self:SetSolidColor(colour)
            Style.Recolour(frame, edge)
        elseif event.Type == 'ButtonPress' then
            onClick()
        else
            return false
        end
        return true
    end
    return control
end

local function CreateLabel(parent, text, size, colour, font)
    local label = UIUtil.CreateText(parent, text, size, font or UIUtil.bodyFont, true)
    label:SetColor(colour)
    label:DisableHitTest()
    return label
end

local function CreateArea(parent, text, width, height, size)
    local area = TextArea(parent, width, height)
    area:SetFont(UIUtil.bodyFont, size)
    area:SetColors(Style.Grey, '00000000', Style.Grey, '00000000')
    area:SetText(text)
    area:DisableHitTest()
    return area
end

--- About how many lines a text takes, as words that don't fit go to the next one.
---@param letters number how many go into a line
local function LinesOf(text, letters)
    local lines = 0
    for paragraph in string.gfind(text .. '\n', '([^\n]*)\n') do
        lines = lines + 1
        local used = 0
        for word in string.gfind(paragraph, '[^ ]+') do
            local length = string.len(word)
            if used > 0 and used + 1 + length > letters then
                lines = lines + 1
                used = length
            else
                used = used + math.min(used, 1) + length
            end
        end
    end
    return lines
end

--- A line to type in, which has the keyboard until the screen is gone.
local function CreateInput(panel, input)
    local theme = Style.Theme()
    local box = Style.Block(panel, theme.off, 4)
    Style.Frame(box, theme.accent)
    local edit = Edit(box)
    Layouter(edit):AtLeftTopIn(box, 8, 3):AtRightIn(box, 8):Height(InputHeight - 6):Over(box, 5):End()
    UIUtil.SetupEditStd(edit, Style.White, '00000000', Style.White, theme.line, UIUtil.bodyFont, 16, input.Most)
    edit:SetCaretColor(theme.accent)
    -- Neither key means anything here, and either would empty the line.
    edit.OnEnterPressed = function() return true end
    edit.OnEscPressed = function() return true end
    edit:SetText(input.Text)
    edit:AcquireFocus()
    Input = edit
    return box
end

local function CreateCard(panel, number, choice, i, height, take)
    local theme = Style.Theme()
    local card = CreateClickable(panel, choice.Off, function() Pick(number, i) end, choice.Chosen)
    local bright = not choice.Off
    local y = 10
    if choice.Icon then
        Layouter(Style.Icon(card, choice.Icon, bright and theme.accent or theme.line, IconSize)):AtTopCenterIn(card, y):End()
        y = y + IconSize + 6
    end
    if choice.Tag then
        Layouter(CreateLabel(card, choice.Tag, 11, Style.Grey)):AtTopCenterIn(card, y):Over(card, 5):End()
        y = y + 16
    end
    local name = CreateLabel(card, choice.Name, 16, bright and Style.White or Style.Grey, UIUtil.titleFont)
    -- Players name their avatars, and some letters are wide.
    local size = 16
    while size > 8 and name.Width() > LayoutHelpers.ScaleNumber(CardWidth - 12) do
        size = size - 1
        name:SetFont(UIUtil.titleFont, size)
    end
    Layouter(name):AtTopCenterIn(card, y + (16 - size) / 2):Over(card, 5):End()
    Layouter(CreateArea(card, choice.Text, CardWidth - 26, height - y - 50, 13)):AtTopCenterIn(card, y + 26):Over(card, 5):End()
    local foot = choice.Foot or choice.Sold and 'Bought' or choice.Price and choice.Price .. ' CC' or bright and take or ''
    local label = CreateLabel(card, foot, 14, bright and theme.accent or Style.Grey, UIUtil.titleFont)
    Layouter(label):AtBottomCenterIn(card, 8):Over(card, 5):End()
    if choice.Price and not choice.Sold then
        Layouter(Style.Icon(card, 'coins', bright and theme.accent or Style.Grey, 18)):AnchorToLeft(label, 5):AtVerticalCenterIn(label):End()
    end
    return card
end

local function CreateButton(panel, number, choice, i)
    local button = CreateClickable(panel, choice.Off, function() Pick(number, i) end)
    Layouter(CreateLabel(button, choice.Name, 13, choice.Off and Style.Grey or Style.Theme().accent)):AtCenterIn(button):Over(button, 5):End()
    return button
end

--- How wide each stop is on the map of a route.
local function StopWidth(stops)
    return math.min(WidestStop, math.floor(MapWidth / table.getn(stops)))
end

--- The stops of the act that's being played.
local function StopsOf(run)
    return RouteData.StopsOf(run.Route.Length, run.Route.Campaign and run.Act)
end

--- The whole route from left to right, with where the group is and how many voted for what.
local function CreateMap(panel, route, stops)
    local theme = Style.Theme()
    local across = StopWidth(stops)
    local map = Group(panel)
    map:DisableHitTest()

    --- The middle of a place's badge.
    local function At(stop, place)
        return (stop - 0.5) * across, MapHeight * (place - 0.5) / table.getn(stops[stop]) - 8
    end
    local reachable = {}
    for _, to in ipairs(stops[route.Stop][route.Place].to) do
        reachable[to] = true
    end

    for stop, places in ipairs(stops) do
        for place, there in ipairs(places) do
            local x, y = At(stop, place)
            local here = stop == route.Stop and place == route.Place
            local ahead = stop == route.Stop + 1 and reachable[place]
            for _, to in ipairs(there.to) do
                -- There's no such thing as a slanted line here, so it's a row of dots.
                local toX, toY = At(stop + 1, to)
                local from, count = BadgeSize / 2 + 5, math.floor((across - BadgeSize) / 8)
                for dot = 0, count - 1 do
                    local along = from + (across - 2 * from) * dot / math.max(1, count - 1)
                    local spot = Style.Block(map, here and theme.accent or theme.line, 2)
                    Layouter(spot):AtLeftTopIn(map, x + along - 1, y + (toY - y) * (along - from) / (across - 2 * from) - 1):Width(3):Height(3):End()
                end
            end
            -- Where the group is, is filled in. Where it can go has a bright edge.
            local badge = Style.Block(map, here and theme.accent or ahead and theme.over or theme.off, 4)
            Layouter(badge):AtLeftTopIn(map, x - BadgeSize / 2, y - BadgeSize / 2):Width(BadgeSize):Height(BadgeSize):End()
            Style.Frame(badge, (here or ahead) and theme.accent or theme.line)
            local colour = here and 'ff101010' or ahead and Style.White or stop > route.Stop and Style.Grey or theme.line
            local kind = route.Closed and there.kind == 'workshop' and 'event' or there.kind
            Layouter(Style.Icon(badge, kind, colour, BadgeSize - 10)):AtCenterIn(badge):End()
            local votes = stop == route.Stop + 1 and route.Votes[place]
            local name = CreateLabel(map, RouteData.Kinds[kind].name .. (votes and ' (' .. votes .. ')' or ''), 11, (here or ahead) and Style.White or Style.Grey)
            Layouter(name):AtHorizontalCenterIn(badge):AnchorToBottom(badge, 2):Over(map, 4):End()
        end
    end
    Layouter(map):Width(across * table.getn(stops)):Height(MapHeight):End()
    return map
end

--- Where everything the player has goes below the cards, in lines that are as wide as the panel.
---@param owned { Name: string, Icon: string }[]
---@param width number
---@return { [1]: number, [2]: number, [3]: number }[] places from the left, the line, and how wide each is
---@return number lines
local function PlaceOwned(owned, width)
    local places, lines, used = {}, 1, 0
    for i, thing in ipairs(owned) do
        local wide = OwnedIcon + 4 + math.ceil(string.len(thing.Name) * OwnedLetter) + 12
        if used > 0 and used + wide > width then
            lines = lines + 1
            used = 0
        end
        places[i] = { used, lines, wide }
        used = used + wide
    end
    return places, lines
end

--- One thing the player has. What it does is said under the mouse.
local function CreateOwned(parent, thing)
    local one = Group(parent)
    local icon = Style.Icon(one, thing.Icon, Style.Theme().accent, OwnedIcon)
    Layouter(icon):AtLeftIn(one):AtVerticalCenterIn(one):End()
    Layouter(CreateLabel(one, thing.Name, 12, Style.Grey)):AnchorToRight(icon, 4):AtVerticalCenterIn(one):Over(one, 5):End()
    Tooltip.AddControlTooltip(one, { text = thing.Name, body = thing.Text })
    return one
end

local function CreatePanel(parent, screen, run, player)
    local theme = Style.Theme()
    local cards, buttons = {}, {}
    local lines, extra = 1, 0
    for i, choice in ipairs(screen.Choices) do
        table.insert(choice.Button and buttons or cards, i)
        if not choice.Button then
            lines = math.max(lines, LinesOf(choice.Text, LettersInLine))
            extra = math.max(extra, (choice.Icon and IconSize + 6 or 0) + (choice.Tag and 16 or 0))
        end
    end
    local columns = math.min(CardsInRow, math.max(1, table.getn(cards)))
    local rows = math.ceil(table.getn(cards) / columns)
    local cardHeight = 76 + extra + lines * LineHeight
    local mapWidth = screen.Map and StopWidth(StopsOf(run)) * table.getn(StopsOf(run)) or 0
    local width = math.max(columns * (CardWidth + Gap) - Gap, mapWidth, 480)
    local letters = width / 7
    local oneLine = string.len(screen.Text) <= letters and not string.find(screen.Text, '\n')
    local textHeight = oneLine and 20 or LinesOf(screen.Text, letters) * 18 + 10
    local top = 42 + textHeight + 6 + (screen.Map and MapHeight + 6 or 0) + (screen.Input and InputHeight + 10 or 0)
    local cardsHeight = rows * (cardHeight + Gap)
    local buttonsInRow = math.floor((width + Gap) / (ButtonWidth + Gap))
    local buttonsHeight = math.ceil(table.getn(buttons) / buttonsInRow) * (ButtonHeight + 8)

    local owned = player.Owned
    local ownedPlaces, ownedLines = PlaceOwned(owned, width - 4)
    local haveHeight = 20 + (owned[1] and ownedLines * OwnedHeight or 0)

    local panel = Style.Panel(parent)
    Layouter(panel):AtCenterIn(parent, 30):Width(width + 16):Height(top + cardsHeight + buttonsHeight + haveHeight + 6):Over(parent, 50):End()
    -- Clicks beside the cards shouldn't reach the ground behind.
    panel.HandleEvent = function(self, event) return event.Type == 'ButtonPress' end
    Layouter(Style.Block(panel, theme.dark, 1)):Fill(panel):End()

    local title = CreateLabel(panel, screen.Title, 22, theme.accent, UIUtil.titleFont)
    Layouter(title):AtTopCenterIn(panel, 2):Over(panel, 5):End()
    Layouter(Style.Emblem(panel, 36)):AtLeftTopIn(panel, 6, -2):End()
    -- Who the player goes as, on the other side.
    if player.Icon then
        Layouter(Style.Icon(panel, player.Icon, theme.accent, 34)):AtRightTopIn(panel, 7, -1):End()
    else
        Layouter(Style.Emblem(panel, 36)):AtRightTopIn(panel, 6, -2):End()
    end
    Layouter(Style.Block(panel, theme.line, 3)):AtLeftTopIn(panel, 8, 36):AtRightIn(panel, 8):Height(1):End()
    local text = oneLine and CreateLabel(panel, screen.Text, 14, Style.Grey) or CreateArea(panel, screen.Text, width - 20, textHeight, 14)
    Layouter(text):AtTopCenterIn(panel, 41):Over(panel, 5):End()
    if screen.Map then
        Layouter(CreateMap(panel, run.Route, StopsOf(run))):AtTopCenterIn(panel, 42 + textHeight + 6):Over(panel, 5):End()
    end

    if screen.Input then
        Layouter(CreateInput(panel, screen.Input)):AtTopCenterIn(panel, 42 + textHeight + 6):Width(InputWidth):Height(InputHeight):End()
    end

    for at, i in ipairs(cards) do
        local column, row = math.mod(at - 1, columns), math.floor((at - 1) / columns)
        local inRow = math.min(columns, table.getn(cards) - row * columns)
        local left = 8 + (width - inRow * (CardWidth + Gap) + Gap) / 2 + column * (CardWidth + Gap)
        Choices[i] = CreateCard(panel, screen.Number, screen.Choices[i], i, cardHeight, screen.Take or 'Take')
        Choices[i]:SetName(screen.Choices[i].Name)
        Layouter(Choices[i]):AtLeftTopIn(panel, left, top + row * (cardHeight + Gap)):Width(CardWidth):Height(cardHeight):Over(panel, 5):End()
    end

    for at, i in ipairs(buttons) do
        local column, row = math.mod(at - 1, buttonsInRow), math.floor((at - 1) / buttonsInRow)
        local inRow = math.min(buttonsInRow, table.getn(buttons) - row * buttonsInRow)
        local left = 8 + (width - inRow * (ButtonWidth + Gap) + Gap) / 2 + column * (ButtonWidth + Gap)
        Choices[i] = CreateButton(panel, screen.Number, screen.Choices[i], i)
        Layouter(Choices[i]):AtLeftTopIn(panel, left, top + cardsHeight + row * (ButtonHeight + 8)):Width(ButtonWidth):Height(ButtonHeight):Over(panel, 5):End()
    end

    local have = CreateLabel(panel, (player.Name and player.Name .. ' has' or 'You have') .. (owned[1] and '' or ' nothing yet'), 12, theme.accent)
    Layouter(have):AtLeftTopIn(panel, 10, top + cardsHeight + buttonsHeight + 2):Over(panel, 5):End()
    for i, thing in ipairs(owned) do
        local place = ownedPlaces[i]
        local one = CreateOwned(panel, thing)
        Layouter(one):AtLeftTopIn(panel, 10 + place[1], top + cardsHeight + buttonsHeight + 20 + (place[2] - 1) * OwnedHeight)
            :Width(place[3]):Height(OwnedHeight):Over(panel, 5):End()
        Owned[i] = one
    end
    return panel
end

function Close()
    if Input then
        Input:AbandonFocus()
    end
    if Panel then
        -- What was under the mouse on it.
        Tooltip.DestroyMouseoverDisplay()
        Panel:Destroy()
        Panel = nil
    end
    Choices = {}
    Input = false
    Owned = {}
end

---@param run table everything the sim sent
---@param player table? the part of it that's about this player
function Show(parent, run, player)
    local screen = player and player.Screen
    if not screen then
        Close()
    elseif screen.Number ~= Shown then
        Close()
        Shown = screen.Number
        Panel = CreatePanel(parent, screen, run, player)
    end
end
