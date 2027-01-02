-- Organon: settings page building blocks, made from Blizzard's own scroll bar and fonts.
local _, ns = ...
local L = ns.L

local Widgets = {}
ns.Widgets = Widgets

-- Scroll ---------------------------------------------------------------------------
-- A scrolling area with Blizzard's MinimalScrollBar (the thin one). Returns the
-- scroll frame and its child. Build a page into the child with normal anchors; the child grows to fit
-- whatever hangs below its bottom edge and the bar shows only when there is something to scroll.
-- Call child:Remeasure() after adding widgets later (it also runs on show and just after creation), or tell the child
-- its height with child:Fit(height).
function Widgets.Scroll(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -18, 0)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(1, 1)
    scroll:SetScrollChild(child)

    local ok, bar = pcall(CreateFrame, "EventFrame", nil, parent, "MinimalScrollBar")
    if ok and type(bar) == "table" and type(ScrollUtil) == "table"
        and type(ScrollUtil.InitScrollFrameWithScrollBar) == "function" then
        bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, -3)
        bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 3)
        ScrollUtil.InitScrollFrameWithScrollBar(scroll, bar)
        local inner = scroll:GetScript("OnScrollRangeChanged")
        scroll:SetScript("OnScrollRangeChanged", function(self, x, y)
            if inner then inner(self, x, y) end
            bar:SetShown((y or 0) > 0)
        end)
    else
        scroll:EnableMouseWheel(true)
        scroll:SetScript("OnMouseWheel", function(self, delta)
            local range = self:GetVerticalScrollRange() or 0
            self:SetVerticalScroll(math.max(0, math.min(range, (self:GetVerticalScroll() or 0) - delta * 40)))
        end)
    end

    local viewHeight, fit = 0, nil
    function child:Fit(height)
        fit = height
        self:SetHeight(math.max(viewHeight, height, 1))
        scroll:UpdateScrollChildRect()
    end
    function child:Remeasure()
        if fit then return self:Fit(fit) end
        local top = self:GetTop()
        if not top then return end
        local lowest
        local function consider(object)
            if object.IsShown and not object:IsShown() then return end
            local bottom = object.GetBottom and object:GetBottom()
            if bottom and (not lowest or bottom < lowest) then lowest = bottom end
        end
        for _, object in ipairs({ self:GetChildren() }) do consider(object) end
        for _, object in ipairs({ self:GetRegions() }) do consider(object) end
        local needed = lowest and (top - lowest + 24) or 0
        self:SetHeight(math.max(viewHeight, needed, 1))
    end
    scroll:SetScript("OnSizeChanged", function(_, width, height)
        if width and width > 1 then child:SetWidth(width) end
        if height and height > 1 then viewHeight = height; child:SetHeight(height) end
        child:Remeasure()
    end)
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function() child:Remeasure() end)
        C_Timer.After(0.3, function() child:Remeasure() end)
    end
    scroll:SetScript("OnShow", function() child:Remeasure() end)
    return scroll, child
end

-- Buttons, checkboxes, dropdowns, sliders -------------------------------------------------
-- Every control is Blizzard's own.

-- enabled may be nil (on), a boolean or a function returning one
local function isEnabled(enabled)
    if type(enabled) == "function" then return enabled() ~= false end
    return enabled ~= false
end

-- A panel button: Blizzard's own.
function Widgets.Button(parent, text, width, height)
    return ns.Skin.CreateButton(parent, text, width, height)
end

-- Blizzard's settings checkbox. get() returns the saved value, set(value) saves it; enabled greys it out.
function Widgets.Checkbox(parent, get, set, enabled)
    local ok, check = pcall(CreateFrame, "CheckButton", nil, parent, "SettingsCheckboxTemplate")
    if not ok or type(check) ~= "table" then
        ok, check = pcall(CreateFrame, "CheckButton", nil, parent, "UICheckButtonTemplate")
    end
    if not ok or type(check) ~= "table" then
        check = CreateFrame("CheckButton", nil, parent)
        check:SetSize(26, 26)
        check:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
        check:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
        check:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
    end
    -- the template's hover wash is sized for a Blizzard list row; keep it invisible on a plain page
    if type(check.HoverBackground) == "table" and check.HoverBackground.SetAlpha then
        check.HoverBackground:SetAlpha(0)
    end
    check:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        ns.Sounds.Play("click")
        set(checked)
        ns.SettingsWindow.Refresh()        -- other rows may depend on this one
    end)
    function check:Refresh()
        self:SetChecked(get() and true or false)
        if isEnabled(enabled) then self:Enable() else self:Disable() end
    end
    check:Refresh()
    return check
end

-- Dropdown: items = { { id, label }, ... }. Blizzard's dropdown and menu; a button that cycles the items
-- where the client has neither.
function Widgets.Dropdown(parent, items, get, set, enabled)
    local function labelFor(id)
        for _, item in ipairs(items) do
            if item.id == id then return item.label end
        end
        return tostring(id)
    end
    local ok, dropdown = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    if ok and type(dropdown) == "table" and type(dropdown.SetupMenu) == "function" then
        dropdown:SetWidth(200)
        dropdown:SetupMenu(function(_, root)
            for _, item in ipairs(items) do
                root:CreateRadio(item.label, function() return get() == item.id end, function() set(item.id) end)
            end
        end)
        function dropdown:Refresh()
            if self.GenerateMenu then self:GenerateMenu() end
            if self.SetEnabled then self:SetEnabled(isEnabled(enabled)) end
        end
        dropdown:Refresh()
        return dropdown
    end
    local button = Widgets.Button(parent, labelFor(get()), 200, 24)
    button:SetScript("OnClick", function(self)
        local index = 1
        for i, item in ipairs(items) do
            if item.id == get() then index = i break end
        end
        local nextItem = items[(index % #items) + 1]
        set(nextItem.id)
        self:SetText(nextItem.label)
    end)
    function button:Refresh()
        self:SetText(labelFor(get()))
        if isEnabled(enabled) then self:Enable() else self:Disable() end
    end
    return button
end

-- Slider: Blizzard's thin bar with stepper arrows and the value on the right.
function Widgets.Slider(parent, min, max, step, get, set, format, enabled)
    local M = MinimalSliderWithSteppersMixin
    local ok, holder = pcall(CreateFrame, "Frame", nil, parent, "MinimalSliderWithSteppersTemplate")
    if type(M) == "table" and type(CreateMinimalSliderFormatter) == "function" and ok and type(holder) == "table"
        and type(holder.Init) == "function" and type(holder.Slider) == "table"
        and type(holder.RegisterCallback) == "function" then
        holder:SetWidth(250)
        local formatters = {}
        formatters[M.Label.Right] = CreateMinimalSliderFormatter(M.Label.Right, function(value)
            return string.format(format or "%.2f", value)
        end)
        local steps = math.max(1, math.floor((max - min) / step + 0.5))
        local refreshing = false
        holder:Init(get(), min, max, steps, formatters)
        holder:RegisterCallback(M.Event.OnValueChanged, function(_, value)
            if not refreshing then set(value) end
        end, holder)
        function holder:Refresh()
            refreshing = true
            local value = get()
            self.Slider:SetValue(value)
            if self.FormatValue then self:FormatValue(value) end
            self.Slider:SetEnabled(isEnabled(enabled))
            refreshing = false
        end
        return holder
    end
    -- plain slider where the template is missing
    local slider = CreateFrame("Slider", nil, parent)
    slider:SetSize(200, 16)
    slider:SetOrientation("HORIZONTAL")
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:SetMinMaxValues(min, max)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    local refreshing = false
    slider:SetScript("OnValueChanged", function(_, value)
        if not refreshing then set(value) end
    end)
    function slider:Refresh()
        refreshing = true
        self:SetValue(get())
        refreshing = false
    end
    slider:Refresh()
    return slider
end

-- the names of what is ticked, in words and as a list; Off when nothing is
local function ticked(tokens, get)
    local names = {}
    for _, token in ipairs(tokens) do
        if get(token.id) then names[#names + 1] = token.label end
    end
    return #names > 0 and table.concat(names, ", ") or L["Off"], names
end

-- A dropdown for a feature with options inside it: the closed box says Off, or
-- names what is ticked; the menu holds an Off entry, a divider, and a tick for each option.
--   tokens = { { id = "x", label = "...", info = { title, desc, preview } (optional, shown while the pointer is on it) }, ... }
--   get(id) -> boolean, set(id, boolean), clear() switches everything off
function Widgets.ToggleDropdown(parent, tokens, get, set, clear, enabled)
    local function summary()
        local text, names = ticked(tokens, get)
        if #text > 26 then text = string.format(ns.L["%d selected"], #names) end
        return text
    end
    local ok, dropdown = pcall(CreateFrame, "DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    if ok and type(dropdown) == "table" and type(dropdown.SetupMenu) == "function" then
        dropdown:SetWidth(200)
        local function paintText()
            local text = summary()
            if dropdown.OverrideText then dropdown:OverrideText(text)
            elseif dropdown.SetText then dropdown:SetText(text) end
        end
        dropdown:SetupMenu(function(_, root)
            local anyOn = false
            for _, token in ipairs(tokens) do if get(token.id) then anyOn = true end end
            root:CreateRadio(ns.L["Off"], function() return not anyOn end, function() clear(); paintText() end)
            root:CreateDivider()
            for _, token in ipairs(tokens) do
                local entry = root:CreateCheckbox(token.label, function() return get(token.id) end,
                    function() set(token.id, not get(token.id)); paintText() end)
                if token.info and entry and entry.SetOnEnter then
                    entry:SetOnEnter(function() ns.SettingsWindow.SetInfo(token.info) end)
                    if entry.SetOnLeave then entry:SetOnLeave(function() ns.SettingsWindow.ClearInfo() end) end
                end
            end
        end)
        function dropdown:Refresh()
            if self.GenerateMenu then self:GenerateMenu() end
            paintText()
            if self.SetEnabled then self:SetEnabled(isEnabled(enabled)) end
        end
        dropdown:Refresh()
        return dropdown
    end
    -- no dropdown button in this game: one button that switches everything on, or off
    local button = Widgets.Button(parent, summary(), 200, 24)
    button:SetScript("OnClick", function(self)
        local anyOn = false
        for _, token in ipairs(tokens) do if get(token.id) then anyOn = true end end
        if anyOn then clear() else for _, token in ipairs(tokens) do set(token.id, true) end end
        self:SetText(summary())
    end)
    function button:Refresh()
        self:SetText(summary())
        if isEnabled(enabled) then self:Enable() else self:Disable() end
    end
    return button
end

-- Hover: an option row lights up and fills the Info Panel while the pointer is over it or its control.
local function watch(target, info, row)
    target:HookScript("OnEnter", function()
        if row and row.SetHot then row:SetHot(true) end
        if info then ns.SettingsWindow.SetInfo(info) end
    end)
    target:HookScript("OnLeave", function()
        if row and row.SetHot then row:SetHot(false) end
        if info then ns.SettingsWindow.ClearInfo() end
    end)
end

-- The search index: every option row adds its words as its page is built (Window.BuildAll builds them all)
Widgets.index = {}

-- The Defaults button puts back what rows can name as their default: an On/Off row says "Off" or "On" in its info,
-- a slider gives the number, a dropdown names the choice, and any row may give defaultValue itself.
local function defaultOf(info, items)
    if not info then return nil end
    if info.defaultValue ~= nil then return info.defaultValue end
    if type(info.default) == "number" then return info.default end
    if info.default == L["Off"] then return false end
    if info.default == L["On"] then return true end
    if items and info.default then
        for _, item in ipairs(items) do
            if item.label == info.default then return item.id end
        end
    end
    return nil
end

function Widgets.ResetRows(rows)
    for _, row in ipairs(rows) do
        local want = row.default
        if want ~= nil then
            local now = row.get()
            if type(want) == "boolean" then now = now and true or false end
            if now ~= want then row.set(want) end
        end
    end
end

if _G.StaticPopupDialogs then
    StaticPopupDialogs["ORGANON_RESET_PAGE"] = {
        text = L["Reset every option under %s to its default? Nothing you added yourself is removed."],
        button1 = L["Defaults"],
        button2 = CANCEL or "Cancel",
        OnAccept = function(_, rows)
            if not rows then return end
            Widgets.ResetRows(rows)
            ns.SettingsWindow.Refresh()
        end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
end

-- Stack ------------------------------------------------------------------------------
-- Lays a page out top to bottom. Every option row can carry info (see Window.lua) for the Info Panel.
--   local stack = ns.Widgets.Stack(content, { x = 8, y = -8 })
--   stack:Section(L["Look"])                   a title, for a page with more than one group of options
--   stack:Checkbox(L["Name"], get, set, enabled, info)
--   stack:Dropdown(L["Name"], items, get, set, enabled, info)
--   stack:ToggleDropdown(L["Name"], items, get, set, clear, enabled, info)
--   stack:Slider(L["Name"], min, max, step, get, set, "%d%%", enabled, info)
--   stack:Row(L["Name"], value, info)           read-only value
--   stack:Tabs(items, get, set, info)
--   stack:Paragraph(L["..."])                   wrapped text
function Widgets.Stack(parent, options)
    local stack = {
        parent = parent,
        x = options.x, right = options.x,       -- the margins
        y = options.y,
        spacing = 8,
        rowHeight = 26,
        controlX = 236,         -- where the controls' column starts
        textWidth = 520,
        empty = true,
        controls = {},
        rows = {},              -- what the Defaults button puts back
    }
    parent.stack = stack

    function stack:Section(text)
        if not self.empty then self.y = self.y - 14 end
        local title = ns.Theme.SectionTitle(self.parent, text)
        title:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x, self.y)
        title:SetPoint("TOPRIGHT", self.parent, "TOPRIGHT", -self.right, self.y)
        self.y = self.y - 28 - self.spacing
        self.empty = false
        self.sectionName = text
    end

    -- how tall the page is; stack.last is a frame at its end that grows and shrinks (it calls parent:Remeasure())
    function stack:Height()
        return -self.y + (self.last and self.last:GetHeight() or 0)
    end

    -- remembers a row for the page's Defaults button
    function stack:Track(get, set, info, items)
        local want = defaultOf(info, items)
        if want ~= nil then self.rows[#self.rows + 1] = { get = get, set = set, default = want } end
    end

    -- once an option is changed the Info Panel shows it (row) as it is now, and one whose info says reload = true asks
    -- for a reload (the bar under the window)
    local function applied(set, info, row)
        return function(...)
            set(...)
            if info and info.reload then ns.SettingsWindow.NeedReload() end
            if row then ns.SettingsWindow.SetInfo(row) else ns.SettingsWindow.InfoChanged() end
        end
    end

    -- The start of an option row: the row frame (it lights up under the pointer), the label on the left. Returns
    -- the label, the row frame and the info with the row's title.
    local function beginRow(self, text, info)
        local plate = ns.Theme.RowPlate(self.parent)
        plate:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x, self.y)
        plate:SetPoint("TOPRIGHT", self.parent, "TOPRIGHT", -self.right, self.y)
        plate:SetHeight(self.rowHeight - 2)
        if info then
            Widgets.index[#Widgets.index + 1] = { page = ns.SettingsWindow.Selected(), section = self.sectionName,
                title = text, desc = info.desc, at = -self.y, plate = plate }
        end
        local label = ns.Skin.CreateLabel(self.parent, "heading", text)
        label:SetPoint("LEFT", plate, "LEFT", 12, 0)
        label:SetWidth(self.controlX - 24)
        -- a label too long for its room ends in "..." as Blizzard's own do, instead of wrapping onto the next row
        label:SetWordWrap(false)
        -- an option with wrap = true shows its whole label instead: it wraps, and its row grows to hold the lines
        self.tall = nil
        if info and info.wrap then
            label:SetWordWrap(true)
            label:SetJustifyH("LEFT")
            local height = label:GetStringHeight()
            if type(height) == "number" and height + 12 > self.rowHeight then
                self.tall = height + 12
                plate:SetHeight(self.tall - 2)
            end
        end
        if info then
            local copy = { title = text }
            for key, value in pairs(info) do copy[key] = value end
            copy.path = ns.SettingsWindow.Selected() .. (self.sectionName and (" > " .. self.sectionName) or "")
            info = copy
        end
        watch(plate, info, plate)
        return label, plate, info
    end

    local function endRow(self)
        self.y = self.y - (self.tall or self.rowHeight)
        self.tall = nil
        self.empty = false
    end

    -- the control sits in the value column, centred on the row; hovering it counts as hovering the row
    local function place(self, control, plate, info, label, enabled)
        control:SetPoint("LEFT", plate, "LEFT", self.controlX, 0)
        -- the row plate takes the mouse too: the control sits clearly above it, so it is the control that is clicked
        if control.SetFrameLevel and plate.GetFrameLevel then control:SetFrameLevel(plate:GetFrameLevel() + 3) end
        watch(control, info, plate)
        control.settingLabel, control.settingEnabled = label, enabled
        if info and enabled ~= nil then info.isDisabled = function() return not isEnabled(enabled) end end
        table.insert(self.controls, control)
        if label then label.baseColor = { label:GetTextColor() } end
        self:PaintLabel(control)
    end

    -- grey a row's label while its control is off
    function stack:PaintLabel(control)
        local label = control.settingLabel
        if not label then return end
        if isEnabled(control.settingEnabled) then
            local c = label.baseColor
            if c and c[1] then label:SetTextColor(c[1], c[2], c[3]) end
        else
            label:SetTextColor(0.5, 0.5, 0.5)
        end
    end

    -- bring every control up to date with the saved values (and its enabled state)
    function stack:Refresh()
        for _, control in ipairs(self.controls) do
            if control.Refresh then control:Refresh() end
            self:PaintLabel(control)
        end
        ns.SettingsWindow.InfoChanged()
    end

    function stack:Row(text, value, info)
        local _, plate = beginRow(self, text, info)
        local shown = ns.Skin.CreateLabel(self.parent, "body", value)
        shown:SetPoint("LEFT", plate, "LEFT", self.controlX, 0)
        endRow(self)
        return shown
    end

    function stack:Checkbox(text, get, set, enabled, info)
        local label, plate, row = beginRow(self, text, info)
        if row then row.now = function() return get() and L["On"] or L["Off"] end end
        local check = Widgets.Checkbox(self.parent, get, applied(set, info, row), enabled)
        self:Track(get, applied(set, info), info)
        place(self, check, plate, row, label, enabled)
        -- a click anywhere on the row flips it
        plate:SetScript("OnMouseUp", function(_, button)
            if button == "LeftButton" and check:IsEnabled() then check:Click() end
        end)
        endRow(self)
        return check
    end

    function stack:Dropdown(text, items, get, set, enabled, info)
        local label, plate, row = beginRow(self, text, info)
        if row then
            row.now = function()
                for _, item in ipairs(items) do if item.id == get() then return item.label end end
                return tostring(get())
            end
        end
        local dropdown = Widgets.Dropdown(self.parent, items, get, applied(set, info, row), enabled)
        self:Track(get, applied(set, info), info, items)
        place(self, dropdown, plate, row, label, enabled)
        endRow(self)
        return dropdown
    end

    function stack:ToggleDropdown(text, tokens, get, set, clear, enabled, info)
        local label, plate, row = beginRow(self, text, info)
        if row then row.now = function() return ticked(tokens, get) end end
        local dropdown = Widgets.ToggleDropdown(self.parent, tokens, get, applied(set, info, row), applied(clear, info, row), enabled)
        place(self, dropdown, plate, row, label, enabled)
        endRow(self)
        return dropdown
    end

    function stack:Slider(text, min, max, step, get, set, format, enabled, info)
        local label, plate, row = beginRow(self, text, info)
        if row then row.now = function() return string.format(format or "%.2f", get()) end end
        local slider = Widgets.Slider(self.parent, min, max, step, get, applied(set, info, row), format, enabled)
        self:Track(get, applied(set, info), info)
        place(self, slider, plate, row, label, enabled)
        endRow(self)
        return slider
    end

    -- A row of tabs above a block of content: one is selected, a click selects another. They are Blizzard's own tab
    -- buttons (the Game and AddOns tabs of its settings), every tab from the same art with its own selected state. Only a
    -- game without that button gets a plain stand-in.
    --   stack:Tabs({ { id = "a", label = "First" }, ... }, get, set, info)
    function stack:Tabs(items, get, set, info)
        local TAB_H, GAP, PAD = 30, 4, 18
        local bar = CreateFrame("Frame", nil, self.parent)
        bar:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x + 4, self.y)
        bar:SetPoint("TOPRIGHT", self.parent, "TOPRIGHT", -self.right, self.y)
        bar:SetHeight(TAB_H + 2)
        if info then
            info = { title = info.title, desc = info.desc, tip = info.tip, default = info.default, preview = info.preview }
        end
        local buttons = {}
        local function paint()
            local selected = get()
            for _, tab in ipairs(buttons) do
                local on = tab.id == selected
                if tab.native then
                    if tab.SetTabSelected then tab:SetTabSelected(on)
                    elseif on and PanelTemplates_SelectTab then PanelTemplates_SelectTab(tab)
                    elseif PanelTemplates_DeselectTab then PanelTemplates_DeselectTab(tab) end
                else
                    tab.back:SetColorTexture(on and 0.20 or 0.06, on and 0.15 or 0.05, on and 0.08 or 0.04, on and 0.95 or 0.85)
                    tab.bar:SetShown(on)
                    if on then tab.text:SetTextColor(1, 0.84, 0.5) else tab.text:SetTextColor(0.78, 0.74, 0.66) end
                end
            end
        end

        -- Blizzard's own tab button, sized to its label with the art's side margins so it is never clipped
        local function nativeTab(item)
            local made, tab = pcall(CreateFrame, "Button", nil, bar, "PanelTopTabButtonTemplate")
            if not (made and type(tab) == "table" and tab.SetText) then return nil end
            tab.native = true
            tab:SetText(item.label)
            local fs = tab.GetFontString and tab:GetFontString()
            if type(fs) ~= "table" then fs = tab.Text end
            local width = type(fs) == "table" and fs.GetStringWidth and fs:GetStringWidth()
            if type(width) ~= "number" or width < 10 then width = #item.label * 8 end
            tab:SetWidth(math.ceil(width) + 48)
            return tab, 0
        end

        -- the stand-in for a game without that button: a dark plate, thin edge, gold bar under the selected one
        local function plainTab(item)
            local tab = CreateFrame("Button", nil, bar)
            tab:SetHeight(TAB_H)
            tab.back = tab:CreateTexture(nil, "BACKGROUND")
            tab.back:SetAllPoints()
            for _, side in ipairs({ "TOP", "LEFT", "RIGHT" }) do
                local line = tab:CreateTexture(nil, "BORDER")
                line:SetColorTexture(0.55, 0.42, 0.24, 1)
                if side == "TOP" then
                    line:SetPoint("TOPLEFT"); line:SetPoint("TOPRIGHT"); line:SetHeight(1)
                elseif side == "LEFT" then
                    line:SetPoint("TOPLEFT"); line:SetPoint("BOTTOMLEFT"); line:SetWidth(1)
                else
                    line:SetPoint("TOPRIGHT"); line:SetPoint("BOTTOMRIGHT"); line:SetWidth(1)
                end
            end
            tab.bar = tab:CreateTexture(nil, "ARTWORK")
            tab.bar:SetColorTexture(1, 0.82, 0.3, 1)
            tab.bar:SetPoint("BOTTOMLEFT"); tab.bar:SetPoint("BOTTOMRIGHT"); tab.bar:SetHeight(3)
            tab.text = ns.Skin.CreateLabel(tab, "heading", item.label)
            tab.text:SetPoint("CENTER", tab, "CENTER", 0, 1)
            local width = tab.text.GetStringWidth and tab.text:GetStringWidth()
            if type(width) ~= "number" or width < 10 then width = #item.label * 8 end
            tab:SetWidth(math.ceil(width) + PAD * 2)
            tab:SetScript("OnEnter", function() if tab.id ~= get() then tab.back:SetColorTexture(0.12, 0.09, 0.05, 0.95) end end)
            tab:SetScript("OnLeave", paint)
            return tab, GAP
        end

        local previous
        for _, item in ipairs(items) do
            local tab, gap = nativeTab(item)
            if not tab then tab, gap = plainTab(item) end
            tab.id = item.id
            if previous then tab:SetPoint("LEFT", previous, "RIGHT", gap, 0)
            else tab:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, 0) end
            tab:SetScript("OnClick", function()
                if ns.Sounds and ns.Sounds.Play then ns.Sounds.Play("click") end
                set(item.id)
                if info then ns.SettingsWindow.SetInfo(info) end
                self:Refresh()
            end)
            watch(tab, info, nil)
            buttons[#buttons + 1] = tab
            previous = tab
        end
        function bar:Refresh() paint() end
        table.insert(self.controls, bar)
        paint()
        self.y = self.y - TAB_H - 2
        self.empty = false
        return bar
    end

    -- A wrapped paragraph in the white body font.
    function stack:Paragraph(text)
        local label = ns.Skin.CreateLabel(self.parent, "body", text)
        label:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x + 12, self.y - 2)
        label:SetWidth(self.textWidth)
        label:SetWordWrap(true)
        label:SetJustifyV("TOP")
        local height = label:GetStringHeight()
        if type(height) ~= "number" or height < 14 then height = 14 end
        self.y = self.y - height - self.spacing
        self.empty = false
        return label
    end

    return stack
end
