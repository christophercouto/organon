-- Organon: the Writ Profit (or Writ Loss) of a Craftsman's Writ, the item that starts its quest: what its Coin Pouch pays on
-- average, less what the item it asks for costs at Auction. With Shift, how that number came about. Off until turned on.
-- The tooltip hook in Crates.lua calls this.
local _, ns = ...
local L = ns.L

local Writs = {}
ns.Writs = Writs

-- A Coin Pouch's average, in copper, by the level the writ requires. Blizzard gives only the most one can hold (1g, 2g 50s
-- and 6g since 8 Dec 2026). The averages are players' estimates: the addon Craftsman Forever's, from about 100 pouches.
local POUCHES = {
    { level = 35, average = 44200 },    -- Artisan
    { level = 20, average = 19600 },    -- Expert
    { level = 10, average = 6700 },     -- Journeyman
}

function Writs.IsEnabled()
    return ns.db and ns.db.tooltips and ns.db.tooltips.writGain == true
end

-- how a writ's name starts, in English, Portuguese and Spanish
local NAMES = { "^%s*[Cc]raftsman'?s Writ:%s*(.-)%s*$", "^%s*Escritura do Artífice:%s*(.-)%s*$",
                "^%s*Libranza del artesano:%s*(.-)%s*$" }

-- the name of the item a writ asks for, or nil when it is not a writ
function Writs.Item(name)
    if type(name) ~= "string" then return nil end
    for _, pattern in ipairs(NAMES) do
        local item = name:match(pattern)
        if item and item ~= "" then return item end
    end
end

-- The writ list is in English. In another language the game is asked what it calls each of those items; it answers
-- once it has loaded them, so the ones it does not know yet are asked for.
local localNames        -- [name in the game's language] = the writ list's entry
local unnamed           -- the entries the game has not named yet; once there are none, a miss costs nothing
local function localEntry(item)
    if GetLocale() == "enUS" or GetLocale() == "enGB" then return nil end
    if not (C_Item and C_Item.GetItemNameByID) then return nil end
    if not unnamed then
        localNames, unnamed = {}, {}
        for _, entry in pairs(ns.WritItemIDs) do unnamed[#unnamed + 1] = entry end
    end
    if localNames[item] then return localNames[item] end
    for i = #unnamed, 1, -1 do
        local entry = unnamed[i]
        local name = C_Item.GetItemNameByID(entry[1])
        if name then
            localNames[name] = entry
            table.remove(unnamed, i)
        elseif C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(entry[1])
        end
    end
    return localNames[item]
end

-- item ID and how many the writ asks for
function Writs.Resolve(item)
    local listed = ns.WritItemIDs[item] or localEntry(item)
    if listed then return listed[1], listed[2] end
    local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local id = instant and instant(item)
    if type(id) == "number" then return id, 1 end
end

-- a pouch's average for the writ with this item ID, or nil while the game has not loaded the writ
function Writs.Pouch(writID)
    local info = C_Item and C_Item.GetItemInfo or GetItemInfo
    if not (writID and info) then return nil end
    local level = select(5, info(writID))
    if type(level) ~= "number" then return nil end
    for _, pouch in ipairs(POUCHES) do
        if level >= pouch.level then return pouch.average end
    end
end

-- Adds the lines; returns true when it did.
function Writs.Decorate(tooltip, name, shift, writID)
    local item = Writs.IsEnabled() and Writs.Item(name)
    if not item or not ns.WaylaidCrates.HasAuctionator() then return false end
    local pouch = Writs.Pouch(writID)
    if not pouch then return false end
    local Money = ns.WaylaidCrates.Money
    local id, count = Writs.Resolve(item)
    local price = id and ns.WaylaidCrates.AuctionPrice(id)
    local cost = price and price * count
    if not cost then
        tooltip:AddDoubleLine(L["Writ Profit"], L["no price"], 1, 0.82, 0, 1, 1, 1)
    elseif cost > pouch then
        tooltip:AddDoubleLine(L["Writ Loss"], Money(cost - pouch), 1, 0.82, 0, 1, 0.25, 0.25)
    else
        tooltip:AddDoubleLine(L["Writ Profit"], Money(pouch - cost), 1, 0.82, 0, 0.1, 1, 0.1)
    end
    if shift then
        tooltip:AddDoubleLine(L["Coin Pouch, average"], Money(pouch), 1, 1, 1, 1, 1, 1)
        tooltip:AddDoubleLine((count or 1) .. " x " .. item, cost and "-" .. Money(cost) or L["no price"], 1, 1, 1, 1, 1, 1)
    end
    return true
end

-- have the items' names ready before the first writ is pointed at
function Writs.Prepare()
    if Writs.IsEnabled() then localEntry("") end
end
