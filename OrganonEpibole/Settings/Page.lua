-- Epibole: the list of bindings, set out like the game's own Key Bindings: header bars that fold, and on each row two
-- buttons for its keys. OrganonPage.lua and Window.lua put it under the switch.
--   Click a key's button, then press a key or click it with a mouse button: bound. Escape leaves it as it was, a right-click
--   clears it. A right-click on the binding's name has more.
local _, ns = ...
local L = ns.L
local Bindings, Casting, Kit = ns.Bindings, ns.Casting, ns.Kit

local Page = {}
ns.Page = Page

local ROW_H, ICON, KEY_W, KEY_H = 25, 20, 160, 22
local BAR_H, BAR_GAP = 30, 45     -- a header bar, and how far below its top the first row starts
local CROSS = "groupfinder-icon-redx"
local GREEN, GREY, WHITE = { 0.1, 1, 0.1 }, { 0.5, 0.5, 0.5 }, { 1, 1, 1 }

local view              -- the bindings on the page now (the page is built again when a section is folded)
local listening         -- the key waiting to be set: { global = id } or { entry = entry }, and slot = 1 or 2
local quick = false     -- Quick Bind is on
local catcher           -- takes the keyboard while one of the two is

local function atlas(texture, name, r, g, b, a)
    if Kit.HasAtlas(name) then texture:SetAtlas(name) else texture:SetColorTexture(r, g, b, a) end
end

-- Listening for a key ----------------------------------------------------------------------------
local function chord(input)
    local key = GetConvertedKeyOrButton(input)
    return CreateKeyChordStringUsingMetaKeyState(key)
end

local function stop()
    listening, quick = nil, false
    if catcher then catcher:Hide() end
    if view then view:Refresh() end
end
Page.Stop = stop

function Page.Refresh()
    if view and ns.Host.IsShown() then view:Refresh() end
end

local function bind(input)
    if not listening then return end
    local target, key = listening, chord(input)
    listening = nil
    if target.entry then Bindings.SetKey(target.entry, key, target.slot) else Bindings.SetGlobal(target.global, key, target.slot) end
    Kit.Click()
    stop()
end

-- the spell under the pointer in Blizzard's spellbook: its id, and whether it is a lower rank
local function hoveredSpell()
    for _, frame in ipairs(GetMouseFoci and GetMouseFoci() or {}) do
        for _ = 1, 6 do
            if type(frame) ~= "table" or (frame.IsForbidden and frame:IsForbidden()) then break end
            local info = frame.spellBookItemInfo
            if info and info.itemType == Enum.SpellBookItemType.Spell and not info.isPassive then
                return info.spellID or info.actionID, C_SpellBook.IsSpellBookItemLowRank(frame.slotIndex, frame.spellBank) and true or false
            end
            frame = frame:GetParent()
        end
    end
end
Page.HoveredSpell = hoveredSpell

function Page.OnKey(self, input)
    if input == "ESCAPE" then
        self:SetPropagateKeyboardInput(false)
        return stop()
    end
    if IsKeyPressIgnoredForBinding(input) then return end
    if listening then
        self:SetPropagateKeyboardInput(false)
        return bind(input)
    end
    local spell, low = hoveredSpell()
    self:SetPropagateKeyboardInput(spell == nil)    -- away from a spell keys do what they always do, such as open the spellbook
    if spell then
        Bindings.Quick(spell, low, chord(input))
        Kit.Click()
        if view then view:Refresh() end
    end
end

local function listen()
    if InCombatLockdown() then
        ns:Print(L["Bindings can be changed after combat ends."])
        listening, quick = nil, false
        return false
    end
    if not catcher then
        catcher = CreateFrame("Frame", nil, UIParent)
        catcher:SetFrameStrata("DIALOG")
        catcher:SetScript("OnKeyDown", Page.OnKey)
        catcher:RegisterEvent("PLAYER_REGEN_DISABLED")
        catcher:SetScript("OnEvent", stop)
    end
    catcher:EnableKeyboard(true)
    catcher:Show()
    return true
end

local function listenFor(target)
    listening, quick = target, false
    if target.entry then ns.db.folded[target.entry.macro and "macros" or "spells"] = nil end     -- a new row in sight
    listen()
    if view then view:Refresh() end
end
Page.ListenFor = listenFor

-- Adding -------------------------------------------------------------------------------------------
-- a spell or macro on the cursor becomes a row, ready for its key
local function takeCursor()
    local kind, first, _, spell = GetCursorInfo()
    local entry
    if kind == "spell" and spell then
        local low = false
        for _, group in ipairs(Bindings.Spellbook()) do
            for _, known in ipairs(group.spells) do
                if known.id == spell then low = known.low end
            end
        end
        entry = Bindings.AddSpell(spell, low)
    elseif kind == "macro" then
        if GetMacroInfo(first) then entry = Bindings.AddMacro(first) end
    end
    if not entry then return false end
    ClearCursor()
    listenFor({ entry = entry })
    return true
end
Page.TakeCursor = takeCursor

-- a menu of the spellbook, a submenu for each of its tabs, and one of macros; the ranks are on the row's own menu
local function addMenu(owner)
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(L["Add Binding"])
        for _, group in ipairs(Bindings.Choices()) do
            local tab = root:CreateButton(group.name)
            for _, spell in ipairs(group.spells) do
                if not spell.low then
                    local text = spell.name
                    if spell.unlearned then text = text .. "  |cff808080" .. L["Not Learned"] .. "|r" end
                    tab:CreateButton(text, function() listenFor({ entry = Bindings.AddSpell(spell.id, false) }) end)
                end
            end
        end
        local macros = root:CreateButton(L["Macros"])
        for _, list in ipairs(Bindings.Macros()) do
            macros:CreateTitle(list.name)
            for _, macro in ipairs(list.macros) do
                macros:CreateButton("|T" .. (macro.icon or 134400) .. ":16|t " .. macro.name, function()
                    listenFor({ entry = Bindings.AddMacro(macro.index) })
                end)
            end
        end
        if ShowMacroFrame then macros:CreateButton(L["Open Macros"], function() ShowMacroFrame() end) end
        macros:SetScrollMode(400)
    end)
end

Page.AddMenu = addMenu

function Page.Clear(row, slot)
    if row.entry then Bindings.SetKey(row.entry, nil, slot) else Bindings.SetGlobal(row.global, nil, slot) end
end

local function rowMenu(row)
    local entry = row.entry
    MenuUtil.CreateContextMenu(row, function(_, root)
        root:CreateTitle(row.title)
        if entry and entry.spell then
            local ranks = Bindings.Ranks(row.title)
            if #ranks > 1 then
                root:CreateRadio(L["Highest Rank"], function() return not entry.rank end, function()
                    for _, spell in ipairs(ranks) do
                        if not spell.low then Bindings.SetRank(entry, spell.id, false) end
                    end
                    view:Refresh()
                end)
                for _, spell in ipairs(ranks) do
                    if spell.low then
                        root:CreateRadio(spell.rank, function() return entry.rank and entry.spell == spell.id end, function()
                            Bindings.SetRank(entry, spell.id, true)
                            view:Refresh()
                        end)
                    end
                end
                root:CreateDivider()
            end
        end
        if entry and Bindings.Groups() > 1 then
            local function choice(text, group)
                root:CreateRadio(text, function() return entry.group == group end, function()
                    Bindings.SetGroup(entry, group)
                    view:Refresh()
                end)
            end
            choice(L["Both Talent Sets"], nil)
            for group = 1, 2 do choice(string.format(L["Only %s"], Bindings.GroupName(group)), group) end
            root:CreateDivider()
        end
        root:CreateButton(L["Clear Keys"], function()
            for slot = 2, 1, -1 do Page.Clear(row, slot) end
            stop()
        end)
        if entry then
            root:CreateButton(L["Remove Binding"], function()
                Bindings.Remove(entry)
                stop()
            end)
        end
    end)
end

-- Rows ---------------------------------------------------------------------------------------------
local function isListening(row, slot)
    if not listening or (listening.slot or 1) ~= slot then return false end
    if row.entry then return listening.entry == row.entry end
    return listening.global == row.global
end

local function rowInfo(row)
    local desc
    if row.entry and row.entry.macro and not row.problem then
        desc = L["Runs your macro while you point at a unit. Write [@mouseover] in the macro to have it act on that unit."]
    elseif row.problem then
        desc = L["This binding does nothing with your current talents, so its key is free for another one. It works again when you change back."]
    elseif row.global then
        desc = row.uses and string.format(L["Casts %s, for this character. This binding is shared by all your characters."], row.uses)
            or L["This binding is shared by all your characters."]
    else
        desc = L["This binding belongs to this character and stays when you change talents."]
    end
    return { title = row.title, desc = desc, tip = L["Click a key button, then press a key or a mouse button on it. Right-click a key to clear it, or the name for more options."] }
end

local function leaveRow(row)
    if not row:IsMouseOver() then row.remove:Hide() end
    ns.Host.ClearInfo()
end

local function enterRow(row)
    row.remove:SetShown(row.entry ~= nil)
    ns.Host.SetInfo(rowInfo(row), row)
end

-- the button of the game's Key Bindings
local function keyButton(row, slot)
    local made, button = pcall(CreateFrame, "Button", nil, row, "UIMenuButtonStretchTemplate")
    if not made or type(button) ~= "table" then
        button = CreateFrame("Button", nil, row)
        local back = button:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints()
        back:SetColorTexture(0.2, 0.2, 0.2, 0.9)
    end
    button:SetSize(KEY_W, KEY_H)
    button:RegisterForClicks("AnyUp")
    button.selected = button:CreateTexture(nil, "OVERLAY")
    button.selected:SetTexture("Interface\\Buttons\\UI-Silver-Button-Select")
    button.selected:SetBlendMode("ADD")
    button.selected:SetSize(KEY_W, 20)
    button.selected:SetPoint("CENTER", button, "CENTER", 0, -3)
    button.label = Kit.Label(button, "small", "")
    button.label:SetPoint("LEFT", button, "LEFT", 5, 0)
    button.label:SetPoint("RIGHT", button, "RIGHT", -5, 0)
    button.label:SetJustifyH("CENTER")
    button.label:SetWordWrap(false)
    button:SetScript("OnClick", function(_, click)
        if isListening(row, slot) then return bind(click) end
        if GetCursorInfo() and takeCursor() then return end
        if click == "LeftButton" then
            Kit.Click()
            listenFor({ entry = row.entry, global = row.global, slot = slot })
        elseif click == "RightButton" then
            if InCombatLockdown() then return ns:Print(L["Bindings can be changed after combat ends."]) end
            Page.Clear(row, slot)
            stop()
        end
    end)
    button:SetScript("OnReceiveDrag", takeCursor)
    button:SetScript("OnEnter", function() enterRow(row) end)
    button:SetScript("OnLeave", function() leaveRow(row) end)
    return button
end

local function newRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(ROW_H)
    row:RegisterForClicks("AnyUp")
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ICON, ICON)
    row.icon:SetPoint("LEFT", row, "LEFT", 12, 0)
    row.keys = { keyButton(row, 1), keyButton(row, 2) }
    row.keys[2]:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.keys[1]:SetPoint("RIGHT", row.keys[2], "LEFT", 0, 0)
    row.name = Kit.Label(row, "heading", "")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 9, 0)
    row.name:SetWordWrap(false)
    row.note = Kit.Label(row, "small", "")
    row.note:SetPoint("LEFT", row.name, "RIGHT", 9, 0)
    row.note:SetPoint("RIGHT", row.keys[1], "LEFT", -26, 0)
    row.note:SetJustifyH("LEFT")
    row.note:SetWordWrap(false)
    row.note:SetTextColor(GREY[1], GREY[2], GREY[3])
    local light = row:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, 0.1)
    row.remove = CreateFrame("Button", nil, row)
    row.remove:SetSize(20, 20)
    row.remove:SetPoint("RIGHT", row.keys[1], "LEFT", -3, 0)
    local cross = row.remove:CreateTexture(nil, "ARTWORK")
    cross:SetPoint("CENTER")
    cross:SetSize(14, 14)
    atlas(cross, CROSS, 0.8, 0.2, 0.2, 1)
    row.remove:Hide()
    row.remove:SetScript("OnClick", function()
        Kit.Click()
        Bindings.Remove(row.entry)
        stop()
    end)
    row.remove:SetScript("OnLeave", function(self) if not row:IsMouseOver() then self:Hide() end end)
    row:SetScript("OnClick", function(self, button)
        if GetCursorInfo() and takeCursor() then return end
        if button == "RightButton" then return rowMenu(self) end
        if button ~= "LeftButton" then return end
        Kit.Click()
        listenFor(self.entry and { entry = self.entry } or { global = self.global })
    end)
    row:SetScript("OnReceiveDrag", takeCursor)
    row:SetScript("OnMouseWheel", function(_, delta) bind(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end)
    row:SetScript("OnEnter", enterRow)
    row:SetScript("OnLeave", leaveRow)
    return row
end

-- item: { global = id } or { entry = entry }
local function paintRow(row, item)
    row.global, row.entry, row.uses, row.problem = item.global, item.entry, nil, nil
    local name, icon, keys, note, idle
    local taken = {}
    if item.global then
        name, icon, row.uses, keys, taken = Bindings.DescribeGlobal(item.global)
        local by = taken[1] or taken[2]
        note = by and string.format(L["Key Used by %s"], by) or L["All Characters"]
        idle = by ~= nil and (taken[1] or not keys[1]) and (taken[2] or not keys[2])
    else
        local rank, problem
        name, icon, rank, problem = Bindings.Describe(item.entry)
        keys, row.problem, idle = { item.entry.key, item.entry.key2 }, problem, problem ~= nil
        note = problem or rank or (item.entry.macro and L["Macro"]) or ""
        if problem and rank then note = rank .. ", " .. problem end
    end
    row.remove:SetShown(item.entry ~= nil and row:IsMouseOver())
    row.title = name
    row.name:SetText(name)
    row.name:SetTextColor(idle and GREY[1] or 1, idle and GREY[2] or 0.82, idle and GREY[3] or 0)
    row.note:SetText(note)
    row.icon:SetTexture(icon)
    row.icon:SetDesaturated(idle and true or false)
    row:EnableMouseWheel(isListening(row, 1) or isListening(row, 2))       -- otherwise the wheel scrolls the page
    for slot, button in ipairs(row.keys) do
        local waiting, key = isListening(row, slot), keys[slot]
        local text, color = L["Not Bound"], GREY
        if waiting then
            text, color = L["Press a Key"], GREEN
        elseif key then
            text, color = Bindings.KeyText(key), (idle or taken[slot]) and GREY or WHITE
        end
        button.selected:SetShown(waiting)
        button.label:SetText(text)
        button.label:SetTextColor(color[1], color[2], color[3])
    end
    row:Show()
end

-- a header bar of the game's Key Bindings; a click folds what is under it
local function newBar(parent, section)
    local bar = CreateFrame("Button", nil, parent)
    bar:SetHeight(BAR_H)
    local function piece(name)
        local texture = bar:CreateTexture(nil, "BACKGROUND")
        if Kit.HasAtlas(name) then texture:SetAtlas(name, true) else texture:SetColorTexture(0.08, 0.08, 0.08, 0.9); texture:SetSize(20, BAR_H) end
        return texture
    end
    local left, right, middle = piece("Options_ListExpand_Left"), piece("Options_ListExpand_Right"), piece("_Options_ListExpand_Middle")
    left:SetPoint("TOPLEFT")
    right:SetPoint("TOPRIGHT")
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
    middle:SetPoint("TOPRIGHT", right, "TOPLEFT")
    local label = Kit.Label(bar, "heading", section.title)
    label:SetPoint("LEFT", bar, "LEFT", 21, 2)
    function bar:SetOpen(open)
        local name = open and "Options_ListExpand_Right_Expanded" or "Options_ListExpand_Right"
        if Kit.HasAtlas(name) then right:SetAtlas(name, true) end
    end
    bar:SetScript("OnClick", function()
        Kit.Click()
        Page.Fold(section.id)
    end)
    return bar
end

local function isFolded(id) return ns.db.folded[id] == true end
function Page.Fold(id)
    ns.db.folded[id] = not isFolded(id) or nil
    stop()
end

-- The list -------------------------------------------------------------------------------------------
-- { { id, title, items } }: the player's own bindings first in each group, then the ones all characters share
local SECTION = { target = 1, menu = 1, dispel = 2, resurrect = 2, trinket1 = 3, trinket2 = 3 }
local function sections()
    local list = {
        { id = "unit", title = L["Unit"], items = {} }, { id = "spells", title = L["Spells"], items = {} },
        { id = "macros", title = L["Macros & Trinkets"], items = {} },
    }
    for _, entry in ipairs(Bindings.Spells()) do table.insert(list[entry.macro and 3 or 2].items, { entry = entry }) end
    for _, id in ipairs(Bindings.Globals()) do table.insert(list[SECTION[id]].items, { global = id }) end
    return list
end

-- parent.Remeasure, when it has one, is called as the list grows and shrinks
function Page.Build(parent, x, y)
    local box = CreateFrame("Frame", nil, parent)
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    box:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -x, y)
    box:EnableMouse(true)
    box:SetScript("OnReceiveDrag", takeCursor)
    box:SetScript("OnMouseUp", takeCursor)
    local empty = Kit.Label(box, "small", L["No spells bound yet. Add one, or drag it here from your spellbook."])
    empty:SetTextColor(GREY[1], GREY[2], GREY[3])

    local add = Kit.Button(box, L["Add Binding"], 120, 22)
    add:SetScript("OnClick", function(self)
        Kit.Click()
        stop()
        if GetCursorInfo() and takeCursor() then return end
        addMenu(self)
    end)
    local quickButton = Kit.Button(box, L["Quick Bind"], 120, 22)
    quickButton:SetPoint("LEFT", add, "RIGHT", 6, 0)
    quickButton:SetScript("OnClick", function()
        Kit.Click()
        local on = not quick
        stop()
        if on then
            quick = true
            listen()
        end
        view:Refresh()
    end)
    local function quickInfo(self)
        ns.Host.SetInfo({ title = L["Quick Bind"],
            desc = L["Open your spellbook, point at a spell and press the key you want for it. Go on to the next spell, and press Escape when you are done."],
            tip = L["For a mouse button, click the binding's row here instead."] }, self)
    end
    quickButton:HookScript("OnEnter", quickInfo)
    quickButton:HookScript("OnLeave", function() ns.Host.ClearInfo() end)
    local status = Kit.Label(box, "small", L["Point at a spell in your spellbook and press a key. Escape to finish."])
    status:SetPoint("TOPLEFT", add, "BOTTOMLEFT", 0, -6)
    status:SetTextColor(GREEN[1], GREEN[2], GREEN[3])

    local rows, bars = {}, {}
    local shield = CreateFrame("Frame", nil, box)      -- keeps the pointer off the list while the feature is off
    shield:SetAllPoints()
    shield:SetFrameLevel(box:GetFrameLevel() + 20)
    shield:EnableMouse(true)

    box.rows = rows
    local function redraw(self)
        local y, used = 0, 0
        for i, section in ipairs(sections()) do
            local bar, open = bars[i] or newBar(box, section), not isFolded(section.id)
            bars[i] = bar
            bar:ClearAllPoints()
            bar:SetPoint("TOPLEFT", box, "TOPLEFT", 0, y)
            bar:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, y)
            bar:SetOpen(open)
            if open then
                y = y - BAR_GAP
                for _, item in ipairs(section.items) do
                    used = used + 1
                    local row = rows[used] or newRow(box)
                    rows[used] = row
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", box, "TOPLEFT", 9, y)
                    row:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, y)
                    paintRow(row, item)
                    y = y - ROW_H
                end
                y = y - 15
            else
                y = y - BAR_H - 5
            end
            if section.id == "spells" then
                local none = open
                for _, item in ipairs(section.items) do none = none and not item.entry end
                empty:SetShown(none)
                if none then
                    empty:ClearAllPoints()
                    empty:SetPoint("TOPLEFT", box, "TOPLEFT", 21, y + 8)
                    y = y - 14
                end
            end
        end
        y = y - 5
        for i = used + 1, #rows do rows[i]:Hide() end
        add:ClearAllPoints()
        add:SetPoint("TOPLEFT", box, "TOPLEFT", 0, y)
        status:SetShown(quick)
        quickButton:SetText(quick and L["Finish"] or L["Quick Bind"])
        self:SetHeight(-y + 46)
        local on = Casting.IsEnabled()
        self:SetAlpha(on and 1 or 0.5)
        shield:SetShown(not on)
        if parent.Remeasure then parent:Remeasure() end
    end
    function box:Refresh() Bindings.Together(function() redraw(self) end) end
    box:SetScript("OnHide", stop)
    view = box
    box:Refresh()
    return box
end

function Page.SetEnabled(value)
    ns.db.enabled = value
    if not value then stop() end
    Casting.Apply()
end
