-- Organon: Edit Mode positioning controls, for the frame selected in Edit Mode:
--   X and Y boxes in units from the middle of the screen (0, 0 is the exact centre; right and up are positive), Undo and Reset
--   the arrow keys and the mouse wheel move the frame 1 unit (Shift: arrows 10, wheel sideways)
--   options: slide to an edge, centre, Mirror, gaps to the frames around it, lines when it is aligned with something
-- They sit on or beside the frame, or in a movable window (db.convenience.nudgeLayout).
-- It works on every frame that uses Edit Mode, whoever made it. A frame counts when it has a selection box made from
-- Blizzard's template; the box says when it is selected. There are three sources:
--   blizzard  a system registered with Edit Mode: its anchor offset is shifted, then Edit Mode is told
--   library   a frame in the frameSelections of an Edit Mode library: the library moves it
--   other     a box found on screen with no library to ask: shifted, then its own drag-stop handler saves it
-- Organon's own frames always have the controls; the rest need Edit Mode > Edit Mode Nudge.
local _, ns = ...
local L = ns.L

local Positioning = {}
ns.Positioning = Positioning

-- Edit Mode > Edit Mode Nudge: Blizzard's frames and other addons' (off until turned on)
function Positioning.OthersEnabled()
    local c = ns.db and ns.db.convenience
    return c ~= nil and c.editModeNudge == true
end

-- the extras, each its own switch on the Edit Mode page (true only if exactly true)
function Positioning.Option(name)
    local c = ns.db and ns.db.convenience
    return c ~= nil and c[name] == true
end

local lib = ns.LibEditMode

-- every Edit Mode library loaded, Organon's own first (looked up again each time Edit Mode opens)
local known
local function libraries()
    if known then return known end
    local list = { lib }
    if LibStub and LibStub.IterateLibraries then
        for _, other in LibStub:IterateLibraries() do
            if other ~= lib and type(other) == "table" and type(rawget(other, "frameSelections")) == "table" then list[#list + 1] = other end
        end
    end
    known = list
    return list
end

local strays = setmetatable({}, { __mode = "k" })   -- frame -> selection box, for boxes no library or system lists

-- fn(frame, selection box, library or nil) for every frame Edit Mode can select
local function eachFrame(fn)
    local seen = {}
    local function visit(frame, box, library)
        if type(frame) ~= "table" or type(box) ~= "table" or seen[frame] then return end
        seen[frame] = true
        fn(frame, box, library)
    end
    for _, library in ipairs(libraries()) do
        for frame, box in pairs(library.frameSelections or {}) do visit(frame, box, library) end
    end
    local manager = _G.EditModeManagerFrame
    if manager and type(manager.registeredSystemFrames) == "table" then
        for _, system in pairs(manager.registeredSystemFrames) do visit(system, system.Selection) end
    end
    for frame, box in pairs(strays) do visit(frame, box) end
end

-- the selection box of a frame, and the library that manages it (nil: Blizzard's own, or a stray)
local function selectionOf(frame)
    for _, library in ipairs(libraries()) do
        local box = library.frameSelections and library.frameSelections[frame]
        if box then return box, library end
    end
    return frame.Selection or strays[frame]
end

local function round(value, places)
    local m = 10 ^ places
    return math.floor(value * m + 0.5) / m
end

-- The game hides some values of unit frames from addons ("secret"): they can be passed on, but not compared or added.
local function secret(...)
    if not issecretvalue then return false end
    for i = 1, select("#", ...) do
        if issecretvalue((select(i, ...))) then return true end
    end
    return false
end

-- Screen maths --------------------------------------------------------------------------------
-- Everything is counted in UIParent's units, as Blizzard's Edit Mode saves positions, so the numbers agree with it.
local function screenSize() return UIParent:GetWidth(), UIParent:GetHeight() end
local function scaleOf(region)
    local scale = region:GetEffectiveScale()
    if secret(scale) then return end
    return scale / UIParent:GetEffectiveScale()
end

-- What you see of a frame. The box of a Blizzard system is fitted to its art, which can be smaller or larger than the
-- frame; a frame from an Edit Mode library is its own art.
local function artOf(frame)
    local box, library = selectionOf(frame)
    if box and not library and box == frame.Selection and box.GetLeft then
        local left = box:GetLeft()
        if secret(left) or left then return box end
    end
    return frame
end

-- the centre of a frame on the screen
local function centreOf(frame)
    local art = artOf(frame)
    local scale = scaleOf(art)
    if not scale then return end
    local cx, cy
    if art == frame then
        cx, cy = frame:GetCenter()
        if secret(cx, cy) or not cx then return end
    else
        local l, r, b, t = art:GetLeft(), art:GetRight(), art:GetBottom(), art:GetTop()
        if secret(l, r, b, t) or not (l and r and b and t) then return end
        cx, cy = (l + r) / 2, (b + t) / 2
    end
    return cx * scale, cy * scale
end

-- move a frame by dx, dy in its own scale's units, the way its Edit Mode library does, so it is saved
function Positioning.MoveBy(frame, dx, dy)
    if InCombatLockdown() or (dx == 0 and dy == 0) then return end
    local box, library = selectionOf(frame)
    if library and library.internal and library.internal.MoveParent then library.internal:MoveParent(box, dx, dy) return end
    local point, relTo, relPoint, x, y = frame:GetPoint(1)
    if not point then return end
    frame:ClearAllPoints()
    frame:SetPoint(point, relTo, relPoint, (x or 0) + dx, (y or 0) + dy)
    if box and (library or strays[frame]) then
        local save = box.GetScript and box:GetScript("OnDragStop")   -- what its owner runs after a drag
        if save then save(box) end
    elseif EditModeManagerFrame and EditModeManagerFrame.OnSystemPositionChange then
        EditModeManagerFrame:OnSystemPositionChange(frame)
    end
end

-- put a frame's centre at a place on the screen
local function moveCentreTo(frame, sx, sy)
    local cx, cy = centreOf(frame)
    if not cx then return end
    local scale = scaleOf(frame)
    if not scale then return end
    Positioning.MoveBy(frame, round((sx - cx) / scale, 1), round((sy - cy) / scale, 1))
end

-- put a frame at px, py percent (nil keeps that axis)
function Positioning.PlaceAt(frame, px, py)
    local cx, cy = centreOf(frame)
    if not cx then return end
    local w, h = screenSize()
    moveCentreTo(frame, px and (w / 2 + px / 100 * w / 2) or cx, py and (h / 2 + py / 100 * h / 2) or cy)
end

-- a frame's centre in units from the middle of the screen (right and up are positive)
function Positioning.OffsetOf(frame)
    local cx, cy = centreOf(frame)
    if not cx then return end
    local w, h = screenSize()
    return round(cx - w / 2, 0), round(cy - h / 2, 0)
end

-- put a frame's centre at x, y units from the middle of the screen (nil keeps that axis)
function Positioning.PlaceAtOffset(frame, x, y)
    local cx, cy = centreOf(frame)
    if not cx then return end
    local w, h = screenSize()
    moveCentreTo(frame, x and (w / 2 + x) or cx, y and (h / 2 + y) or cy)
end

-- put `frame` where `reference` would be seen in a mirror standing on the centre line of the screen
function Positioning.Mirror(frame, reference)
    local rx, ry = centreOf(reference)
    if not rx then return end
    local w = screenSize()
    moveCentreTo(frame, w - rx, ry)
end

-- State ------------------------------------------------------------------------------------------
local picking     -- the frame to move while Mirror waits for a click
local bar         -- the controls, once built
local current     -- the frame being edited
local track = {}  -- how it is moving: x, y now; restX, restY where it last stood still; moving; at (time of the last move)
local history = setmetatable({}, { __mode = "k" })   -- frame -> the places it was moved from, for Undo
local starts = setmetatable({}, { __mode = "k" })    -- frame -> where it was when Edit Mode opened, for Reset

local function now() return GetTime and GetTime() or 0 end

local function remember(frame, x, y)
    if not x then return end
    history[frame] = history[frame] or {}
    table.insert(history[frame], { x, y })
end

local function rest(frame)
    local x, y = Positioning.OffsetOf(frame)
    track.x, track.y, track.restX, track.restY, track.moving = x, y, x, y, false
end

-- one step per move: a drag or a burst of arrow presses is undone at once
function Positioning.Undo(frame)
    local places = history[frame]
    local place = places and table.remove(places)
    if not place then return end
    Positioning.PlaceAtOffset(frame, place[1], place[2])
    if frame == current then rest(frame) track.at = now() end
end

-- Where a frame is when it is first selected is where it was when Edit Mode opened: it is not moved without being selected.
local function begin(frame)
    if starts[frame] then return end
    local cx, cy = centreOf(frame)
    if not cx then return end
    local w, h = screenSize()
    starts[frame] = { cx - w / 2, cy - h / 2 }   -- not rounded, so Reset puts it back exactly
end

local function moved(frame)
    local start = starts[frame]
    local x, y = Positioning.OffsetOf(frame)
    if not start or not x then return false end
    return x ~= round(start[1], 0) or y ~= round(start[2], 0)
end

-- every move since Edit Mode opened, at once; it counts as a move itself, so Undo brings the frame back
function Positioning.Reset(frame)
    if InCombatLockdown() or not moved(frame) then return end
    remember(frame, Positioning.OffsetOf(frame))
    Positioning.PlaceAtOffset(frame, starts[frame][1], starts[frame][2])
    if frame == current then rest(frame) track.at = now() end
end

-- Edit Mode closed, or another layout was chosen: what was remembered no longer applies
local function forget()
    picking, current, track = nil, nil, {}
    for frame in pairs(history) do history[frame] = nil end
    for frame in pairs(starts) do starts[frame] = nil end
    if bar then bar:Hide() end
end

-- Mirror: the next different frame clicked in Edit Mode gives the place, mirrored
local function picked(frame)
    if not picking or not frame or frame == picking then return end
    local mover = picking   -- the frame that was being edited moves to mirror the one just clicked
    picking = nil
    remember(mover, Positioning.OffsetOf(mover))
    Positioning.Mirror(mover, frame)
    ns:Print(L["Frame moved to the other side of the screen."])
end

-- may the bar show for this frame?
local function allowed(frame)
    if lib and lib.frameSelections and lib.frameSelections[frame] then return true end
    return Positioning.OthersEnabled()
end

-- is Edit Mode open? (Blizzard's manager, or a library editing on its own)
local function editing()
    local manager = _G.EditModeManagerFrame
    if manager and manager.IsShown and manager:IsShown() then return true end
    for _, library in ipairs(libraries()) do if library.isEditing then return true end end
    return false
end

-- Distance badges: one small number on each edge of the selected frame, the free space in units to the next
-- frame (or the screen edge) on that side, with a tooltip naming both. Measured between what you see of the frames,
-- not the boxes a library draws around them. They show while the frame moves and fade out after it.
local zones   -- the badge layer, built on first use

-- left, right, bottom, top of a frame, in UIParent units
local function boundsOf(frame)
    frame = artOf(frame)
    local l, r, b, t = frame:GetLeft(), frame:GetRight(), frame:GetBottom(), frame:GetTop()
    local scale = frame:GetEffectiveScale()
    if secret(l, r, b, t, scale) or not (l and r and b and t) then return end
    local k = scale / UIParent:GetEffectiveScale()
    return l * k, r * k, b * k, t * k
end

local tick   -- during one update of the controls: { others = ... }, so that each frame is measured once

-- every shown frame with its bounds, as { frame, l, r, b, t }
local function measure()
    local list = {}
    eachFrame(function(frame)
        if not frame.GetLeft then return end
        local shown = not frame.IsShown or frame:IsShown()
        if secret(shown) or not shown then return end
        local l, r, b, t = boundsOf(frame)
        if l then list[#list + 1] = { frame = frame, l = l, r = r, b = b, t = t } end
    end)
    return list
end

local function otherFrames(except)
    local all = tick and tick.others
    if not all then
        all = measure()
        if tick then tick.others = all end
    end
    local list = {}
    for _, other in ipairs(all) do
        if other.frame ~= except then list[#list + 1] = other end
    end
    return list
end

-- what to call a frame: the name Edit Mode shows for it
local function nameOf(frame)
    local box = selectionOf(frame)
    local system = box and box.system
    local name = frame.editModeName
    for _, source in ipairs({ type(system) == "table" and system or false, frame }) do
        if not name and source and source.GetSystemName then
            local ok, value = pcall(source.GetSystemName, source)
            if ok then name = value end
        end
    end
    name = name or frame.systemNameString or (type(system) == "string" and system)
    if type(name) ~= "string" or name == "" then name = frame.GetName and frame:GetName() end
    if type(name) ~= "string" or name == "" then name = L["another frame"] end
    return name
end

-- a frame made from one of Blizzard's own templates; a plain frame if the client does not have it
local function blizzardFrame(parent, template)
    local ok, frame = pcall(CreateFrame, "Frame", nil, parent, template)
    if ok and frame then return frame, true end
    return CreateFrame("Frame", nil, parent), false
end

local function buildZones()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetAllPoints(UIParent)
    frame:SetFrameStrata("FULLSCREEN")
    frame:EnableMouse(false)
    frame.pool, frame.used = {}, 0
    frame.placed = {}   -- the badges already laid out, as { x, y, width }
    function frame:Reset()
        for i = #self.placed, 1, -1 do self.placed[i] = nil end
        for _, entry in ipairs(self.pool) do entry.tag:Hide() end
        self.used = 0
        self.vertical:Hide()
        self.horizontal:Hide()
    end
    -- alignment lines: one down the screen, one across it
    local function rule()
        local line = frame:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(1, 0.82, 0, 1)
        line:Hide()
        return line
    end
    frame.vertical, frame.horizontal = rule(), rule()
    function frame:Rule(vertical, at, alpha)
        local line = vertical and self.vertical or self.horizontal
        local thick = 1 / UIParent:GetEffectiveScale()
        line:ClearAllPoints()
        if vertical then
            line:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", at, 0)
            line:SetSize(thick, UIParent:GetHeight())
        else
            line:SetPoint("LEFT", UIParent, "BOTTOMLEFT", 0, at)
            line:SetSize(UIParent:GetWidth(), thick)
        end
        line:SetAlpha(alpha)
        line:Show()
    end
    -- is the pointer on a badge? (then they stay, so its tooltip can be read)
    function frame:Pointed()
        for i = 1, self.used do
            local tag = self.pool[i].tag
            if not tag.atMouse and tag.IsMouseOver and tag:IsMouseOver() then return true end
        end
        return false
    end
    -- an empty spot that stays on the mouse, for the badges of a hovered frame
    local follower = CreateFrame("Frame", nil, frame)
    follower:SetSize(1, 1)
    local function follow()
        if not GetCursorPosition then return end
        local x, y = GetCursorPosition()
        local u = UIParent:GetEffectiveScale()
        follower:ClearAllPoints()
        follower:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / u, y / u)
    end
    follower:SetScript("OnUpdate", follow)
    -- whether a badge centred there is wholly on screen and clear of the others
    local function free(x, y, width)
        if x - width / 2 < 0 or x + width / 2 > UIParent:GetWidth() or y - 10 < 0 or y + 10 > UIParent:GetHeight() then
            return false
        end
        for _, other in ipairs(frame.placed) do
            if math.abs(x - other.x) < (width + other.width) / 2 + 3 and math.abs(y - other.y) < 23 then return false end
        end
        return true
    end
    -- x, y: a spot on the screen; with atMouse, the offset from the pointer instead. spots: where else the badge may
    -- go, as { x, y } pairs in order of preference, so that badges never stack on each other
    function frame:Label(text, x, y, tip, atMouse, spots, alpha)
        self.used = self.used + 1
        local entry = self.pool[self.used]
        if not entry then
            local tag, native = blizzardFrame(self, "TooltipBackdropTemplate")
            tag:SetFrameLevel(self:GetFrameLevel() + 2)
            if not native then
                local back = tag:CreateTexture(nil, "BACKGROUND")
                back:SetAllPoints()
                back:SetColorTexture(0.05, 0.04, 0.03, 0.9)
            end
            entry = { tag = tag, text = tag:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall") }
            entry.text:SetPoint("CENTER")
            tag:EnableMouse(true)
            tag:SetScript("OnEnter", function(self)
                if not self.tip then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(self.tip, 1, 1, 1, 1, true)
                GameTooltip:Show()
            end)
            tag:SetScript("OnLeave", function() GameTooltip:Hide() end)
            self.pool[self.used] = entry
        end
        entry.tag.tip = tip
        entry.text:SetText(text)
        local width = (tonumber((entry.text:GetStringWidth())) or 24) + 16
        if spots then
            for _, spot in ipairs(spots) do
                -- held on screen: on an edge that touches the screen's, half the badge would be cut off
                x = math.min(math.max(spot[1], width / 2), UIParent:GetWidth() - width / 2)
                y = math.min(math.max(spot[2], 10), UIParent:GetHeight() - 10)
                if free(x, y, width) then break end
            end
            self.placed[#self.placed + 1] = { x = x, y = y, width = width }
        end
        entry.tag:ClearAllPoints()
        if atMouse then
            follow()
            entry.tag:SetPoint("LEFT", follower, "CENTER", x, y)
        else
            entry.tag:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
        end
        entry.tag:EnableMouse(not atMouse and tip ~= nil)
        entry.tag.atMouse = atMouse
        entry.tag:SetAlpha(alpha or 1)
        entry.tag:SetSize(width, 20)
        entry.tag:Show()
    end
    return frame
end

-- where a frame stands among the others: its own bounds, and for each side the nearest limit (the next frame's real
-- edge that overlaps it, or the screen edge) with the frame it belongs to
local function limitsOf(selected)
    local l, r, b, t = boundsOf(selected)
    if not l then return end
    local m = { l = l, r = r, b = b, t = t, left = 0, right = UIParent:GetWidth(), down = 0, up = UIParent:GetHeight() }
    for _, other in ipairs(otherFrames(selected)) do
        local frame, ol, orr, ob, ot = other.frame, other.l, other.r, other.b, other.t
        if ob < t and ot > b then
            if orr <= l and orr > m.left then m.left, m.leftOf = orr, frame end
            if ol >= r and ol < m.right then m.right, m.rightOf = ol, frame end
        end
        if ol < r and orr > l then
            if ot <= b and ot > m.down then m.down, m.downOf = ot, frame end
            if ob >= t and ob < m.up then m.up, m.upOf = ob, frame end
        end
    end
    return m
end

-- slide a frame in one direction until its real edge touches the next frame or the screen edge
function Positioning.Slide(frame, direction)
    if not frame or InCombatLockdown() then return end
    tick = nil   -- a move is measured afresh
    local m = limitsOf(frame)
    if not m then return end
    local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local dx, dy = 0, 0
    if direction == "left" then dx = m.left - m.l
    elseif direction == "right" then dx = m.right - m.r
    elseif direction == "down" then dy = m.down - m.b
    elseif direction == "up" then dy = m.up - m.t end
    Positioning.MoveBy(frame, round(dx / k, 1), round(dy / k, 1))
end

-- the other frame under the mouse (the smallest one, where boxes overlap)
local function hovered(selected)
    if not GetCursorPosition then return end
    local x, y = GetCursorPosition()
    local u = UIParent:GetEffectiveScale()
    x, y = x / u, y / u
    local best, size
    for _, other in ipairs(otherFrames(selected)) do
        local frame, l, r, b, t = other.frame, other.l, other.r, other.b, other.t
        if x >= l and x <= r and y >= b and y <= t and (not size or (r - l) * (t - b) < size) then
            best, size = frame, (r - l) * (t - b)
        end
    end
    return best
end

-- Lines where the frame is aligned: its edges with other frames' edges, its centre with their centres and the middle of
-- the screen. The nearest match on each axis; faint within 3 units, full when exact. Nothing snaps to them.
local NEAR = 3
function Positioning.Aligned(selected)
    local l, r, b, t = boundsOf(selected)
    if not l then return end
    local best = {}
    local function try(axis, value, target)
        local off = math.abs(value - target)
        if off <= NEAR and (not best[axis] or off < best[axis].off) then best[axis] = { at = target, off = off } end
    end
    local function compare(axis, low, high, otherLow, otherHigh)
        try(axis, low, otherLow) try(axis, low, otherHigh) try(axis, high, otherLow) try(axis, high, otherHigh)
        try(axis, (low + high) / 2, (otherLow + otherHigh) / 2)
    end
    try("x", (l + r) / 2, UIParent:GetWidth() / 2)
    try("y", (b + t) / 2, UIParent:GetHeight() / 2)
    for _, other in ipairs(otherFrames(selected)) do
        compare("x", l, r, other.l, other.r)
        compare("y", b, t, other.b, other.t)
    end
    return best.x, best.y
end

-- alpha: how visible the parts that belong to a move are (0: only what the pointer asks for); dragging: the mouse holds it
local function drawZones(selected, alpha, dragging)
    zones = zones or buildZones()
    zones:Reset()
    if not selected or not editing() then zones:Hide() return end
    zones:Show()
    alpha = alpha or 1
    local l, r, b, t = boundsOf(selected)
    if not l then return end
    if picking then zones:Label(L["Click a Frame..."], 14, 14, nil, true) return end
    local cx, cy = (l + r) / 2, (b + t) / 2
    if alpha > 0 and Positioning.Option("nudgeLines") then
        local x, y = Positioning.Aligned(selected)
        if x then zones:Rule(true, x.at, alpha * (x.off < 0.75 and 1 or 0.3)) end
        if y then zones:Rule(false, y.at, alpha * (y.off < 0.75 and 1 or 0.3)) end
    end
    if Positioning.Option("nudgeDistance") then
        local me = nameOf(selected)
        if alpha > 0 then
            local m = limitsOf(selected)
            -- centred on the outline; outward from there only when a tiny frame would stack two of them
            local function badge(size, x, y, dx, dy, other, edge)
                local units = math.max(round(size, 0), 0)
                local to = other and nameOf(other) or edge
                local spots = { { x, y }, { x + dx, y + dy }, { cx, t + 36 }, { cx, b - 36 },   -- the rest: tiny frame in a corner
                                { l - 60, cy }, { r + 60, cy }, { cx, t + 60 }, { cx, b - 60 } }
                zones:Label(tostring(units), x, y, string.format(L["%d units between %s and %s."], units, me, to), false, spots, alpha)
            end
            badge(m.up - t, cx, t, 0, 24, m.upOf, L["the top edge of the screen"])
            badge(b - m.down, cx, b, 0, -24, m.downOf, L["the bottom edge of the screen"])
            badge(l - m.left, l, cy, -30, 0, m.leftOf, L["the left edge of the screen"])
            badge(m.right - r, r, cy, 30, 0, m.rightOf, L["the right edge of the screen"])
        end
        -- the frame under the mouse: how far its facing edges are from the selected frame's, shown beside the pointer
        local other = not dragging and hovered(selected)
        if other then
            local ol, orr, ob, ot = boundsOf(other)
            local across, updown
            -- 0.5: edges that touch count as facing, despite rounding
            if ol >= r - 0.5 then across = ol - r elseif orr <= l + 0.5 then across = l - orr end
            if ob >= t - 0.5 then updown = ob - t elseif ot <= b + 0.5 then updown = b - ot end
            local row = 0
            local function beside(size, axis)
                local units = math.max(round(size, 0), 0)
                local text = (across and updown) and (axis .. " " .. units) or tostring(units)
                zones:Label(text, 14, 14 + row * 22, string.format(L["%d units between %s and %s."], units, me, nameOf(other)), true)
                row = row + 1
            end
            if updown then beside(updown, L["Y"]) end
            if across then beside(across, L["X"]) end   -- upper of the two
        end
    end
    -- on the frame, the controls make way for the position while it is dragged
    if dragging then
        local x, y = Positioning.OffsetOf(selected)
        local inside = (t - b) >= 100 and { cx, cy - 26 } or { cx, b - 28 }
        zones:Label(x .. ", " .. y, cx, cy, nil, false, { inside, { cx, b - 28 }, { cx, t + 28 }, { cx, t + 52 } })
    end
end
Positioning.DrawZones = drawZones   -- exposed for the tests
function Positioning.Badges() return zones and zones.placed or {} end
function Positioning.Controls() return bar end
-- hidden, not only emptied: the spot that follows the mouse stops running with it
local function hideZones() if zones then zones:Reset() zones:Hide() end end

-- The key frame only listens while the controls are showing, so ordinary play (and combat) never touches it.
local keysFrame
local function listen(on)
    if keysFrame then keysFrame:EnableKeyboard(on and true or false) end
end

-- The other frames step back while one is selected; the one under the pointer comes forward again. Only boxes that are
-- fully visible are touched, so an addon that hides them keeps them hidden.
local DIM = 0.4
local dims = {}   -- selection box -> the alpha we gave it
local pointed     -- the other frame under the pointer
local function dimOthers(elapsed)
    if not Positioning.OthersEnabled() then return end
    eachFrame(function(frame, box)
        if not box.SetAlpha or not box.GetAlpha then return end
        local alpha = box:GetAlpha()
        if secret(alpha) then
            alpha = dims[box]              -- unreadable: go on from what we gave it
            if not alpha then return end   -- never ours: leave it, it may be hidden on purpose
        end
        alpha = alpha or 1
        if dims[box] and math.abs(alpha - dims[box]) > 0.02 then dims[box] = nil return end   -- someone else changed it
        if not dims[box] and alpha < 0.99 then return end
        local target = (frame == current or frame == pointed or picking) and 1 or DIM
        if alpha == target then return end
        local step = elapsed * 4
        alpha = alpha < target and math.min(alpha + step, target) or math.max(alpha - step, target)
        box:SetAlpha(alpha)
        dims[box] = alpha < 1 and alpha or nil
    end)
end
local function undim()
    for box, alpha in pairs(dims) do
        local seen = box:GetAlpha()
        if secret(seen) or math.abs((seen or 1) - alpha) <= 0.02 then box:SetAlpha(1) end
        dims[box] = nil
    end
end

-- move the frame being edited, in units
local function nudge(dx, dy)
    if not (bar and bar:IsShown() and current and editing()) or InCombatLockdown() then return false end
    local x, y = Positioning.OffsetOf(current)
    if not x then return false end
    Positioning.PlaceAtOffset(current, x + dx, y + dy)
    return true
end

-- The controls -------------------------------------------------------------------------------------
-- Icons are Blizzard's arrow and undo art; the lines beside them are plain colour.
local ARROW = "Interface\\ChatFrame\\ChatFrameExpandArrow"   -- points right
local TURN = { right = 0, up = math.pi / 2, left = math.pi, down = -math.pi / 2 }
local SIZE = 26   -- of a button
local function inWindow()
    local c = ns.db and ns.db.convenience
    return c ~= nil and c.nudgeLayout == "window"
end

local function iconButton(parent, title, tip, onClick)
    local ok, button = pcall(CreateFrame, "Button", nil, parent, "SquareIconButtonTemplate")
    if not ok or type(button) ~= "table" then
        button = CreateFrame("Button", nil, parent)
        button:SetNormalTexture("Interface\\Buttons\\UI-SquareButton-Up")
        button:SetPushedTexture("Interface\\Buttons\\UI-SquareButton-Down")
        button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    end
    button:SetSize(SIZE, SIZE)
    button:SetScript("OnClick", onClick)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(title, 1, 1, 1)
        if tip then GameTooltip:AddLine(tip, nil, nil, nil, true) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    function button:Arrow(direction, x, y, size)
        local icon = self:CreateTexture(nil, "OVERLAY")
        icon:SetTexture(ARROW)
        icon:SetRotation(TURN[direction])
        icon:SetSize(size, size)
        icon:SetPoint("CENTER", self, "CENTER", x - 1, y)
    end
    function button:Bar(x, y, w, h)
        local line = self:CreateTexture(nil, "OVERLAY")
        line:SetColorTexture(1, 0.82, 0, 1)
        line:SetSize(w, h)
        line:SetPoint("CENTER", self, "CENTER", x - 1, y)
    end
    return button
end

local function build()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:Hide()

    -- the window's border and title; hidden when the controls sit on the frame
    local panel, native = blizzardFrame(frame, "DialogBorderTranslucentTemplate")
    panel:SetAllPoints(frame)
    if not native then
        local back = panel:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints()
        back:SetColorTexture(0.05, 0.04, 0.03, 0.9)
    end
    frame.panel = panel
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.title:SetPoint("TOPLEFT", 14, -16)
    frame.title:SetPoint("TOPRIGHT", -14, -16)
    frame:SetScript("OnDragStart", function(self) if self.window then self:StartMoving() end end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if not self.window then return end
        local x, y = self:GetCenter()
        if not x then return end
        ns.db.convenience.nudgeWindow = { x = round(x - UIParent:GetWidth() / 2, 0), y = round(y - UIParent:GetHeight() / 2, 0) }
        self:Place()
    end)

    -- the mouse wheel over the selected frame; clicks and drags pass through to Edit Mode
    local wheel = CreateFrame("Frame", nil, UIParent)
    wheel:SetFrameStrata("FULLSCREEN")
    wheel:EnableMouse(false)
    wheel:EnableMouseWheel(true)
    wheel:Hide()
    wheel:SetScript("OnMouseWheel", function(_, delta)
        if IsShiftKeyDown() then nudge(delta, 0) else nudge(0, delta) end
    end)
    frame.wheel = wheel

    local function axis(label, vertical)
        local text = frame:CreateFontString(nil, nil, "GameFontNormal")
        text:SetText(label)
        text:SetShadowOffset(1, -1)
        local box = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
        box:SetSize(52, 20)
        box.label = text
        box:SetAutoFocus(false)
        box:SetJustifyH("CENTER")
        box:SetMaxLetters(6)
        local function apply()
            local value = tonumber(box:GetText())
            if value and box.frame then   -- the frame the number was typed for, even if another is selected by now
                Positioning.PlaceAtOffset(box.frame, not vertical and value or nil, vertical and value or nil)
            end
        end
        box:SetScript("OnEditFocusGained", function(self) self.frame = current self:HighlightText() end)
        box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEscapePressed", function(self) self.cancelled = true self:ClearFocus() end)
        box:SetScript("OnEditFocusLost", function(self)
            if not self.cancelled then apply() end
            self.cancelled, self.frame = nil, nil
            self:HighlightText(0, 0)
        end)
        box:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:SetText(L["Units from the center of the screen"], 1, 1, 1)
            GameTooltip:AddLine(L["Arrow keys move the frame 1 unit, Shift 10 units. Hold to keep moving."], nil, nil, nil, true)
            GameTooltip:AddLine(L["The mouse wheel over the frame moves it 1 unit up or down, with Shift left or right."], nil, nil, nil, true)
            GameTooltip:Show()
        end)
        box:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return box
    end
    frame.XBox = axis(L["X"], false)
    frame.YBox = axis(L["Y"], true)

    local buttons = {}
    frame.buttons = buttons
    buttons.undo = iconButton(frame, L["Undo"], L["Takes back the last move."], function() if current then Positioning.Undo(current) end end)
    local undoIcon = buttons.undo:CreateTexture(nil, "OVERLAY")
    undoIcon:SetSize(16, 16)
    undoIcon:SetPoint("CENTER", -1, 0)
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("common-icon-undo") then
        undoIcon:SetAtlas("common-icon-undo")
    else
        undoIcon:SetTexture("Interface\\Buttons\\UI-RefreshButton")
    end
    buttons.reset = iconButton(frame, L["Reset"], L["Puts the frame back where it was when you opened Edit Mode."],
        function() if current then Positioning.Reset(current) end end)
    local resetIcon = buttons.reset:CreateTexture(nil, "OVERLAY")
    resetIcon:SetSize(16, 16)
    resetIcon:SetPoint("CENTER", -1, 0)
    resetIcon:SetTexture("Interface\\Buttons\\UI-RefreshButton")

    local NAMES = { left = L["Left"], right = L["Right"], up = L["Up"], down = L["Down"] }
    local STEP = { left = { -1, 0 }, right = { 1, 0 }, up = { 0, 1 }, down = { 0, -1 } }
    for direction, step in pairs(STEP) do
        -- 1 unit (window only): held, it keeps moving like the arrow keys do
        local arrow = iconButton(frame, NAMES[direction], L["Moves the frame 1 unit, Shift 10 units. Hold to keep moving."])
        arrow:Arrow(direction, 0, 0, 16)
        local function go()
            local size = IsShiftKeyDown() and 10 or 1
            nudge(step[1] * size, step[2] * size)
        end
        arrow:HookScript("OnMouseDown", function(self) self.held = 0 go() end)
        arrow:HookScript("OnMouseUp", function(self) self.held = nil end)
        arrow:HookScript("OnHide", function(self) self.held = nil end)
        arrow:SetScript("OnUpdate", function(self, elapsed)
            if not self.held then return end
            self.held = self.held + elapsed
            if self.held > 0.4 then self.held = 0.4 - 0.04 go() end
        end)
        buttons["step" .. direction] = arrow
        -- slide to the next edge: an arrow against a wall
        local slide = iconButton(frame, NAMES[direction], L["Slides the frame until it touches the next frame or the edge of the screen."],
            function() if current then Positioning.Slide(current, direction) end end)
        slide:Arrow(direction, -step[1] * 2, -step[2] * 2, 14)
        slide:Bar(step[1] * 6, step[2] * 6, step[1] ~= 0 and 2 or 12, step[2] ~= 0 and 2 or 12)
        buttons["slide" .. direction] = slide
    end

    buttons.centerh = iconButton(frame, L["Center H"], L["Puts the frame on the middle of the screen, left to right."],
        function() if current then Positioning.PlaceAt(current, 0, nil) end end)
    buttons.centerh:Bar(0, 0, 1, 14)
    buttons.centerh:Bar(0, 0, 11, 6)
    buttons.centerv = iconButton(frame, L["Center V"], L["Puts the frame on the middle of the screen, top to bottom."],
        function() if current then Positioning.PlaceAt(current, nil, 0) end end)
    buttons.centerv:Bar(0, 0, 14, 1)
    buttons.centerv:Bar(0, 0, 6, 11)
    buttons.mirror = iconButton(frame, L["Mirror"],
        L["Then click another frame. This one moves to the same height on the other side of the screen, as far from the center."],
        function() picking = not picking and current or nil end)
    buttons.mirror:Bar(0, 0, 1, 14)
    buttons.mirror:Arrow("left", -4, 0, 10)
    buttons.mirror:Arrow("right", 5, 0, 10)

    -- lay out what the options ask for: on the frame two short rows, in the window one row per kind of control
    function frame:Layout()
        local window = inWindow()
        local center, mirror, slide = Positioning.Option("nudgeCenter"), Positioning.Option("nudgeMirror"), Positioning.Option("nudgeSlide")
        local key = table.concat({ tostring(window), tostring(center), tostring(mirror), tostring(slide) }, ",")
        if self.laidOut == key then return end
        self.laidOut, self.window = key, window
        local edges = slide and { "slideleft", "slideright", "slideup", "slidedown" } or {}
        local rest = {}
        if center then rest[1], rest[2] = "centerh", "centerv" end
        if mirror then rest[#rest + 1] = "mirror" end
        local rows
        if window then
            rows = { { "stepleft", "stepup", "stepdown", "stepright", "gap", "undo", "reset" }, edges, rest }
        else
            local all = {}
            for _, name in ipairs(edges) do all[#all + 1] = name end
            if #edges > 0 and #rest > 0 then all[#all + 1] = "gap" end
            for _, name in ipairs(rest) do all[#all + 1] = name end
            rows = { all }
        end
        for _, button in pairs(buttons) do button:Hide() end
        local width = window and 212 or 216
        local y = window and -36 or 0
        -- X, Y (and on the frame, Undo and Reset beside them)
        local x = (width - (window and 152 or 208)) / 2
        for _, box in ipairs({ self.XBox, self.YBox }) do
            box.label:ClearAllPoints()
            box.label:SetPoint("LEFT", self, "TOPLEFT", x, y - SIZE / 2)
            box:ClearAllPoints()
            box:SetPoint("LEFT", self, "TOPLEFT", x + 18, y - SIZE / 2)
            x = x + 82
        end
        if not window then
            buttons.undo:ClearAllPoints()
            buttons.undo:SetPoint("LEFT", self, "TOPLEFT", x - 8, y - SIZE / 2)
            buttons.reset:ClearAllPoints()
            buttons.reset:SetPoint("LEFT", self, "TOPLEFT", x - 8 + SIZE, y - SIZE / 2)
        end
        y = y - SIZE - 2
        for _, row in ipairs(rows) do
            if #row > 0 then
                local wide = 0
                for _, name in ipairs(row) do wide = wide + (name == "gap" and 8 or SIZE) end
                x = (width - wide) / 2
                for _, name in ipairs(row) do
                    if name ~= "gap" then
                        buttons[name]:ClearAllPoints()
                        buttons[name]:SetPoint("LEFT", self, "TOPLEFT", x, y - SIZE / 2)
                        -- Undo and Reset show once the frame has moved
                        if name ~= "undo" and name ~= "reset" then buttons[name]:Show() end
                    end
                    x = x + (name == "gap" and 8 or SIZE)
                end
                y = y - SIZE - 2
            end
        end
        self:SetSize(width, -y - 2 + (window and 14 or 0))
        self.barWidth, self.barHeight = width, -y - 2
        panel:SetShown(window)
        self.title:SetShown(window)
        self:EnableMouse(window)   -- on the frame only the boxes and buttons take the mouse, so it still drags
    end

    -- where the controls go: where the window was left, or inside a roomy frame, or beside a small one
    function frame:Place()
        if not current then return end
        self:ClearAllPoints()
        if self.window then
            local spot = ns.db.convenience.nudgeWindow
            self:SetPoint("CENTER", UIParent, "CENTER", spot and spot.x or -360, spot and spot.y or 60)
            return
        end
        local art = artOf(current)
        local l, r, b, t = boundsOf(current)
        if not l then return end
        local w, h = self.barWidth, self.barHeight
        local roomy = r - l >= w + 16 and t - b >= 2 * (h + 28)   -- below its name, clear of the badge on its outline
        if not roomy and b >= h + 18 then
            self:SetPoint("TOP", art, "BOTTOM", 0, -14)
        elseif not roomy and UIParent:GetHeight() - t >= h + 18 then
            self:SetPoint("BOTTOM", art, "TOP", 0, 14)
        else
            self:SetPoint("BOTTOM", art, "BOTTOM", 0, 14)
        end
    end

    frame:SetScript("OnShow", function() listen(true) end)
    frame:SetScript("OnHide", function(self)
        listen(false)
        hideZones()
        undim()
        self.wheel:Hide()
        self:SetAlpha(1)
    end)
    frame:SetScript("OnUpdate", function(self, elapsed)
        self.elapsed = (self.elapsed or 0) + elapsed
        local time = now()
        local recent = track.moving or (track.at and time - track.at < 1.5)
        if recent or self.elapsed >= 0.1 then
            local box = current and selectionOf(current)
            if not current or not editing() or not (box and box.isSelected) then self:Hide() return end
            self.elapsed = 0
            local x, y = Positioning.OffsetOf(current)
            if not x then self:Hide() return end
            local held = IsMouseButtonDown and IsMouseButtonDown("LeftButton")
            if x ~= track.x or y ~= track.y then
                if not track.moving then remember(current, track.restX, track.restY) end
                track.moving, track.at, track.x, track.y = true, time, x, y
            elseif track.moving and not held and time - track.at > 0.4 then
                rest(current)
                self:Place()
            end
            local dragging = track.moving and held and not self.window
            self.target = dragging and 0 or 1
            if track.at and zones and zones:Pointed() then track.at = math.max(track.at, time - 1) end
            local left = track.at and (track.moving and held and 1 or (1.5 - (time - track.at)) / 0.3) or 0
            tick = {}
            drawZones(current, math.max(0, math.min(1, left)), dragging)
            pointed = not dragging and hovered(current) or nil
            tick = nil
            buttons.undo:SetShown(history[current] ~= nil and #history[current] > 0)
            buttons.reset:SetShown(moved(current))
            if picking then buttons.mirror:LockHighlight() else buttons.mirror:UnlockHighlight() end
            if not self.XBox:HasFocus() then self.XBox:SetText(tostring(x)) end
            if not self.YBox:HasFocus() then self.YBox:SetText(tostring(y)) end
        end
        dimOthers(elapsed)
        -- fade in when selected, out of the way while dragged
        local alpha, target = self:GetAlpha() or 1, self.target or 1
        if alpha ~= target then
            local step = elapsed * 7
            self:SetAlpha(alpha < target and math.min(alpha + step, target) or math.max(alpha - step, target))
        end
    end)
    return frame
end

local function show(frame)
    if frame ~= current then track = {} end
    current = frame
    if not frame or not allowed(frame) then if bar then bar:Hide() end return end
    if InCombatLockdown() then return end   -- the end of combat brings them up
    begin(frame)
    if not track.x then rest(frame) end
    bar = bar or build()
    bar.XBox:ClearFocus()
    bar.YBox:ClearFocus()
    bar:Layout()
    bar:Place()
    bar.title:SetText(nameOf(frame))
    bar.wheel:ClearAllPoints()
    bar.wheel:SetAllPoints(artOf(frame))
    bar.wheel:Show()
    if not bar:IsShown() then bar:SetAlpha(0) end
    bar.target = 1
    bar:Show()
end

-- Selecting ---------------------------------------------------------------------------------------
-- Every selection box is told ShowSelected when its frame is selected, whoever made it.
local hooked = setmetatable({}, { __mode = "k" })
local function isBox(object)
    return type(object.ShowSelected) == "function" and type(object.ShowHighlighted) == "function"
end

function Positioning.HookFrames(search)
    known = nil
    if search and EnumerateFrames then
        local listed = {}
        eachFrame(function(_, box) listed[box] = true end)
        local object = EnumerateFrames()
        while object do
            if not (object.IsForbidden and object:IsForbidden()) and not listed[object] and isBox(object) then
                local parent = type(object.parent) == "table" and object.parent or object:GetParent()
                if parent and parent ~= UIParent then strays[parent] = object end
            end
            object = EnumerateFrames(object)
        end
    end
    eachFrame(function(frame, box)
        if hooked[box] or not isBox(box) then return end
        hooked[box] = true
        hooksecurefunc(box, "ShowSelected", function() picked(frame) show(frame) end)
    end)
end

-- arrow keys move the frame being edited while the controls are showing and no box has the keyboard
local ARROWS = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }
local function arrowKeys()
    local keys = CreateFrame("Frame", nil, UIParent)
    keysFrame = keys
    keys:EnableKeyboard(false)
    local propagating = true   -- SetPropagateKeyboardInput is blocked in combat, so it is only called when it must change
    if keys.SetPropagateKeyboardInput then keys:SetPropagateKeyboardInput(true) end
    local function propagate(value)
        if value == propagating or InCombatLockdown() or not keys.SetPropagateKeyboardInput then return end
        propagating = value
        keys:SetPropagateKeyboardInput(value)
    end
    local held, heldFor
    local repeating                    -- the per-frame script, there only while an arrow is held
    local function hold(key)
        held, heldFor = key, 0
        keys:SetScript("OnUpdate", key and repeating or nil)
    end
    local function step(key)
        local dir = ARROWS[key]
        if not dir or GetCurrentKeyBoardFocus() then return false end
        local size = IsShiftKeyDown() and 10 or 1
        return nudge(dir[1] * size, dir[2] * size)
    end
    keys:SetScript("OnKeyDown", function(_, key)
        local handled = step(key)
        hold(handled and key or nil)
        propagate(not handled)
    end)
    keys:SetScript("OnKeyUp", function() hold(nil) propagate(true) end)
    -- hold an arrow: after a short wait the frame keeps moving
    function repeating(_, elapsed)
        if not held then return end
        if IsKeyDown and not IsKeyDown(held) then hold(nil) propagate(true) return end
        heldFor = heldFor + elapsed
        if heldFor > 0.4 then
            heldFor = 0.4 - 0.04
            if not step(held) then hold(nil) propagate(true) end
        end
    end
end

local function searchWanted()
    if Positioning.OthersEnabled() then return true end
    for _, name in ipairs({ "nudgeDistance", "nudgeLines", "nudgeSlide", "nudgeMirror" }) do
        if Positioning.Option(name) then return true end
    end
    return false
end

function Positioning.Start()
    Positioning.HookFrames()
    arrowKeys()
    -- combat: nothing of ours may hold the keyboard; afterwards a frame that is still selected gets its controls back
    local combat = CreateFrame("Frame")
    combat:RegisterEvent("PLAYER_REGEN_DISABLED")
    combat:RegisterEvent("PLAYER_REGEN_ENABLED")
    combat:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            if bar then bar:Hide() end
            listen(false)
        elseif current and editing() then
            local box = selectionOf(current)
            if box and box.isSelected then show(current) end
        end
    end)
    if EditModeManagerFrame and EditModeManagerFrame.HookScript then
        -- the search for boxes no library lists runs a moment later, once every addon has set its frames up
        EditModeManagerFrame:HookScript("OnShow", function()
            Positioning.HookFrames()
            -- going through every frame of the interface is only worth it once something will use what it finds
            if C_Timer and C_Timer.After and searchWanted() then
                C_Timer.After(0.2, function() Positioning.HookFrames(true) end)
            end
        end)
        EditModeManagerFrame:HookScript("OnHide", forget)
        if EditModeManagerFrame.SelectLayout then hooksecurefunc(EditModeManagerFrame, "SelectLayout", forget) end
    end
end
