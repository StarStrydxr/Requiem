-- The camera at a gate, as in FAF's co-op missions: black bars, a look at the part of the map that
-- opened, one at the enemy's base, and then the player's own commander (modules/sim/Gate.lua). The
-- mod's own panel is gone meanwhile.

local Airlift = import('/mods/requiem/modules/ui/Airlift.lua')
local Debug = import('/mods/requiem/modules/ui/Debug.lua')
local GameMain = import('/lua/ui/game/gamemain.lua')
local Hud = import('/mods/requiem/modules/ui/Hud.lua')
local LayoutHelpers = import('/lua/maui/layouthelpers.lua')
local Style = import('/mods/requiem/modules/ui/Style.lua')
local UIUtil = import('/lua/ui/uiutil.lua')
local Layouter = LayoutHelpers.ReusedLayoutFor

-- How much ground the camera takes in around an enemy's base.
local BaseWidth = 110

-- How far out the camera goes, as a share of the part of the map that's played on. Further out are only
-- the other parts of the map, with deposits that nobody can build on.
local Farthest = 1.05

-- What's written in the lower bar, and the smaller line under it.
local Caption, Below

-- Counts the camera's trips, so that one stops when the next begins.
local Trip = 0

local function Say(text)
    if Caption then
        Caption:Destroy()
        Caption, Below = nil, nil
    end
    if text then
        local frame = GetFrame(0)
        Caption = UIUtil.CreateText(frame, text, 24, UIUtil.titleFont, true)
        -- Above the lower bar, which is a tenth of the screen.
        Layouter(Caption):AtHorizontalCenterIn(frame):FromBottomIn(frame, 0.12):Color(Style.Theme().accent):DisableHitTest():End()
        Caption.Depth:Set(frame:GetTopmostDepth() + 2)
        Below = UIUtil.CreateText(Caption, '', 14, UIUtil.bodyFont, true)
        Layouter(Below):AtHorizontalCenterIn(Caption):AnchorToBottom(Caption, 14):Over(Caption, 1):Color(Style.Grey):DisableHitTest():End()
    end
end

--- Writes something small under what's written.
---@param text string
function Note(text)
    if Below then
        Below:SetText(text)
    end
end

--- What's written, for tests/engine.
---@return string
function Text()
    return Caption and Caption:GetText() .. ' | ' .. Below:GetText() or ''
end

local function Bars(on)
    Hud.SetFilming(on)
    Debug.SetFilming(on)
    Airlift.SetFilming(on)
    if on then
        GameMain.ShowNISBars()
    else
        GameMain.HideNISBars()
    end
end

--- How far out the camera has to be to show a part of the map. That's measured in how much ground there
--- is across the longer side of the screen.
local function ZoomFor(area)
    local screen = GetFrame(0)
    local shape = screen.Width() / screen.Height()
    return math.max((area.x1 - area.x0) / shape, area.y1 - area.y0) * math.max(shape, 1)
end

local function LookAt(area, seconds)
    local x, z, half = (area.x0 + area.x1) / 2, (area.y0 + area.y1) / 2, ZoomFor(area) / 2
    GetCamera('WorldCamera'):MoveToRegion({ x0 = x - half, y0 = z - half, x1 = x + half, y1 = z + half }, seconds)
end

--- The ground around a point.
local function Around(at, width)
    return { x0 = at[1] - width / 2, y0 = at[3] - width / 2, x1 = at[1] + width / 2, y1 = at[3] + width / 2 }
end

--- Lets the camera zoom out as far as this part of the map, or as far as it always can.
---@param area? { x0: number, y0: number, x1: number, y1: number }
local function LimitZoom(area)
    local camera = GetCamera('WorldCamera')
    camera:SetMaxZoomMult(GameMain.defaultZoom)
    if area then
        -- How far out that is, is only known a moment later.
        WaitSeconds(0.1)
        local wanted, most = ZoomFor(area) * Farthest, camera:GetMaxZoom()
        if most > wanted then
            camera:SetMaxZoomMult(GameMain.defaultZoom * wanted / most)
        end
    end
end

--- Looks at a part of the map, before anybody is there.
---@param area { x0: number, y0: number, x1: number, y1: number }
function ShowGround(area)
    Trip = Trip + 1
    local trip = Trip
    ForkThread(function()
        LimitZoom(area)
        -- The game moves the camera itself as it starts, so once isn't enough.
        for _ = 1, 2 do
            if trip == Trip then
                LookAt(area, 0)
            end
            WaitSeconds(1.5)
        end
    end)
end

--- Flies over the part of the map that a gate is opening to.
---@param area { x0: number, y0: number, x1: number, y1: number }
function ShowArea(area)
    Trip = Trip + 1
    local trip = Trip
    LimitZoom()
    Bars(true)
    Say('Operation area expanded')
    LookAt(area, 2)
    ForkThread(function()
        -- The arrival takes over from here. If there is none, the bars have to go some time.
        WaitSeconds(12)
        if trip == Trip then
            Say()
            Bars(false)
        end
    end)
end

--- Shows the enemy's base, and then the commander that just arrived.
---@param arrival { At: Vector, Enemy: Vector }
---@param area { x0: number, y0: number, x1: number, y1: number } the part of the map that's played on
function ShowArrival(arrival, area)
    Trip = Trip + 1
    local trip = Trip
    ForkThread(function()
        LimitZoom(area)
        Bars(true)
        Say('Enemy base')
        LookAt(Around(arrival.Enemy, BaseWidth), 1)
        WaitSeconds(1.3)
        if trip ~= Trip then
            return
        end
        -- Once more, because as a game starts FAF zooms to the commander a second in.
        LookAt(Around(arrival.Enemy, BaseWidth), 0.5)
        WaitSeconds(1.5)
        if trip ~= Trip then
            return
        end
        Say(Style.Theme().says.arrive)
        local avatars = GetArmyAvatars()
        if avatars then
            UIZoomTo(avatars, 1)
        else
            LookAt(Around(arrival.At, BaseWidth / 2), 1)
        end
        WaitSeconds(1.8)
        if trip == Trip then
            Say()
            Bars(false)
        end
    end)
end
