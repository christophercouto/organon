-- Organon: what the Tooltips page adds to item tooltips: Waylaid Crates (the cheapest item to fill one with, priced from
-- Auctionator) and Craftsman's Writs (the price of the item it asks for). Each option is off until turned on.
local _, ns = ...
local L = ns.L

local Crates = {}
ns.WaylaidCrates = Crates

-- each crate takes ONE of its bundles: { item id, how many }, as the game's tooltip lists them (checked Dec 2026)
local DATA = {
    ["apprentice herbs"] = { {765,20}, {785,10}, {2449,10}, {2447,20}, {2450,10} },
    ["apprentice ore"] = { {2770,20}, {2771,20} },
    ["apprentice textiles"] = { {2589,40}, {2318,20} },
    ["apprentice curiosities"] = { {10939,4}, {10940,20}, {10978,6}, {11084,2} },
    ["apprentice fabrics"] = { {4231,2}, {2996,20} },
    ["apprentice ingots"] = { {2841,10}, {2840,20}, {3576,20} },
    ["apprentice parts"] = { {4363,4}, {4359,16}, {4361,16} },
    ["journeyman herbs"] = { {2453,10}, {3356,10}, {3355,10}, {3820,10}, {3369,10} },
    ["journeyman ore"] = { {2772,20}, {2775,10} },
    ["journeyman textiles"] = { {2319,20}, {2592,20}, {4306,40} },
    ["journeyman curiosities"] = { {11138,6}, {11139,2}, {11082,4}, {11083,20} },
    ["journeyman fabrics"] = { {4233,2}, {2997,6}, {4305,10} },
    ["journeyman ingots"] = { {2842,10}, {3575,20} },
    ["journeyman parts"] = { {4382,4}, {4375,7}, {4371,8}, {10558,45} },
    ["earthly expert herbs"] = { {3357,20}, {3358,10}, {3821,10}, {3818,10} },
    ["flowering expert herbs"] = { {8831,20}, {8836,10}, {4625,10}, {3819,10} },
    ["expert ore"] = { {2776,10}, {3858,20} },
    ["expert textiles"] = { {4234,20}, {4338,40} },
    ["expert curiosities"] = { {11135,4}, {11137,20}, {11178,2}, {11177,6} },
    ["expert fabrics"] = { {4236,2}, {4339,8} },
    ["expert ingots"] = { {3577,10}, {3859,15}, {3860,20} },
    ["expert parts"] = { {4387,8}, {10561,5}, {10559,5}, {10560,12} },
    ["earthly artisan herbs"] = { {13464,10}, {8838,20}, {8845,10}, {8839,10}, {8846,10} },
    ["flowering artisan herbs"] = { {13465,20}, {13466,20}, {13467,20}, {13463,20} },
    ["artisan ore"] = { {7911,10}, {10620,20}, {11370,20} },
    ["artisan textiles"] = { {4304,20}, {14047,40}, {8170,20} },
    ["artisan curiosities"] = { {14344,2}, {14343,6}, {11176,20}, {11175,4} },
    ["artisan fabrics"] = { {8172,2}, {14048,8} },
    ["artisan ingots"] = { {6037,10}, {12359,20}, {11371,2} },
    ["artisan parts"] = { {16000,2}, {15994,5}, {18631,5} },
}
Crates.DATA = DATA

-- the crates' item IDs (from Wowhead's Forever item pages), so a crate is known by ID and not by its name
local CRATE_IDS = {
    [248682] = "apprentice herbs",
    [248683] = "apprentice ore",
    [248684] = "apprentice textiles",
    [248685] = "apprentice curiosities",
    [248702] = "apprentice fabrics",
    [248703] = "apprentice ingots",
    [248704] = "apprentice parts",
    [248686] = "journeyman herbs",
    [248687] = "journeyman ore",
    [248688] = "journeyman textiles",
    [248689] = "journeyman curiosities",
    [248705] = "journeyman fabrics",
    [248706] = "journeyman ingots",
    [248707] = "journeyman parts",
    [248690] = "earthly expert herbs",
    [248691] = "flowering expert herbs",
    [248692] = "expert ore",
    [248693] = "expert textiles",
    [248694] = "expert curiosities",
    [248708] = "expert fabrics",
    [248709] = "expert ingots",
    [248710] = "expert parts",
    [248695] = "earthly artisan herbs",
    [248696] = "flowering artisan herbs",
    [248697] = "artisan ore",
    [248698] = "artisan textiles",
    [248699] = "artisan curiosities",
    [248711] = "artisan fabrics",
    [248712] = "artisan ingots",
    [248713] = "artisan parts",
}

-- the Merchant's Favor a filled crate pays: by rank, and double for crafted goods. From players' reports, as the game
-- does not say (five guides agree, Dec 2026; the Artisan amounts have the fewest reports)
local FAVOR = { apprentice = 5, journeyman = 10, expert = 15, artisan = 20 }
local CRAFTED = { fabrics = true, ingots = true, parts = true }

local function enabled()
    return ns.db and ns.db.tooltips and ns.db.tooltips.waylaidCrates == true
end
function Crates.IsEnabled() return enabled() end

function Crates.HasAuctionator()
    local A = _G.Auctionator
    return A ~= nil and A.API ~= nil and A.API.v1 ~= nil and A.API.v1.GetAuctionPriceByItemID ~= nil
end

local function auctionPrice(id)
    if not Crates.HasAuctionator() then return nil end
    local ok, price = pcall(_G.Auctionator.API.v1.GetAuctionPriceByItemID, "Organon", id)
    if ok and type(price) == "number" and price > 0 then return price end
    return nil
end

local function secret(value) return issecretvalue ~= nil and issecretvalue(value) end

-- how many of an item the player has, bags and bank; 0 while the game hides it
local function owned(id)
    if not (id and ns.db.tooltips.countItems == true and C_Item and C_Item.GetItemCount) then return 0 end
    local ok, count = pcall(C_Item.GetItemCount, id, true)
    if not ok or secret(count) or type(count) ~= "number" then return 0 end
    return count
end

local function withOwned(text, id)
    local count = owned(id)
    return count > 0 and text .. " " .. string.format(L["(%d)"], count) or text
end

-- "Price from 2 days ago" for the item a price came from (Show Price Age); the callers ask only while Shift is held
local function addPriceAge(tooltip, id)
    if ns.db.tooltips.priceAge ~= true then return end
    local v1 = _G.Auctionator and _G.Auctionator.API and _G.Auctionator.API.v1
    if not (id and v1 and v1.GetAuctionAgeByItemID) then return end
    local ok, days = pcall(v1.GetAuctionAgeByItemID, "Organon", id)
    if not ok or type(days) ~= "number" then return end
    local text = days < 1 and L["Price from today"] or days < 2 and L["Price from yesterday"]
        or string.format(L["Price from %d days ago"], days)
    tooltip:AddLine(text, 0.5, 0.5, 0.5)
end

-- the key in DATA for a crate's name ("Waylaid Crate: Apprentice Ore"), or nil when it is not a crate we know
local function crateKey(name, id)
    if id and CRATE_IDS[id] then return CRATE_IDS[id] end
    if type(name) ~= "string" or not name:lower():find("waylaid crate", 1, true) then return nil end
    local text = name:lower():gsub("^%s*waylaid crate%s*:?%s*", ""):gsub("%s+$", "")
    if DATA[text] then return text end
    -- a longer name that still holds one crate's name
    local found
    for key in pairs(DATA) do
        if text:find(key, 1, true) then
            if found then return nil end
            found = key
        end
    end
    return found
end

-- the bundles that fill a crate, and the Merchant's Favor it pays when handed in
function Crates.Lookup(name, id)
    local key = crateKey(name, id)
    return key and DATA[key] or nil
end
function Crates.Favor(name, id)
    local key = crateKey(name, id)
    if not key then return nil end
    local rank, goods = key:match("(%a+) (%a+)$")
    return FAVOR[rank] * (CRAFTED[goods] and 2 or 1)
end

-- Every bundle with its price, cheapest first; bundles with no price follow. [i] = { id, count, cost = copper | nil }
function Crates.Options(bundles, priceOf)
    priceOf = priceOf or auctionPrice
    local list = {}
    for _, b in ipairs(bundles) do
        local price = priceOf(b[1])
        list[#list + 1] = { id = b[1], count = b[2], cost = price and price * b[2] or nil }
    end
    table.sort(list, function(a, b)
        if (a.cost ~= nil) ~= (b.cost ~= nil) then return a.cost ~= nil end
        if a.cost and a.cost ~= b.cost then return a.cost < b.cost end
        return a.id < b.id
    end)
    return list
end

local ICON = {
    g = "|TInterface\\MoneyFrame\\UI-GoldIcon:14:14:0:0|t",
    s = "|TInterface\\MoneyFrame\\UI-SilverIcon:14:14:0:0|t",
    c = "|TInterface\\MoneyFrame\\UI-CopperIcon:14:14:0:0|t",
}
function Crates.Money(copper)
    copper = math.floor(copper + 0.5)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. ICON.g end
    if s > 0 or g > 0 then parts[#parts + 1] = s .. ICON.s end
    -- always end on copper, like Auctionator's own lines, so the right edges line up
    parts[#parts + 1] = c .. ICON.c
    return table.concat(parts, " ")
end

-- an amount of Merchant's Favor with the currency's own icon, the size of the coins and without the icon's dark rim
local FAVOR_CURRENCY = 3402
local FAVOR_ICON = 135725       -- the icon the game gives it, should it not answer yet
function Crates.FavorText(amount)
    local ok, info = pcall(function() return C_CurrencyInfo.GetCurrencyInfo(FAVOR_CURRENCY) end)
    local icon = ok and type(info) == "table" and info.iconFileID or FAVOR_ICON
    return amount .. "|T" .. icon .. ":14:14:0:0:64:64:5:59:5:59|t"
end

local function itemName(id)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if not name and GetItemInfo then name = GetItemInfo(id) end
    if not name and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    return name or ("[" .. id .. "]")
end

local function optionLine(o)
    return withOwned(o.count .. " x " .. itemName(o.id), o.id), o.cost and Crates.Money(o.cost) or L["no price"]
end

-- Adds the lines to a tooltip: the Favor the crate pays, then the cheapest item to fill it with and its price (every
-- item with Shift). Returns true when it did.
function Crates.Decorate(tooltip, name, shift, id)
    if not enabled() then return false end
    local bundles = Crates.Lookup(name, id)
    if not bundles then return false end
    tooltip:AddDoubleLine(L["Merchant's Favor"], Crates.FavorText(Crates.Favor(name, id)), 1, 0.82, 0, 1, 1, 1)
    if not Crates.HasAuctionator() then
        tooltip:AddLine(L["Waylaid Crates need Auctionator for prices."], 0.7, 0.7, 0.7)
        return true
    end
    local options = Crates.Options(bundles)
    local best = options[1]
    if not best.cost then
        tooltip:AddLine(L["No Auctionator prices yet: scan the auction house."], 0.7, 0.7, 0.7)
        return true
    end
    local all = shift and ns.db.tooltips.waylaidCratesAll == true
    for i, o in ipairs(options) do
        if i > 1 and not all then break end
        local left, right = optionLine(o)
        if i == 1 and all then tooltip:AddDoubleLine(left, right, 0.1, 1, 0.1, 1, 1, 1)      -- the cheapest, among the rest
        else tooltip:AddDoubleLine(left, right, 1, 1, 1, 1, 1, 1) end
    end
    if shift then addPriceAge(tooltip, best.id) end
    return true
end

-- Show Item Marks: "always" or "shift" (only while Shift is held), for the crate and the writ items alike
function Crates.ItemMarks()
    return ns.db.tooltips.itemMarks == "shift" and "shift" or "always"
end

-- Mark Crate Items: a line on every item some crate takes
local crateItems
function Crates.IsCrateItem(id)
    if not (id and ns.db.tooltips.markCrateItems == true) then return false end
    if not crateItems then
        crateItems = {}
        for _, bundles in pairs(DATA) do
            for _, bundle in ipairs(bundles) do crateItems[bundle[1]] = true end
        end
    end
    return crateItems[id] == true
end

function Crates.DecorateCrateItem(tooltip, id)
    if not Crates.IsCrateItem(id) then return false end
    tooltip:AddLine(L["Waylaid Crate item"], 1, 0.82, 0)
    return true
end

-- Craftsman's Writs: "Craftsman's Writ: <item>" asks for one copy of <item>; show its Auction price.
local function writsEnabled()
    return ns.db and ns.db.tooltips and ns.db.tooltips.craftsmansWrits == true
end

-- how a writ's name starts, in English, Portuguese and Spanish
local WRIT_NAMES = { "^%s*[Cc]raftsman'?s Writ:%s*(.-)%s*$", "^%s*Escritura do Artífice:%s*(.-)%s*$",
                     "^%s*Libranza del artesano:%s*(.-)%s*$" }

function Crates.WritItem(name)
    if type(name) ~= "string" then return nil end
    local item
    for _, pattern in ipairs(WRIT_NAMES) do item = item or name:match(pattern) end
    if not item or item == "" then return nil end
    return item
end

-- The writ list is in English. In another language the game is asked what it calls each of those items; it answers
-- once it has loaded them, so the ones it does not know yet are asked for.
local localNames        -- [name in the game's language] = the writ list's entry
local function localEntry(itemName)
    if GetLocale() == "enUS" or GetLocale() == "enGB" then return nil end
    if not (C_Item and C_Item.GetItemNameByID) then return nil end
    localNames = localNames or {}
    if localNames[itemName] then return localNames[itemName] end
    for _, entry in pairs(ns.WritItemIDs or {}) do
        local name = C_Item.GetItemNameByID(entry[1])
        if name then localNames[name] = entry
        elseif C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(entry[1]) end
    end
    return localNames[itemName]
end

function Crates.ResolveItemID(itemName)
    local listed = ns.WritItemIDs and ns.WritItemIDs[itemName] or localEntry(itemName)
    if listed then return listed[1], listed[2] end
    local known = ns.db.tooltips.writItems
    if type(known) == "table" and known[itemName] then return known[itemName] end
    local id
    if C_Item and C_Item.GetItemInfoInstant then id = C_Item.GetItemInfoInstant(itemName) end
    if not id and GetItemInfoInstant then id = GetItemInfoInstant(itemName) end
    if type(id) == "number" then
        if type(known) ~= "table" then known = {}; ns.db.tooltips.writItems = known end
        known[itemName] = id
        return id
    end
end

-- Adds the Craftsman's Writ price line; returns true when it added one.
function Crates.DecorateWrit(tooltip, name, priceOf, shift)
    local item = Crates.WritItem(name)
    if not (item and writsEnabled() and (priceOf or Crates.HasAuctionator())) then return false end
    local id, count = Crates.ResolveItemID(item)
    local price = id and (priceOf or auctionPrice)(id)
    if price then price = price * (count or 1) end
    tooltip:AddDoubleLine(withOwned(L["Craftsman's Writ"], id), price and Crates.Money(price) or L["no price"], 1, 0.82, 0, 1, 1, 1)
    if price and shift then addPriceAge(tooltip, id) end
    return true
end

-- Mark Writ Items: "off", "all" (every item a writ can ask for) or "carried" (only the writs in the bags)
function Crates.WritMarks()
    if not (ns.db and ns.db.tooltips.craftsmansWritItems == true) then return "off" end
    return ns.db.tooltips.writItemScope == "carried" and "carried" or "all"
end
function Crates.SetWritMarks(mode)
    ns.db.tooltips.craftsmansWritItems = mode ~= "off"
    if mode ~= "off" then ns.db.tooltips.writItemScope = mode end
end

local carried           -- [item name] = true for the writs in the bags; nil = look again
function Crates.ForgetCarried() carried = nil end
local function carriedWrits()
    if carried then return carried end
    local found = {}
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then return found end
    for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local link = info and info.hyperlink
            if link and not secret(link) then
                local item = Crates.WritItem(link:match("%[(.-)%]"))
                if item then found[item] = true end
            end
        end
    end
    carried = found
    return found
end

local writItemNames     -- [item ID] = name, from the writ list
function Crates.IsWritItem(name, id)
    local mode = Crates.WritMarks()
    if mode == "off" then return false end
    if not writItemNames then
        writItemNames = {}
        for item, entry in pairs(ns.WritItemIDs or {}) do writItemNames[entry[1]] = item end
    end
    local listed = id and writItemNames[id]
    if not listed and type(name) == "string" and ns.WritItemIDs and ns.WritItemIDs[name] then listed = name end
    if not listed then return false end
    if mode == "all" then return true end
    local mine = carriedWrits()
    if mine[listed] or (name and mine[name]) then return true end
    -- a writ whose own spelling differs from the item's
    for item in pairs(mine) do
        if id and Crates.ResolveItemID(item) == id then return true end
    end
    return false
end

function Crates.DecorateWritItem(tooltip, name, id)
    if not Crates.IsWritItem(name, id) then return false end
    tooltip:AddLine(L["Craftsman's Writ item"], 1, 0.82, 0)
    return true
end

-- Tooltip lines are moved by rewriting text and colour of the lines in between.
local function lineFS(tooltip, side, i)
    local name = tooltip.GetName and tooltip:GetName()
    return name and _G[name .. side .. i]
end
local function grabLine(tooltip, i)
    local l, r = lineFS(tooltip, "TextLeft", i), lineFS(tooltip, "TextRight", i)
    local rec = { l = l:GetText(), r = r and r:GetText() }
    rec.lc = { l:GetTextColor() }
    if r then rec.rc = { r:GetTextColor() } end
    return rec
end
local function putLine(tooltip, i, rec)
    local l, r = lineFS(tooltip, "TextLeft", i), lineFS(tooltip, "TextRight", i)
    l:SetText(rec.l); l:SetTextColor(unpack(rec.lc))
    if r then
        r:SetText(rec.r)
        if rec.rc then r:SetTextColor(unpack(rec.rc)) end
        if rec.r and rec.r ~= "" then r:Show() else r:Hide() end
    end
end

-- Moves the lines from..to so they follow line `dest` (dest < from), the others shifting down.
function Crates.MoveBlock(tooltip, from, to, dest)
    if dest >= from or from > to then return end
    local order = {}
    for i = from, to do order[#order + 1] = grabLine(tooltip, i) end
    for i = dest + 1, from - 1 do order[#order + 1] = grabLine(tooltip, i) end
    for k, rec in ipairs(order) do putLine(tooltip, dest + k, rec) end
end

-- the last of Auctionator's price lines ("Auction", "Auction x1", then "Disenchant", "Prospect" or "Mill")
local function auctionLine(tooltip, last)
    local found
    for i = 1, last do
        local fs = lineFS(tooltip, "TextLeft", i)
        local t = fs and fs:GetText()
        if t then
            t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            if t:find("^Auction") then found = i end
            for _, word in ipairs({ "Disenchant", "Prospect", "Mill" }) do
                if t == word or t:find("^" .. word .. " x%d") then found = i end
            end
        end
    end
    return found
end

Crates.AuctionatorLine = auctionLine

-- Another addon adds "Item ID" before we run; move that line back to the bottom.
local function keepItemIDLast(tooltip)
    if not tooltip.NumLines or not (tooltip.GetName and tooltip:GetName()) then return end
    local n = tooltip:NumLines()
    local k
    for i = 1, n do
        local fs, fr = lineFS(tooltip, "TextLeft", i), lineFS(tooltip, "TextRight", i)
        local t = ((fs and fs:GetText()) or "") .. ((fr and fr:GetText()) or "")
        if t:find("Item ID", 1, true) then k = i end
    end
    if not k or k == n then return end
    local saved = grabLine(tooltip, k)
    for i = k, n - 1 do putLine(tooltip, i, grabLine(tooltip, i + 1)) end
    putLine(tooltip, n, saved)
end

-- The border colour another addon gave the tooltip (quality colours): read before our lines, put back after.
local function borderColor(tooltip)
    local edge = tooltip.NineSlice and tooltip.NineSlice.TopEdge
    if not (edge and edge.GetVertexColor) then return nil end
    local ok, r, g, b, a = pcall(edge.GetVertexColor, edge)
    if ok and r then return { r, g, b, a or 1 } end
end

-- whether anything on the Tooltips page is on
local function anythingOn()
    return enabled() or writsEnabled() or Crates.WritMarks() ~= "off"
        or ns.db.tooltips.markCrateItems == true
end

-- whether holding Shift changes this item's tooltip
local function followsShift(name, id)
    local db = ns.db.tooltips
    if enabled() and (db.waylaidCratesAll == true or db.priceAge == true) and Crates.Lookup(name, id) then return true end
    if writsEnabled() and db.priceAge == true and Crates.WritItem(name) then return true end
    return Crates.ItemMarks() == "shift" and (Crates.IsCrateItem(id) or Crates.IsWritItem(name, id))
end

local function onItemTooltip(tooltip, data)
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
    if not anythingOn() then return end
    local id = data and data.id
    if secret(id) or type(id) ~= "number" then return end
    local name = itemName(id)
    if name:sub(1, 1) == "[" and tooltip.GetItem then name = tooltip:GetItem() or name end
    if secret(name) then return end
    if tooltip == GameTooltip then tooltip.organonCrate = followsShift(name, id) or nil end
    local shift = IsShiftKeyDown and IsShiftKeyDown() or false
    local before = tooltip.NumLines and tooltip:NumLines() or 0
    local border = borderColor(tooltip)
    local ok = Crates.Decorate(tooltip, name, shift, id)
        or Crates.DecorateWrit(tooltip, name, nil, shift)
    if shift or Crates.ItemMarks() == "always" then
        ok = Crates.DecorateWritItem(tooltip, name, id) or ok
        ok = Crates.DecorateCrateItem(tooltip, id) or ok
    end
    if ok then
        -- our lines belong with Auctionator's: right under its Auction line, ahead of any quest lines
        if tooltip.NumLines then
            local dest = auctionLine(tooltip, before)
            if dest then Crates.MoveBlock(tooltip, before + 1, tooltip:NumLines(), dest) end
        end
        keepItemIDLast(tooltip)
        -- no tooltip:Show() here: Blizzard shows it after the post-calls, and showing it early can restyle the border
        if border and tooltip.NineSlice.SetBorderColor then pcall(tooltip.NineSlice.SetBorderColor, tooltip.NineSlice, unpack(border)) end
    end
end

function Crates.Start()
    if Crates.started then return end
    Crates.started = true
    -- have the writ items' names ready before the first writ is pointed at
    if writsEnabled() then localEntry("") end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, onItemTooltip)
    end
    -- Shift pressed or let go while the tooltip is up: draw it again
    ns:RegisterEvent("MODIFIER_STATE_CHANGED", function(_, key)
        if key ~= "LSHIFT" and key ~= "RSHIFT" then return end
        if GameTooltip and GameTooltip.organonCrate and GameTooltip:IsShown() and GameTooltip.RefreshData then
            GameTooltip:RefreshData()
        end
    end)
    ns:RegisterEvent("BAG_UPDATE_DELAYED", Crates.ForgetCarried)
    if GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnTooltipCleared", function(self) self.organonCrate = nil end)
    end
end
