-- Organon: the Make Room Overlay. A bare row of action-bar style slots listing the cheapest junk stacks in the bags.
--   Ctrl + Left Click   delete the stack (grey items at once; a white or marked item needs a second
--                       Ctrl + Left Click on the same stack within a few seconds)
--   Middle Click        add it to Marked for Keepsake: never listed again
--   the marking keys    + click on an item in the bags, loot or a chat link: put it on the chosen list, again to take it off
-- The game takes DeleteCursorItem only inside a real click, so the delete runs in the stack's own click handler.
local _, ns = ...
local L = ns.L

local Window = {}
ns.JunkWindow = Window

local ARM_SECONDS = 4
local CELL = 42   -- an action bar button's size: what a slot is drawn at
local MAX_CELLS = 6
local PRICE_H = 14
local SLOT_BACK, SLOT_FRAME, SLOT_HOVER = "UI-HUD-ActionBar-IconFrame-Background", "UI-HUD-ActionBar-IconFrame", "UI-HUD-ActionBar-IconFrame-Mouseover"

local frame, cells, freeText = nil, {}, nil
local armed          -- { bag, slot, id, count, at } of the white stack waiting for its second click
local editing = false  -- Edit Mode is open: the window shows sample stacks so it can be moved
local refreshQueued = false

local function settings() return ns.db and ns.db.junk end
local function enabled() local s = settings() return s and s.enabled == true end

local COINS = {
    gold = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t",
    silver = "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t",
    copper = "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t",
}

-- 1g 20s 5c with Blizzard's coin icons; the two largest units only, so it fits under an icon
local function money(copper)
    if copper <= 0 then return "" end
    local g, s, c = math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. COINS.gold end
    if s > 0 then parts[#parts + 1] = s .. COINS.silver end
    if c > 0 and g == 0 then parts[#parts + 1] = c .. COINS.copper end
    return table.concat(parts, " ")
end

-- The cell's stack, the slot it came from, shown as an item button -------------------------------
local function cellTooltip(self)
    local e = self.entry
    if not e or e.sample then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetBagItem(e.bag, e.slot)
    GameTooltip:AddLine(" ")
    if e.auction then GameTooltip:AddLine(L["Valued at its Auctionator price"], 1, 0.82, 0) end
    local hint = e.confirm and L["Ctrl + Left Click twice to delete"] or L["Ctrl + Left Click to delete"]
    GameTooltip:AddLine(hint, 1, 0.3, 0.3)
    GameTooltip:AddLine(L["Middle Click to add to Marked for Keepsake"], 0.7, 0.7, 0.7)
    GameTooltip:Show()
end

local function isArmed(e)
    return armed and e and armed.bag == e.bag and armed.slot == e.slot and armed.id == e.id and armed.count == e.count
        and GetTime() - armed.at <= ARM_SECONDS
end

-- Double-click guard (as in EllesmereUI's window): when a refresh puts a different stack under a cell the
-- pointer is on while Ctrl is held, that cell refuses Ctrl + Left Click until the pointer enters it again or
-- Ctrl is let go, so the second click of a double click never deletes a stack the player has not seen.
local function sameStack(a, b)
    return a and b and a.id == b.id and a.bag == b.bag and a.slot == b.slot and a.count == b.count
end

local function paintCell(cell, previous)
    local e = cell.entry
    if not e then cell:Hide() return end
    if previous ~= nil and not sameStack(previous, e) and IsControlKeyDown() and cell:IsMouseOver() then cell.guard = true end
    cell.icon:SetTexture(e.icon)
    cell.count:SetText(e.count > 1 and e.count or "")
    cell.price:SetText(settings().showPrices ~= false and money(e.value) or "")
    cell.armed:SetShown(isArmed(e) and true or false)
    cell:Show()
end

-- Deleting ---------------------------------------------------------------------------------------
local function deleteStack(e)
    if InCombatLockdown() or GetCursorInfo() then return end
    if not ns.JunkRules.StillJunk(e) then return end
    C_Container.PickupContainerItem(e.bag, e.slot)
    local kind, id = GetCursorInfo()
    if kind == "item" and id == e.id then
        DeleteCursorItem()
        ns:Print(string.format(L["Deleted %s."], e.link or ""))
    elseif CursorHasItem() then
        ClearCursor()
    end
end

local function onCellClick(self, button)
    local e = self.entry
    if not e or e.sample then return end
    if button == "MiddleButton" then
        ns.JunkRules.Hide(e.id)
        Window.Refresh()
        return
    end
    if button ~= "LeftButton" or not IsControlKeyDown() then return end
    if self.guard then return end
    if e.confirm and not isArmed(e) then
        armed = { bag = e.bag, slot = e.slot, id = e.id, count = e.count, at = GetTime() }
        paintCell(self)
        if C_Timer and C_Timer.After then C_Timer.After(ARM_SECONDS + 0.1, function() Window.Refresh() end) end
        return
    end
    armed = nil
    deleteStack(e)
    Window.Refresh()
end

local function newCell()
    local cell = CreateFrame("Button", nil, frame)
    cell:SetSize(CELL, CELL)
    cell:RegisterForClicks("LeftButtonUp", "MiddleButtonUp")
    cell.icon = cell:CreateTexture(nil, "ARTWORK")
    cell.hover = cell:CreateTexture(nil, "OVERLAY", nil, 1)
    cell.armed = cell:CreateTexture(nil, "OVERLAY", nil, 2)
    cell.armed:SetColorTexture(1, 0.1, 0.1, 0.45)
    cell.armed:Hide()
    cell.hover:Hide()
    cell.icon:SetPoint("TOPLEFT", 2, -2)
    cell.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    cell.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    -- the action bar's own slot art; the classic button frame where the client lacks the atlas
    cell.back = cell:CreateTexture(nil, "BACKGROUND")
    cell.back:SetAllPoints()
    if ns.Atlas.Exists(SLOT_BACK) then cell.back:SetAtlas(SLOT_BACK) else cell.back:SetColorTexture(0, 0, 0, 0.5) end
    cell.frame = cell:CreateTexture(nil, "OVERLAY")
    cell.frame:SetAllPoints()
    if ns.Atlas.Exists(SLOT_FRAME) then
        cell.frame:SetAtlas(SLOT_FRAME)
    else
        cell.frame:SetTexture("Interface\\Buttons\\UI-Quickslot2")
        cell.frame:SetTexCoord(0.2, 0.8, 0.2, 0.8)
    end
    cell.hover:SetAllPoints()
    if ns.Atlas.Exists(SLOT_HOVER) then cell.hover:SetAtlas(SLOT_HOVER) else cell.hover:SetColorTexture(1, 1, 1, 0.2) end
    cell.armed:SetPoint("TOPLEFT", 2, -2)
    cell.armed:SetPoint("BOTTOMRIGHT", -2, 2)
    cell.count = cell:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    cell.count:SetPoint("BOTTOMRIGHT", -2, 2)
    cell.price = cell:CreateFontString(nil, "OVERLAY", ns.Fonts.Get("small"))
    cell.price:SetShadowOffset(1, -1)
    cell:SetScript("OnClick", onCellClick)
    cell:SetScript("OnEnter", function(self) self.guard = nil self.hover:Show() cellTooltip(self) end)
    cell:SetScript("OnLeave", function(self) self.hover:Hide() GameTooltip:Hide() end)
    return cell
end

-- The window -------------------------------------------------------------------------------------
-- Its place lives in Edit Mode (LibEditMode, embedded unmodified under Libs/): one spot per Edit Mode layout.
local DEFAULT = { point = "CENTER", x = 0, y = -180 }
local layoutName

local function applyPosition()
    frame:ClearAllPoints()
    local pos = layoutName and settings().layouts[layoutName]
    pos = pos or DEFAULT
    frame:SetPoint(pos.point, UIParent, pos.point, pos.x, pos.y)
end

local function onMoved(_, layout, point, x, y)
    settings().layouts[layout] = { point = point, x = x, y = y }
end

-- Edit Mode's rows: collapsible sections (Size, Text, Fading) in the frame's dialog.
-- A row sets its value in the saved variables and refreshes the window at once.
local function apply() Window.Refresh() end

function Window.EditSettings(lib)
    local T = lib.SettingType
    local open = {}
    local rows = {}
    local function section(key, title, items)
        for _, item in ipairs(items) do
            local own = item.hidden
            item.hidden = function(...)
                if not open[key] then return true end
                if type(own) == "function" then return own(...) end
                return own and true or false
            end
        end
        rows[#rows + 1] = { name = "|cffffd100" .. title .. "|r", kind = T.Expander, default = false,
            get = function() return open[key] or false end,
            set = function(_, value, fromReset) if fromReset then return end open[key] = value and true or nil end }
        for _, item in ipairs(items) do rows[#rows + 1] = item end
    end
    local function slider(name, key, default, min, max, step, desc)
        return { name = name, desc = desc, kind = T.Slider, default = default, minValue = min, maxValue = max, valueStep = step,
            get = function() local v = settings()[key] return v == nil and default or v end,
            set = function(_, value) settings()[key] = value; apply() end }
    end
    local function dropdown(name, key, default, list, desc)
        local values = {}
        for _, v in ipairs(list) do values[#values + 1] = { text = v.label, value = v.id } end
        return { name = name, desc = desc, kind = T.Dropdown, default = default, values = values,
            get = function() return settings()[key] or default end,
            set = function(_, value) settings()[key] = value; apply() end }
    end
    local function checkbox(name, key, default, desc)
        return { name = name, desc = desc, kind = T.Checkbox, default = default,
            get = function() local v = settings()[key] if v == nil then return default end return v end,
            set = function(_, value) settings()[key] = value; apply() end }
    end
    -- desc is the row's tooltip. The library does not wrap it, so a long one carries its own line breaks.
    -- grouping and order: Size (Growth first, then the sliders), Text, Fading
    -- (Visibility first); each section a collapsible title in the frame's dialog
    section("Size", L["Size"], {
        dropdown(L["Growth"], "growth", "right", Window.GROWTHS,
            L["The direction the stacks run in, starting from the cheapest."]),
        slider(L["Scale"], "scale", 100, 50, 200, 5,
            L["The size of the whole overlay, its text included."]),
        slider(L["Icon Size"], "iconSize", 80, 50, 200, 10,
            L["The size of each stack's icon,\nas a percentage of an action bar button."]),
        slider(L["Icon Padding"], "spacing", 4, 0, 24, 1,
            L["The space between one stack and the next."]),
        slider(L["Stacks Shown"], "itemCount", 4, 1, MAX_CELLS, 1,
            L["The most stacks the overlay lists at once, cheapest first."]),
    })
    section("Text", L["Text"], {
        checkbox(L["Show Prices"], "showPrices", true,
            L["Shows what each stack is worth beside its icon."]),
        checkbox(L["Show Free Bag Slots"], "showFreeSlots", true,
            L["Shows how many of your bag slots are free, above the overlay."]),
    })
    section("Fading", L["Fading"], {
        { name = L["Visibility"], kind = T.Dropdown, default = "low",
            desc = L["When the overlay shows while you carry junk:\n* Always\n* Bags Nearly Full: once few enough bag slots are free\n* Out of Combat: whenever you are not fighting\n* Mouseover: while your mouse is over it\nWhile you carry something on the Marked for Destroy list,\nit shows whichever you pick."],
            values = (function() local v = {} for _, o in ipairs(Window.VISIBILITIES) do v[#v + 1] = { text = o.label, value = o.id } end return v end)(),
            get = function() return Window.Visibility() end,
            set = function(_, value) settings().visibility = value; apply() end },
        (function()
            local row = slider(L["Free Slots at or Below"], "threshold", 4, 1, 30, 1,
                L["The overlay shows once you have\nthis many free bag slots or fewer."])
            row.hidden = function() return Window.Visibility() ~= "low" end   -- only for Bags Nearly Full
            return row
        end)(),
        slider(L["Faded Opacity"], "fadedOpacity", 0, 0, 100, 5,
            L["How visible the overlay stays once it has faded out,\nin percent. At 0 it is gone."]),
        slider(L["Fade In Seconds"], "showSpeed", 0.2, 0, 2, 0.1,
            L["How long the overlay takes to appear.\nAt 0 it appears at once."]),
        slider(L["Fade Out Seconds"], "hideSpeed", 0.4, 0, 2, 0.1,
            L["How long the overlay takes to fade out.\nAt 0 it goes at once."]),
        slider(L["Seconds Before Fading"], "fadeDelay", 0, 0, 5, 0.5,
            L["How long the overlay waits, once it is no longer needed,\nbefore it starts to fade out."]),
    })
    -- no Position section: Organon's positioning bar shows under the frame while it is selected
    return rows
end

local incButton

local function build()
    local ok, f = pcall(CreateFrame, "Frame", "OrganonJunkWindow", UIParent, "BackdropTemplate")
    frame = (ok and type(f) == "table") and f or CreateFrame("Frame", "OrganonJunkWindow", UIParent)
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    freeText = ns.Skin.CreateLabel(frame, "small", "")
    freeText:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 4)
    freeText:SetShadowOffset(1, -1)
    freeText:Hide()
    -- listed items cannot be destroyed without a click, so the overlay carries a button: one click, one stack
    local okb, btn = pcall(CreateFrame, "Button", nil, frame, "UIPanelButtonTemplate")
    if not (okb and type(btn) == "table") then btn = CreateFrame("Button", nil, frame) end
    incButton = btn
    incButton:SetSize(110, 22)
    incButton:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 2)
    if incButton.SetText then incButton:SetText(L["Incinerate"]) end
    incButton:SetScript("OnClick", function()
        if ns.Incinerator then ns.Incinerator.Sweep() end
        Window.Refresh()
    end)
    incButton:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Incinerate"])
        GameTooltip:AddLine(L["Destroys one stack from your Marked for Destroy list per click. The game allows only one delete per click."], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    incButton:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    incButton:Hide()
    applyPosition()
    frame.editModeName = L["Make Room Overlay"]
    frame:Hide()
    frame:SetScript("OnUpdate", function(_, elapsed) Window.FadeStep(elapsed) end)
    local lib = ns.LibEditMode
    if lib and lib.AddFrame then
        lib:AddFrame(frame, onMoved, DEFAULT, L["Make Room Overlay"])
        if lib.AddFrameSettings then lib:AddFrameSettings(frame, Window.EditSettings(lib)) end
        lib:RegisterCallback("layout", function(name)
            layoutName = name
            applyPosition()
        end)
        lib:RegisterCallback("enter", function() editing = true; Window.Refresh() end)
        lib:RegisterCallback("exit", function() editing = false; Window.Refresh() end)
    end
end

-- the stacks Edit Mode shows so the window has something to grab
local SAMPLE = {
    { icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01", count = 1, quality = 0, value = 12, id = 0, sample = true },
    { icon = "Interface\\Icons\\INV_Misc_Bone_ElfSkull_01", count = 3, quality = 0, value = 4500, id = 0, sample = true },
    { icon = "Interface\\Icons\\INV_Misc_Rune_01", count = 1, quality = 1, value = 12000, id = 0, sample = true },
}

-- Visibility: "always", "low" (bags nearly full), "ooc" (out of combat) or "mouseover"
Window.VISIBILITIES = {
    { id = "always", label = L["Always"] },
    { id = "low", label = L["Bags Nearly Full"] },
    { id = "ooc", label = L["Out of Combat"] },
    { id = "mouseover", label = L["Mouseover"] },
}

function Window.Visibility()
    local s = settings()
    for _, v in ipairs(Window.VISIBILITIES) do if s and v.id == s.visibility then return v.id end end
    return "low"
end

Window.GROWTHS = {
    { id = "right", label = L["Right"] }, { id = "left", label = L["Left"] },
    { id = "down", label = L["Down"] }, { id = "up", label = L["Up"] },
}

local function growth()
    local g = settings().growth
    for _, v in ipairs(Window.GROWTHS) do if v.id == g then return g end end
    return "right"
end

-- is the window wanted right now (it fades out when it is not)?
local function wanted(list)
    local s = settings()
    if not enabled() then return false end
    if editing then return true end
    if ns.Incinerator and ns.Incinerator.Pending() > 0 then return true end   -- listed items wait for the button
    if #list == 0 then return false end
    local rule = Window.Visibility()
    if rule == "low" then return ns.JunkRules.FreeSlots() <= (s.threshold or 4) end
    if rule == "ooc" then return not InCombatLockdown() end
    if rule == "mouseover" then return frame ~= nil and frame:IsMouseOver() == true end
    return true
end

-- Layout: the box is as big as the Stacks Shown, so Edit Mode's frame stays put while stacks come and go; the
-- stacks start at the edge the window grows from.
local function layout(limit)
    local s = settings()
    local size = CELL * math.max(50, math.min(200, s.iconSize or 80)) / 100
    local gap = math.max(0, math.min(24, s.spacing or 4))
    local k = size / CELL
    local dir = growth()
    local horizontal = dir == "right" or dir == "left"
    local along = limit * size + (limit - 1) * gap
    local boxW, boxH
    if horizontal then boxW, boxH = along, size + PRICE_H else boxW, boxH = size + 62, along end
    -- the frame's own scale is the window's; the stacks inside are scaled to their size
    frame:SetSize(boxW, boxH)
    for i = 1, #cells do
        local cell = cells[i]
        if i <= limit then
            local x, y
            local offset = (i - 1) * (size + gap)
            if dir == "right" then x, y = offset, 0
            elseif dir == "left" then x, y = boxW - size - offset, 0
            elseif dir == "down" then x, y = 0, offset
            else x, y = 0, boxH - size - offset end
            cell:SetScale(k)
            cell:ClearAllPoints()
            cell:SetPoint("TOPLEFT", frame, "TOPLEFT", x / k, -y / k)
            cell.price:ClearAllPoints()
            if horizontal then cell.price:SetPoint("TOP", cell, "BOTTOM", 0, -2)
            else cell.price:SetPoint("LEFT", cell, "RIGHT", 4, 0) end
        end
    end
    local scale = math.max(50, math.min(200, s.scale or 100)) / 100
    frame:SetScale(scale)
end

-- Fading: the window moves toward its target opacity, in Fade In Seconds up and Fade Out Seconds down, and
-- lets the mouse through while it is faded out.
local alphaNow, target, waited = 0, 0, 0

local function fadedAlpha()
    return math.max(0, math.min(100, settings().fadedOpacity or 0)) / 100
end

local function setAlpha(value)
    alphaNow = value
    frame:SetAlpha(value)
    local on = value > 0.05
    if frame.organonMouse ~= on then
        frame.organonMouse = on
        for _, cell in ipairs(cells) do cell:EnableMouse(on) end
    end
end

local function fadeStep(elapsed)
    if not (frame and frame:IsShown()) then return end
    local s = settings()
    if Window.Visibility() == "mouseover" and not editing then
        local over = frame:IsMouseOver() == true
        if over ~= (target == 1) then Window.Refresh() end
    end
    if target < alphaNow then
        waited = waited + elapsed
        if waited < (s.fadeDelay or 0) then return end
    else
        waited = 0
    end
    if alphaNow == target then
        if target <= fadedAlpha() and fadedAlpha() <= 0.001 and frame.organonDone ~= true and Window.Visibility() ~= "mouseover" and not editing then
            frame.organonDone = true
            frame:Hide()
        end
        return
    end
    local speed = target > alphaNow and (s.showSpeed or 0.2) or (s.hideSpeed or 0.4)
    local step = speed > 0 and (elapsed / speed * (1 - fadedAlpha())) or 1
    if target > alphaNow then setAlpha(math.min(target, alphaNow + step))
    else setAlpha(math.max(target, alphaNow - step)) end
end

Window.FadeStep = fadeStep
function Window.IncinerateButton() return incButton end
function Window.GetFrame() return frame end
function Window.Cells() return cells end
function Window.FreeText() return freeText end

function Window.Refresh()
    refreshQueued = false
    if not frame then return end
    local s = settings()
    local limit = math.max(1, math.min(MAX_CELLS, s and s.itemCount or 4))
    local list = enabled() and ns.JunkRules.Cheapest(limit) or {}
    if editing and enabled() and #list == 0 then list = SAMPLE end
    local pending = ns.Incinerator and ns.Incinerator.Pending() or 0
    if not enabled() or (#list == 0 and pending == 0 and not editing) then
        armed = nil
        if incButton then incButton:Hide() end
        frame:Hide()
        return
    end
    for i = 1, limit do
        cells[i] = cells[i] or newCell()
        local previous = cells[i].entry
        cells[i].entry = list[i]
        paintCell(cells[i], previous)
    end
    for i = limit + 1, #cells do cells[i].entry = nil cells[i]:Hide() end
    layout(limit)
    if s.showFreeSlots then
        local free, total = ns.JunkRules.FreeSlots()
        freeText:SetText(string.format(L["Bag slots %d/%d"], free, total))
    end
    freeText:SetShown(s.showFreeSlots == true)
    if incButton then
        incButton:SetText(string.format(L["Incinerate (%d)"], pending))
        incButton:SetWidth(math.max(90, (incButton:GetFontString() and tonumber(incButton:GetFontString():GetStringWidth()) or 0) + 24))
        incButton:SetShown(pending > 0)
    end
    local show = wanted(list)
    target = show and 1 or fadedAlpha()
    if show and not frame:IsShown() then setAlpha(0) end
    frame.organonDone = nil
    frame:Show()
    -- a window that is not wanted and not faded to anything has nothing to wait for
    if not show and fadedAlpha() <= 0.001 and (s.hideSpeed or 0.4) <= 0 then
        setAlpha(0)
        if Window.Visibility() ~= "mouseover" then frame:Hide() end
    end
    if show and (s.showSpeed or 0.2) <= 0 then setAlpha(1) end
end

-- Bag events come in bursts; one refresh after them.
local function queue()
    if refreshQueued or not enabled() then return end
    refreshQueued = true
    -- through a function of our own: once another addon has hooked Window.Refresh it is no longer a Lua function,
    -- and the game's C_Timer.After refuses it
    if C_Timer and C_Timer.After then C_Timer.After(0.2, function() Window.Refresh() end) else Window.Refresh() end
end

function Window.ResetPosition()
    local s = settings()
    if not s then return end
    wipe(s.layouts)
    if frame then applyPosition() end
end

-- Marking: a modifier click (its own keys for each list) --------------------------------------------------
-- the key combinations the player can pick: ctrl, alt, shift held (exactly these, no others)
Window.MARK_KEYS = {
    { id = "ctrl-alt", label = L["Ctrl + Alt + Click"], ctrl = true, alt = true, shift = false },
    { id = "ctrl-shift", label = L["Ctrl + Shift + Click"], ctrl = true, alt = false, shift = true },
    { id = "alt-shift", label = L["Alt + Shift + Click"], ctrl = false, alt = true, shift = true },
    { id = "ctrl-alt-shift", label = L["Ctrl + Alt + Shift + Click"], ctrl = true, alt = true, shift = true },
}

-- the keys picked for one list, or nil when it has none
function Window.MarkKey(view)
    local s = settings()
    local id = s and s.keys[view]
    for _, key in ipairs(Window.MARK_KEYS) do if key.id == id then return key end end
    return nil
end

local function markKeyDown(key)
    return (IsControlKeyDown() and true or false) == key.ctrl
        and (IsAltKeyDown() and true or false) == key.alt
        and (IsShiftKeyDown() and true or false) == key.shift
end

local function onModifiedClick(link)
    if not settings() or type(link) ~= "string" then return end
    for _, view in ipairs(ns.JunkLists.VIEWS) do
        local key = Window.MarkKey(view.id)
        if key and markKeyDown(key) then
            local id = C_Item.GetItemInfoInstant and C_Item.GetItemInfoInstant(link)
            if not id then return end
            ns.JunkLists.Click(view.id, id, link)
            Window.Refresh()
            return
        end
    end
end

function Window.Start()
    ns:RegisterEvent("BAG_UPDATE_DELAYED", queue)
    ns:RegisterEvent("GET_ITEM_INFO_RECEIVED", queue)
    ns:RegisterEvent("EQUIPMENT_SETS_CHANGED", queue)
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", queue)
    ns:RegisterEvent("PLAYER_REGEN_DISABLED", queue)
    ns:RegisterEvent("MODIFIER_STATE_CHANGED", function()
        if IsControlKeyDown() then return end
        for _, cell in ipairs(cells) do cell.guard = nil end
    end)
    if hooksecurefunc and _G.HandleModifiedItemClick then hooksecurefunc("HandleModifiedItemClick", onModifiedClick) end
    build()
    Window.Refresh()
end
