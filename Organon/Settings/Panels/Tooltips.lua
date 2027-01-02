-- Organon: the Tooltips page: what it adds for Waylaid Crates and Craftsman's Writs, and the stat colors.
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
        if line[3] then
            local right = canvas:Text(id .. ".r" .. i, line[3], x + w - 8, top, "small", line[4] or WHITE, "RIGHT")
            if line.favor and canvas.frame.CreateMaskTexture then
                canvas.objects[id .. ".favor"] = ns.WaylaidCrates.PlaceFavorIcon(canvas.frame, right)
            end
        end
    end
    return y + h
end

local function have(text, count)
    return tips().countItems and text .. " " .. string.format(L["(%d)"], count) or text
end
local function addAge(lines)
    if tips().priceAge then lines[#lines + 1] = { string.format(L["Price from %d days ago"], 2), GREY } end
end

local function crateLines(canvas, shift)
    local db = tips()
    local lines = { { L["Waylaid Crate: Apprentice Ore"], UNCOMMON } }
    if not db.waylaidCrates then return lines end
    lines[2] = { L["Merchant's Favor"], GOLD, ns.WaylaidCrates.FavorText(5, canvas.frame), favor = true }
    if shift and db.waylaidCratesAll then
        lines[3] = { have("20 x " .. L["Copper Ore"], 12), GREEN, "2s 0c" }
        lines[4] = { "20 x " .. L["Tin Ore"], WHITE, "6s 40c" }
    else
        lines[3] = { have("20 x " .. L["Copper Ore"], 12), WHITE, "2s 0c" }
    end
    if shift then addAge(lines) end
    return lines
end

local cratePreview = P.New(function(canvas) return drawTip(canvas, "crate", 0, crateLines(canvas, false)) end)
local crateShiftPreview = P.New(function(canvas) return drawTip(canvas, "crate", 0, crateLines(canvas, true)) end)
local crateItemPreview = P.New(function(canvas)
    local name, mark = { L["Copper Ore"], WHITE }, { L["Waylaid Crate item"], GOLD }
    if not tips().markCrateItems then return drawTip(canvas, "item", 0, { name }) end
    if ns.WaylaidCrates.ItemMarks() ~= "shift" then return drawTip(canvas, "item", 0, { name, mark }) end
    local y = drawTip(canvas, "item", 0, { name })
    canvas:Text("shift", L["Hold Shift"], canvas.width / 2, y + 8, "small", GOLD, "CENTER")
    return drawTip(canvas, "itemshift", y + 26, { name, mark })
end)

-- Blizzard's own words for the stats, as on a real tooltip; white, or green where the game has them green
local function stat(text, fallback, amount)
    if type(text) ~= "string" then text = fallback end
    return "+" .. amount .. " " .. text
end
local statPreview = P.New(function(canvas)
    local colors, on = ns.StatColors.COLORS, ns.StatColors.IsEnabled()
    local lines = {}
    for i, row in ipairs({
        { "strength", stat(ITEM_MOD_STRENGTH_SHORT, "Strength", 12) },
        { "agility", stat(ITEM_MOD_AGILITY_SHORT, "Agility", 9) },
        { "stamina", stat(ITEM_MOD_STAMINA_SHORT, "Stamina", 15) },
        { "intellect", stat(ITEM_MOD_INTELLECT_SHORT, "Intellect", 11) },
        { "spirit", stat(ITEM_MOD_SPIRIT_SHORT, "Spirit", 8) },
        { "fire", stat(RESISTANCE2_NAME, "Fire Resistance", 10) },
        { "attack", stat(ITEM_MOD_ATTACK_POWER_SHORT, "Attack Power", 24), GREEN },
        { "spell", stat(ITEM_MOD_SPELL_POWER_SHORT, "Spell Power", 18), GREEN },
    }) do
        lines[i] = { row[2], on and colors[row[1]] or row[3] or WHITE }
    end
    return drawTip(canvas, "stats", 0, lines)
end)

-- the line by itself, and under it the same writ with Shift held
local writPreview = P.New(function(canvas)
    local title = { L["Craftsman's Writ: Dark Leather Shoulders"], RARE }
    if not ns.Writs.IsEnabled() then return drawTip(canvas, "writ", 0, { title }) end
    local Money = ns.WaylaidCrates.Money
    local gain = { L["Writ Profit"], GOLD, Money(5750), GREEN }
    local y = drawTip(canvas, "writ", 0, { title, gain })
    return drawTip(canvas, "writshift", y + 8, { title, gain,
        { L["Coin Pouch, average"], WHITE, Money(6700) },
        { "1 x " .. L["Dark Leather Shoulders"], WHITE, "-" .. Money(950) } })
end)

-- Sections -----------------------------------------------------------------------------------
local function cratesOn() return ns.WaylaidCrates.IsEnabled() end

local function buildContent(stack)
    local db = tips()
    stack:Section(L["Waylaid Crates"])
    stack:Checkbox(L["Crate Price and Favor"], cratesOn,
        function(value) db.waylaidCrates = value end, true, {
            desc = L["Adds two lines to a Waylaid Crate's tooltip: the Merchant's Favor it pays when you hand it in, and the cheapest item to fill it with, at Auctionator's last scanned prices. Only the price needs Auctionator."],
            tip = L["The Favor amounts come from players' reports, as the game does not show them."],
            default = L["Off"], preview = cratePreview,
        })
    stack:Checkbox(L["Hold Shift for Details"],
        function() return db.waylaidCratesAll == true end,
        function(value) db.waylaidCratesAll = value end, cratesOn, {
            desc = L["While you hold Shift over a crate, its tooltip lists every item it takes with its price, cheapest first. Without Shift it shows only the cheapest."],
            default = L["Off"], needs = L["Crate Price and Favor"], preview = crateShiftPreview,
        })
    stack:Checkbox(L["Show How Many You Have"],
        function() return db.countItems == true end,
        function(value) db.countItems = value end, cratesOn, {
            desc = L["Shows how many you already have, in your bags and bank, beside the item a crate takes, such as (12). The price stays the price of the full amount. With none, nothing is added."],
            default = L["Off"], needs = L["Crate Price and Favor"], preview = crateShiftPreview,
        })
    stack:Checkbox(L["Show Price Age"],
        function() return db.priceAge == true end,
        function(value) db.priceAge = value end, cratesOn, {
            desc = L["While you hold Shift over a crate, a line under the price says how many days ago Auctionator last saw it."],
            tip = L["Needs Auctionator, which forgets this after 21 days. The line is then left out."],
            default = L["Off"], needs = L["Crate Price and Favor"], preview = crateShiftPreview,
        })
    stack:Checkbox(L["Mark Crate Items"],
        function() return db.markCrateItems == true end,
        function(value) db.markCrateItems = value end, true, {
            desc = L["Adds the line `Waylaid Crate item` to the tooltip of anything a crate can be filled with, so you know to keep it. It puts nothing on your item lists."],
            tip = L["Works without Auctionator."],
            default = L["Off"], preview = crateItemPreview,
        })
    stack:Dropdown(L["Show Item Marks"],
        { { id = "always", label = L["Always"] }, { id = "shift", label = L["Hold Shift"] } },
        ns.WaylaidCrates.ItemMarks,
        function(value) db.itemMarks = value end,
        function() return db.markCrateItems == true end, {
            desc = L["Whether the line from `Mark Crate Items` always shows, or only while you hold Shift over the item."],
            defaultValue = "always", default = L["Always"], needs = L["Mark Crate Items"], preview = crateItemPreview,
        })

    stack:Section(L["Item Stats"])
    stack:Checkbox(L["Color Item Stats"], ns.StatColors.IsEnabled,
        function(value) db.colorStats = value end, true, {
            desc = L["Gives each kind of stat on an item tooltip its own color, so they are quicker to tell apart: the five main stats, attack, spell and defense stats, and each school of magic. The rest of the tooltip keeps its colors."],
            default = L["Off"], preview = statPreview,
        })

    stack:Section(L["Craftsman's Writs"])
    stack:Checkbox(L["Writ Profit or Loss"], ns.Writs.IsEnabled,
        function(value)
            db.writGain = value
            ns.Writs.Prepare()
        end, true, {
            desc = L["Adds a line to a Craftsman's Writ with what turning it in should earn or cost you: the average of its Coin Pouch, less the price of the item it asks for at Auctionator's last scan. Hold Shift to see how it was worked out."],
            tip = L["The averages are players' estimates, as Blizzard gives only the most a pouch can hold: Journeyman 67s (up to 1g), Expert 1g 96s (up to 2g 50s), Artisan 4g 42s (up to 6g)."],
            default = L["Off"], needs = "Auctionator", preview = writPreview,
        })
    if not ns.WaylaidCrates.HasAuctionator() then
        stack:Paragraph(L["Auctionator is not loaded, so there are no prices to show."])
    end
end

-- Page ---------------------------------------------------------------------------------------
ns.SettingsUI.Describe(L["Tooltips"], L["Extra lines and stat colors on item tooltips."])
ns.SettingsUI.AddPage(L["Tooltips"], function(content)
    local stack = ns.Widgets.Stack(content, { x = 8, y = -8 })
    buildContent(stack)
end)
