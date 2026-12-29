-- What each player is being asked: which reward, what to buy, where to go. A player has one screen at
-- a time, and the interface shows it (modules/ui/Screens.lua). A screen is:
--
--   Title, Text   what it says at the top
--   Choices       { Name, Text, Tag, Price, Off (can't be chosen), Icon (one of those in textures/icons),
--                 Button (shown as a small button) }
--   Take          what's written on a card that can be chosen, if it isn't "Take"
--   Map           the route, if that's what is being chosen from
--   OnPick        called with the army and which choice. Returns the player's next screen, or nil

-- army -> its screen
local Open = {}

-- Counts every screen of the run, so that a pick that arrives late can't be taken for the next one.
local Number = 0

function StartRun()
    Open = {}
    Number = 0
end

function Show(army, screen)
    Number = Number + 1
    screen.Number = Number
    Open[army] = screen
end

function Close(army)
    Open[army] = nil
end

--- Takes every player's screen away.
function CloseAll()
    Open = {}
end

---@param armies number[]
---@return boolean
function AllDone(armies)
    for _, army in ipairs(armies) do
        if Open[army] then
            return false
        end
    end
    return true
end

--- A player's pick, which came from their interface: anything in it could be wrong.
---@param number any the screen it's for
---@param choice any 1 for the first
---@return boolean taken
function Pick(army, number, choice)
    local screen = Open[army]
    if not screen or number ~= screen.Number or type(choice) ~= 'number' or not screen.Choices[choice] or screen.Choices[choice].Off then
        return false
    end
    Open[army] = nil
    local after = screen.OnPick(army, choice)
    if after then
        Show(army, after)
    end
    return true
end

--- What the interface shows a player, if they are being asked something.
function Describe(army)
    local screen = Open[army]
    return screen and { Number = screen.Number, Title = screen.Title, Text = screen.Text, Choices = screen.Choices, Take = screen.Take, Map = screen.Map }
end
