-- Positioning bar: pixel maths, Mirror, and the key frame; the toggle defaults to off.
local Helpers = dofile("tools/tests/helpers.lua")
local env, ns = Helpers.load("Organon")
Helpers.fire(env, "ADDON_LOADED", "Organon")

local lib = ns.LibEditMode
lib.SettingType = { Slider = 1, Dropdown = 2, Checkbox = 3, Expander = "expander" }
local rows = ns.JunkWindow.EditSettings(lib)
for _, row in ipairs(rows) do assert(not (row.name or ""):find("Position", 1, true), "no Position section any more") end
assert(ns.Positioning.OthersEnabled() == false, "Edit Mode Nudge is off by default")
env.hooksecurefunc = env.hooksecurefunc or function(object, name, hook)
    local original = object[name]
    object[name] = function(...) local r = original(...) hook(...) return r end
end
_G.hooksecurefunc = env.hooksecurefunc
env.InCombatLockdown = function() return false end
local manager = env.CreateFrame("Frame")
manager.SelectLayout = function() end
manager:Hide()
env.EditModeManagerFrame, _G.EditModeManagerFrame = manager, manager
env.GetCurrentKeyBoardFocus = function() return nil end
env.Mixin = env.Mixin or function(target, ...) for _, m in ipairs({ ... }) do for k, v in pairs(m) do target[k] = v end end return target end
assert(pcall(ns.Positioning.Start), "Start builds the key frame")
for _, frame in ipairs(env.UIParent.kids or {}) do
    assert(not (frame.scripts.OnKeyDown and frame.scripts.OnUpdate), "nothing runs every frame until an arrow is held")
end
ns.SettingsWindow.Show("Edit Mode")
local text = table.concat(Helpers.texts(ns.SettingsWindow.GetFrame()), "\n")
assert(text:find("Edit Mode Nudge", 1, true), "option listed")
assert(ns.db.convenience.nudgeLayout == "frame", "on the frame by default")

-- the screen maths puts frames where the numbers say (a 1000 x 600 screen)
env.UIParent.GetWidth = function() return 1000 end
env.UIParent.GetHeight = function() return 600 end
env.UIParent.GetEffectiveScale = function() return 1 end
local function frameAt(cx, cy)
    local f = { cx = cx, cy = cy, x = 0, y = 0 }
    function f:GetPoint() return "CENTER", nil, "CENTER", self.x, self.y end
    function f:GetCenter() return self.cx, self.cy end
    function f:GetEffectiveScale() return 1 end
    function f:GetLeft() return self.cx - 100 end
    function f:GetRight() return self.cx + 100 end
    function f:GetBottom() return self.cy - 30 end
    function f:GetTop() return self.cy + 30 end
    function f:ClearAllPoints() end
    function f:SetPoint(_, _, _, x, y) self.cx = self.cx + (x - self.x) self.cy = self.cy + (y - self.y) self.x, self.y = x, y end
    return f
end
local f = frameAt(400, 300)
ns.Positioning.PlaceAt(f, 0, nil)
assert(f.cx == 500 and f.cy == 300, "0, 0 is the exact middle")
ns.Positioning.PlaceAt(f, -50, -50)
assert(f.cx == 250 and f.cy == 150, "-50, -50 is the middle of the bottom left quarter")
ns.Positioning.PlaceAt(f, 100, 100)
assert(f.cx == 1000 and f.cy == 600, "100, 100 is the top right corner")
local reference, other = frameAt(200, 450), frameAt(700, 100)
ns.Positioning.Mirror(other, reference)
assert(other.cx == 800 and other.cy == 450, "mirrored across the centre line, same height")
assert(reference.cx == 200 and reference.cy == 450, "the reference stays put")
local g = frameAt(400, 300)
local ax, ay = ns.Positioning.OffsetOf(g)
assert(ax == -100 and ay == 0, "400, 300 is -100, 0 units from the middle")
ns.Positioning.PlaceAtOffset(g, 0, nil)
assert(g.cx == 500 and g.cy == 300, "0 is the exact middle")
ns.Positioning.PlaceAtOffset(g, -250, -150)
assert(g.cx == 250 and g.cy == 150, "-250, -150 is the middle of the bottom left quarter")
ns.Positioning.PlaceAtOffset(g, 501, nil)
assert(g.cx == 1001, "a unit past the edge is allowed to be typed")
-- the numbers are Blizzard's: the UI scale never changes them, a frame's own scale does
env.UIParent.GetEffectiveScale = function() return 0.7 end
local scaled = frameAt(500, 100)
scaled.GetEffectiveScale = function() return 0.7 end
local sx, sy = ns.Positioning.OffsetOf(scaled)
assert(sx == 0 and sy == -200, "200 units under the middle reads -200 at UI scale 0.7, not -140")
ns.Positioning.PlaceAtOffset(scaled, 0, -199)
assert(math.abs(scaled.cy - 101) < 0.01, "one step is one unit")
local half = frameAt(500, 200)   -- its own scale 0.5: 250, 100 on the screen
half.GetEffectiveScale = function() return 0.35 end
sx, sy = ns.Positioning.OffsetOf(half)
assert(sx == -250 and sy == -200, "a scaled frame is counted where it is on the screen")
ns.Positioning.PlaceAtOffset(half, 0, 0)
assert(half.cx == 1000 and half.cy == 600, "and lands on the middle")
env.UIParent.GetEffectiveScale = function() return 1 end
env.UIParent.SetAllPoints = env.UIParent.SetAllPoints or function() end
ns.LibEditMode.isEditing = true
ns.db.convenience.nudgeDistance = true
local okDraw, errDraw = pcall(ns.Positioning.DrawZones, frameAt(500, 300))
ns.db.convenience.nudgeDistance = false
assert(okDraw, "badges draw: " .. tostring(errDraw))
-- hovering another frame shows how far its facing edges are from the selected one
local beside = frameAt(700, 450)   -- 100 to the right of, and 90 above, a frame at 400, 300
function beside:IsShown() return true end
ns.LibEditMode.frameSelections = ns.LibEditMode.frameSelections or {}
ns.LibEditMode.frameSelections[beside] = {}
_G.GetCursorPosition = function() return 700, 450 end
env.GetCursorPosition = _G.GetCursorPosition
local seen, format = {}, string.format
string.format = function(pattern, a, ...)
    if pattern:find("units between") then seen[#seen + 1] = a end
    return format(pattern, a, ...)
end
ns.db.convenience.nudgeDistance = true
ns.Positioning.DrawZones(frameAt(400, 300))
string.format = format
ns.db.convenience.nudgeDistance = false
ns.LibEditMode.frameSelections[beside] = nil
assert(#seen == 6 and seen[5] == 90 and seen[6] == 100, "four edge badges plus the two gaps to the hovered frame: " .. table.concat(seen, ","))
-- badges never stack, on a small frame in the open or in a corner
ns.db.convenience.nudgeDistance = true
for _, at in ipairs({ { 500, 300, 40, 15 }, { 500, 300, 100, 30 }, { 40, 15, 40, 15 }, { 960, 585, 40, 15 } }) do
    local cx, cy, hw, hh = at[1], at[2], at[3], at[4]
    local tiny = frameAt(cx, cy)
    function tiny:GetLeft() return self.cx - hw end
    function tiny:GetRight() return self.cx + hw end
    function tiny:GetBottom() return self.cy - hh end
    function tiny:GetTop() return self.cy + hh end
    ns.Positioning.DrawZones(tiny)
    local placed = ns.Positioning.Badges()
    assert(#placed == 4, "four badges")
    for i = 1, 4 do
        for j = i + 1, 4 do
            local a, c = placed[i], placed[j]
            assert(math.abs(a.x - c.x) >= (a.width + c.width) / 2 or math.abs(a.y - c.y) >= 20, "badges overlap at " .. cx .. "," .. cy)
        end
    end
end
ns.db.convenience.nudgeDistance = false
local sl = frameAt(400, 300)
ns.Positioning.Slide(sl, "left")
assert(sl.cx == 100, "slides until its left edge touches the screen edge")
ns.Positioning.Slide(sl, "down")
assert(sl.cy == 30, "slides until its bottom edge touches the screen edge")
ns.Positioning.Slide(sl, "right")
assert(sl.cx == 900, "slides to the right screen edge")
-- a Blizzard frame whose art is larger than the frame: Edit Mode's box says where it is seen
local skinned = frameAt(400, 300)
skinned.Selection = {
    GetLeft = function() return skinned.cx - 110 end, GetRight = function() return skinned.cx + 110 end,
    GetBottom = function() return skinned.cy - 40 end, GetTop = function() return skinned.cy + 40 end,
    GetEffectiveScale = function() return 1 end,
}
ns.Positioning.Slide(skinned, "left")
assert(skinned.cx == 110, "the art, not the smaller frame, stops at the screen edge")
ns.Positioning.Slide(skinned, "down")
assert(skinned.cy == 40, "same at the bottom")
-- a selection box as Blizzard's template makes it
local function boxFor(frame)
    local box = env.CreateFrame("Frame")
    box.parent, box.system = frame, { GetSystemName = function() return "Their Frame" end }
    box.ShowSelected = function(self) self.isSelected = true end
    box.ShowHighlighted = function(self) self.isSelected = false end
    box.alpha = 1
    box.GetAlpha = function(self) return self.alpha end
    box.SetAlpha = function(self, value) self.alpha = value end
    return box
end
-- any Edit Mode library, whatever its name: found by its frameSelections, asked to move its own frames
local theirs, moved = frameAt(400, 300), nil
function theirs:IsShown() return true end
local box = boxFor(theirs)
local library = { frameSelections = { [theirs] = box }, internal = {
    MoveParent = function(_, which, dx, dy) moved = which theirs.cx, theirs.cy = theirs.cx + dx, theirs.cy + dy end } }
env.LibStub = { IterateLibraries = function() return pairs({ ["SomeEditMode-1.0"] = library, ["Other-1.0"] = {} }) end }
-- and a box on screen that no library lists: its owner's drag handler saves the move
local stray, saved = frameAt(600, 100), 0
local strayBox = boxFor(stray)
strayBox:SetScript("OnDragStop", function() saved = saved + 1 end)
env.EnumerateFrames = function(after) if not after then return strayBox end end
ns.Positioning.HookFrames(true)
env.EnumerateFrames = nil
ns.Positioning.PlaceAtOffset(theirs, 0, nil)
assert(moved == box and theirs.cx == 500, "their library moves the frame, so it is saved")
ns.Positioning.PlaceAtOffset(stray, 0, nil)
assert(stray.cx == 500 and saved == 1, "a stray frame is saved by its owner")

-- selecting one shows the controls, in both layouts
local clock = 100
env.GetTime = function() return clock end
env.IsShiftKeyDown = function() return false end
local mouseDown = false
env.IsMouseButtonDown = function() return mouseDown end
env.GetCursorPosition = function() return 0, 0 end
_G.GetCursorPosition = env.GetCursorPosition
local before = #env.frames
box:ShowSelected()
assert(#env.frames == before, "nothing on other addons' frames while Edit Mode Nudge is off")
ns.db.convenience.editModeNudge = true
for _, key in ipairs({ "nudgeDistance", "nudgeLines", "nudgeCenter", "nudgeSlide", "nudgeMirror" }) do ns.db.convenience[key] = true end
local controls
for _, layout in ipairs({ "frame", "window" }) do
    ns.db.convenience.nudgeLayout = layout
    box:ShowHighlighted()
    box:ShowSelected()
    controls = ns.Positioning.Controls()
    assert(controls and controls:IsShown(), "the controls show: " .. layout)
    assert(controls.title.text == "Their Frame", "named as Edit Mode names it")
    assert(controls.buttons.slideleft:IsShown() and controls.buttons.mirror:IsShown(), "the options' buttons are there")
    assert(controls.buttons.stepleft:IsShown() == (layout == "window"), "1 px arrows only in the window")
    assert(controls.panel:IsShown() == (layout == "window"), "a border only around the window")
end
local function tick(seconds) clock = clock + seconds controls:RunScript("OnUpdate", seconds) end
-- the others dim, the selected one does not
for _ = 1, 10 do tick(0.1) end
assert(box.alpha == 1 and math.abs(strayBox.alpha - 0.4) < 0.01, "the other frames step back: " .. strayBox.alpha)
assert(#ns.Positioning.Badges() == 0, "no gaps while nothing moves")
-- wheel, then Undo: a burst is one step
local from = theirs.cy
for _ = 1, 3 do controls.wheel:RunScript("OnMouseWheel", 1) tick(0.05) end
assert(theirs.cy == from + 3, "the wheel moves it 1 px a notch")
assert(#ns.Positioning.Badges() == 4, "gaps while it moves")
do
    local measured, left = 0, stray.GetLeft
    stray.GetLeft = function(self) measured = measured + 1 return left(self) end
    tick(0.05)
    stray.GetLeft = left
    assert(measured == 1, "another frame is measured once per update, not " .. measured .. " times")
end
tick(0.3) tick(0.3)
assert(controls.buttons.undo:IsShown(), "Undo appears")
controls.wheel:RunScript("OnMouseWheel", -1) tick(0.05) tick(0.6)
tick(2) tick(0.1)
assert(#ns.Positioning.Badges() == 0, "the gaps go away again")
controls.buttons.undo:RunScript("OnClick") tick(0.1)
assert(theirs.cy == from + 3, "first Undo: the last notch")
controls.buttons.undo:RunScript("OnClick") tick(0.1)
assert(theirs.cy == from, "second Undo: the burst before it")
assert(not controls.buttons.undo:IsShown(), "nothing left to undo")
assert(not controls.buttons.reset:IsShown(), "nothing to reset either")
-- Reset: back to the start after several moves, and Undo takes the Reset back
for _ = 1, 3 do controls.wheel:RunScript("OnMouseWheel", 1) tick(0.05) tick(0.6) end
assert(theirs.cy == from + 3 and controls.buttons.reset:IsShown(), "Reset appears once it has moved")
box:ShowHighlighted() box:ShowSelected() tick(0.1)
assert(controls.buttons.reset:IsShown(), "selecting it again does not make that the start")
controls.buttons.reset:RunScript("OnClick") tick(0.1)
assert(theirs.cy == from and not controls.buttons.reset:IsShown(), "one Reset undoes all three moves")
controls.buttons.undo:RunScript("OnClick") tick(0.1)
assert(theirs.cy == from + 3 and controls.buttons.reset:IsShown(), "Undo takes the Reset back")
env.InCombatLockdown = function() return true end
controls.buttons.reset:RunScript("OnClick")
env.InCombatLockdown = function() return false end
assert(theirs.cy == from + 3, "nothing moves in combat")
controls.buttons.reset:RunScript("OnClick") tick(0.1)
while controls.buttons.undo:IsShown() do controls.buttons.undo:RunScript("OnClick") tick(0.1) end
assert(theirs.cy == from, "all the way back")
-- another layout: its places are the new start
controls.wheel:RunScript("OnMouseWheel", 1) tick(0.05) tick(0.6)
manager.SelectLayout(manager, 2)
assert(not controls:IsShown(), "choosing a layout puts the controls away")
box:ShowHighlighted() box:ShowSelected() tick(0.1)
assert(not controls.buttons.reset:IsShown() and not controls.buttons.undo:IsShown(), "nothing to take back in the new layout")
theirs.cy = from
box:ShowHighlighted() manager.SelectLayout(manager, 1) box:ShowSelected() tick(0.1)
-- alignment: the other frame's left edge is at 500 - 100
theirs.cx, theirs.cy = 502, 400
local x = ns.Positioning.Aligned(theirs)
assert(x and x.at == 500 and x.off == 2 or x.at == 400 and x.off == 2, "near a line within 3 px")
theirs.cx = 500
assert(ns.Positioning.Aligned(theirs).off == 0, "exact")
theirs.cx = 720
assert(ns.Positioning.Aligned(theirs) == nil, "no line when nothing is near")
-- Mirror: the next frame selected gives the place
theirs.cx, theirs.cy = 300, 400
stray.cx, stray.cy = 200, 150
controls.buttons.mirror:RunScript("OnClick")
strayBox:ShowSelected()
assert(theirs.cx == 800 and theirs.cy == 150 and stray.cx == 200, "the first frame moves, the clicked one stays")
box:ShowHighlighted()
-- a box another addon hid stays hidden; deselecting restores the rest
strayBox:ShowHighlighted()
tick(0.2)
assert(not controls:IsShown(), "deselected: the controls go")
assert(box.alpha == 1 and strayBox.alpha == 1, "every frame is back to full")
strayBox.alpha = 0
box:ShowSelected()
for _ = 1, 5 do tick(0.1) end
assert(strayBox.alpha == 0, "a hidden box stays hidden")
-- values the game hides: a table here, so any comparison or sum with one fails as it does in the client
local hidden = {}
env.issecretvalue = function(value) return value == hidden end
strayBox.alpha = 1
strayBox.GetAlpha = function() return hidden end
tick(0.1)
assert(strayBox.alpha == 1, "a box whose alpha cannot be read is left alone")
strayBox.GetAlpha = function(self) return self.alpha end
tick(0.1)
assert(strayBox.alpha < 1, "it dims once it can be read")
strayBox.GetAlpha = function() return hidden end
for _ = 1, 5 do tick(0.1) end
assert(math.abs(strayBox.alpha - 0.4) < 0.01, "and goes on from what it was given")
local shownBefore, leftBefore, centerBefore = stray.IsShown, stray.GetLeft, stray.GetCenter
stray.IsShown = function() return hidden end
tick(0.1)
stray.IsShown = shownBefore
stray.GetLeft = function() return hidden end
stray.GetCenter = function() return hidden, hidden end
tick(0.1)
assert(ns.Positioning.OffsetOf(stray) == nil, "no position for a frame that cannot be measured")
stray.GetLeft, stray.GetCenter = leftBefore, centerBefore
assert(controls:IsShown(), "the controls stay")
box:ShowHighlighted() tick(0.2)
assert(strayBox.alpha == 1, "deselecting restores a box that cannot be read")
env.issecretvalue = nil
ns.db.convenience.editModeNudge = false
for _, key in ipairs({ "nudgeDistance", "nudgeLines", "nudgeCenter", "nudgeSlide", "nudgeMirror" }) do ns.db.convenience[key] = false end
env.LibStub = nil
for _, key in ipairs({ "nudgeDistance", "nudgeLines", "nudgeCenter", "nudgeSlide", "nudgeMirror" }) do
    assert(ns.Positioning.Option(key) == false, key .. " is off by default")
    ns.db.convenience[key] = true
    assert(ns.Positioning.Option(key) == true, key .. " turns on")
    ns.db.convenience[key] = false
end
print("PASS: positioning controls")
