-- Organon: the Edit Mode page: Edit Mode Nudge and its extras. Each option has a live preview.
local _, ns = ...
local L = ns.L
local P = ns.Preview

local GOLD = { 1, 0.82, 0 }
local WHITE = { 1, 1, 1 }
local EDGE = { 0.32, 0.30, 0.27 }

-- one of the small icon buttons: strokes are { x, y, w, h } from its top left corner
local function icon(canvas, key, x, y, strokes)
    canvas:Fill("icon" .. key, x, y, 24, 24, 0.13, 0.10, 0.07, 1, "ARTWORK")
    canvas:Outline("iconline" .. key, x, y, 24, 24, 0.54, 0.43, 0.23, 1)
    for i, s in ipairs(strokes) do
        canvas:Fill("stroke" .. key .. i, x + s[1], y + s[2], s[3], s[4], GOLD[1], GOLD[2], GOLD[3], 1, "OVERLAY")
    end
end
-- an arrow head built from strokes: across (1 right, -1 left) or up and down (1 down, -1 up)
local function head(x, y, across, updown)
    local strokes = {}
    for i = 0, 3 do
        local long = 8 - i * 2
        if across then strokes[#strokes + 1] = { x + i * across, y - long / 2, 1, long }
        else strokes[#strokes + 1] = { x - long / 2, y + i * updown, long, 1 } end
    end
    return strokes
end
local function join(...)
    local all = {}
    for _, list in ipairs({ ... }) do for _, stroke in ipairs(list) do all[#all + 1] = stroke end end
    return all
end
local ICONS = {
    { { { 5, 6, 2, 12 }, { 10, 11, 9, 1 } }, head(11, 12, -1) },
    { { { 17, 6, 2, 12 }, { 5, 11, 9, 1 } }, head(12, 12, 1) },
    { { { 6, 5, 12, 2 }, { 11, 10, 1, 9 } }, head(12, 11, nil, -1) },
    { { { 6, 17, 12, 2 }, { 11, 5, 1, 9 } }, head(12, 12, nil, 1) },
}
local SLIDE = {}
for i, parts in ipairs(ICONS) do SLIDE[i] = join(parts[1], parts[2]) end
local CENTER_H, CENTER_V = { { 12, 4, 1, 16 }, { 6, 9, 13, 6 } }, { { 4, 12, 16, 1 }, { 9, 6, 6, 13 } }
local MIRROR = join({ { 12, 4, 1, 16 } }, head(8, 12, -1), head(16, 12, 1))
local STEPS = { head(13, 12, -1), head(11, 12, 1), head(12, 13, nil, -1), head(12, 11, nil, 1) }

-- left: how far to shift them, to make room for buttons on their right
local function boxes(canvas, y, left)
    local x = math.floor(canvas.width / 2) - (left or 0)
    for i, row in ipairs({ { L["X"], "-320" }, { L["Y"], "-180" } }) do
        local bx = x - 80 + (i - 1) * 82
        canvas:Text("label" .. i, row[1], bx, y + 5, "small", GOLD)
        canvas:Outline("boxline" .. i, bx + 16, y, 54, 20, 0.54, 0.43, 0.23, 1)
        canvas:Text("value" .. i, row[2], bx + 43, y + 5, "small", WHITE, "CENTER")
    end
end
local function iconRow(canvas, list, y)
    local x = math.floor((canvas.width - #list * 26) / 2)
    for i, strokes in ipairs(list) do icon(canvas, y .. "." .. i, x + (i - 1) * 26, y, strokes) end
end
-- a selected frame with its X and Y boxes under it
local nudgePreview = P.New(function(canvas)
    local w = math.min(180, canvas.width - 20)
    local x = math.floor((canvas.width - w) / 2)
    canvas:Fill("frame", x, 4, w, 40, 0.45, 0.38, 0.12, 0.8)
    canvas:Outline("frameline", x, 4, w, 40, 1, 0.82, 0.25, 1)
    canvas:Text("name", L["Player Frame"], x + w / 2, 18, "small", WHITE, "CENTER")
    if ns.Positioning.OthersEnabled() then
        boxes(canvas, 56, 26)
        local bx = math.floor(canvas.width / 2) + 54   -- Undo and Reset
        icon(canvas, "undo", bx, 54, {})
        icon(canvas, "reset", bx + 26, 54, {})
        canvas:Atlas("undoicon", "common-icon-undo", bx + 4, 58, 16, 16, "OVERLAY")
        canvas:Atlas("reseticon", "UI-RefreshButton", bx + 30, 58, 16, 16, "OVERLAY")
    end
    return 82
end)
local layoutPreview = P.New(function(canvas)
    local window = ns.db.convenience.nudgeLayout == "window"
    local w = math.min(200, canvas.width - 20)
    local x = math.floor((canvas.width - w) / 2)
    if window then
        canvas:Fill("window", x, 0, w, 92, 0.03, 0.03, 0.03, 0.95)
        canvas:Outline("windowline", x, 0, w, 92, EDGE[1], EDGE[2], EDGE[3], 1)
        canvas:Text("name", L["Player Frame"], x + w / 2, 10, "small", GOLD, "CENTER")
        boxes(canvas, 30)
        iconRow(canvas, STEPS, 58)
        return 94
    end
    canvas:Fill("frame", x, 0, w, 92, 0.45, 0.38, 0.12, 0.8)
    canvas:Outline("frameline", x, 0, w, 92, 1, 0.82, 0.25, 1)
    canvas:Text("name", L["Player Frame"], x + w / 2, 16, "small", WHITE, "CENTER")
    boxes(canvas, 58)
    return 94
end)
local linesPreview = P.New(function(canvas)
    local x = math.floor(canvas.width / 2) - 80
    for i, box in ipairs({ { 0, 10, 0.18, 0.32, 0.38 }, { 0, 58, 0.45, 0.38, 0.12 } }) do
        canvas:Fill("frame" .. i, x, box[2], i == 1 and 150 or 100, 28, box[3], box[4], box[5], 0.9)
        canvas:Outline("frameline" .. i, x, box[2], i == 1 and 150 or 100, 28, i == 1 and 0.35 or 1, i == 1 and 0.72 or 0.82, i == 1 and 1 or 0.25, 1)
    end
    if ns.Positioning.Option("nudgeLines") then canvas:Fill("line", x, 0, 1, 96, GOLD[1], GOLD[2], GOLD[3], 1, "OVERLAY") end
    return 96
end)

-- small previews for the extras
local function badge(canvas, key, text, cx, cy)
    canvas:Fill("badge" .. key, cx - 14, cy - 9, 28, 18, 0.03, 0.03, 0.03, 0.95, "OVERLAY")
    canvas:Outline("badgeline" .. key, cx - 14, cy - 9, 28, 18, 0.54, 0.43, 0.23, 1)
    canvas:Text("badgetext" .. key, text, cx, cy - 5, "small", WHITE, "CENTER")
end
local distancePreview = P.New(function(canvas)
    local w, h = math.min(200, canvas.width - 40), 74
    local x = math.floor((canvas.width - w) / 2)
    canvas:Fill("frame", x, 8, w, h, 0.18, 0.32, 0.38, 0.9)
    canvas:Outline("frameline", x, 8, w, h, 0.35, 0.72, 1, 1)
    if ns.Positioning.Option("nudgeDistance") then
        badge(canvas, "n", "24", x + w / 2, 9)
        badge(canvas, "e", "310", x + w, 45)
        badge(canvas, "s", "0", x + w / 2, 81)
        badge(canvas, "w", "120", x, 45)
    end
    return 90
end)
-- the X and Y boxes, and under them the buttons an extra adds
local function buttonsPreview(key, list)
    return P.New(function(canvas)
        boxes(canvas, 6)
        if ns.Positioning.Option(key) then iconRow(canvas, list, 36) end
        return 66
    end)
end
local centerPreview = buttonsPreview("nudgeCenter", { CENTER_H, CENTER_V })
local slidePreview = buttonsPreview("nudgeSlide", SLIDE)
local mirrorPreview = buttonsPreview("nudgeMirror", { MIRROR })

ns.SettingsUI.Describe(L["Edit Mode"], L["Place frames exactly in Edit Mode."])
ns.SettingsUI.AddPage(L["Edit Mode"], function(content)
    local stack = ns.Widgets.Stack(content, { x = 8, y = -8 })
    local function nudgeOn() return ns.Positioning.OthersEnabled() end
    stack:Checkbox(L["Edit Mode Nudge"], nudgeOn,
        function(value) ns.db.convenience.editModeNudge = value end, true, {
            desc = L["Adds positioning controls to the frame you select in Edit Mode, Blizzard's or another addon's:\n* X and Y in units from the center of the screen, where 0, 0 is the exact center\n* Arrow keys move the frame 1 unit, with Shift 10\n* The mouse wheel over the frame moves it 1 unit up or down, with Shift left or right\n* Undo takes back one move at a time\n* Reset puts the frame back where it was when you opened Edit Mode\nWhile a frame is selected, the others are dimmed. The controls show only in Edit Mode. Organon's own frames always have these controls, also with this off."],
            tip = L["Open Edit Mode and select a frame."],
            default = L["Off"], preview = nudgePreview,
        })
    stack:Dropdown(L["Where Controls Appear"],
        { { id = "frame", label = L["On the Selected Frame"] }, { id = "window", label = L["In a Movable Window"] } },
        function() return ns.db.convenience.nudgeLayout end,
        function(value) ns.db.convenience.nudgeLayout = value end, nudgeOn, {
            desc = L["Where the Edit Mode Nudge controls are shown:\n* On the Selected Frame: inside it, or just above or below it when it is small. They hide while you drag the frame\n* In a Movable Window: it stays where you drag it. It also has arrow buttons that move the frame 1 unit, with Shift 10"],
            default = L["On the Selected Frame"], preview = layoutPreview,
            needs = L["Edit Mode Nudge"], isDisabled = function() return not nudgeOn() end,
        })
    -- the extras belong to Edit Mode Nudge and are greyed while it is off
    local function option(key, name, desc, preview)
        stack:Checkbox(name, function() return ns.Positioning.Option(key) end,
            function(value) ns.db.convenience[key] = value end, nudgeOn, {
                desc = desc, default = L["Off"], preview = preview,
                needs = L["Edit Mode Nudge"], isDisabled = function() return not nudgeOn() end,
            })
    end
    option("nudgeDistance", L["Show Gaps Between Frames"],
        L["Shows a small number on each edge of the selected frame while it moves: the free space in units to the next frame or the edge of the screen. Point at another frame to see, beside your mouse, how far it is from the selected one. Hover an edge number to see which frame it is measured to."],
        distancePreview)
    option("nudgeLines", L["Show Alignment Lines"],
        L["While the selected frame moves, shows a line where its edges or its center line up with another frame's, or its center with the center of the screen. The line is faint within 3 units and bright when it is exact. The frame is never pulled to it."],
        linesPreview)
    option("nudgeCenter", L["Centering Buttons"],
        L["Adds two buttons to the Edit Mode Nudge controls. Center H puts the selected frame in the middle of the screen from left to right, Center V from top to bottom."],
        centerPreview)
    option("nudgeSlide", L["Slide to Edge Buttons"],
        L["Adds four buttons to the Edit Mode Nudge controls: left, right, up and down. Each slides the selected frame until it touches the next frame or the edge of the screen, whichever comes first."],
        slidePreview)
    option("nudgeMirror", L["Mirror Button"],
        L["Adds a Mirror button to the Edit Mode Nudge controls. Press it, then click another frame: the selected frame moves to the same height on the other side of the screen, as far from the center as the frame you clicked. The frame you clicked stays where it is."],
        mirrorPreview)
end)
