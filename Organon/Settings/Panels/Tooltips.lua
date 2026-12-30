-- Organon: the Tooltips page, in sections for Waylaid
-- Crates, Craftsman's Writs and what the two share.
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
    return tips().countItems and text .. " " .. string.format(L["(%d)"], count) or text
end
local function addAge(lines)
    if tips().priceAge then lines[#lines + 1] = { string.format(L["Price from %d days ago"], 2), GREY } end
end

local function crateLines(shift)
    local db = tips()
    local lines = { { L["Waylaid Crate: Apprentice Ore"], UNCOMMON } }
    if not db.waylaidCrates then return lines end
    lines[2] = { L["Merchant's Favor"], GOLD, ns.WaylaidCrates.FavorText(5) }
    if shift and db.waylaidCratesAll then
        lines[3] = { have("20 x " .. L["Copper Ore"], 12), GREEN, "2s 0c" }
        lines[4] = { "20 x " .. L["Tin Ore"], WHITE, "6s 40c" }
    else
        lines[3] = { have("20 x " .. L["Copper Ore"], 12), WHITE, "2s 0c" }
    end
    if shift then addAge(lines) end
    return lines
end

local function writLines(shift)
    local db = tips()
    local lines = { { L["Craftsman's Writ: Dark Leather Shoulders"], RARE } }
    if db.craftsmansWrits then
        lines[2] = { have(L["Craftsman's Writ"], 1), GOLD, "9s 50c" }
        if shift then addAge(lines) end
    end
    return lines
end

local cratePreview = P.New(function(canvas) return drawTip(canvas, "crate", 0, crateLines(false)) end)
local crateShiftPreview = P.New(function(canvas) return drawTip(canvas, "crate", 0, crateLines(true)) end)
local writPreview = P.New(function(canvas) return drawTip(canvas, "writ", 0, writLines()) end)
local bothPreview = P.New(function(canvas)
    local y = drawTip(canvas, "crate", 0, crateLines(true))
    return drawTip(canvas, "writ", y + 8, writLines(true))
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

-- both marked items, one under the other
local marksPreview = P.New(function(canvas)
    local y = drawTip(canvas, "crateitem", 0, { { L["Copper Ore"], WHITE }, { L["Waylaid Crate item"], GOLD } })
    return drawTip(canvas, "writitem", y + 8, { { L["Dark Leather Shoulders"], UNCOMMON }, { L["Craftsman's Writ item"], GOLD } })
end)

-- Sections -----------------------------------------------------------------------------------
local function cratesOn() return ns.WaylaidCrates.IsEnabled() end
local function pricesOn() return cratesOn() or tips().craftsmansWrits == true end

local function buildContent(stack)
    local db = tips()
    stack:Section(L["Waylaid Crates"])
    stack:Checkbox(L["Crate Price and Favor"], cratesOn,
        function(value) db.waylaidCrates = value end, true, {
            desc = L["Adds two lines to a Waylaid Crate's tooltip: the Merchant's Favor it pays when you hand it in, and the cheapest item to fill it with, at Auctionator's last scanned prices. Only the price needs Auctionator."],
            tip = L["The Favor amounts come from players' reports, as the game does not show them."],
            default = L["Off"], preview = cratePreview,
        })
    stack:Checkbox(L["Mark Crate Items"],
        function() return db.markCrateItems == true end,
        function(value) db.markCrateItems = value end, true, {
            desc = L["Adds the line `Waylaid Crate item` to the tooltip of anything a crate can be filled with, so you know to keep it. It puts nothing on your item lists."],
            tip = L["Works without Auctionator."],
            default = L["Off"], preview = crateItemPreview,
        })
    stack:Checkbox(L["Hold Shift for Details"],
        function() return db.waylaidCratesAll == true end,
        function(value) db.waylaidCratesAll = value end, cratesOn, {
            desc = L["While you hold Shift over a crate, its tooltip lists every item it takes with its price, cheapest first. Without Shift it shows only the cheapest."],
            default = L["Off"], needs = L["Crate Price and Favor"], preview = crateShiftPreview,
        })
    if not ns.WaylaidCrates.HasAuctionator() then
        stack:Paragraph(L["Auctionator is not loaded, so there are no prices to show."])
    end

    stack:Section(L["Craftsman's Writs"])
    stack:Checkbox(L["Writ Prices"],
        function() return db.craftsmansWrits == true end,
        function(value) db.craftsmansWrits = value end, true, {
            desc = L["Adds a line to a writ's tooltip with the price of the item it asks for, at Auctionator's last scan."],
            default = L["Off"], needs = "Auctionator", preview = writPreview,
        })
    stack:Dropdown(L["Mark Writ Items"],
        { { id = "off", label = L["Off"] }, { id = "all", label = L["All Writ Items"] }, { id = "carried", label = L["Writs You Carry"] } },
        ns.WaylaidCrates.WritMarks, ns.WaylaidCrates.SetWritMarks, true, {
            desc = L["Adds the line `Craftsman's Writ item` to the tooltip of the items writs ask for, so you know to keep them. It puts nothing on your item lists.\n* All Writ Items: everything any writ can ask for\n* Writs You Carry: only what the writs in your bags ask for"],
            tip = L["Works without Auctionator."],
            defaultValue = "off", default = L["Off"], preview = writItemPreview,
        })

    stack:Section(L["Crates and Writs"])
    stack:Dropdown(L["Show Item Marks"],
        { { id = "always", label = L["Always"] }, { id = "shift", label = L["Hold Shift"] } },
        ns.WaylaidCrates.ItemMarks,
        function(value) db.itemMarks = value end,
        function() return db.markCrateItems == true or ns.WaylaidCrates.WritMarks() ~= "off" end, {
            desc = L["Whether the lines from `Mark Crate Items` and `Mark Writ Items` always show, or only while you hold Shift over the item."],
            defaultValue = "always", default = L["Always"], needs = L["Mark Crate Items or Mark Writ Items"], preview = marksPreview,
        })
    stack:Checkbox(L["Show How Many You Have"],
        function() return db.countItems == true end,
        function(value) db.countItems = value end, pricesOn, {
            desc = L["Shows how many you already have, in your bags and bank, beside the item a crate or writ asks for, such as (12). The price stays the price of the full amount. With none, nothing is added."],
            tip = L["On crates it needs `Crate Price and Favor`; on writs, `Writ Prices`."],
            default = L["Off"], needs = L["Crate Price and Favor or Writ Prices"], preview = bothPreview,
        })
    stack:Checkbox(L["Show Price Age"],
        function() return db.priceAge == true end,
        function(value) db.priceAge = value end, pricesOn, {
            desc = L["While you hold Shift over a crate or writ, a line under the price says how many days ago Auctionator last saw it."],
            tip = L["On crates it needs `Crate Price and Favor`; on writs, `Writ Prices`. It also needs Auctionator, which forgets this after 21 days. The line is then left out."],
            default = L["Off"], needs = L["Crate Price and Favor or Writ Prices"], preview = bothPreview,
        })
end

-- Page ---------------------------------------------------------------------------------------
ns.SettingsUI.AddPage(L["Tooltips"], function(content)
    local stack = ns.Widgets.Stack(content, { x = 8, y = -8 })
    buildContent(stack)
end, L["Interface"], L["Extra lines on item tooltips, for Waylaid Crates and Craftsman's Writs."])
