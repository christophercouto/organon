-- Organon: what destroys items for the Make Room Overlay.
--   Marked for Destroy   the Incinerate button on the overlay (Window.lua) destroys one listed stack per click
--   Make Room            with the bags full, a click in the loot window first destroys the cheapest junk
-- The game lets an addon destroy an item only inside a real click (an event or a timer is not one), one per click.
-- Nothing of Blizzard's is replaced: frames are only hooked after the fact.
local _, ns = ...
local L = ns.L

local Inc = {}
ns.Incinerator = Inc

local blocked = false

local function cfg() return ns.db and ns.db.junk and ns.db.junk.incinerator end

-- The list --------------------------------------------------------------------------------------
local function itemName(id)
    local name = C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(id)
    return name or ("item:" .. id)
end

function Inc.Has(id)
    local c = cfg()
    return c ~= nil and c.list[id] == true
end

function Inc.Add(id)
    local c = cfg()
    if not c or type(id) ~= "number" then return end
    c.list[id] = true
end

function Inc.Remove(id)
    local c = cfg()
    if c then c.list[id] = nil end
end

local function cursorItem()
    local kind, id = GetCursorInfo()
    if kind == "item" then return id end
end

-- asked before an item goes on the list (Lists.lua shows it)
function Inc.RegisterPopups()
    if not _G.StaticPopupDialogs then return end
    StaticPopupDialogs["ORGANON_INCINERATE_AUTO"] = {
        text = L["Add %s to the Marked for Destroy list?\nEach click on the Incinerate button of the Make Room Overlay destroys one stack from this list, without asking again. You can take the item off the list on the Bags & Looting page."],
        button1 = L["Add to list"],
        button2 = CANCEL or "Cancel",
        OnAccept = function(_, data) Inc.Add(data.id) end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
    -- asked before the overlay switches off another addon's junk deleting (Inc.SetOverlay)
    StaticPopupDialogs["ORGANON_TAKE_OVER"] = {
        text = L["Turn on the Make Room Overlay?\nThis switches off the junk deleting of another addon, so only one of them does it:\n\n%s\n\nNothing else in that addon changes. It is switched back on when you turn the overlay off."],
        button1 = L["Turn On"],
        button2 = CANCEL or "Cancel",
        OnAccept = function(_, data) Inc.TakeOver(true); data.done() end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
end

-- Marked for Destroy ---------------------------------------------------------------------------------
local function bagRange()
    local last = (NUM_BAG_SLOTS or 4)
    if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag then last = math.max(last, Enum.BagIndex.ReagentBag) end
    return 0, last
end

-- how many listed stacks are in the bags
function Inc.Pending()
    local c = cfg()
    if not c or not next(c.list) then return 0 end
    local n = 0
    local first, last = bagRange()
    for bag = first, last do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and c.list[info.itemID] and ns.JunkRules.GetMark(info.itemID) ~= "keep" then n = n + 1 end
        end
    end
    return n
end

-- destroys one listed stack; if the game refuses, the stack goes back
function Inc.Sweep()
    local c = cfg()
    if not c or not next(c.list) then return end
    if InCombatLockdown() or GetCursorInfo() then return end
    local first, last = bagRange()
    for bag = first, last do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and not info.isLocked and c.list[info.itemID] and ns.JunkRules.GetMark(info.itemID) ~= "keep" then
                C_Container.PickupContainerItem(bag, slot)
                local id = cursorItem()
                if id == info.itemID then DeleteCursorItem() end
                if GetCursorInfo() then
                    ClearCursor()
                    if not blocked then
                        blocked = true
                        ns:Print(L["The game did not allow that item to be destroyed. Click Incinerate to try again."])
                    end
                    return
                end
                blocked = false
                ns:Print(string.format(L["Incinerated %s (Marked for Destroy list)."], info.hyperlink or itemName(info.itemID)))
                local left = Inc.Pending()
                if left > 0 then ns:Print(string.format(L["%d more stacks on the Marked for Destroy list. Click again for the next one."], left)) end
                return
            end
        end
    end
end

-- Make room when full -------------------------------------------------------------------------------
-- With the bags full, clicking an item in the loot window first destroys the cheapest marked or grey junk, only if it is
-- worth less than the loot, so the click loots into the freed slot. It runs in the loot button's PreClick.
function Inc.MakeRoomOn()
    local s = ns.db and ns.db.junk
    return s ~= nil and s.enabled == true and s.destroyForLoot == true
end

-- Two addons deleting junk at once would get in each other's way. When another one's is on, turning the overlay on asks
-- first: yes switches the other off, no leaves everything as it was. Turning the overlay off again switches back on
-- what this switched off, and nothing else.
local function euiJunk()
    local eui = _G.EllesmereUI
    local api = type(eui) == "table" and eui._JunkItems
    if type(api) == "table" and type(api.Cfg) == "function" and type(api.Apply) == "function" then return api end
end

-- id, its name in the question, is it on, is it installed, switch it (true/false)
Inc.RIVALS = {
    { id = "polestar", name = L["Polestar: Bag space"],
      on = function() local P = _G.Polestar; return type(P) == "table" and P.Get and P.Get("qol.bagSpace") and true or false end,
      available = function() local P = _G.Polestar; return type(P) == "table" and type(P.Get) == "function" and type(P.Set) == "function" end,
      set = function(v) local P = _G.Polestar; if type(P) == "table" and P.Set then P.Set("qol.bagSpace", v) end end },
    { id = "eui", name = L["EllesmereUI: Junk Items window"],
      on = function() local api = euiJunk(); return api and api.Cfg().enabled == true or false end,
      available = function() return euiJunk() ~= nil end,
      set = function(v) local api = euiJunk(); if api then api.Cfg().enabled = v; api.Apply() end end },
}

-- turns the overlay on or off. done runs once it has: at once, or after the player says yes
function Inc.SetOverlay(value, done)
    local function finish()
        ns.db.junk.enabled = value and true or false
        ns.JunkWindow.Refresh()
        if done then done() end
    end
    if value then
        local names = {}
        for _, r in ipairs(Inc.RIVALS) do
            if r.available() and r.on() then names[#names + 1] = r.name end
        end
        if #names > 0 then
            StaticPopup_Show("ORGANON_TAKE_OVER", table.concat(names, "\n"), nil, { done = finish })
            return
        end
    else
        Inc.TakeOver(false)
    end
    finish()
end

function Inc.TakeOver(value)
    local c = cfg()
    if not c then return end
    c.took = c.took or {}
    for _, r in ipairs(Inc.RIVALS) do
        if r.available() then
            if value then
                if r.on() then r.set(false); c.took[r.id] = true end
            elseif c.took[r.id] then
                r.set(true); c.took[r.id] = nil
            end
        end
    end
    if not value and not next(c.took) then c.took = nil end
end

local function hasRoomFor(itemID)
    local first, last = bagRange()
    for bag = first, last do
        local free, family = C_Container.GetContainerNumFreeSlots(bag)
        if free and free > 0 and (not family or family == 0) then return true end
    end
    local maxStack = itemID and C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(itemID) or 1
    if (maxStack or 1) > 1 then
        for bag = first, last do
            for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info and info.itemID == itemID and (info.stackCount or 1) < maxStack then return true end
            end
        end
    end
    return false
end

local lastRoom = { slot = nil, link = nil, time = 0 }

function Inc.MakeRoom(index)
    if not Inc.MakeRoomOn() then return end
    if InCombatLockdown() or GetCursorInfo() or (IsModifiedClick and IsModifiedClick()) then return end
    if not index or not GetLootSlotType or GetLootSlotType(index) ~= Enum.LootSlotType.Item then return end
    local link = GetLootSlotLink(index)
    local now = GetTime and GetTime() or 0
    if lastRoom.slot == index and lastRoom.link == link and now - lastRoom.time < 1.5 then return end
    local itemID = link and C_Item.GetItemInfoInstant(link)
    if not itemID or hasRoomFor(itemID) then return end
    -- one stack: the cheapest grey or white junk, only if it is worth less than the loot. A green is never destroyed
    -- here, and the Marked for Destroy list is a different job (items you never want to carry).
    local cheapest
    for _, r in ipairs(ns.JunkRules.Cheapest(200)) do
        if (r.quality or 0) <= 1 then cheapest = r break end
    end
    if not cheapest then return end
    local _, _, quantity = GetLootSlotInfo(index)
    local sell = select(11, C_Item.GetItemInfo(itemID))
    if type(sell) ~= "number" or cheapest.value >= sell * (tonumber(quantity) or 1) then return end
    local bag, slot, name = cheapest.bag, cheapest.slot, cheapest.link
    C_Container.PickupContainerItem(bag, slot)
    local id = cursorItem()
    if id then DeleteCursorItem() end
    if GetCursorInfo() then ClearCursor() return end
    lastRoom.slot, lastRoom.link, lastRoom.time = index, link, now
    ns:Print(string.format(L["Deleted %s to make room."], name or ""))
end

local roomHooked = setmetatable({}, { __mode = "k" })
local function roomClick(button)
    local element = button:GetParent()
    Inc.MakeRoom(element and element.GetSlotIndex and element:GetSlotIndex())
end
local function roomAcquired(a, b)
    local frame = (type(b) == "table" and b.Item) and b or a
    local item = type(frame) == "table" and frame.Item
    if not item or roomHooked[item] then return end
    roomHooked[item] = true
    item:HookScript("PreClick", roomClick)
end

function Inc.Start()
    Inc.RegisterPopups()
    local box = _G.LootFrame and _G.LootFrame.ScrollBox
    if box and ScrollUtil and ScrollUtil.AddAcquiredFrameCallback then
        ScrollUtil.AddAcquiredFrameCallback(box, roomAcquired, Inc, true)
    end
end
