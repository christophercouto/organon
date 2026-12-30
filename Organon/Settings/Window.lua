-- Organon: the settings window, laid out like Blizzard's own Settings: a page list on the
-- left, the page in the middle (its title and description on top, then its sections) and an Info Panel
-- on the right that explains the option under the pointer, with a live preview where the option has one.
-- Pages register with ns.SettingsUI.AddPage (Category.lua); a page's build(content) runs once, the first
-- time it opens. The look (frame, list, plates) comes from Skin/Themes.lua.
--
-- Blizzard's own Settings window cannot be dragged, so Organon opens this one instead. Esc > Options >
-- AddOns > Organon keeps a launcher button for it.
-- Template and atlas names are unverified on the Forever 16001 client; each has a plain fallback.
local _, ns = ...
local L = ns.L

local Window = {}
ns.SettingsWindow = Window

local WIDTH, HEIGHT = 1180, 724
local NAV_WIDTH, NAV_INSET = 199, 24      -- the list, and the room at its right
local ROW = 20           -- a list row
local FRAME_NAME = "OrganonSettingsFrame"
local DEFAULT_SECTION = "Organon"      -- the header of pages that name no section
local GAP = 16            -- between the list, the page and the Info Panel

local frame, nav, pageArea, infoArea
local pageTitle, pageDesc, pageDivider
local reloadBar, reloadNeeded
local infoTitle, infoMeta, infoBody, infoTip, infoPreview, infoPicture, infoTipLine
local sections          -- built once: { { header, nodes = { node } } }
local byKey = {}
local selected          -- name of the open page
local pageFrames = {}   -- name -> { holder, content, built }
local previews = {}     -- preview -> its frame

local function isTable(value) return type(value) == "table" end

local function savePosition()
    local point, _, relPoint, x, y = frame:GetPoint()
    if point then ns.db.window = { point = point, relPoint = relPoint, x = x, y = y } end
end

local function restorePosition()
    local pos = ns.db.window
    frame:ClearAllPoints()
    if pos and pos.point then
        frame:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

local function makeMovable(target)
    target:EnableMouse(true)
    target:RegisterForDrag("LeftButton")
    target:SetScript("OnDragStart", function() frame:StartMoving() end)
    target:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        savePosition()
    end)
end

-- The Info Panel ---------------------------------------------------------------------------
-- The right column: a preview (or, when the option has none, the logo) on top, then the
-- option's name in gold, a short grey meta line (its default, "Needs a reload", what it needs), the description
-- and, under a thin line, a tip.
-- info = { title, desc, tip, default, reload, needs, isDisabled(), preview }. preview is an ns.Preview.New(draw),
-- redrawn each time (Settings/Preview.lua).
-- Texts may use `name` (shown in gold) and "* Name: what it does" lists (the name in gold).
local DEFAULT_TITLE = "Info Panel"
local DEFAULT_TEXT = "Point at any option to see what it does."

local LOGO = "Interface\\AddOns\\Organon\\Media\\logo.tga"
local GOLD_CODE = "|cffffd100"
local sticky            -- the last option with a preview on this page: it stays up after the pointer leaves

-- the picture at the top of the Info Panel while an option has no preview of its own: the logo
local function buildPicture(size)
    local holder = CreateFrame("Frame", nil, infoArea)
    holder:SetPoint("TOP", infoArea, "TOP", 0, 0)
    holder:SetSize(size, size)
    local art = holder:CreateTexture(nil, "ARTWORK")
    art:SetPoint("CENTER")
    art:SetSize(size, size)
    art:SetTexture(LOGO)
    return holder
end

function Window.Format(text)
    if not text then return text end
    text = text:gsub("`([^`]+)`", GOLD_CODE .. "%1|r")
    text = ("\n" .. text):gsub("\n%* ([^:\n|]+):", "\n* " .. GOLD_CODE .. "%1|r:"):sub(2)
    return text
end

local function metaLine(info)
    local parts = {}
    if info.default then parts[#parts + 1] = string.format(L["Default: %s"], info.default) end
    if info.reload then parts[#parts + 1] = L["Needs a reload"] end
    local text = table.concat(parts, ". ")
    if info.needs then
        local need = string.format(L["Needs %s on"], info.needs)
        if info.isDisabled and info.isDisabled() then need = "|cffff9933" .. need .. "|r" end
        text = text ~= "" and (text .. ". " .. need) or need
    end
    return text ~= "" and text or nil
end

local function buildInfoPanel()
    infoPicture = buildPicture(ns.Theme.layout.infoWidth)
    infoPreview = CreateFrame("Frame", nil, infoArea)
    infoPreview:SetPoint("TOPLEFT", infoArea, "TOPLEFT", 0, 0)
    infoPreview:SetPoint("TOPRIGHT", infoArea, "TOPRIGHT", 0, 0)
    infoPreview:SetHeight(1)
    infoPreview:Hide()
    infoTitle = ns.Skin.CreateLabel(infoArea, "title", L[DEFAULT_TITLE])
    infoMeta = ns.Skin.CreateLabel(infoArea, "small", "")
    infoMeta:SetWordWrap(true)
    infoMeta:SetJustifyV("TOP")
    infoMeta:SetTextColor(0.56, 0.53, 0.46)
    infoBody = ns.Skin.CreateLabel(infoArea, "body", L[DEFAULT_TEXT])
    infoBody:SetWordWrap(true)
    infoBody:SetJustifyV("TOP")
    infoBody:SetSpacing(3)
    infoBody:SetTextColor(0.85, 0.85, 0.85)
    infoTipLine = infoArea:CreateTexture(nil, "ARTWORK")      -- a thin line over the tip
    infoTipLine:SetHeight(1)
    infoTipLine:SetColorTexture(0.5, 0.5, 0.5, 0.35)
    infoTip = ns.Skin.CreateLabel(infoArea, "small", "")
    infoTip:SetWordWrap(true)
    infoTip:SetJustifyV("TOP")
    infoTip:SetSpacing(2)
    infoTip:SetTextColor(0.81, 0.75, 0.63)
end

function Window.SetInfo(info)
    if not infoTitle then return end
    info = info or {}
    if info.preview then sticky = info end
    local shownPreview, height
    if info.preview then
        shownPreview, height = info.preview:Render(infoPreview)
        previews[info.preview] = shownPreview
    end
    for _, other in pairs(previews) do
        if other ~= shownPreview and other.Hide then other:Hide() end
    end
    local top
    if shownPreview then
        infoPreview:SetHeight(height)
        infoPreview:Show()
        shownPreview:Show()
        infoPicture:Hide()
        top = infoPreview
    else
        infoPreview:SetHeight(1)
        infoPreview:Hide()
        infoPicture:Show()
        top = infoPicture
    end
    infoTitle:ClearAllPoints()
    infoTitle:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 2, -12)
    infoTitle:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT", -2, -12)
    infoTitle:SetText(info.title or L[DEFAULT_TITLE])
    local meta = metaLine(info)
    infoMeta:ClearAllPoints()
    infoMeta:SetPoint("TOPLEFT", infoTitle, "BOTTOMLEFT", 0, -3)
    infoMeta:SetPoint("TOPRIGHT", infoTitle, "BOTTOMRIGHT", 0, -3)
    infoMeta:SetText(meta or "")
    infoMeta:SetShown(meta ~= nil)
    infoBody:ClearAllPoints()
    local above = meta and infoMeta or infoTitle
    infoBody:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, meta and -6 or -8)
    infoBody:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, meta and -6 or -8)
    infoBody:SetText(Window.Format(info.desc) or (info.title and "" or L[DEFAULT_TEXT]))
    local hasTip = info.tip and info.tip ~= ""
    infoTipLine:ClearAllPoints()
    infoTipLine:SetPoint("TOPLEFT", infoBody, "BOTTOMLEFT", 0, -10)
    infoTipLine:SetPoint("TOPRIGHT", infoBody, "BOTTOMRIGHT", 0, -10)
    infoTipLine:SetShown(hasTip and true or false)
    infoTip:ClearAllPoints()
    infoTip:SetPoint("TOPLEFT", infoTipLine, "BOTTOMLEFT", 0, -6)
    infoTip:SetPoint("TOPRIGHT", infoTipLine, "BOTTOMRIGHT", 0, -6)
    infoTip:SetText(hasTip and (L["Tip:"] .. " " .. Window.Format(info.tip)) or "")
end

-- The pointer left an option: an option with a preview stays up; otherwise the resting text.
function Window.ClearInfo()
    Window.SetInfo(sticky)
end

-- a new page starts from the resting text
local function resetInfo()
    sticky = nil
    Window.SetInfo(nil)
end

-- The frame ----------------------------------------------------------------------------------
local function createFrame()
    local layout = ns.Theme.layout
    frame = ns.Theme.CreateFrame(FRAME_NAME)
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:Hide()

    makeMovable(frame)
    if isTable(frame.TitleContainer) then makeMovable(frame.TitleContainer) end
    if UISpecialFrames then table.insert(UISpecialFrames, FRAME_NAME) end   -- Esc closes it

    -- Left: the page list. Middle: the page. Right: the Info Panel.
    nav = CreateFrame("Frame", nil, frame)
    nav:SetFrameLevel((frame:GetFrameLevel() or 0) + 2)
    nav:SetPoint("TOPLEFT", frame, "TOPLEFT", layout.navLeft, layout.navTop)
    nav:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", layout.navLeft, layout.bottom)
    nav:SetWidth(NAV_WIDTH)

    infoArea = CreateFrame("Frame", nil, frame)
    infoArea:SetFrameLevel((frame:GetFrameLevel() or 0) + 2)
    infoArea:SetPoint("TOPRIGHT", frame, "TOPRIGHT", layout.pageRight, layout.navTop)
    infoArea:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", layout.pageRight, layout.bottom)
    infoArea:SetWidth(layout.infoWidth)

    pageArea = CreateFrame("Frame", nil, frame)
    pageArea:SetFrameLevel((frame:GetFrameLevel() or 0) + 2)
    pageArea:SetPoint("TOPLEFT", nav, "TOPRIGHT", GAP, 0)
    pageArea:SetPoint("BOTTOMRIGHT", infoArea, "BOTTOMLEFT", -GAP, 0)
    ns.Theme.InfoInset(frame, infoArea)

    -- Page header: title, description and a rule under them.
    pageTitle = pageArea:CreateFontString(nil, "ARTWORK", ns.Fonts.Get("pageTitle"))
    pageDesc = pageArea:CreateFontString(nil, "ARTWORK", ns.Fonts.Get("body"))
    pageDesc:SetJustifyH("LEFT")
    pageDesc:SetJustifyV("TOP")
    pageDesc:SetWordWrap(true)
    pageDesc:SetTextColor(0.8, 0.8, 0.8)
    pageDivider = ns.Theme.Divider(pageArea)
    buildInfoPanel()

    -- Close button, bottom right, like SettingsPanel.
    local close = ns.Widgets.Button(frame, CLOSE or L["Close"], 96, 22)
    close:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -22, 14)
    close:SetScript("OnClick", function() frame:Hide() end)

    -- Once an option that needs a reload has been changed, a note and a Reload Now button show along the window's
    -- bottom edge, beside Close, and stay until the interface reloads.
    reloadBar = CreateFrame("Frame", nil, frame)
    reloadBar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 22, 14)
    reloadBar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -130, 14)
    reloadBar:SetHeight(22)
    reloadBar:SetFrameLevel((frame:GetFrameLevel() or 0) + 2)
    local note = ns.Skin.CreateLabel(reloadBar, "body", L["Some changes need a reload to take effect."])
    note:SetPoint("LEFT", reloadBar, "LEFT", 0, 0)
    local reload = ns.Widgets.Button(reloadBar, L["Reload Now"], 120, 22)
    reload:SetPoint("LEFT", note, "RIGHT", 12, 0)
    reload:SetScript("OnClick", function()
        ns.Sounds.Play("click")
        if InCombatLockdown and InCombatLockdown() then
            ns:Print(L["Reload after combat ends."])
        elseif ReloadUI then
            ReloadUI()
        end
    end)
    reloadBar:Hide()

    frame:SetScript("OnShow", function()
        ns.Sounds.Play("open")
        if reloadNeeded then reloadBar:Show() end
    end)
    frame:SetScript("OnHide", function() ns.Sounds.Play("close") end)
end

-- The list: sections in the order their first page registered, the default one first -----------
local function buildSections()
    sections, byKey = {}, {}
    local byHeader = {}
    local function sectionFor(header)
        if not byHeader[header] then
            byHeader[header] = { header = header, nodes = {} }
            table.insert(sections, byHeader[header])
        end
        return byHeader[header]
    end
    sectionFor(DEFAULT_SECTION)
    for _, page in ipairs(ns.SettingsUI.GetPages()) do
        local node = { name = page.name, build = page.build, description = page.description }
        byKey[page.name] = node
        table.insert(sectionFor(page.section or DEFAULT_SECTION).nodes, node)
    end
    -- the bottom left header goes last, however early its pages registered
    local footer = byHeader[ns.SettingsUI.FOOTER]
    if footer then
        footer.footer = true
        for i, section in ipairs(sections) do
            if section == footer then table.remove(sections, i) break end
        end
        table.insert(sections, footer)
    end
end

local headers = {}      -- pool of section headers
local function sectionHeader(index)
    headers[index] = headers[index] or ns.Theme.Header(nav)
    return headers[index]
end

local function createRow(node)
    local row = ns.Theme.Row(nav, node.name)
    row:SetHeight(ROW)
    row:SetScript("OnClick", function()
        ns.Sounds.Play("click")
        Window.Select(node.name)
    end)
    node.row = row
    return row
end

-- Lay out the list: a header per section, a row per page under it.
function Window.RefreshNav()
    if not (frame and sections) then return end
    for _, node in pairs(byKey) do
        if node.row then node.row:Hide() end
    end
    for _, header in pairs(headers) do header:Hide() end
    local y, shown = -34, 0      -- the search box sits above the list
    for _, section in ipairs(sections) do
        if #section.nodes > 0 then
            shown = shown + 1
            local header = sectionHeader(shown)
            -- the footer hangs from the bottom of the list, everything else runs down from the top
            local corner, right = "TOPLEFT", "TOPRIGHT"
            if section.footer then
                corner, right = "BOTTOMLEFT", "BOTTOMRIGHT"
                y = 36 + #section.nodes * (ROW + 2)
            end
            header:ClearAllPoints()
            header:SetPoint("TOPLEFT", nav, corner, 0, y)
            header:SetPoint("TOPRIGHT", nav, right, -NAV_INSET, y)
            header.text:SetText(section.header)
            header:Show()
            y = y - 36
            for _, node in ipairs(section.nodes) do
                local row = node.row or createRow(node)
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", nav, corner, 0, y)
                row:SetPoint("TOPRIGHT", nav, right, -NAV_INSET, y)
                row:Show()
                ns.Theme.SetRowState(row, node.name == selected)
                y = y - ROW - 2
            end
            y = y - 14
        end
    end
end

-- The window is built on first use. If that fails, say what failed (and keep saying it) instead of leaving a half-built window
-- that breaks on every later click.
local buildError
local buildSearch      -- defined with the search, further down
local function ensureBuilt()
    if frame then return end
    local ok, err = pcall(function()
        createFrame()
        buildSections()
        buildSearch()
        restorePosition()
    end)
    if not ok then
        buildError = tostring(err)
        if geterrorhandler then geterrorhandler()(err) end
        if frame and frame.Hide then frame:Hide() end
    end
end

local function createPage(node)
    -- holder: positioned and shown. content: the scroll child the page builds into.
    local holder = CreateFrame("Frame", nil, pageArea)
    holder:Hide()
    local _, content = ns.Widgets.Scroll(holder)
    local page = { holder = holder, content = content, built = false }
    pageFrames[node.name] = page
    return page
end

-- the header: title, description, rule; returns how far down the page starts
local function layoutHeader(node, holder)
    local hasDesc = node.description ~= nil
    local titleX = 7
    local titleY, dividerY = hasDesc and -12 or -22, hasDesc and -84 or -50
    pageTitle:ClearAllPoints()
    pageTitle:SetPoint("TOPLEFT", pageArea, "TOPLEFT", titleX, titleY)
    pageTitle:SetText(node.name)
    pageDesc:ClearAllPoints()
    if hasDesc then
        pageDesc:SetPoint("TOPLEFT", pageArea, "TOPLEFT", titleX, -40)
        pageDesc:SetPoint("TOPRIGHT", pageArea, "TOPRIGHT", -20, -42)
        pageDesc:SetText(node.description)
        pageDesc:Show()
    else
        pageDesc:SetText("")
        pageDesc:Hide()
    end
    ns.Theme.PlaceDivider(pageDivider, pageArea, dividerY)
    holder:ClearAllPoints()
    holder:SetPoint("TOPLEFT", pageArea, "TOPLEFT", 0, dividerY - 8)
    holder:SetPoint("BOTTOMRIGHT", pageArea, "BOTTOMRIGHT", 0, 0)
end

-- builds a page's rows once; "selected" names the page meanwhile (sections remember their fold under it)
function Window.BuildPage(node, page)
    if page.built then return end
    page.built = true
    local before = selected
    selected = node.name
    local ok, err = pcall(node.build, page.content)
    if not ok then geterrorhandler()(err) end
    -- a page that used a Stack closes its last open section
    if page.content.stack then page.content.stack:EndSection() end
    selected = before
end

function Window.Select(name)
    ensureBuilt()
    local node = byKey[name]
    if not node then return end
    selected = node.name

    local page = pageFrames[node.name] or createPage(node)
    for other, otherPage in pairs(pageFrames) do
        if other ~= node.name then otherPage.holder:Hide() end
    end
    layoutHeader(node, page.holder)
    resetInfo()
    Window.BuildPage(node, page)
    page.holder:Show()
    if page.content.stack then page.content.stack:Refresh() end
    if page.content.Remeasure then page.content:Remeasure() end
    Window.RefreshNav()
end

function Window.Selected() return selected end

-- builds a page again (a section was folded or opened)
function Window.Rebuild(name)
    local page = pageFrames[name]
    if page then
        page.holder:Hide()
        pageFrames[name] = nil
        ns.Widgets.IndexForget(name)
    end
    Window.Select(name)
end

-- Search ---------------------------------------------------------------------------------------
-- Typing in the box above the page list shows every option whose title, text, section or page holds the
-- words; clicking a result opens its page. Every page is built (hidden) the first time, so each option is known.
local searchBox, resultsFrame
local resultRows = {}
local ROW_H = 36

function Window.BuildAll()
    for _, section in ipairs(sections or {}) do
        for _, node in ipairs(section.nodes) do
            local page = pageFrames[node.name] or createPage(node)
            Window.BuildPage(node, page)
        end
    end
end

local function matches(entry, words)
    local hay = ((entry.title or "") .. " " .. (entry.desc or "") .. " " .. (entry.section or "") .. " " ..
        (entry.page or "")):lower()
    for _, word in ipairs(words) do
        if not hay:find(word, 1, true) then return false end
    end
    return true
end

local function resultRow(i)
    if resultRows[i] then return resultRows[i] end
    local row = CreateFrame("Button", nil, resultsFrame)
    row:SetHeight(ROW_H)
    row:SetPoint("TOPLEFT", resultsFrame, "TOPLEFT", 8, -34 - (i - 1) * (ROW_H + 2))
    row:SetPoint("TOPRIGHT", resultsFrame, "TOPRIGHT", -8, -34 - (i - 1) * (ROW_H + 2))
    row.hover = row:CreateTexture(nil, "BACKGROUND")
    row.hover:SetAllPoints()
    ns.Atlas.Apply(row.hover, "nav-hover", 1, 1, 1, 0.10)
    row.hover:Hide()
    row.title = ns.Skin.CreateLabel(row, "heading", "")
    row.title:SetPoint("TOPLEFT", row, "TOPLEFT", 10, -4)
    row.path = ns.Skin.CreateLabel(row, "body", "")
    row.path:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 10, 4)
    row:SetScript("OnEnter", function() row.hover:Show() end)
    row:SetScript("OnLeave", function() row.hover:Hide() end)
    row:SetScript("OnClick", function()
        ns.Sounds.Play("click")
        if searchBox then searchBox:SetText("") end
        Window.Select(row.page)
    end)
    resultRows[i] = row
    return row
end

function Window.Search(text)
    if not (frame and resultsFrame) then return end
    text = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then
        resultsFrame:Hide()
        if selected then Window.Select(selected) end
        return
    end
    Window.BuildAll()
    for _, page in pairs(pageFrames) do page.holder:Hide() end
    local words = {}
    for word in text:gmatch("%S+") do words[#words + 1] = word end
    local found = 0
    for _, entry in ipairs(ns.Widgets.index) do
        if matches(entry, words) and found < 40 then
            found = found + 1
            local row = resultRow(found)
            row.page = entry.page
            row.title:SetText(entry.title or "")
            row.path:SetText(entry.page .. (entry.section and (" > " .. entry.section) or ""))
            row:Show()
        end
    end
    for i = found + 1, #resultRows do resultRows[i]:Hide() end
    resultsFrame.heading:SetText(found > 0 and L["%d found for \"%s\""]:format(found, text) or L["Nothing found."])
    pageTitle:SetText(L["Search"])
    pageDesc:SetText("")
    resultsFrame:Show()
end

buildSearch = function()
    resultsFrame = CreateFrame("Frame", nil, pageArea)
    resultsFrame:SetAllPoints(pageArea)
    resultsFrame:SetFrameLevel(pageArea:GetFrameLevel() + 5)
    resultsFrame.heading = ns.Skin.CreateLabel(resultsFrame, "body", "")
    resultsFrame.heading:SetPoint("TOPLEFT", resultsFrame, "TOPLEFT", 10, -90)
    resultsFrame:Hide()
    local ok, box = pcall(CreateFrame, "EditBox", nil, nav, "SearchBoxTemplate")
    if not (ok and type(box) == "table") then
        ok, box = pcall(CreateFrame, "EditBox", nil, nav, "InputBoxTemplate")
    end
    if not (ok and type(box) == "table") then return end
    box:SetSize(NAV_WIDTH - NAV_INSET - 6, 22)
    box:SetPoint("TOPLEFT", nav, "TOPLEFT", 8, -4)
    box:SetAutoFocus(false)
    box:SetScript("OnTextChanged", function(self) Window.Search(self:GetText()) end)
    box:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    searchBox = box
end

function Window.Show(name)
    ensureBuilt()
    if buildError then
        ns:Print(L["The settings window could not be built:"], buildError)
        return
    end
    -- Close Blizzard's Settings window if the launcher button was used.
    if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then
        pcall(HideUIPanel, SettingsPanel)
    end
    frame:Show()
    local first
    for _, section in ipairs(sections) do first = first or section.nodes[1] end
    Window.Select(name or selected or (first and first.name))
end

function Window.Toggle()
    ensureBuilt()
    if frame:IsShown() then frame:Hide() else Window.Show() end
end

-- An option that needs a reload calls this once it has changed.
function Window.NeedReload()
    reloadNeeded = true
    if reloadBar then reloadBar:Show() end
end

function Window.GetFrame() return frame end
function Window.IsShown() return frame ~= nil and frame:IsShown() end
