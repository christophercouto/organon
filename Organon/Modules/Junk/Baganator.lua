-- Organon: works with Baganator when it is there, and only when "Share Junk Items with Baganator" is on.
--   reading: an item the player dragged into Baganator's Junk category counts as Marked for Vendor
--   telling: "Organon" is offered in Baganator's own junk choice (its public API), so its Junk category can follow
--            our list: grey items and Marked for Vendor, never Marked for Keepsake
-- Baganator's saved data is only read, never written. Without Baganator nothing here does anything.
local _, ns = ...

local Bag = {}
ns.JunkBaganator = Bag

local POOR = (Enum and Enum.ItemQuality and Enum.ItemQuality.Poor) or 0
local registered = false

local function enabled() return ns.db ~= nil and ns.db.junk ~= nil and ns.db.junk.baganator == true end

local function api()
    local b = _G.Baganator
    return type(b) == "table" and type(b.API) == "table" and b.API or nil
end

function Bag.Available() return api() ~= nil end

-- Baganator files a dragged item in the current profile, under its default Junk category, as "i:<itemID>"
local function junkItems()
    if not enabled() or not api() then return nil end
    local config = _G.BAGANATOR_CONFIG
    local profiles = type(config) == "table" and config.Profiles
    local profile = type(profiles) == "table" and profiles[_G.BAGANATOR_CURRENT_PROFILE or "DEFAULT"]
    local mods = type(profile) == "table" and profile.category_modifications
    local junk = type(mods) == "table" and mods.default_junk
    local items = type(junk) == "table" and junk.addedItems
    return type(items) == "table" and items or nil
end

function Bag.Has(id)
    local items = junkItems()
    return items ~= nil and items["i:" .. tostring(id)] == true
end

-- the item IDs in Baganator's Junk category (pets are left out)
function Bag.Ids()
    local out = {}
    for key, on in pairs(junkItems() or {}) do
        local id = on == true and tonumber(tostring(key):match("^i:(%d+)$"))
        if id then out[#out + 1] = id end
    end
    return out
end

-- what Baganator is told when the player picks "Organon" as its junk choice
function Bag.IsJunk(bag, slot, id)
    local mark = enabled() and ns.JunkRules.GetMark(id)
    if mark == "keep" then return false end
    if mark == "junk" then return true end
    local info = C_Container.GetContainerItemInfo(bag, slot)
    return info ~= nil and info.quality == POOR
end

function Bag.Register()
    local a = api()
    if registered or not enabled() or not a or not a.RegisterJunkPlugin then return end
    registered = true
    a.RegisterJunkPlugin("Organon", "organon", Bag.IsJunk)
end

-- a list changed: Baganator redraws what it shows as junk
function Bag.Changed()
    local a = api()
    if registered and a.RequestItemButtonsRefresh then a.RequestItemButtonsRefresh() end
end

function Bag.SetEnabled(value)
    ns.db.junk.baganator = value == true
    Bag.Register()
    Bag.Changed()
    if ns.JunkWindow then ns.JunkWindow.Refresh() end
end

Bag.Start = Bag.Register
