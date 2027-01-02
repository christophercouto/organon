-- Craftsman's Writs: the Writ Profit or Loss, its breakdown with Shift, and the writ's rank by required level.
local Helpers = dofile("tools/tests/helpers.lua")
local env, ns = Helpers.load("Organon")
Helpers.fire(env, "ADDON_LOADED", "Organon")
local W, Money = ns.Writs, ns.WaylaidCrates.Money
local levels = { [1] = 10, [2] = 20, [3] = 35 }
local prices = {}
env.C_Item = { GetItemInfo = function(id) if levels[id] then return "writ", nil, 1, 1, levels[id] end end }
env.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id) return prices[id] end } } }
local function draw(item, shift, id)
    local out = {}
    local ok = W.Decorate({ AddDoubleLine = function(_, a, b) out[#out + 1] = a .. "|" .. b end }, "Craftsman's Writ: " .. item, shift, id)
    return out, ok
end
local count = 0
for _ in pairs(ns.WritItemIDs) do count = count + 1 end
assert(count == 150, "every writ")
assert(not select(2, draw("Soul Pouch", false, 3)), "off by default")
ns.db.tooltips.writGain = true
assert(W.Pouch(1) == 6700 and W.Pouch(2) == 19600 and W.Pouch(3) == 44200 and W.Pouch(4) == nil, "pouch by rank")

local soul = ns.WritItemIDs["Soul Pouch"][1]
prices[soul] = 30000
local out = draw("Soul Pouch", false, 3)
assert(#out == 1 and out[1] == "Writ Profit|" .. Money(14200), "gain: " .. out[1])
out = draw("Soul Pouch", true, 3)
assert(#out == 3 and out[2] == "Coin Pouch, average|" .. Money(44200) and out[3] == "1 x Soul Pouch|-" .. Money(30000), "breakdown")
prices[soul] = 50000
assert(draw("Soul Pouch", false, 3)[1] == "Writ Loss|" .. Money(5800), "loss")
prices[soul] = nil
out = draw("Soul Pouch", true, 3)
assert(out[1] == "Writ Profit|no price" and out[3] == "1 x Soul Pouch|no price", "no price, no guess")
prices[ns.WritItemIDs["Crafted Solid Shot"][1]] = 3
assert(draw("Crafted Solid Shot", true, 1)[3] == "200 x Crafted Solid Shot|-" .. Money(600), "price of the full count")
assert(#draw("Soul Pouch", false, 4) == 0, "nothing until the game knows the writ")
assert(not W.Item("Waylaid Crate: Apprentice Ore"), "not a writ")
env.Auctionator = nil
assert(#draw("Soul Pouch", true, 3) == 0, "nothing without Auctionator")
ns.SettingsWindow.Show("Tooltips")
Helpers.hoverAll(ns.SettingsWindow.GetFrame())
assert(table.concat(Helpers.texts(ns.SettingsWindow.GetFrame()), "\n"):find("Coin Pouch, average", 1, true), "preview")
print("PASS: writ profit or loss")

-- through the tooltip itself, Shift redraws it
env.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() return 100 end } } }
env.C_Item.GetItemNameByID = function(id) return id == 1 and "Craftsman's Writ: Dark Leather Shoulders" or nil end
local post, lines
env.Enum = env.Enum or {}
env.Enum.TooltipDataType = { Item = 0 }
env.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) post = fn end }
local held = false
env.IsShiftKeyDown = function() return held end
local tip = Helpers.newFrame()
rawset(tip, "AddDoubleLine", function() lines = lines + 1 end)
rawset(tip, "NumLines", false); rawset(tip, "NineSlice", false)
env.GameTooltip = tip
ns.WaylaidCrates.started = nil
ns.WaylaidCrates.Start()
lines = 0; post(tip, { id = 1 })
assert(lines == 1 and tip.organonCrate, "one line, and Shift matters")
held, lines = true, 0; post(tip, { id = 1 })
assert(lines == 3, "breakdown with Shift")
print("PASS: writ tooltip and Shift")

-- another language: the writ is read, and its item found by the name the game gives it
local other, pt = Helpers.load("Organon", { locale = "ptBR" })
other.C_Item = { GetItemNameByID = function(id) return id == 4252 and "Omoplatas de Couro Escuro" or nil end }
local item = pt.Writs.Item("Escritura do Artífice: Omoplatas de Couro Escuro")
assert(item == "Omoplatas de Couro Escuro" and pt.Writs.Resolve(item) == 4252, "Portuguese writ")
assert(pt.Writs.Item("Libranza del artesano: Sobrehombros de cuero oscuro") == "Sobrehombros de cuero oscuro", "Spanish writ")
-- once every writ has its name, an item that is none of them costs nothing more
do
    local game, own = Helpers.load("Organon", { locale = "ptBR" })
    local asked = 0
    game.C_Item = { GetItemNameByID = function(id) asked = asked + 1 return "Item " .. id end }
    assert(not own.Writs.Resolve("Nada") and asked == 150, "the first miss asks for every writ's name")
    asked = 0
    assert(not own.Writs.Resolve("Nada") and not own.Writs.Resolve("Outra") and asked == 0, "later misses ask nothing")
end
print("PASS: writs in other languages")
