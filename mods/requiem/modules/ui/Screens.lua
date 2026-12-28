-- What the player is being asked: cards to choose from, small buttons, and for the route, a map of
-- it. What's on them comes from the sim (modules/sim/Screens.lua).

local Bitmap = import('/lua/maui/bitmap.lua').Bitmap
local Group = import('/lua/maui/group.lua').Group
local Kinds = import('/mods/requiem/data/route.lua').Kinds
local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local Stops = import('/mods/requiem/data/route.lua').Stops
local Style = import('/mods/requiem/modules/ui/Style.lua')
local TextArea = import('/lua/ui/controls/textarea.lua').TextArea
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

local CardWidth, Gap, CardsInRow = 224, 10, 4
local ButtonWidth, ButtonHeight = 190, 26
local LineHeight, LettersInLine = 16, 32
local CardColour, OverColour, OffColour = 'e01c2a30', 'e035505c', 'e0141a1d'
local MapHeight, NodeWidth, NodeHeight = 128, 104, 26

local Panel

-- The screen that's up, or the one just answered: the sim may send it once more before it hears.
local Shown

-- The choices on screen, in the sim's order. Only tests/engine reads it from outside.
Choices = {}

local function Pick(number, choice)
    PlaySound(Sound({ Bank = 'Interface', Cue = 'UI_Menu_MouseDown_Sml' }))
    SimCallback({ Func = 'RequiemPick', Args = { Number = number, Choice = choice } })
    Close()
end

--- Something that can be clicked, and lights up under the mouse.
local function CreateClickable(parent, off, onClick)
    local control = Bitmap(parent)
    control:SetSolidColor(off and OffColour or CardColour)
    control.HandleEvent = function(self, event)
        if off then
            return event.Type == 'ButtonPress'
        elseif event.Type == 'MouseEnter' then
            self:SetSolidColor(OverColour)
            PlaySound(Sound({ Bank = 'Interface', Cue = 'UI_Menu_Rollover_Sml' }))
        elseif event.Type == 'MouseExit' then
            self:SetSolidColor(CardColour)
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

--- About how many lines a text takes on a card.
local function LinesOf(text)
    local lines = 0
    for paragraph in string.gfind(text .. '\n', '([^\n]*)\n') do
        lines = lines + math.max(1, math.ceil(string.len(paragraph) / LettersInLine))
    end
    return lines
end

local function CreateCard(panel, number, choice, i, height, take)
    local card = CreateClickable(panel, choice.Off, function() Pick(number, i) end)
    local y = 10
    if choice.Tag then
        Layouter(CreateLabel(card, choice.Tag, 11, Style.Grey)):AtTopCenterIn(card, y):Over(card, 5):End()
        y = y + 16
    end
    Layouter(CreateLabel(card, choice.Name, string.len(choice.Name) > 22 and 14 or 16, choice.Off and Style.Grey or Style.White, UIUtil.titleFont))
        :AtTopCenterIn(card, y):Over(card, 5):End()
    Layouter(CreateArea(card, choice.Text, CardWidth - 26, height - y - 50, 13)):AtTopCenterIn(card, y + 26):Over(card, 5):End()
    local foot = choice.Sold and 'Bought' or choice.Price and choice.Price .. ' RQ' or not choice.Off and take or ''
    Layouter(CreateLabel(card, foot, 14, choice.Off and Style.Grey or Style.Yellow, UIUtil.titleFont)):AtBottomCenterIn(card, 8):Over(card, 5):End()
    return card
end

local function CreateButton(panel, number, choice, i)
    local button = CreateClickable(panel, choice.Off, function() Pick(number, i) end)
    Layouter(CreateLabel(button, choice.Name, 13, choice.Off and Style.Grey or Style.Yellow)):AtCenterIn(button):Over(button, 5):End()
    return button
end

--- The whole route from left to right, with where the group is and how many voted for what.
local function CreateMap(panel, route)
    local map = Group(panel)
    map:DisableHitTest()
    local across = NodeWidth + 44

    local function At(stop, place)
        local rows = table.getn(Stops[stop])
        return (stop - 1) * across, (MapHeight - 16) * (place - 0.5) / rows - NodeHeight / 2 + 4
    end
    local function Reachable(stop, place)
        if stop ~= route.Stop + 1 then
            return false
        end
        for _, to in ipairs(Stops[route.Stop][route.Place].to) do
            if to == place then
                return true
            end
        end
        return false
    end

    for stop, places in ipairs(Stops) do
        for place, there in ipairs(places) do
            local x, y = At(stop, place)
            for _, to in ipairs(there.to) do
                -- There's no such thing as a slanted line here, so it's a row of dots.
                local toX, toY = At(stop + 1, to)
                local fromX = x + NodeWidth
                local here = stop == route.Stop and place == route.Place
                for dot = 0, 6 do
                    local spot = UIUtil.CreateBitmapColor(map, here and Style.Yellow or 'ff4a5a60')
                    Layouter(spot):AtLeftTopIn(map, fromX + (toX - fromX) * (dot + 0.5) / 7 - 1, y + (toY - y) * (dot + 0.5) / 7 + NodeHeight / 2 - 1)
                        :Width(3):Height(3):Over(map, 2):DisableHitTest():End()
                end
            end
            local here = stop == route.Stop and place == route.Place
            local node = UIUtil.CreateBitmapColor(map, here and 'ff7a6420' or Reachable(stop, place) and 'ff35505c' or 'ff1c2a30')
            Layouter(node):AtLeftTopIn(map, x, y):Width(NodeWidth):Height(NodeHeight):Over(map, 4):DisableHitTest():End()
            local votes = stop == route.Stop + 1 and route.Votes[place]
            Layouter(CreateLabel(node, Kinds[there.kind].name .. (votes and ' (' .. votes .. ')' or ''), 12,
                (here or Reachable(stop, place)) and Style.White or Style.Grey)):AtCenterIn(node):Over(node, 2):End()
        end
    end
    Layouter(map):Width(across * table.getn(Stops) - 44):Height(MapHeight):End()
    return map
end

local function CreatePanel(parent, screen, run, owned)
    local cards, buttons = {}, {}
    local lines = 1
    for i, choice in ipairs(screen.Choices) do
        table.insert(choice.Button and buttons or cards, i)
        if not choice.Button then
            lines = math.max(lines, LinesOf(choice.Text))
        end
    end
    local columns = math.min(CardsInRow, math.max(1, table.getn(cards)))
    local rows = math.ceil(table.getn(cards) / columns)
    local cardHeight = 86 + lines * LineHeight
    local width = math.max(columns * (CardWidth + Gap) - Gap, screen.Map and 700 or 460)
    local letters = width / 7
    local oneLine = string.len(screen.Text) <= letters and not string.find(screen.Text, '\n')
    local textHeight = oneLine and 20 or math.ceil(string.len(screen.Text) / letters + 2) * 18
    local top = 34 + textHeight + 6 + (screen.Map and MapHeight + 6 or 0)
    local cardsHeight = rows * (cardHeight + Gap)
    local buttonsInRow = math.floor((width + Gap) / (ButtonWidth + Gap))
    local buttonsHeight = math.ceil(table.getn(buttons) / buttonsInRow) * (ButtonHeight + 8)

    local panel = Style.Panel(parent)
    Layouter(panel):AtCenterIn(parent, 30):Width(width + 16):Height(top + cardsHeight + buttonsHeight + 40):Over(parent, 50):End()
    -- Clicks beside the cards shouldn't reach the ground behind.
    panel.HandleEvent = function(self, event) return event.Type == 'ButtonPress' end

    Layouter(CreateLabel(panel, screen.Title, 22, Style.White, UIUtil.titleFont)):AtTopCenterIn(panel, 0):Over(panel, 5):End()
    local text = oneLine and CreateLabel(panel, screen.Text, 14, Style.Grey) or CreateArea(panel, screen.Text, width - 20, textHeight, 14)
    Layouter(text):AtTopCenterIn(panel, 32):Over(panel, 5):End()
    if screen.Map then
        Layouter(CreateMap(panel, run.Route)):AtTopCenterIn(panel, 34 + textHeight + 6):Over(panel, 5):End()
    end

    for at, i in ipairs(cards) do
        local column, row = math.mod(at - 1, columns), math.floor((at - 1) / columns)
        local inRow = math.min(columns, table.getn(cards) - row * columns)
        local left = 8 + (width - inRow * (CardWidth + Gap) + Gap) / 2 + column * (CardWidth + Gap)
        Choices[i] = CreateCard(panel, screen.Number, screen.Choices[i], i, cardHeight, screen.Take or 'Take')
        Layouter(Choices[i]):AtLeftTopIn(panel, left, top + row * (cardHeight + Gap)):Width(CardWidth):Height(cardHeight):Over(panel, 5):End()
    end

    for at, i in ipairs(buttons) do
        local column, row = math.mod(at - 1, buttonsInRow), math.floor((at - 1) / buttonsInRow)
        local inRow = math.min(buttonsInRow, table.getn(buttons) - row * buttonsInRow)
        local left = 8 + (width - inRow * (ButtonWidth + Gap) + Gap) / 2 + column * (ButtonWidth + Gap)
        Choices[i] = CreateButton(panel, screen.Number, screen.Choices[i], i)
        Layouter(Choices[i]):AtLeftTopIn(panel, left, top + cardsHeight + row * (ButtonHeight + 8)):Width(ButtonWidth):Height(ButtonHeight):Over(panel, 5):End()
    end

    local have = 'You have: ' .. (table.getn(owned) == 0 and 'nothing yet' or table.concat(owned, ', '))
    Layouter(CreateArea(panel, have, width - 8, 34, 12)):AtBottomCenterIn(panel, 0):Over(panel, 5):End()
    return panel
end

function Close()
    if Panel then
        Panel:Destroy()
        Panel = nil
    end
    Choices = {}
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
        Panel = CreatePanel(parent, screen, run, player.Owned)
    end
end
