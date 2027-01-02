-- Organon: the Make Room Overlay page and the Item Lists page. Off until the player turns it on.
-- Each option's Info Panel shows a live preview (Settings/Preview.lua) of what it changes, drawn from Blizzard
-- icons and plain colour, and follows the option's current value.
local _, ns = ...
local L = ns.L
local P = ns.Preview

local ICON = "Interface\\Icons\\"
local GOLD = { 1, 0.82, 0 }
local RED = { 1, 0.3, 0.3 }
local CELL, GAP = 36, 6

local THREE = {
    { icon = "INV_Misc_Bone_HumanSkull_01", price = "12c" },
    { icon = "INV_Misc_Bone_ElfSkull_01", price = "45c" },
    { icon = "INV_Misc_Rune_01", price = "1s 20c" },
}
local function atlasExists(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name)
end

-- one stack of the overlay, drawn once on its frame: an action-bar slot
local function buildSlot(slot)
    slot.built = true
    slot.icon = slot:CreateTexture(nil, "ARTWORK")
    slot.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    slot.red = slot:CreateTexture(nil, "OVERLAY")
    slot.red:SetColorTexture(1, 0.1, 0.1, 0.45)
    local back = slot:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    if atlasExists("UI-HUD-ActionBar-IconFrame-Background") then back:SetAtlas("UI-HUD-ActionBar-IconFrame-Background")
    else back:SetColorTexture(0, 0, 0, 0.5) end
    slot.icon:SetPoint("TOPLEFT", 2, -2)
    slot.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    slot.red:SetPoint("TOPLEFT", 2, -2)
    slot.red:SetPoint("BOTTOMRIGHT", -2, 2)
    local art = slot:CreateTexture(nil, "OVERLAY", nil, 1)
    art:SetAllPoints()
    if atlasExists("UI-HUD-ActionBar-IconFrame") then art:SetAtlas("UI-HUD-ActionBar-IconFrame")
    else art:SetColorTexture(0.65, 0.49, 0.27, 0.5) end
end

-- the overlay in miniature: a bare row of slots with their prices under them. stacks = { { icon, price,
-- armed }, ... }. Draws centred at y and returns the y under it.
local function slots(canvas, id, y, stacks)
    local total = #stacks * CELL + (#stacks - 1) * GAP
    local x0 = math.floor((canvas.width - total) / 2)
    for i, stack in ipairs(stacks) do
        local x = x0 + (i - 1) * (CELL + GAP)
        local slot = canvas:Object(id .. i, "Frame")
        slot:SetSize(CELL, CELL)
        slot:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", x, -y)
        if not slot.built then buildSlot(slot) end
        slot.icon:SetTexture(ICON .. stack.icon)
        slot.red:SetShown(stack.armed == true)
        canvas:Text(id .. i .. ".price", stack.price, x + CELL / 2, y + CELL + 3, "small", GOLD, "CENTER")
    end
    return y + CELL + 20
end

local function armed(stack) return { icon = stack.icon, price = stack.price, armed = true } end

-- a plate like the game's tooltip, for the marking preview
local function plate(canvas, id, y, h)
    canvas:Fill(id .. ".bg", 0, y, canvas.width, h, 0.02, 0.02, 0.02, 0.94)
    canvas:Outline(id .. ".edge", 0, y, canvas.width, h, 0.30, 0.27, 0.22, 1)
end

local previews = {}

-- the overlay at one moment, named by its caption: on screen, or not
local function scene(canvas, id, y, caption, shown)
    canvas:Text(id .. ".caption", caption, canvas.width / 2, y, "heading", GOLD, "CENTER")
    if shown then return slots(canvas, id, y + 20, THREE) end
    local w = 3 * CELL + 2 * GAP
    return P.Hidden(canvas, id .. ".hidden", math.floor((canvas.width - w) / 2), y + 20, w, CELL) + 20
end
local function bagSlots(free) return string.format(L["Bag slots %d/%d"], free, 64) end

previews.window = P.New(function(canvas)
    return scene(canvas, "s", 4, bagSlots(ns.db.junk.freeSlots or 3), ns.db.junk.enabled == true) + 4
end)

-- one free slot too many, and few enough
previews.freeSlots = P.New(function(canvas)
    local free = ns.db.junk.freeSlots or 3
    local y = scene(canvas, "before", 4, bagSlots(free + 1), false)
    return scene(canvas, "after", y + 4, bagSlots(free), true) + 4
end)

-- when the overlay shows: a moment it does not, then one it does
previews.visibility = P.New(function(canvas)
    local id = ns.JunkWindow.Visibility()
    if id == "low" then return previews.freeSlots.draw(canvas) end
    if id == "always" then return scene(canvas, "s", 4, L["Always"], true) + 4 end
    local fighting = id == "ooc"
    local y = scene(canvas, "before", 4, fighting and L["In Combat"] or L["Mouse Away"], false)
    return scene(canvas, "after", y + 4, fighting and L["Out of Combat"] or L["Mouseover"], true) + 4
end)

-- the three cheapest stacks, grey ones only or a white one among them
local BREAD = { icon = "INV_Misc_Food_11", price = "25c" }
previews.white = P.New(function(canvas)
    return slots(canvas, "s", 4, ns.db.junk.includeWhite and { THREE[1], BREAD, THREE[2] } or THREE) + 4
end)

previews.oneClick = P.New(function(canvas)
    local quality = ns.db.junk.oneClickQuality or 0
    return slots(canvas, "s", 4, { THREE[1], { icon = "INV_Misc_Rune_01", price = "1s 20c", armed = quality < 1 },
        { icon = "INV_Misc_Rune_02", price = "3s", armed = quality < 2 } }) + 4
end)

previews.auction = P.New(function(canvas)
    local auction = ns.db.junk.useAuctionPrice == true
    canvas:Text("note", auction and L["Auctionator"] or L["Vendor Prices"], canvas.width / 2, 4, "heading", GOLD, "CENTER")
    return slots(canvas, "s", 24, auction and { THREE[1], { icon = THREE[3].icon, price = "95c" }, { icon = THREE[2].icon, price = "2g 5s" } }
        or THREE) + 4
end)

-- one preview for each list's keys
previews.mark = {}
for _, id in ipairs({ "auto", "junk", "keep" }) do
    previews.mark[id] = P.New(function(canvas)
        plate(canvas, "tip", 4, 48)
        canvas:Text("name", L["Frayed Cloak"], 8, 11, "heading", { 1, 1, 1 })
        local list, key = ns.JunkLists.Label(id), ns.JunkWindow.MarkKey(id)
        canvas:Text("state", key and key.label or L["Off"], 8, 30, "small", RED)
        canvas:Text("chat", key and "|cff4fb3ffOrganon|r: " .. string.format(L["Added %s to %s."], L["Frayed Cloak"], list) or "", 0, 62, "small", { 1, 1, 1 })
        return 80
    end)
end

previews.autoVendor = P.New(function(canvas)
    plate(canvas, "tip", 4, 48)
    canvas:Text("name", L["Frayed Cloak"], 8, 11, "heading", { 1, 1, 1 })
    canvas:Text("state", L["Marked for Vendor"], 8, 30, "small", RED)
    local sold = "|cff4fb3ffOrganon|r: " .. string.format(L["Sold %d Marked for Vendor stacks for %s."], 1, "1s 20c")
    canvas:Text("chat", ns.db.junk.autoVendor and sold or "", 0, 62, "small", { 1, 1, 1 })
    return 80
end)

previews.baganator = P.New(function(canvas)
    plate(canvas, "tip", 4, 48)
    canvas:Text("name", L["Frayed Cloak"], 8, 11, "heading", { 1, 1, 1 })
    canvas:Text("state", ns.db.junk.baganator and L["Marked for Vendor"] or "", 8, 30, "small", RED)
    return 60
end)

-- the open list in miniature, with sample items
local listView = ns.JunkLists.VIEWS[1].id
local CLOAK, TAIL, SPEAR = { "INV_Misc_Cape_01", L["Frayed Cloak"] }, { "INV_Misc_Pelt_Wolf_01", L["Torn Rat Tail"] }, { "INV_Spear_01", L["Crude Spear"] }
local SAMPLES = { auto = { TAIL, CLOAK, SPEAR }, junk = { CLOAK, SPEAR, TAIL }, keep = { SPEAR, TAIL, CLOAK } }
previews.lists = P.New(function(canvas)
    local sample = SAMPLES[listView]
    canvas:Text("list", ns.JunkLists.Label(listView), canvas.width / 2, 4, "heading", GOLD, "CENTER")
    local y, rowH = 24, 30
    local bodyH = 3 * rowH + 4
    canvas:Fill("back", 0, y, canvas.width, bodyH, 0.03, 0.025, 0.02, 0.75)
    canvas:Outline("back.edge", 0, y, canvas.width, bodyH, 0.65, 0.49, 0.27, 0.8)
    for i, row in ipairs(sample) do
        local ry = y + 2 + (i - 1) * rowH
        canvas:Fill("plate" .. i, 2, ry, canvas.width - 12, rowH - 1, 0.05, 0.04, 0.03, 0.55)
        canvas:Fill("rule" .. i, 2, ry + rowH - 1, canvas.width - 12, 1, 0.45, 0.33, 0.19, 0.35)
        local holder = canvas:Object("icon" .. i, "Frame")
        holder:SetSize(22, 22)
        holder:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", 12, -(ry + 4))
        if not holder.built then
            holder.built = true
            holder.tex = holder:CreateTexture(nil, "ARTWORK")
            holder.tex:SetAllPoints()
            holder.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
        holder.tex:SetTexture(ICON .. row[1])
        canvas:Outline("icon" .. i .. ".edge", 11, ry + 3, 24, 24, 0.65, 0.49, 0.27, 0.9)
        canvas:Text("name" .. i, row[2], 44, ry + 9, "small", { 1, 1, 1 })
        canvas:Text("x" .. i, "x", canvas.width - 22, ry + 8, "heading", { 0.85, 0.25, 0.25, 0.6 }, "RIGHT")
    end
    local zy = y + bodyH + 8
    canvas:Fill("zone", 0, zy, canvas.width - 100, 28, 0.05, 0.04, 0.03, 0.8)
    canvas:Outline("zone.edge", 0, zy, canvas.width - 100, 28, 0.45, 0.33, 0.19, 0.9)
    canvas:Text("zone.text", "+  " .. L["Drop an item here to add it"], (canvas.width - 100) / 2, zy + 8, "small", { 0.7, 0.62, 0.45 }, "CENTER")
    return zy + 36
end)

-- three slots as Appearance would draw them now
previews.appearance = P.New(function(canvas)
    local skin = ns.Synthesis.Active()
    local key = skin and skin.addon or "blizzard"
    local x0 = math.floor((canvas.width - (3 * CELL + 2 * GAP)) / 2)
    for i, stack in ipairs(THREE) do
        local slot = canvas:Object(key .. i, "Frame")
        slot:SetSize(CELL, CELL)
        slot:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", x0 + (i - 1) * (CELL + GAP), -4)
        if not slot.built then
            if skin then
                slot.built = true
                slot.icon = slot:CreateTexture(nil, "ARTWORK")
                slot.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
                skin.Sample(slot, CELL)
            else
                buildSlot(slot)
                slot.red:Hide()
            end
        end
        slot.icon:SetTexture(ICON .. stack.icon)
    end
    return CELL + 8
end)

local function on() return ns.db.junk.enabled == true end
local function off() return not on() end

ns.SettingsUI.Describe(L["Make Room Overlay"], L["A small overlay with your cheapest junk, for when your bags are nearly full."])
ns.SettingsUI.AddPage(L["Make Room Overlay"], function(content)
    local stack = ns.Widgets.Stack(content, { x = 8, y = -8 })
    local needsWindow = L["Make Room Overlay"]

    stack:Section(L["Overlay"])
    stack:Checkbox(L["Make Room Overlay"],
        function() return on() end,
        function(value) ns.Incinerator.SetOverlay(value, function() stack:Refresh() end) end, true, {
            desc = L["Shows your cheapest junk in a small overlay while your bags are nearly full: grey items, and white and green items on the Marked for Vendor list.\n* Ctrl + Left Click: delete a stack. Delete on One Click sets which items need a second click\n* Middle Click: add it to Marked for Keepsake, so it is never listed again\nFor items on the Marked for Destroy list, an Incinerate button appears above the overlay. Each click destroys one stack.\nIf Polestar's Bag space or EllesmereUI's Junk Items window is on, Organon asks before it switches that off. Say no, and the overlay stays off. It is switched back on when you turn the overlay off."],
            default = L["Off"], preview = previews.window,
        })
    local when = {}
    for _, v in ipairs(ns.JunkWindow.VISIBILITIES) do when[#when + 1] = { id = v.id, label = v.label } end
    stack:Dropdown(L["Show Make Room Overlay"], when,
        function() return ns.JunkWindow.Visibility() end,
        function(value) ns.db.junk.visibility = value; ns.JunkWindow.Refresh(); stack:Refresh() end, on, {
            desc = L["When the overlay shows while you carry junk:\n* Always\n* Bags Nearly Full: once you have as few free bag slots as set below\n* Out of Combat: whenever you are not fighting\n* Mouseover: while your mouse is over it\nWhile you carry something on the Marked for Destroy list, it shows whichever you pick."],
            default = L["Bags Nearly Full"], defaultValue = "low", needs = needsWindow, isDisabled = off, preview = previews.visibility,
        })
    local function nearlyFull() return on() and ns.JunkWindow.Visibility() == "low" end
    stack:Slider(L["Show at This Many Free Slots or Fewer"], 1, 30, 1,
        function() return ns.db.junk.freeSlots or 3 end,
        function(value) ns.db.junk.freeSlots = math.floor(value + 0.5); ns.JunkWindow.Refresh() end, "%d", nearlyFull, {
            desc = L["With Bags Nearly Full picked above, the overlay shows once you have this many free bag slots or fewer."],
            default = 3, needs = needsWindow, isDisabled = function() return not nearlyFull() end, preview = previews.freeSlots,
            wrap = true,
        })

    stack:Section(L["Listed Items"])
    stack:Checkbox(L["Include White Items"],
        function() return ns.db.junk.includeWhite == true end,
        function(value) ns.db.junk.includeWhite = value; ns.JunkWindow.Refresh() end, on, {
            desc = L["Lists every white item in your bags, not only the ones on the Marked for Vendor list. Green items are listed only from the Marked for Vendor list."],
            default = L["Off"], needs = needsWindow, isDisabled = off, preview = previews.white,
        })
    stack:Checkbox(L["Use Auctionator Prices"],
        function() return ns.db.junk.useAuctionPrice == true end,
        function(value) ns.db.junk.useAuctionPrice = value; ns.JunkWindow.Refresh() end,
        function() return on() and ns.JunkRules.HasAuctionator() end, {
            desc = L["Values the junk in the overlay at Auctionator's last scanned auction price instead of the vendor's, even when that is lower, so other stacks can come up as your cheapest. It never adds green or better items. Soulbound items and items never scanned keep their vendor price."],
            default = L["Off"], needs = "Auctionator",
            isDisabled = function() return not (on() and ns.JunkRules.HasAuctionator()) end, preview = previews.auction,
        })
    if not ns.JunkRules.HasAuctionator() then stack:Paragraph(L["Auctionator is not loaded, so prices come from the vendor."]) end
    stack:Paragraph(L["Quest items, equipment-set items and anything above green quality are never listed. Green items are listed only from the Marked for Vendor list."])

    stack:Section(L["Deleting Items"])
    stack:Dropdown(L["Delete on One Click"],
        { { id = 0, label = L["Grey Items"] }, { id = 1, label = L["Up to White Items"] }, { id = 2, label = L["Up to Green Items"] } },
        function() return ns.db.junk.oneClickQuality or 0 end,
        function(value) ns.db.junk.oneClickQuality = value; ns.JunkWindow.Refresh() end, on, {
            desc = L["Which items in the overlay a single Ctrl + Left Click deletes. Any other item turns red on the first click and is deleted by a second one within 4 seconds. Green items are in the overlay only if they are on the Marked for Vendor list."],
            default = L["Grey Items"], needs = needsWindow, isDisabled = off, preview = previews.oneClick,
        })

    -- Greyed out, with the reason, while there is no interface to match
    local skin = ns.Synthesis.Available()
    local function canMatch() return on() and skin ~= nil end
    stack:Section(L["Synthesis"])
    stack:Dropdown(L["Overlay Appearance"], { { id = "auto", label = L["Automatic"] }, { id = "blizzard", label = "Blizzard" } },
        function() return ns.db.junk.appearance end,
        function(value) ns.db.junk.appearance = value end, canMatch, {
            desc = L["How the Make Room Overlay looks. What it does stays the same:\n* Automatic: matches the interface addon you have loaded\n* Blizzard: action bar slots, as Organon comes"],
            tip = skin and string.format(L["Automatic is matching %s."], skin.addon)
                or string.format(L["Greyed out because there is nothing to match. It can match: %s."], ns.Synthesis.Names()),
            default = L["Automatic"], defaultValue = "auto", needs = needsWindow, isDisabled = off, reload = true,
            preview = previews.appearance,
        })
    stack:Paragraph(L["The overlay's size, spacing, growth and fading are set in Edit Mode, in its own settings."])
end)

ns.SettingsUI.Describe(L["Item Lists"], L["Lists of items to sell, keep or destroy."])
ns.SettingsUI.AddPage(L["Item Lists"], function(content)
    local stack = ns.Widgets.Stack(content, { x = 8, y = -8 })
    stack:Section(L["Auto-vendor"])
    stack:Checkbox(L["Auto-vendor Marked for Vendor Items"],
        function() return ns.db.junk.autoVendor == true end,
        function(value) ns.db.junk.autoVendor = value end, true, {
            desc = L["Sells what is on the Marked for Vendor list when you open a vendor, whatever its quality, up to 12 stacks per visit (the game's buyback holds 12). Grey items that are not on the list are not sold. Hold Shift while opening the vendor to skip it. Works with the Make Room Overlay off too."],
            default = L["Off"], preview = previews.autoVendor,
        })

    stack:Section("Baganator")
    local function hasBaganator() return ns.JunkBaganator.Available() end
    stack:Checkbox(L["Share Junk Items with Baganator"],
        function() return ns.db.junk.baganator == true end,
        function(value) ns.JunkBaganator.SetEnabled(value) end, hasBaganator, {
            desc = L["Items you drag into Baganator's Junk category show on the Marked for Vendor list, so Auto-vendor sells them too. To have Baganator's Junk category follow your Marked for Vendor list, choose Organon as the junk plugin in Baganator's settings."],
            default = L["Off"], needs = "Baganator",
            isDisabled = function() return not hasBaganator() end, preview = previews.baganator,
        })

    stack:Section(L["Key Clicks"])
    local keys = { { id = "off", label = L["Off"] } }
    for _, key in ipairs(ns.JunkWindow.MARK_KEYS) do keys[#keys + 1] = { id = key.id, label = key.label } end
    local keyDesc = {
        auto = L["Hold these keys and click an item in your bags, in the loot window or in a chat link to put it on Marked for Destroy. Clicking it again takes it off. You are asked before it goes on the list, not when it is destroyed. Picking keys another list uses turns that list's keys off."],
        junk = L["Hold these keys and click an item in your bags, in the loot window or in a chat link to put it on Marked for Vendor. Clicking it again takes it off. Picking keys another list uses turns that list's keys off."],
        keep = L["Hold these keys and click an item in your bags, in the loot window or in a chat link to put it on Marked for Keepsake. Clicking it again takes it off. A middle click on a stack in the overlay adds to this list too. Picking keys another list uses turns that list's keys off."],
    }
    for _, view in ipairs(ns.JunkLists.VIEWS) do
        stack:Dropdown(string.format(L["%s Key Click"], view.label), keys,
            function() local key = ns.JunkWindow.MarkKey(view.id); return key and key.id or "off" end,
            function(value) ns.JunkLists.SetKey(view.id, value); stack:Refresh() end, true, {
                desc = keyDesc[view.id], tip = L["Works with the Make Room Overlay off too."],
                defaultValue = "off", default = L["Off"], preview = previews.mark[view.id],
            })
    end

    stack:Section(L["Lists"])
    local viewItems = {}
    for _, view in ipairs(ns.JunkLists.VIEWS) do viewItems[#viewItems + 1] = { id = view.id, label = view.label } end
    stack:Tabs(viewItems,
        function() return listView end,
        function(value) listView = value end, {
            title = L["Lists"],
            desc = L["What each list does with the items on it:\n* Marked for Destroy: destroyed with the Incinerate button on the Make Room Overlay, one stack per click\n* Marked for Vendor: sold when you open a vendor, if auto-vendor is on. Grey, white and green items are also listed in the overlay\n* Marked for Keepsake: never listed in the overlay, never destroyed or auto-vendored by Organon. A middle click in the overlay adds an item here"],
            tip = L["Drop an item on the box under the list to add it. Take one off with its red cross."],
            default = L["Marked for Destroy"], preview = previews.lists,
        })
    ns.ItemList.Add(stack, {
        rows = 8,
        ids = function() return ns.JunkLists.Ids(listView) end,
        info = function(id)
            local name, icon, quality = ns.JunkLists.Info(id)
            if ns.JunkLists.FromBaganator(listView, id) then name = name .. " (Baganator)" end
            return name, icon, quality
        end,
        locked = function(id) return ns.JunkLists.FromBaganator(listView, id) end,
        remove = function(id) ns.JunkLists.Remove(listView, id) end,
        add = function(id, link) ns.JunkLists.Add(listView, id, link) end,
        clear = function() ns.JunkLists.AskClear(listView, function() stack:Refresh() end) end,
        emptyText = L["Nothing in this list yet."],
    })
end)
