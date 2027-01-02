-- Organon: the settings window, laid out like Blizzard's own Settings: the menu on the left, one scrolling list of
-- options per header in the middle, and an Info Panel on the right that explains the option under the pointer, with a
-- live preview where the option has one. Each page under a header is a bar in that header's list: its name in the menu
-- jumps to the bar, and the menu marks the page the list is scrolled to.
-- Pages register with ns.SettingsUI.AddPage (Category.lua); a page's build(content) runs once, the first time its list
-- opens. The look (frame, menu, bars, rows) comes from Skin/Themes.lua.
--
-- Blizzard's own Settings window cannot be dragged, so Organon opens this one instead. Esc > Options >
-- AddOns > Organon keeps a launcher button for it.
-- Template and atlas names are unverified on the Forever 16001 client; each has a plain fallback.
local _, ns = ...
local L = ns.L

local Window = {}
ns.SettingsWindow = Window

local WIDTH, HEIGHT = 1220, 724
local NAV_WIDTH, NAV_INSET = 199, 24      -- the list, and the room at its right
local ROW = 20           -- a list row
local FRAME_NAME = "OrganonSettingsFrame"
local DEFAULT_SECTION = "Organon"      -- the header of pages that name no section
local GAP = 16            -- between the list, the page and the Info Panel

local frame, nav, pageArea, infoArea
local pageTitle, pageDesc, pageDivider, defaultsButton
local reloadBar, reloadNeeded
local infoTitle, infoPath, infoBody, infoTip, infoPreview, infoPicture, infoTipLine, infoFactLine
local infoScroll, infoContent, shownInfo
local infoFacts = {}
local sections          -- built once: { { header, nodes = { node }, and once open: holder, scroll, content, height } }
local byKey = {}        -- page name -> its node: { name, build, section, and once built: bar, body, top }
local searchBox, resultsFrame
local openSection       -- the section whose list shows
local selected          -- name of the page the list is at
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
-- The right column, for the option under the pointer: its preview, its name in gold, where it is in the list, what it
-- does, then a short table (what it is set to now, its default, what it needs, whether it takes a reload) and a tip.
-- With no option to show it has the logo and what the open page is for. It scrolls when a text is long.
-- info = { title, desc, tip, default, reload, needs, isDisabled(), preview }; an option's row adds path and now(), its
-- value in words. preview is an ns.Preview.New(draw), redrawn each time (Settings/Preview.lua).
-- Texts may use `name` (shown in gold) and "* Name: what it does" lists (the name in gold).
local DEFAULT_TITLE = "Info Panel"
local DEFAULT_TEXT = "Point at any option to see what it does."

local LOGO = "Interface\\AddOns\\Organon\\Media\\logo.tga"
local GOLD_CODE = "|cffffd100"
local sticky            -- the last option with a preview on this page: it stays up after the pointer leaves

-- the picture at the top of the Info Panel while there is no preview to show: the logo
local function buildPicture(size)
    local holder = CreateFrame("Frame", nil, infoContent)
    holder:SetPoint("TOP", infoContent, "TOP", 0, 0)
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

local LABEL_WIDTH = 112       -- the table's left column

local function infoLabel(role, r, g, b)
    local label = ns.Skin.CreateLabel(infoContent, role, "")
    label:SetWordWrap(true)
    label:SetJustifyV("TOP")
    label:SetSpacing(3)
    if r then label:SetTextColor(r, g, b) end
    return label
end

local function infoLine()
    local line = infoContent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetColorTexture(0.5, 0.5, 0.5, 0.35)
    return line
end

local function buildInfoPanel()
    infoScroll, infoContent = ns.Widgets.Scroll(infoArea)
    infoPicture = buildPicture(250)
    infoPreview = CreateFrame("Frame", nil, infoContent)
    infoPreview:SetPoint("TOPLEFT", infoContent, "TOPLEFT", 0, 0)
    infoPreview:SetPoint("TOPRIGHT", infoContent, "TOPRIGHT", 0, 0)
    infoPreview:Hide()
    infoTitle = infoLabel("title")
    infoPath = infoLabel("small", 0.56, 0.53, 0.46)
    infoBody = infoLabel("body", 0.85, 0.85, 0.85)
    infoFactLine, infoTipLine = infoLine(), infoLine()
    for i = 1, 4 do
        infoFacts[i] = { label = infoLabel("heading"), value = infoLabel("body") }
        infoFacts[i].label:SetWidth(LABEL_WIDTH - 6)
    end
    infoTip = infoLabel("small", 0.81, 0.75, 0.63)
end

-- the table's rows: { label, value, warn }
local function factsOf(info)
    local facts = {}
    if info.now then facts[#facts + 1] = { L["Now"], info.now() } end
    if info.default then facts[#facts + 1] = { L["Default"], tostring(info.default) } end
    if info.needs then facts[#facts + 1] = { L["Needs"], info.needs, info.isDisabled and info.isDisabled() } end
    if info.reload then facts[#facts + 1] = { L["Takes Effect"], L["After a Reload"] } end
    return facts
end

function Window.SetInfo(info)
    if not infoTitle then return end
    if not info then
        local page = byKey[selected]
        info = { title = page and page.name or L[DEFAULT_TITLE],
            desc = page and ns.SettingsUI.GetDescription(page.name) or L[DEFAULT_TEXT], tip = page and L[DEFAULT_TEXT] }
    end
    if info.preview then sticky = info end
    local another = info ~= shownInfo
    shownInfo = info

    local shownPreview, height
    if info.preview then
        shownPreview, height = info.preview:Render(infoPreview)
        previews[info.preview] = shownPreview
    end
    for _, other in pairs(previews) do
        if other ~= shownPreview and other.Hide then other:Hide() end
    end
    if shownPreview then
        infoPreview:SetHeight(height)
        shownPreview:Show()
    end
    infoPreview:SetShown(shownPreview ~= nil)
    infoPicture:SetShown(not shownPreview)

    -- each piece hangs under the one above it, the full width of the panel
    local above, offset = infoContent, shownPreview and -(height + 14) or -(250 + 12)
    local corner = "TOP"
    local function under(piece, gap)
        piece:ClearAllPoints()
        piece:SetPoint("TOPLEFT", above, corner .. "LEFT", 0, offset - gap)
        piece:SetPoint("TOPRIGHT", above, corner .. "RIGHT", 0, offset - gap)
        piece:Show()
        above, corner, offset = piece, "BOTTOM", 0
    end
    infoTitle:SetText(info.title or "")
    under(infoTitle, 0)
    infoPath:SetText(info.path or "")
    if info.path then under(infoPath, 3) else infoPath:Hide() end
    infoBody:SetText(Window.Format(info.desc) or "")
    under(infoBody, 8)

    local facts = factsOf(info)
    infoFactLine:SetShown(#facts > 0)
    if #facts > 0 then under(infoFactLine, 12) end
    for i, row in ipairs(infoFacts) do
        local fact = facts[i]
        row.label:SetShown(fact ~= nil)
        row.value:SetShown(fact ~= nil)
        if fact then
            row.label:SetText(fact[1])
            row.value:SetText(fact[2])
            if fact[3] then row.value:SetTextColor(1, 0.6, 0.2) else row.value:SetTextColor(1, 1, 1) end
            local first = above == infoFactLine
            row.value:ClearAllPoints()
            row.value:SetPoint("TOPLEFT", above, "BOTTOMLEFT", first and LABEL_WIDTH or 0, first and -9 or -6)
            row.value:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, first and -9 or -6)
            row.label:ClearAllPoints()
            row.label:SetPoint("TOPRIGHT", row.value, "TOPLEFT", -6, 0)
            above = row.value
        end
    end

    local hasTip = info.tip and info.tip ~= ""
    infoTipLine:SetShown(hasTip and true or false)
    infoTip:SetShown(hasTip and true or false)
    if hasTip then
        infoTip:SetText(L["Tip:"] .. " " .. Window.Format(info.tip))
        infoTipLine:ClearAllPoints()
        infoTipLine:SetPoint("TOPLEFT", above, "BOTTOMLEFT", #facts > 0 and -LABEL_WIDTH or 0, -12)
        infoTipLine:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, -12)
        above, corner, offset = infoTipLine, "BOTTOM", 0
        under(infoTip, 8)
    end
    if another then infoScroll:SetVerticalScroll(0) end
    infoContent:Remeasure()
end

-- an option was changed: the panel shows its new value and preview
function Window.InfoChanged()
    if shownInfo and shownInfo.now then Window.SetInfo(shownInfo) end
end

-- what a page is for, while the pointer is on its name in the menu or on its bar
local function explainPage(target, name)
    local about = ns.SettingsUI.GetDescription(name)
    if not about then return end
    target:HookScript("OnEnter", function() Window.SetInfo({ title = name, desc = about, tip = L[DEFAULT_TEXT] }) end)
    target:HookScript("OnLeave", function() Window.ClearInfo() end)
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
    -- where Blizzard's pages have it, for the open list
    defaultsButton = ns.Widgets.Button(pageArea, L["Defaults"], 96, 22)
    defaultsButton:SetPoint("TOPRIGHT", pageArea, "TOPRIGHT", -36, -12)
    defaultsButton:SetScript("OnClick", function()
        ns.Sounds.Play("click")
        StaticPopup_Show("ORGANON_RESET_PAGE", openSection.header, nil, Window.ResetRows(openSection))
    end)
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
        local section = sectionFor(page.section or DEFAULT_SECTION)
        local node = { name = page.name, build = page.build, section = section }
        byKey[page.name] = node
        table.insert(section.nodes, node)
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
    explainPage(row, node.name)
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
            header:SetScript("OnClick", function()
                ns.Sounds.Play("click")
                Window.Select(section.nodes[1].name)
            end)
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

-- The lists ------------------------------------------------------------------------------------
local BAR_GAP = 4         -- between a bar and its first option
local jumpedTo            -- where the last jump put the list: until it is scrolled away, the page jumped to stays marked

local function isFolded(node)
    return #node.section.nodes > 1 and ns.db.collapsed[node.name] == true
end

-- how far a list can scroll
local function scrollRange(section)
    return math.max(0, section.height - (section.scroll:GetHeight() or 0))
end

-- puts the bars and the options under them one below the other
local function layoutList(section)
    if not section.built then return end
    local y = -4
    for _, node in ipairs(section.nodes) do
        node.top = -y
        node.bar:ClearAllPoints()
        node.bar:SetPoint("TOPLEFT", section.content, "TOPLEFT", 8, y)
        node.bar:SetPoint("TOPRIGHT", section.content, "TOPRIGHT", -8, y)
        y = y - node.barHeight
        local folded = isFolded(node)
        if node.bar.SetOpen then node.bar:SetOpen(not folded) end
        node.body:SetShown(not folded)
        if folded then
            y = y - 5
        else
            local height = node.body.stack and node.body.stack:Height() or 0
            node.body:ClearAllPoints()
            node.body:SetPoint("TOPLEFT", section.content, "TOPLEFT", 0, y - BAR_GAP)
            node.body:SetPoint("TOPRIGHT", section.content, "TOPRIGHT", 0, y - BAR_GAP)
            node.body:SetHeight(math.max(1, height))
            y = y - BAR_GAP - height - 10
        end
    end
    section.height = -y
    section.content:Fit(section.height)
end

-- the list was scrolled: mark the page at its top, or the last one once it can't go further
local function onScroll(section, offset)
    if section ~= openSection or not section.built or type(offset) ~= "number" then return end
    if jumpedTo and math.abs(offset - jumpedTo) < 1 then return end
    jumpedTo = nil
    local at = section.nodes[1]
    for _, node in ipairs(section.nodes) do
        if node.top <= offset + 40 then at = node end
    end
    local range = scrollRange(section)
    if range > 0 and offset >= range - 1 then at = section.nodes[#section.nodes] end
    if at.name ~= selected then
        selected = at.name
        Window.RefreshNav()
    end
end

-- a page's options, under its bar; "selected" names the page meanwhile, for the search index
local function buildNode(node)
    local content = node.section.content
    if #node.section.nodes > 1 then
        node.bar = ns.Theme.SectionBar(content, node.name)
        node.bar:SetScript("OnClick", function()
            ns.Sounds.Play("click")
            ns.db.collapsed[node.name] = not isFolded(node) or nil
            layoutList(node.section)
        end)
        node.barHeight = 30
        explainPage(node.bar, node.name)
    else
        -- the only page of its header: nothing to fold, so a plain title
        node.bar = ns.Theme.SectionTitle(content, node.name)
        node.barHeight = 28
    end
    node.body = CreateFrame("Frame", nil, content)
    node.body.Remeasure = function() layoutList(node.section) end     -- its height changed
    local before = selected
    selected = node.name
    local ok, err = pcall(node.build, node.body)
    if not ok then geterrorhandler()(err) end
    selected = before
end

local function buildList(section)
    if section.holder then return end
    section.holder = CreateFrame("Frame", nil, pageArea)
    section.holder:Hide()
    section.scroll, section.content = ns.Widgets.Scroll(section.holder)
    section.scroll:HookScript("OnVerticalScroll", function(_, offset) onScroll(section, offset) end)
    for _, node in ipairs(section.nodes) do buildNode(node) end
    section.built = true
    layoutList(section)
end

-- what the Defaults button puts back
function Window.ResetRows(section)
    local rows = {}
    for _, node in ipairs(section.nodes) do
        for _, row in ipairs(node.body.stack and node.body.stack.rows or {}) do rows[#rows + 1] = row end
    end
    return rows
end

-- bring every option of the open list up to date: one may depend on another
function Window.Refresh()
    if not (openSection and openSection.built) then return end
    for _, node in ipairs(openSection.nodes) do
        if node.body.stack then node.body.stack:Refresh() end
    end
end

-- the header: title, description, rule; returns how far down the list starts
local function layoutHeader(section)
    local description = ns.SettingsUI.GetDescription(section.header)
    local titleX = 7
    local titleY, dividerY = description and -12 or -22, description and -66 or -50
    pageTitle:ClearAllPoints()
    pageTitle:SetPoint("TOPLEFT", pageArea, "TOPLEFT", titleX, titleY)
    pageTitle:SetText(section.header)
    pageDesc:ClearAllPoints()
    pageDesc:SetPoint("TOPLEFT", pageArea, "TOPLEFT", titleX, -40)
    pageDesc:SetPoint("TOPRIGHT", pageArea, "TOPRIGHT", -20, -40)
    pageDesc:SetText(description or "")
    pageDesc:SetShown(description ~= nil)
    ns.Theme.PlaceDivider(pageDivider, pageArea, dividerY)
    section.holder:ClearAllPoints()
    section.holder:SetPoint("TOPLEFT", pageArea, "TOPLEFT", 0, dividerY - 8)
    section.holder:SetPoint("BOTTOMRIGHT", pageArea, "BOTTOMRIGHT", 0, 0)
end

-- shows a header's list, where it was last scrolled to
local function openList(section)
    buildList(section)
    for _, other in ipairs(sections) do
        if other ~= section and other.holder then other.holder:Hide() end
    end
    local another = section ~= openSection
    openSection = section
    if another then resetInfo() end
    layoutHeader(section)
    section.holder:Show()
    defaultsButton:SetShown(#Window.ResetRows(section) > 0)
    Window.Refresh()
    Window.RefreshNav()
    if resultsFrame and resultsFrame:IsShown() then        -- picked in the menu while the search results were up
        resultsFrame:Hide()
        if searchBox then searchBox:SetText("") end
    end
end

-- Opens the list a page is in and jumps to it, or to an option "at" so far below the top of the page's options.
function Window.Select(name, at)
    ensureBuilt()
    local node = byKey[name]
    if not node then return end
    selected = node.name
    ns.db.collapsed[node.name] = nil        -- a page that is jumped to unfolds
    openList(node.section)
    layoutList(node.section)
    local function jump()
        if selected ~= node.name or openSection ~= node.section then return end
        local target = at and (node.top + node.barHeight + BAR_GAP + at - 8) or (node.top - 4)
        jumpedTo = math.min(target, scrollRange(node.section))
        node.section.scroll:SetVerticalScroll(jumpedTo)
    end
    jump()
    -- a list that was just built has its size, and with it its scroll range, a frame later
    if C_Timer and C_Timer.After then C_Timer.After(0, jump) end
end

function Window.Selected() return selected end

-- Search ---------------------------------------------------------------------------------------
-- Typing in the box above the menu shows every option whose title, text, section or page holds the words; clicking a
-- result jumps to the option. Every list is built (hidden) the first time, so each option is known.
local resultRows = {}
local ROW_H = 36

function Window.BuildAll()
    for _, section in ipairs(sections or {}) do buildList(section) end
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
        Window.Select(row.entry.page, row.entry.at)
        -- light the option up for a moment, so the eye finds it
        local plate = row.entry.plate
        plate:SetHot(true)
        if C_Timer and C_Timer.After then
            C_Timer.After(1.5, function() if not plate:IsMouseOver() then plate:SetHot(false) end end)
        end
    end)
    resultRows[i] = row
    return row
end

function Window.Search(text)
    if not (frame and resultsFrame) then return end
    text = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then
        resultsFrame:Hide()
        if openSection then openList(openSection) end
        return
    end
    Window.BuildAll()
    for _, section in ipairs(sections) do section.holder:Hide() end
    defaultsButton:Hide()
    local words = {}
    for word in text:gmatch("%S+") do words[#words + 1] = word end
    local found = 0
    for _, entry in ipairs(ns.Widgets.index) do
        if matches(entry, words) and found < 40 then
            found = found + 1
            local row = resultRow(found)
            row.entry = entry
            row.title:SetText(entry.title or "")
            row.path:SetText(byKey[entry.page].section.header .. " > " .. entry.page
                .. (entry.section and (" > " .. entry.section) or ""))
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
    if name then
        Window.Select(name)
    elseif openSection then
        openList(openSection)
    else
        for _, section in ipairs(sections) do
            if section.nodes[1] then
                selected = section.nodes[1].name
                openList(section)
                break
            end
        end
    end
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
