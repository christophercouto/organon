-- Organon: the Tooltips page, in sections for Waylaid
-- Crates, Craftsman's Writs and Tweaks.
local _, ns = ...
local L = ns.L
local P = ns.Preview

local GOLD = { 1, 0.82, 0 }
local GREEN = { 0.1, 1, 0.1 }
local UNCOMMON = { 0.12, 1, 0 }
local RARE = { 0.2, 0.55, 1 }
local WHITE = { 1, 1, 1 }
local GREY = { 0.5, 0.5, 0.5 }
local EDGE = { 0.32, 0.30, 0.27 }

local function tips() return ns.db.tooltips end

-- Previews: sample tooltips drawn from the options as they are now ---------------------------
-- lines = { { left, colour, right, colour } }
local function drawTip(canvas, id, y, lines, edge)
    local w = math.min(250, canvas.width)
    local x = math.floor((canvas.width - w) / 2)
    local h = 14 + #lines * 17
    edge = edge or EDGE
    canvas:Fill(id .. ".bg", x, y, w, h, 0.03, 0.03, 0.03, 0.95)
    canvas:Outline(id .. ".edge", x, y, w, h, edge[1], edge[2], edge[3], 1)
    for i, line in ipairs(lines) do
        local top = y + 8 + (i - 1) * 17
        canvas:Text(id .. ".l" .. i, line[1], x + 8, top, "small", line[2] or WHITE)
        if line[3] then canvas:Text(id .. ".r" .. i, line[3], x + w - 8, top, "small", line[4] or WHITE, "RIGHT") end
    end
    return y + h
end

local function have(text, count)
    return tips().countItems and text .. " " .. string.format(L["(you have %d)"], count) or text
end
local function addAge(lines)
    if tips().priceAge then lines[#lines + 1] = { string.format(L["Price from %d days ago"], 2), GREY } end
end

local function crateLines(shift)
    local db = tips()
    local lines = { { L["Waylaid Crate: Apprentice Ore"], UNCOMMON } }
    if not db.waylaidCrates then return lines end
    lines[2] = { L["Merchant's Favor"], GOLD, "5" }
    if shift and db.waylaidCratesAll then
        lines[3] = { have("20 x " .. L["Copper Ore"], 12), GREEN, "2s 0c" }
        lines[4] = { "20 x " .. L["Tin Ore"], WHITE, "6s 40c" }
    else
        lines[3] = { have("20 x " .. L["Copper Ore"], 12), WHITE, "2s 0c" }
    end
    addAge(lines)
    return lines
end

local function writLines(shift)
    local db = tips()
    local lines = { { L["Craftsman's Writ: Dark Leather Shoulders"], RARE } }
    if db.craftsmansWrits then
        lines[2] = { have(L["Craftsman's Writ"], 1), GOLD, "9s 50c" }
        addAge(lines)
    end
    local mode = ns.WaylaidCrates.WritLocation()
    if mode == "always" or (mode == "shift" and shift) then
        local where = ns.WritData["Dark Leather Shoulders"]
        if db.writCustomer then lines[#lines + 1] = { where[4], WHITE } end
        lines[#lines + 1] = { where[1], WHITE, string.format("%.1f, %.1f", where[2], where[3]) }
    end
    return lines
end

local cratePreview = P.New(function(canvas) return drawTip(canvas, "crate", 0, crateLines(false)) end)
local crateShiftPreview = P.New(function(canvas) return drawTip(canvas, "crate", 0, crateLines(true)) end)
local writPreview = P.New(function(canvas) return drawTip(canvas, "writ", 0, writLines(true)) end)
local bothPreview = P.New(function(canvas)
    local y = drawTip(canvas, "crate", 0, crateLines(true))
    return drawTip(canvas, "writ", y + 8, writLines(false))
end)
local crateItemPreview = P.New(function(canvas)
    local lines = { { L["Copper Ore"], WHITE } }
    if tips().markCrateItems then lines[2] = { L["Waylaid Crate item"], GOLD } end
    return drawTip(canvas, "item", 0, lines)
end)
local writItemPreview = P.New(function(canvas)
    local lines = { { L["Dark Leather Shoulders"], UNCOMMON } }
    if ns.WaylaidCrates.WritMarks() ~= "off" then lines[2] = { L["Craftsman's Writ item"], GOLD } end
    return drawTip(canvas, "item", 0, lines)
end)

-- Sections -----------------------------------------------------------------------------------
local function cratesOn() return ns.WaylaidCrates.IsEnabled() end

local function buildContent(stack)
    local db = tips()
    stack:Section(L["Waylaid Crates"])
    stack:Checkbox(L["Crate Prices"], cratesOn,
        function(value) db.waylaidCrates = value end, true, {
            desc = L["Adds two lines to a Waylaid Crate's tooltip: the Merchant's Favor it pays when you hand it in, and the cheapest item to fill it with, at Auctionator's last scanned prices."],
            tip = L["The Favor amounts come from players' reports, as the game does not show them."],
            default = L["Off"], needs = "Auctionator", preview = cratePreview,
        })
    stack:Checkbox(L["Mark Crate Items"],
        function() return db.markCrateItems == true end,
        function(value) db.markCrateItems = value end, true, {
            desc = L["Adds a Waylaid Crate item line to everything a crate can be filled with, so you keep it for later."],
            tip = L["Works without Auctionator."],
            default = L["Off"], preview = crateItemPreview,
        })
    stack:Checkbox(L["Hold Shift for Details"],
        function() return db.waylaidCratesAll == true end,
        function(value) db.waylaidCratesAll = value end, cratesOn, {
            desc = L["Holding Shift over a crate lists every item it takes with its price, cheapest first."],
            default = L["Off"], needs = L["Crate Prices"], preview = crateShiftPreview,
        })
    if not ns.WaylaidCrates.HasAuctionator() then
        stack:Paragraph(L["Auctionator is not loaded, so there are no prices to show."])
    end

    stack:Section(L["Craftsman's Writs"])
    stack:Checkbox(L["Writ Prices"],
        function() return db.craftsmansWrits == true end,
        function(value) db.craftsmansWrits = value end, true, {
            desc = L["Adds a Craftsman's Writ line to a writ's tooltip: the price of the item it asks for, at Auctionator's last scan."],
            default = L["Off"], needs = "Auctionator", preview = writPreview,
        })
    stack:Dropdown(L["Turn-In Location"],
        { { id = "off", label = L["Off"] }, { id = "shift", label = L["Hold Shift"] }, { id = "always", label = L["Always"] } },
        ns.WaylaidCrates.WritLocation,
        function(value) db.writLocation = value end, true, {
            desc = L["Shows the zone and coordinates where a writ is handed in:\n* Hold Shift: only while you hold Shift over the writ\n* Always: every time you point at it"],
            tip = L["Works without Auctionator."],
            defaultValue = "off", default = L["Off"], preview = writPreview,
        })
    stack:Checkbox(L["Show Customer Name"],
        function() return db.writCustomer == true end,
        function(value) db.writCustomer = value end,
        function() return ns.WaylaidCrates.WritLocation() ~= "off" end, {
            desc = L["Names who takes the writ, above the zone."],
            default = L["Off"], needs = L["Turn-In Location"], preview = writPreview,
        })
    stack:Dropdown(L["Mark Writ Items"],
        { { id = "off", label = L["Off"] }, { id = "all", label = L["All Writ Items"] }, { id = "carried", label = L["Writs You Carry"] } },
        ns.WaylaidCrates.WritMarks, ns.WaylaidCrates.SetWritMarks, true, {
            desc = L["Adds a Craftsman's Writ item line to the items writs ask for, so you keep them for later:\n* All Writ Items: everything any writ can ask for\n* Writs You Carry: only what the writs in your bags ask for"],
            tip = L["Works without Auctionator."],
            defaultValue = "off", default = L["Off"], preview = writItemPreview,
        })

    stack:Section(L["Tweaks"])
    stack:Checkbox(L["Count Your Items"],
        function() return db.countItems == true end,
        function(value) db.countItems = value end, true, {
            desc = L["Shows how many you already have, in your bags and bank, beside the item a crate or writ asks for."],
            tip = L["On crates it needs `Crate Prices`; on writs, `Writ Prices`."],
            default = L["Off"], preview = bothPreview,
        })
    stack:Checkbox(L["Show Price Age"],
        function() return db.priceAge == true end,
        function(value) db.priceAge = value end, true, {
            desc = L["Adds a line that says how many days ago Auctionator last saw the price."],
            tip = L["Auctionator forgets this after 21 days, and the line is left out."],
            default = L["Off"], needs = "Auctionator", preview = bothPreview,
        })
end

-- Page ---------------------------------------------------------------------------------------
ns.SettingsUI.AddPage(L["Tooltips"], function(content)
    local stack = ns.Widgets.Stack(content, { x = 8, y = -8 })
    buildContent(stack)
end, L["Interface"], L["What tooltips say about items."])
