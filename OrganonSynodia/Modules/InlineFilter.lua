-- Synodia: the Inline Filter. One Filter button in the band under the Group Browser's Category and Activity
-- dropdowns (a strip of Blizzard's own art that is there with or without a listing). It uses the same button
-- Blizzard's Professions window uses for its Filter, and opens a menu in the gear menu's look:
--   Groups > the group filters, Players > roles and Classes > every class, Reset. (Playstyle and No bosses defeated are in the gear menu only.)
-- In the Extended window there is room to show the filters themselves, so the button gives way to a row of toggles in
-- that band: the group filters over the Groups list, the player filters over the Players list.
-- Nothing of Blizzard's layout or functions is changed. Both off by default: the button is
-- OrganonSynodiaDB.inlineFilter and only for the normal window, the toggles are OrganonSynodiaDB.filterToggles and only
-- for the Extended window.
local _, ns = ...
local L = ns.L

local Inline = {}
ns.InlineFilter = Inline

local GROUP_ROWS = {
    { "tankAvailable", L["Tank role available"] },
    { "healerAvailable", L["Healer role available"] },
    { "damageAvailable", L["Damage role available"] },
    { "hasTank", L["Has tank"] },
    { "hasHealer", L["Has healer"] },
}
local PLAYER_ROLES = { { "tank", L["Tank"] }, { "healer", L["Healer"] }, { "damage", L["Damage"] } }

local function className(class)
    local names = _G.LOCALIZED_CLASS_NAMES_MALE
    local name = names and names[class]
    if name then return name end
    return class:sub(1, 1) .. class:sub(2):lower()
end

local function refreshResponse() return MenuResponse and MenuResponse.Refresh end

local function addClasses(menu)
    local F = ns.Filters
    menu:CreateButton(L["Select all"], function() F.SetAllClasses(true); return refreshResponse() end)
    menu:CreateButton(L["Unselect all"], function() F.SetAllClasses(false); return refreshResponse() end)
    menu:CreateDivider()
    for _, class in ipairs(F.CLASSES) do
        menu:CreateCheckbox(className(class), function() return F.ClassEnabled(class) end,
            function() F.SetClass(class, not F.ClassEnabled(class)); return refreshResponse() end)
    end
end

-- The menu, built fresh each time it opens, so every box shows the filters as they are now.
function Inline.BuildMenu(root)
    local F = ns.Filters

    local groups = root:CreateButton(L["Groups"])
    for _, row in ipairs(GROUP_ROWS) do
        local key = row[1]
        groups:CreateCheckbox(row[2], function() return F.GetGroup(key) end,
            function() F.SetGroup(key, not F.GetGroup(key)); return refreshResponse() end)
    end

    local players = root:CreateButton(L["Players"])
    for _, row in ipairs(PLAYER_ROLES) do
        local key = row[1]
        players:CreateCheckbox(row[2], function() return F.GetPlayerRole(key) end,
            function() F.SetPlayerRole(key, not F.GetPlayerRole(key)); return refreshResponse() end)
    end
    players:CreateDivider()
    addClasses(players:CreateButton(L["Classes"]))

    root:CreateDivider()
    root:CreateButton(L["Reset filters"], function() F.ResetInline() end)
end

local button, row

local function extendedOn() return ns.ExtendedWindow and ns.ExtendedWindow.IsOn() end

local function label() return L["Filter"] end

Inline.Label = label

-- True when none of this menu's filters is on. The button's red X (the one Professions shows) appears when this is false.
function Inline.IsDefault() return ns.Filters.InlineCount() == 0 end

local function centreText()
    local text = button and button.Text
    if text and text.ClearAllPoints then
        text:ClearAllPoints()
        text:SetPoint("LEFT", button, "LEFT", 12, 0)
        if text.SetJustifyH then text:SetJustifyH("LEFT") end
    end
end

function Inline.Refresh()
    if row then row:Refresh() end
    if not button then return end
    if button.SetDefaultText then button:SetDefaultText(label()) elseif button.SetText then button:SetText(label()) end
    if button.ValidateResetState then button:ValidateResetState() end
    centreText()
end

-- The toolbar: the stock Category dropdown, Activity dropdown and refresh button sit in one row under the title.
-- The Filter button takes the refresh button's old place, the refresh button moves in beside the gear, and the
-- Activity dropdown gives up exactly the width the Filter button needs. Nothing is replaced, only re-anchored.
-- The frames are found by position, so no private field names are relied on.
local GAP = 8
local FILTER_WIDTH = 75
local SHIFT = 18   -- the whole row moves this far to the left

local function toolbar(browse)
    local bar, gear = browse.BarTop, _G.LFGBrowseFrameOptionsButton
    if not (bar and bar.GetTop and gear and gear.GetRight and browse.GetChildren) then return end
    local barTop, found = bar:GetTop(), {}
    if not barTop then return end
    for _, child in ipairs({ browse:GetChildren() }) do
        if child ~= button and child ~= row and child ~= gear and child ~= browse.ScrollBox
           and child ~= browse.SendMessageButton and child ~= browse.GroupInviteButton
           and child.IsShown and child:IsShown()
           and child.GetLeft and child.GetTop and child.GetWidth then
            local left, top, width = child:GetLeft(), child:GetTop(), child:GetWidth()
            if left and top and width and width < 400 and top >= barTop and top - barTop < 80 then
                found[#found + 1] = child
            end
        end
    end
    if #found ~= 3 then return end
    table.sort(found, function(x, y) return x:GetLeft() < y:GetLeft() end)
    return found[1], found[2], found[3], gear
end

function Inline.Place()
    local browse = _G.LFGBrowseFrame
    if not ((button or row) and browse and browse.ScrollBox) then return end
    local category, activity, refresh, gear = toolbar(browse)
    if not button and not category then return end
    if button then button:ClearAllPoints() end
    if not category then
        button:SetPoint("BOTTOMRIGHT", browse.ScrollBox, "TOPRIGHT", -26, 6)
        return
    end
    local frameTop, frameLeft, frameRight = browse:GetTop(), browse:GetLeft(), browse:GetRight()
    local refreshTop, gearLeft = refresh:GetTop(), gear:GetLeft()
    local categoryLeft, categoryTop = category:GetLeft(), category:GetTop()
    local activityLeft, activityTop = activity:GetLeft(), activity:GetTop()
    local refreshWidth = refresh:GetWidth()
    if not (frameTop and frameLeft and frameRight and refreshTop and gearLeft and categoryLeft and categoryTop
            and activityLeft and activityTop and refreshWidth) then return end
    -- in the Extended window the gear's place follows from the new width (its own position may not be updated yet)
    local extended = extendedOn()
    if extended then
        gearLeft = frameLeft + ns.ExtendedWindow.WIDTH - 12 - (gear:GetWidth() or 0)
    end

    -- Category and Activity: both shift left, so every control gets more room (offsets are from the frame's
    -- left edge, so running this again lands on the same spot)
    if not browse.synodiaShift then
        browse.synodiaShift = { category = categoryLeft - frameLeft, activity = activityLeft - frameLeft,
            gap = (activityLeft - categoryLeft) - category:GetWidth() }
    end
    local base = browse.synodiaShift
    local catX = base.category - SHIFT
    local gap = base.gap > 0 and base.gap or GAP
    local actX = catX + category:GetWidth() + gap
    category:ClearAllPoints()
    category:SetPoint("TOPLEFT", browse, "TOPLEFT", catX, categoryTop - frameTop)
    -- refresh: its right edge stops just left of the gear
    refresh:ClearAllPoints()
    refresh:SetPoint("TOPRIGHT", browse, "TOPLEFT", gearLeft - frameLeft + 5, refreshTop - frameTop)
    -- Filter: directly to the left of refresh, as high as the Activity dropdown
    if button then
        button:SetSize(FILTER_WIDTH, activity:GetHeight() or 24)
        button:SetPoint("RIGHT", refresh, "LEFT", -GAP, 0)
    end
    -- Activity: ends one gap before the Filter button; in the Extended window it fills up the Groups half
    local buttonLeft = gearLeft + 5 - refreshWidth - GAP - FILTER_WIDTH
    local width = buttonLeft - gap - (frameLeft + actX)
    if extended then width = ns.ExtendedWindow.LeftPaneRight() - actX end
    activity:ClearAllPoints()
    activity:SetPoint("TOPLEFT", browse, "TOPLEFT", actX, activityTop - frameTop)
    if width > 60 then activity:SetWidth(width) end
end

-- The Extended window's row of toggles. Each one is the role icon the list itself uses, with a checkbox on its corner
-- like the role buttons on Create Listing; an icon that is off is grey. Positions are from the window's top left.
local ROW_MIDDLE = -98               -- high enough that the checkboxes stay clear of your own listing, the first row below
local ICON, STEP, BOX = 22, 31, 19
local ICONS = { TANK = "groupfinder-icon-role-large-tank", HEALER = "groupfinder-icon-role-large-heal",
    DAMAGER = "groupfinder-icon-role-large-dps" }
local function groupToggle(key, role, tip)
    return { role = role, tip = tip, get = function() return ns.Filters.GetGroup(key) end,
        set = function(on) ns.Filters.SetGroup(key, on) end }
end
local function roleToggle(key, role, tip)
    return { role = role, tip = tip, get = function() return ns.Filters.GetPlayerRole(key) end,
        set = function(on) ns.Filters.SetPlayerRole(key, on) end }
end
local SECTIONS = {
    { x = 18, swapped = 400, text = L["Open roles"], groupToggle("tankAvailable", "TANK", L["Tank role available"]),
        groupToggle("healerAvailable", "HEALER", L["Healer role available"]),
        groupToggle("damageAvailable", "DAMAGER", L["Damage role available"]) },
    { x = 211, swapped = 593, text = L["Already has"], groupToggle("hasTank", "TANK", L["Has tank"]),
        groupToggle("hasHealer", "HEALER", L["Has healer"]) },
    { x = 400, swapped = 18, text = L["Roles"], roleToggle("tank", "TANK", L["Tank"]), roleToggle("healer", "HEALER", L["Healer"]),
        roleToggle("damage", "DAMAGER", L["Damage"]) },
}
local CLASSES_LEFT, CLASSES_WIDTH, CLASSES_SWAPPED = 547, 183, 165
-- (swapped: where each goes when Settings > Groups List puts the Groups on the right, so it stays over its own list)

-- worded like Blizzard's activity dropdown above: what it is for, the one class left on, or how many are
function Inline.ClassesText()
    local F = ns.Filters
    local on, last = 0, nil
    for _, class in ipairs(F.CLASSES) do
        if F.ClassEnabled(class) then on, last = on + 1, class end
    end
    if on == #F.CLASSES then return L["Filter by class"] end
    if on == 0 then return L["No classes selected"] end
    if on == 1 then return className(last) end
    return string.format(L["%d classes selected"], on)
end

local function createToggle(spec)
    local toggle = CreateFrame("Button", nil, row)
    toggle:SetSize(ICON, ICON)
    local icon = toggle:CreateTexture(nil, "ARTWORK", nil, 1)
    icon:SetAllPoints(toggle)
    icon:SetAtlas(ICONS[spec.role])
    local function corner(file, sublevel)
        local texture = toggle:CreateTexture(nil, "ARTWORK", nil, sublevel)
        texture:SetSize(BOX, BOX)
        texture:SetPoint("CENTER", toggle, "CENTER", -8, -7)
        texture:SetTexture("Interface\\Buttons\\" .. file)
        return texture
    end
    toggle.box = corner("UI-CheckBox-Up", 2)
    local check = corner("UI-CheckBox-Check", 3)
    local glow = corner("UI-CheckBox-Highlight", 4)
    glow:SetBlendMode("ADD")
    glow:Hide()
    toggle.check, toggle.glow = check, glow
    function toggle.Refresh()
        local on = spec.get()
        check:SetShown(on)
        icon:SetDesaturated(not on)
        icon:SetAlpha(on and 1 or 0.6)
    end
    toggle:SetHitRectInsets(-8, -2, -2, -6)      -- the checkbox sticks out of the icon and is clickable too
    toggle:SetScript("OnClick", function()
        local on = not spec.get()
        if PlaySound and SOUNDKIT then
            PlaySound(on and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        end
        spec.set(on)
    end)
    toggle:SetScript("OnEnter", function(self)
        glow:Show()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(spec.tip)
        GameTooltip:Show()
    end)
    toggle:SetScript("OnLeave", function() glow:Hide(); GameTooltip:Hide() end)
    return toggle
end

local function createRow(browse)
    row = CreateFrame("Frame", "OrganonSynodiaFilterRow", browse)
    row:SetPoint("TOPLEFT", browse, "TOPLEFT", 0, ROW_MIDDLE + 13)
    row:SetPoint("BOTTOMRIGHT", browse, "TOPRIGHT", 0, ROW_MIDDLE - 13)
    row:SetFrameLevel((browse.ScrollBox:GetFrameLevel() or 1) + 10)
    row.toggles, row.labels = {}, {}
    local swapped = ns.ExtendedWindow.GroupsOnRight()
    for _, section in ipairs(SECTIONS) do
        local text = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        text:SetPoint("LEFT", row, "LEFT", swapped and section.swapped or section.x, 0)
        text:SetText(section.text)
        row.labels[#row.labels + 1] = text
        for index, spec in ipairs(section) do
            local toggle = createToggle(spec)
            toggle:SetPoint("LEFT", text, "RIGHT", 12 + (index - 1) * STEP, 0)
            row.toggles[#row.toggles + 1] = toggle
        end
    end
    local classes = CreateFrame("DropdownButton", "OrganonSynodiaClassFilter", row, "WowStyle1DropdownTemplate")
    classes:SetPoint("LEFT", row, "LEFT", swapped and CLASSES_SWAPPED or CLASSES_LEFT, 0)
    classes:SetWidth(CLASSES_WIDTH)
    classes:SetupMenu(function(_, root) addClasses(root) end)
    row.classes = classes
    function row:Refresh()
        for _, toggle in ipairs(self.toggles) do toggle.Refresh() end
        classes:OverrideText(Inline.ClassesText())
    end
end

local function create()
    local browse = _G.LFGBrowseFrame
    if not (browse and browse.ScrollBox) then return false end
    if extendedOn() then
        createRow(browse)
        browse:HookScript("OnShow", function() Inline.Place(); C_Timer.After(0, Inline.Place) end)
        ns.Filters.OnChanged(Inline.Refresh)
        return true
    end
    local ok, made = pcall(CreateFrame, "DropdownButton", "OrganonSynodiaInlineFilter", browse, "WowStyle1FilterDropdownTemplate")
    if ok and made and made.SetupMenu then
        button = made
        button:SetupMenu(function(_, root) Inline.BuildMenu(root) end)
        if button.SetIsDefaultCallback then button:SetIsDefaultCallback(Inline.IsDefault) end
        if button.SetDefaultCallback then button:SetDefaultCallback(function() ns.Filters.ResetInline() end) end
    else
        -- no Professions-style dropdown template: a plain button that opens the same menu
        button = CreateFrame("Button", "OrganonSynodiaInlineFilter", browse, "UIPanelButtonTemplate")
        button:SetScript("OnClick", function(self)
            if MenuUtil and MenuUtil.CreateContextMenu then
                MenuUtil.CreateContextMenu(self, function(_, root) Inline.BuildMenu(root) end)
            end
        end)
    end
    button:SetSize(FILTER_WIDTH, 24)
    -- the template sizes itself to its text plus padding every time its menu is set up (resizeToText);
    -- that is what made the button jump wider on click, so it is switched off and the width stays fixed
    button.resizeToText = false
    button:SetWidth(FILTER_WIDTH)
    button:SetFrameLevel((browse:GetFrameLevel() or 1) + 10)
    browse:HookScript("OnShow", function() Inline.Place(); C_Timer.After(0, Inline.Place) end)
    ns.Filters.OnChanged(Inline.Refresh)
    return true
end

-- Whether the control for the current window is switched on: the toggles with Extended window, else the button.
function Inline.IsOn()
    local db = ns.db
    if not db then return false end
    if extendedOn() then return db.filterToggles == true end
    return db.inlineFilter == true
end

-- Shows or hides the button to match the setting; builds it the first time it is wanted.
function Inline.Update()
    if Inline.IsOn() then
        ns.GearMenu.Start()   -- the filtering hooks run for this feature too
        if not row and (extendedOn() or not button) then create() end
        local shown = row or button
        if row and button then button:Hide() end      -- Extended window was switched on since the button was made
        if shown then Inline.Place(); Inline.Refresh(); shown:Show() end
    else
        if button then button:Hide() end
        if row then row:Hide() end
    end
    -- Blizzard's line runs through the middle of the band, right where the toggles are
    local line = row and _G.LFGBrowseFrame.BarTop
    if line then line:SetAlpha(Inline.IsOn() and 0 or 1) end
end

function Inline.Start(attempt)
    attempt = attempt or 1
    if not Inline.IsOn() then return end
    Inline.Update()
    if not (button or row) and attempt < 10 then C_Timer.After(2, function() Inline.Start(attempt + 1) end) end
end
