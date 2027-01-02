-- Share Junk Items with Baganator, and the question before a list is cleared.
local Helpers = dofile("tools/tests/helpers.lua")
local env, ns = Helpers.load("Organon")
env.OrganonDB = nil
ns.Database:Initialize()
env.Enum = { BagIndex = {} }
local items = { [1] = { itemID = 7, quality = 0 }, [2] = { itemID = 8, quality = 1 } }
env.C_Container = { GetContainerItemInfo = function(_, slot) return items[slot] end }
local popups = {}
env.StaticPopupDialogs = {}
env.StaticPopup_Show = function(which, text, _, data) popups[#popups + 1] = { which = which, text = text, data = data } end

local Bag, Rules, Lists = ns.JunkBaganator, ns.JunkRules, ns.JunkLists

-- without Baganator: off by default, and nothing changes even when on
assert(ns.db.junk.baganator == false and not Bag.Available(), "off, and no Baganator")
Bag.SetEnabled(true)
assert(not Bag.Has(8) and Rules.GetMark(8) == nil, "nothing to read")
Bag.SetEnabled(false)

local plugin, refreshed = nil, 0
env.Baganator = { API = {
    RegisterJunkPlugin = function(_, id, fn) assert(id == "organon"); plugin = fn end,
    RequestItemButtonsRefresh = function() refreshed = refreshed + 1 end,
} }
env.BAGANATOR_CURRENT_PROFILE = "Mine"
env.BAGANATOR_CONFIG = { Profiles = { Mine = { category_modifications = {
    default_junk = { addedItems = { ["i:8"] = true } } } } } }

Bag.Register()
assert(plugin == nil and Rules.GetMark(8) == nil, "off: Baganator is neither read nor told")
Bag.SetEnabled(true)
assert(plugin and Rules.GetMark(8) == "junk" and Rules.GetMark(7) == nil, "its Junk category counts as Marked for Vendor")
assert(Lists.Ids("junk")[1] == 8 and ns.db.junk.marks[8] == nil, "shown on our list, not copied into it")
assert(Lists.FromBaganator("junk", 8) and Lists.Removable("junk") == 0, "only Baganator takes it off")
Rules.SetMark(8, "junk")
assert(#Lists.Ids("junk") == 1 and not Lists.FromBaganator("junk", 8), "on both: listed once, and ours to remove")
Rules.SetMark(8, nil)
assert(plugin(0, 1, 7) and plugin(0, 2, 8), "told: grey items and junk")
Rules.SetMark(8, "keep")
assert(Rules.GetMark(8) == "keep" and not plugin(0, 2, 8), "Keepsake wins over Baganator")
Rules.SetMark(7, "keep")
assert(not plugin(0, 1, 7), "a grey Keepsake is not junk")
assert(refreshed > 0, "Baganator redraws when a list changes")
Rules.SetMark(8, nil); Rules.SetMark(7, nil)
Bag.SetEnabled(false)
assert(plugin(0, 1, 7) and not plugin(0, 2, 8), "off again: grey only, as Baganator comes")

-- Clear List asks first
local done = 0
Lists.AskClear("keep", function() done = done + 1 end)
assert(#popups == 0, "an empty list asks nothing")
Rules.SetMark(42, "keep")
Lists.AskClear("keep", function() done = done + 1 end)
assert(popups[1].which == "ORGANON_CLEAR_LIST" and Lists.Has("keep", 42), "asked, nothing removed yet")
env.StaticPopupDialogs.ORGANON_CLEAR_LIST.OnAccept(nil, popups[1].data)
assert(not Lists.Has("keep", 42) and done == 1, "yes clears it")
print("PASS: baganator")
