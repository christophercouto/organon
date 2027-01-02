-- Organon: the Sync Action Bars recap. After a talent switch it lists the buttons that were replaced or taken off:
-- where each one was, what it held and what it holds now,
-- the spells that are on none of the bars, not in a macro either, and the macros that name a spell not learned.
local _, ns = ...
local L = ns.L

local Recap = {}
ns.ActionBarRecap = Recap

local WIDTH, MARGIN = 470, 16
local ROW, ICON = 28, 22
local MOST = 10                       -- rows before the list scrolls
local WHERE_X, WAS_X, NOW_X = 6, 128, 292

-- page -> the binding Blizzard gives that bar's buttons; the main bar's other pages share its keys
local BINDINGS = { [3] = "MULTIACTIONBAR3BUTTON", [4] = "MULTIACTIONBAR4BUTTON", [5] = "MULTIACTIONBAR2BUTTON",
    [6] = "MULTIACTIONBAR1BUTTON", [13] = "MULTIACTIONBAR5BUTTON", [14] = "MULTIACTIONBAR6BUTTON", [15] = "MULTIACTIONBAR7BUTTON" }

-- the button's key, or its name in Blizzard's Key Bindings when it has none
function Recap.Where(slot)
    local page, index = math.floor((slot - 1) / 12) + 1, (slot - 1) % 12 + 1
    local binding = (BINDINGS[page] or "ACTIONBUTTON") .. index
    local key = GetBindingKey and GetBindingKey(binding)
    if key then return GetBindingText and GetBindingText(key) or key end
    return _G["BINDING_NAME_" .. binding] or string.format(L["Button %d"], index)
end

local frame, list
local pool, used = {}, 0
local spells, listed = {}, 0          -- rows with one icon and one name

local function icon(row, x)
    local art = row:CreateTexture(nil, "ARTWORK")
    art:SetSize(ICON, ICON)
    art:SetPoint("LEFT", row, "LEFT", x, 0)
    art:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    return art
end
local function label(row, role, x, width)
    local text = ns.Skin.CreateLabel(row, role)
    text:SetPoint("LEFT", row, "LEFT", x, 0)
    text:SetWidth(width)
    text:SetWordWrap(false)
    return text
end

local function buildRow()
    local row = ns.Theme.RowPlate(list)
    row:SetHeight(ROW)
    row.where = label(row, "heading", WHERE_X, WAS_X - WHERE_X - 6)
    row.wasIcon, row.was = icon(row, WAS_X), label(row, "body", WAS_X + ICON + 6, NOW_X - WAS_X - ICON - 30)
    row.arrow = label(row, "heading", NOW_X - 18, 14)
    row.arrow:SetText(">")
    row.nowIcon, row.now = icon(row, NOW_X), label(row, "body", NOW_X + ICON + 6, WIDTH - NOW_X - ICON - 2 * MARGIN - 26)
    -- the whole names, for those the row cuts short
    row:SetScript("OnEnter", function(self)
        self:SetHot(true)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.where:GetText())
        GameTooltip:AddLine(self.was:GetText() .. " > " .. self.now:GetText(), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        self:SetHot(false)
        GameTooltip:Hide()
    end)
    return row
end

local function header(key, text, y)
    list[key] = list[key] or ns.Theme.Header(list)
    list[key].text:SetText(text)
    list[key]:ClearAllPoints()
    list[key]:SetPoint("TOPLEFT", list, "TOPLEFT", 0, y)
    list[key]:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, y)
    list[key]:Show()
    return y - 34
end

local function addRows(changes, y)
    for _, change in ipairs(changes) do
        used = used + 1
        local row = pool[used] or buildRow()
        pool[used] = row
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, y)
        row:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, y)
        row.where:SetText(Recap.Where(change.slot))
        row.was:SetText(change.was.name)
        row.wasIcon:SetTexture(change.was.icon)
        row.now:SetText(change.now and change.now.name or EMPTY or L["Empty"])
        row.nowIcon:SetTexture(change.now and change.now.icon or nil)
        row:Show()
        y = y - ROW
    end
    return y
end

local function addSpells(names, y)
    for _, spell in ipairs(names) do
        listed = listed + 1
        local row = spells[listed]
        if not row then
            row = ns.Theme.RowPlate(list)
            row:SetHeight(ROW)
            row.icon, row.name = icon(row, WHERE_X), label(row, "body", WHERE_X + ICON + 6, WIDTH - ICON - 2 * MARGIN - 40)
            spells[listed] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, y)
        row:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, y)
        row.icon:SetTexture(spell.icon)
        row.name:SetText(spell.name)
        row:Show()
        y = y - ROW
    end
    return y
end

local function build()
    frame = ns.Skin.CreateFrame("panel", "OrganonActionBarRecap", UIParent)
    if type(frame.Inset) == "table" then frame.Inset:Hide() end
    if ButtonFrameTemplate_HideButtonBar then pcall(ButtonFrameTemplate_HideButtonBar, frame) end
    if frame.SetTitle then
        pcall(frame.SetTitle, frame, L["Sync Action Bars"])
    elseif type(frame.NineSlice) == "table" and frame.NineSlice.Text then
        frame.NineSlice.Text:SetText(L["Sync Action Bars"])     -- where SettingsFrameTemplate keeps its title
    end
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    if UISpecialFrames then table.insert(UISpecialFrames, "OrganonActionBarRecap") end   -- Esc closes it

    local holder = CreateFrame("Frame", nil, frame)
    holder:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN, -34)
    holder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -MARGIN, 44)
    local _
    _, list = ns.Widgets.Scroll(holder)
    local close = ns.Skin.CreateButton(frame, CLOSE or L["Close"], 110, 22)
    close:SetPoint("BOTTOM", frame, "BOTTOM", 0, 14)
    close:SetScript("OnClick", function() frame:Hide() end)
end

-- changes = { { slot, was = { name, icon }, now = the same or nil, gone = true when it is on none of the bars now } }
-- missing, macros = { { name, icon } }
function Recap.Show(changes, missing, macros)
    missing, macros = missing or {}, macros or {}
    if (#changes == 0 and #missing == 0 and #macros == 0) or not ns.db.convenience.syncRecap then return end
    if not frame then build() end
    for _, row in ipairs(pool) do row:Hide() end
    for _, row in ipairs(spells) do row:Hide() end
    if list.removed then list.removed:Hide() end
    if list.changed then list.changed:Hide() end
    if list.missing then list.missing:Hide() end
    if list.macros then list.macros:Hide() end
    used, listed = 0, 0
    local removed, changed = {}, {}
    for _, change in ipairs(changes) do table.insert(change.gone and removed or changed, change) end
    local y = 0
    if #removed > 0 then y = addRows(removed, header("removed", L["No Longer on These Bars"], y)) - 8 end
    if #changed > 0 then y = addRows(changed, header("changed", L["Changed, Still on Another Button"], y)) - 8 end
    if #missing > 0 then y = addSpells(missing, header("missing", L["In Your Spellbook, Not on Your Bars"], y)) - 8 end
    if #macros > 0 then y = addSpells(macros, header("macros", L["Macros With Spells You Haven't Learned"], y)) end
    frame:SetSize(WIDTH, 84 + math.min(-y + 8, MOST * ROW + 76))
    frame:Show()
    list:Remeasure()
end

function Recap.GetFrame() return frame end
