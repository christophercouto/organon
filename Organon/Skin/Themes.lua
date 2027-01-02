-- Organon: the look of the settings window: Blizzard's own Settings window (its frame template, brown category
-- headers and list rows), drawn from Blizzard's textures and atlases. Window.lua and Widgets.lua call these.
--
--   Theme.layout                    numbers the window lays out by
--   Theme.CreateFrame(name)         the window frame
--   Theme.InfoInset(frame, info)    the inset behind the Info Panel
--   Theme.Header(nav)               a menu header, a button with .text; it does not light up, as Blizzard's do not
--   Theme.Row(nav, name)            a list row with .text
--   Theme.SetRowState(row, active)
--   Theme.Divider(pageArea)         the rule under the page title; Theme.PlaceDivider moves it
--   Theme.SectionBar(parent, text)  a page's bar in the list; bar:SetOpen(open)
--   Theme.SectionTitle(parent, text)  a plain white title
--   Theme.RowPlate(parent)          an option row
local _, ns = ...
local L = ns.L

local Theme = {
    layout = { navLeft = 18, navTop = -76, bottom = 46, pageRight = -22, infoWidth = 290 },
}
ns.Theme = Theme

local function isTable(value) return type(value) == "table" end

function Theme.CreateFrame(name)
    local frame, template = ns.Skin.CreateFrame("panel", name, UIParent)
    if template == "SettingsFrameTemplate" then
        -- Blizzard's SettingsFrameTemplate: flat panel, nine-slice border, title and close button.
        if isTable(frame.Inset) then frame.Inset:Hide() end
        if ButtonFrameTemplate_HideButtonBar then pcall(ButtonFrameTemplate_HideButtonBar, frame) end
    elseif not template then
        local bg = frame:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.08, 0.06, 0.04, 0.95)
        local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        close:SetScript("OnClick", function() frame:Hide() end)
    end
    if frame.SetTitle then pcall(frame.SetTitle, frame, L["Organon"]) end

    -- The rounded inner border Blizzard lays over the content area.
    frame.innerFrame = frame:CreateTexture(nil, "OVERLAY")
    if ns.Atlas.Apply(frame.innerFrame, "settings-inner", 0, 0, 0, 0) then
        frame.innerFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 17, -64)
    else
        frame.innerFrame:Hide()
    end
    return frame
end

function Theme.Header(nav)
    local header = CreateFrame("Button", nil, nav)
    header:SetHeight(30)
    header.bg = header:CreateTexture(nil, "ARTWORK")
    header.atlas = ns.Atlas.Apply(header.bg, "nav-header", 0.18, 0.12, 0.05, 0.9)
    if header.atlas then header.bg:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0) else header.bg:SetAllPoints() end
    header.text = header:CreateFontString(nil, "OVERLAY", ns.Fonts.Get("navHeader"))
    header.text:SetPoint("LEFT", header, "LEFT", 20, -1)
    return header
end

function Theme.Row(nav, name)
    local row = CreateFrame("Button", nil, nav)
    row.active = row:CreateTexture(nil, "BACKGROUND")
    row.active:SetAllPoints()
    ns.Atlas.Apply(row.active, "nav-active", 0.8, 0.6, 0.1, 0.25)
    row.active:Hide()
    row.hover = row:CreateTexture(nil, "HIGHLIGHT")
    row.hover:SetAllPoints()
    ns.Atlas.Apply(row.hover, "nav-hover", 1, 1, 1, 0.10)
    row.text = ns.Skin.CreateLabel(row, "heading", name)    -- gold, like Blizzard's category buttons
    row.text:SetPoint("LEFT", row, "LEFT", 22, 0)
    return row
end

function Theme.SetRowState(row, active)
    if active then row.active:Show() else row.active:Hide() end
    local font = _G[ns.Fonts.Get(active and "body" or "heading")]   -- white when open, gold otherwise
    if font then row.text:SetFontObject(font) end
end

function Theme.Divider(pageArea)
    local divider = pageArea:CreateTexture(nil, "ARTWORK")
    divider.isAtlas = ns.Atlas.Apply(divider, "settings-divider", 0.5, 0.4, 0.2, 0.8)
    if not divider.isAtlas then divider:SetHeight(1) end
    Theme.PlaceDivider(divider, pageArea, -50)
    return divider
end

-- the rule under the page title: Blizzard's atlas hangs from the top centre, the plain one spans the page
function Theme.PlaceDivider(divider, pageArea, y)
    divider:ClearAllPoints()
    if divider.isAtlas then
        divider:SetPoint("TOP", pageArea, "TOP", 0, y)
    else
        divider:SetPoint("TOPLEFT", pageArea, "TOPLEFT", 0, y)
        divider:SetPoint("TOPRIGHT", pageArea, "TOPRIGHT", 0, y)
    end
end

-- the Info Panel: the edge of Blizzard's own inset round plain dark, without the inset's marble texture
function Theme.InfoInset(frame, info)
    local ok, inset = pcall(CreateFrame, "Frame", nil, frame, "InsetFrameTemplate")
    if ok and isTable(inset) then
        inset:SetFrameLevel((frame:GetFrameLevel() or 0) + 1)
        inset:SetPoint("TOPLEFT", info, "TOPLEFT", -10, 10)
        inset:SetPoint("BOTTOMRIGHT", info, "BOTTOMRIGHT", 8, -8)
        if isTable(inset.Bg) then inset.Bg:SetColorTexture(0, 0, 0, 0.35) end
    end
end

-- a page's bar, the one Blizzard's Key Bindings page folds its lists with: the plus and minus are part of its right end
function Theme.SectionBar(parent, text)
    local bar = CreateFrame("Button", nil, parent)
    bar:SetHeight(30)
    local function piece(name)
        local texture = bar:CreateTexture(nil, "BACKGROUND")
        ns.Atlas.Apply(texture, name, 0.08, 0.08, 0.08, 0.9)
        return texture
    end
    local left, right, middle = piece("bar-left"), piece("bar-closed"), piece("bar-middle")
    left:SetPoint("TOPLEFT")
    right:SetPoint("TOPRIGHT")
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
    middle:SetPoint("TOPRIGHT", right, "TOPLEFT")
    ns.Skin.CreateLabel(bar, "heading", text):SetPoint("LEFT", bar, "LEFT", 21, 2)
    function bar:SetOpen(open) ns.Atlas.Apply(right, open and "bar-open" or "bar-closed", 0.08, 0.08, 0.08, 0.9) end
    return bar
end

-- the white title Blizzard's settings pages put over a group of options
function Theme.SectionTitle(parent, text)
    local title = CreateFrame("Frame", nil, parent)
    title:SetHeight(28)
    ns.Skin.CreateLabel(title, "section", text):SetPoint("TOPLEFT", 0, 0)
    return title
end

-- an option row: bare, lit by a soft white wash under the pointer (Blizzard's list highlight)
function Theme.RowPlate(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:EnableMouse(true)
    row.hover = row:CreateTexture(nil, "BACKGROUND")
    row.hover:SetAllPoints()
    ns.Atlas.Apply(row.hover, "nav-hover", 1, 1, 1, 0.10)
    row.hover:Hide()
    function row:SetHot(on) self.hover:SetShown(on) end
    return row
end
