-- Synodia, EllesmereUI skin. EllesmereUI skins Blizzard's window itself; this paints what
-- Synodia adds to it (the Filter button or toggle row, the Players list, the category column), so it all reads as one.
-- EllesmereUI's parts are drawn through its public skinning API. Synodia's frames are found by their global names.
local _, ns = ...

local LFG = {}

local HEADER = { 0.08, 0.08, 0.08, 0.92 }   -- the fill behind a list's header
local GOLD = { 0.95, 0.78, 0.32 }           -- and its title

local S
local done = setmetatable({}, { __mode = "k" })

-- true the first time it is asked about a thing
local function once(thing)
    if not thing or done[thing] then return false end
    done[thing] = true
    return true
end

local function accentCheck(check)
    local r, g, b = 0.05, 0.82, 0.62
    if S.GetAccentColor then r, g, b = S.GetAccentColor() end
    check:SetColorTexture(r, g, b, 1)
end

local checks = {}

-- a small dark box with a thin border, filled with the accent colour when the filter is on
local function skinToggle(toggle)
    if not (toggle.box and once(toggle)) then return end
    toggle.box:SetSize(12, 12)
    toggle.box:SetColorTexture(0.02, 0.02, 0.02, 1)
    toggle.check:SetSize(6, 6)
    accentCheck(toggle.check)
    checks[#checks + 1] = toggle.check
    toggle.glow:SetSize(12, 12)
    toggle.glow:SetColorTexture(1, 1, 1, 0.1)
    local edge = CreateFrame("Frame", nil, toggle)
    edge:SetAllPoints(toggle.box)
    edge:EnableMouse(false)
    S.Panel(edge, { noBg = true })
end

local function skinFilters()
    local button = _G.OrganonSynodiaInlineFilter
    if button and once(button) then S.Dropdown(button) end
    local row = _G.OrganonSynodiaFilterRow
    if not row then return end
    for _, label in ipairs(row.labels or {}) do
        if once(label) then S.Font(label) end
    end
    for _, toggle in ipairs(row.toggles or {}) do skinToggle(toggle) end
    if once(row.classes) then S.Dropdown(row.classes) end
end

-- Player names and comments keep Blizzard's font, which has every alphabet they may be written in.
local function skinRow(row)
    if not once(row) then return end
    local back, highlight = row.ResultBG, row.Highlight
    if row.CategoryLabel then
        if back then
            back:SetAlpha(0)
            local fill = row:CreateTexture(nil, "BACKGROUND")
            fill:SetColorTexture(HEADER[1], HEADER[2], HEADER[3], HEADER[4])
            fill:SetAllPoints(back)
        end
        if highlight then highlight:SetColorTexture(1, 1, 1, 0.05) end
        S.Font(row.CategoryLabel, GOLD[1], GOLD[2], GOLD[3])
        return
    end
    local atlas = back and back.GetAtlas and back:GetAtlas()
    if type(atlas) == "string" and atlas:lower():find("button-list-", 1, true) then back:SetAlpha(0) end
    if highlight then highlight:SetColorTexture(1, 1, 1, 0.1) end
    if row.Selected then row.Selected:SetColorTexture(1, 1, 1, 0.15) end
    for _, region in ipairs({ row:GetRegions() }) do
        if region.GetObjectType and region:GetObjectType() == "FontString"
            and region ~= row.Name and region ~= row.Comment then
            S.Font(region)
        end
    end
end

-- EllesmereUI ends Blizzard's list on the line above the footer; the Players list beside it ends at the same height.
local function level()
    local browse, box = _G.LFGBrowseFrame, _G.OrganonSynodiaPlayersScrollBox
    local beside = browse and browse.ScrollBox
    if not (box and beside) then return end
    local want, have = beside:GetBottom(), box:GetBottom()
    if not (want and have) or math.abs(want - have) < 0.5 then return end
    for i = 1, box:GetNumPoints() do
        local point, relativeTo, relativePoint, x, y = box:GetPoint(i)
        if point == "BOTTOMRIGHT" then
            box:SetPoint(point, relativeTo, relativePoint, x, y + (want - have))
            return
        end
    end
end

local function skinPlayers()
    local box = _G.OrganonSynodiaPlayersScrollBox
    if not box then return end
    if once(box) then
        box:SetClipsChildren(true)
        hooksecurefunc(box, "Update", function() box:ForEachFrame(skinRow) end)
        local beside = _G.LFGBrowseFrame and _G.LFGBrowseFrame.ScrollBox
        if beside then hooksecurefunc(beside, "SetPoint", function() C_Timer.After(0, level) end) end
    end
    box:ForEachFrame(skinRow)
    local bar = _G.OrganonSynodiaPlayersScrollBar
    if once(bar) then S.ScrollBar(bar) end
    level()
end

local function skinCategories()
    local column = _G.OrganonSynodiaCategories
    if not column then return end
    if once(column) then
        if column.NineSlice and S.FadeNineSlice then S.FadeNineSlice(column.NineSlice) end
        S.Panel(column, { inset = true })
    end
    local view = _G.LFGListingFrame and _G.LFGListingFrame.CategoryView
    for _, button in ipairs(view and view.CategoryButtons or {}) do
        if button.Icon and once(button) then
            local edge = CreateFrame("Frame", nil, button)
            edge:SetAllPoints(button.Icon)
            edge:EnableMouse(false)
            S.Panel(edge, { noBg = true })
        end
    end
end

function LFG.Paint()
    if not S then return end
    skinFilters()
    skinPlayers()
    skinCategories()
end

-- Synodia builds its pieces as Blizzard's window appears, so painting waits a moment: once on the next frame, and
-- once more after EllesmereUI's own delayed pass has moved the list.
local function soon()
    C_Timer.After(0, LFG.Paint)
    C_Timer.After(0.2, LFG.Paint)
end

local hooked, watch = false, nil
local function hook()
    local window = _G.LFGParentFrame
    if hooked or not (window and _G.LFGBrowseFrame and _G.LFGListingFrame) then return end
    hooked = true
    if watch then watch:UnregisterEvent("ADDON_LOADED") end
    window:HookScript("OnShow", soon)
    _G.LFGBrowseFrame:HookScript("OnShow", soon)
    _G.LFGListingFrame:HookScript("OnShow", soon)
    if _G.LFGListingCategorySelection_UpdateCategoryButtons then
        hooksecurefunc("LFGListingCategorySelection_UpdateCategoryButtons", soon)
    end
    soon()
end

local function start(skin)
    S = skin
    if S.OnLooksChanged then
        S.OnLooksChanged(function() for _, check in ipairs(checks) do accentCheck(check) end end)
    end
    -- Blizzard loads the window only when it is first wanted
    watch = CreateFrame("Frame")
    watch:RegisterEvent("ADDON_LOADED")
    watch:SetScript("OnEvent", hook)
    hook()
end

-- not while its own Looking For Group skin is switched off
local function ready()
    local eui = _G.EllesmereUI
    if not (eui and eui.RegisterSkin) then return false end
    local style = eui.GetBlizzWindowStyle and eui.GetBlizzWindowStyle("lfg")
    return style ~= "off" and style ~= "blizzard"
end

-- listed under this name in EllesmereUI: Blizzard Skins+ > Window Skins > Third-Party Addons
local function apply() _G.EllesmereUI.RegisterSkin("OrganonSynodia", start) end

-- a likeness of a filter toggle for the settings preview: a small dark box, in its default accent when ticked
local function sample(toggle, box, check)
    box:SetSize(12, 12)
    box:SetColorTexture(0.02, 0.02, 0.02, 1)
    check:SetSize(6, 6)
    check:SetColorTexture(0.05, 0.82, 0.62, 1)
end

ns.Synthesis.Add({ addon = "EllesmereUI", Ready = ready, Apply = apply, Sample = sample })
