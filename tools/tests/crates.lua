-- Waylaid Crates: lookup, cheapest-first ordering, tooltip lines, and the settings page with its preview.
local Helpers = dofile("tools/tests/helpers.lua")
local env, ns = Helpers.load("Organon")
Helpers.fire(env, "ADDON_LOADED", "Organon")
local C = ns.WaylaidCrates
assert(C.Lookup("Waylaid Crate: Apprentice Ore"), "lookup by name")
assert(C.Lookup("Waylaid Crate: Earthly Expert Herbs"), "lookup herbs")
assert(not C.Lookup("Linen Cloth"), "other items ignored")
assert(not C.Lookup("Waylaid Crate: Nonsense"), "unknown crate")
local prices = { [2770] = 50, [2771] = 40 }
local opts = C.Options(C.Lookup("Waylaid Crate: Apprentice Ore"), function(id) return prices[id] end)
assert(opts[1].id == 2771 and opts[1].cost == 800 and opts[2].cost == 1000, "cheapest first")
opts = C.Options(C.Lookup("Waylaid Crate: Apprentice Ore"), function(id) return id == 2770 and 5 or nil end)
assert(opts[1].id == 2770 and opts[2].cost == nil, "unpriced last")
assert(C.Money(12345):find("1", 1, true), "money")
-- tooltip lines, with a stand-in Auctionator
env.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id) return prices[id] end } } }
local lines = {}
local tip = { AddLine = function(_, t) lines[#lines + 1] = t end, AddDoubleLine = function(_, a, b) lines[#lines + 1] = a .. "|" .. b end }
assert(not C.Decorate(tip, "Waylaid Crate: Apprentice Ore", false), "off by default")
ns.db.tooltips.waylaidCrates = true
assert(C.Decorate(tip, "Waylaid Crate: Apprentice Ore", false) and #lines == 2, "favor and the cheapest item")
lines = {}
assert(C.Decorate(tip, "Waylaid Crate: Apprentice Ore", true) and #lines == 2, "Shift adds nothing until its option is on")
lines = {}
ns.db.tooltips.waylaidCratesAll = true
assert(C.Decorate(tip, "Waylaid Crate: Apprentice Ore", true) and #lines == 3, "favor + both options")
assert(not C.Decorate(tip, "Iron Ore", true), "not a crate")
ns.db.tooltips.waylaidCrates = false
ns.SettingsWindow.Show("Tooltips")
local frame = ns.SettingsWindow.GetFrame()
Helpers.hoverAll(frame)
local text = table.concat(Helpers.texts(frame), "\n")
assert(text:find("Crate Price and Favor", 1, true) and text:find("Hold Shift for Details", 1, true), "page and preview")
print("PASS: Waylaid Crates")
-- Craftsman's Writs
assert(C.WritItem("Craftsman's Writ: Dark Leather Shoulders") == "Dark Leather Shoulders", "writ name")
assert(not C.WritItem("Waylaid Crate: Apprentice Ore"), "not a writ")
env.GetItemInfoInstant = function(name) return name == "Dark Leather Shoulders" and 777 or nil end
prices[777] = 200
local wl = {}
local wtip = { AddDoubleLine = function(_, a, b) wl[#wl + 1] = a .. "|" .. b end }
assert(not C.DecorateWrit(wtip, "Craftsman's Writ: Dark Leather Shoulders"), "writs off by default")
ns.db.tooltips.craftsmansWrits = true
assert(C.DecorateWrit(wtip, "Craftsman's Writ: Dark Leather Shoulders") and #wl == 1 and wl[1]:find("Craftsman's Writ|", 1, true), "writ line")
assert(ns.db.tooltips.writItems["Dark Leather Shoulders"] == nil, "the writ list answers before the game lookup")
print("PASS: Craftsman's Writs")
-- writ items
assert(not C.IsWritItem("Dark Leather Shoulders"), "writ items off by default")
ns.db.tooltips.craftsmansWritItems = true
assert(C.IsWritItem("Dark Leather Shoulders") and not C.IsWritItem("Linen Cloth"), "any item a writ can ask for")
local tl = {}
assert(C.DecorateWritItem({ AddLine = function(_, t) tl[#tl + 1] = t end }, "Dark Leather Shoulders") and tl[1] == "Craftsman's Writ item", "line")
local count = 0
for _ in pairs(ns.WritItemIDs) do count = count + 1 end
assert(count == 150, "every writ")
ns.SettingsWindow.Show("Tooltips")
Helpers.hoverAll(ns.SettingsWindow.GetFrame())
assert(table.concat(Helpers.texts(ns.SettingsWindow.GetFrame()), "\n"):find("Mark Writ Items", 1, true), "option on the page")
print("PASS: Writ items")
-- item IDs from the writ list, with the count
assert(ns.WritItemIDs["Crafted Solid Shot"][2] == 200, "count from the list")
prices[8069] = 3
local pl = {}
C.DecorateWrit({ AddDoubleLine = function(_, a, b) pl[#pl + 1] = b end }, "Craftsman's Writ: Crafted Solid Shot")
assert(pl[1] and pl[1] ~= "no price", "priced by list ID times count")
print("PASS: writ item IDs")
-- crates are known by item ID
assert(C.Lookup("anything", 248683) == C.DATA["apprentice ore"], "crate by item ID")
assert(C.Lookup("Waylaid Crate: Apprentice Ore", 1) == C.DATA["apprentice ore"], "name still works")
print("PASS: crate item IDs")
-- moving our lines up under the Auction line, Item ID kept last
local texts = { "Title", "Auction", "[60] Quest line", "Merchant's Favor", "Item ID 1" }
local fakes = {}
for i, text in ipairs(texts) do
    local function fs(t) local f = { text = t, color = { 1, 1, 1 } }
        function f:GetText() return self.text end
        function f:SetText(v) self.text = v end
        function f:GetTextColor() return unpack(self.color) end
        function f:SetTextColor(...) self.color = { ... } end
        function f:Show() end
        function f:Hide() end
        return f end
    env["FakeTipTextLeft" .. i] = fs(text)
    env["FakeTipTextRight" .. i] = fs("")
end
local ftip = { GetName = function() return "FakeTip" end, NumLines = function() return #texts end }
C.MoveBlock(ftip, 4, 4, 2)
local order = {}
for i = 1, #texts do order[i] = env["FakeTipTextLeft" .. i].text end
assert(table.concat(order, ",") == "Title,Auction,Merchant's Favor,[60] Quest line,Item ID 1", "block moves under Auction: " .. table.concat(order, ","))
print("PASS: lines move under the Auction line")
-- our lines follow Auctionator's last line, Disenchant included
for i, text in ipairs({ "Title", "Auction", "Disenchant", "Disenchanting requires skill", "Item ID 1" }) do
    env["FakeTipTextLeft" .. i]:SetText(text)
end
assert(C.AuctionatorLine(ftip, 5) == 3, "Disenchant is the last Auctionator line")
env.FakeTipTextLeft3:SetText("Sell Price")
assert(C.AuctionatorLine(ftip, 5) == 2, "Auction when there is no Disenchant")
print("PASS: lines follow Auctionator's Disenchant line")

-- the options of the reorganized page
local db = ns.db.tooltips
local function draw(fn)
    local out = {}
    fn({ AddLine = function(_, t) out[#out + 1] = t end, AddDoubleLine = function(_, a, b) out[#out + 1] = a .. "|" .. b end })
    return out
end
env.C_Item = env.C_Item or {}
env.C_Item.GetItemNameByID = function(id) return ({ [2770] = "Copper Ore", [2771] = "Tin Ore" })[id] end
env.C_Item.GetItemCount = function(id) return id == 2771 and 12 or 0 end
env.Auctionator.API.v1.GetAuctionAgeByItemID = function() return 2 end
db.waylaidCrates = true
local function crate(shift) return draw(function(t) C.Decorate(t, "Waylaid Crate: Apprentice Ore", shift, 248683) end) end
local out = crate(false)
assert(#out == 2 and out[1] == "Merchant's Favor|5|T135725:14:14:0:0:64:64:5:59:5:59|t", "the Favor it pays, without Shift")
assert(out[2]:find("^20 x Tin Ore|%d") , "the cheapest item and its price on one line")
db.countItems, db.priceAge = true, true
out = crate(false)
assert(out[2] == "20 x Tin Ore (12)|" .. C.Money(800) and #out == 2, "the count leaves the price whole; no age without Shift: " .. table.concat(out, ";"))
out = crate(true)
assert(#out == 4 and out[3]:find("20 x Copper Ore", 1, true) and out[4] == "Price from 2 days ago", "Shift: every item and the age")
local function writ(shift) return draw(function(t) C.DecorateWrit(t, "Craftsman's Writ: Dark Leather Shoulders", function() return 5 end, shift) end) end
assert(#writ(false) == 1 and #writ(true) == 2, "a writ's price age with Shift only")
env.C_CurrencyInfo = { GetCurrencyInfo = function(id) return id == 3402 and { iconFileID = 99 } or nil end }
assert(C.FavorText(5):find("|T99:", 1, true), "the game's own icon for the currency")
for name, favor in pairs({ ["Apprentice Fabrics"] = 10, ["Journeyman Herbs"] = 10, ["Earthly Expert Herbs"] = 15, ["Expert Parts"] = 30, ["Artisan Ingots"] = 40 }) do
    assert(C.Favor("Waylaid Crate: " .. name) == favor, name)
end
for key in pairs(C.DATA) do assert(C.Favor("Waylaid Crate: " .. key), key) end
assert(not C.IsCrateItem(2770), "crate items off by default")
db.markCrateItems = true
assert(C.IsCrateItem(2770) and not C.IsCrateItem(1), "crate items")
-- without Auctionator
local auctionator = env.Auctionator
env.Auctionator = nil
assert(crate(false)[1]:find("^Merchant's Favor|5"), "the Favor needs no Auctionator")
assert(#draw(function(t) C.DecorateWrit(t, "Craftsman's Writ: Dark Leather Shoulders") end) == 0, "no writ price line")
env.Auctionator = auctionator
-- Mark Writ Items: only the writs in the bags
C.SetWritMarks("carried")
env.C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and 2 or 0 end,
    GetContainerItemInfo = function(_, slot) return slot == 1 and { hyperlink = "|Hitem:1|h[Craftsman's Writ: Dark Leather Shoulders]|h" } or nil end }
C.ForgetCarried()
assert(C.IsWritItem("Dark Leather Shoulders") and not C.IsWritItem("Blue Overalls"), "carried writs only")
C.SetWritMarks("all")
assert(C.IsWritItem("Blue Overalls"), "every writ item")
C.SetWritMarks("off")
assert(C.WritMarks() == "off" and not C.IsWritItem("Blue Overalls"), "marks off")
print("PASS: crate and writ options")

-- Show Item Marks, and which items follow Shift, through the tooltip itself
local post, held = nil, false
local tipLines
env.Enum = env.Enum or {}
env.Enum.TooltipDataType = { Item = 0 }
env.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) post = fn end }
env.IsShiftKeyDown = function() return held end
local gt = Helpers.newFrame()
rawset(gt, "AddLine", function(_, t) tipLines[#tipLines + 1] = t end)
rawset(gt, "AddDoubleLine", function(_, a, b) tipLines[#tipLines + 1] = a .. "|" .. b end)
rawset(gt, "NumLines", false); rawset(gt, "NineSlice", false)
env.GameTooltip = gt
C.started = nil
C.Start()
local function hover(id, shift) tipLines, held = {}, shift; post(gt, { id = id }); return #tipLines, gt.organonCrate end
db.waylaidCrates, db.craftsmansWrits, db.markCrateItems = false, false, true
assert(hover(2770, false) == 1, "marks always show by default")
db.itemMarks = "shift"
local n, follows = hover(2770, false)
assert(n == 0 and follows, "Hold Shift: nothing yet, but Shift redraws it")
assert(hover(2770, true) == 1, "Hold Shift: the mark")
n, follows = hover(1, true)
assert(n == 0 and not follows, "other items are left alone")
db.waylaidCrates, db.waylaidCratesAll, db.priceAge = true, false, true
n, follows = hover(248683, false)
assert(n == 2 and follows and hover(248683, true) == 3, "the age alone makes a crate follow Shift")
print("PASS: item marks and Shift")
