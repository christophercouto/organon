-- Akos: /akos, and without Organon a page under AddOns in Blizzard's Options. With Organon the page is in its
-- window instead (OrganonPage.lua).
local _, ns = ...
local L = ns.L

local Options = {}
ns.Options = Options

local CLICKS_HELP = L["Choose what each click on a square casts. Automatic follows your class: left for magic or curse, right for poison or disease, Shift for the lighter cast, middle for Anti-Venom. Potions and racials only work on your own square. Move the squares in Edit Mode."]

local CLICK_NAMES = {
    left = L["Left-Click"], right = L["Right-Click"], middle = L["Middle-Click"],
    shiftLeft = L["Shift + Left-Click"], shiftRight = L["Shift + Right-Click"], shiftMiddle = L["Shift + Middle-Click"],
    ctrlLeft = L["Control + Left-Click"], ctrlRight = L["Control + Right-Click"],
}

-- a cast in the player's words
local function castName(casts, key)
    local cast = key and casts[key]
    if not cast then return L["Nothing"] end
    local name = cast.value
    if cast.kind == "item" then
        name = C_Item.GetItemNameByID(cast.id) or cast.value
    elseif type(cast.value) == "number" then
        name = C_Spell.GetSpellName(cast.value) .. " (" .. L["Rank 1"] .. ")"
    end
    return name
end
Options.CastName, Options.CLICK_NAMES = castName, CLICK_NAMES

local function clickRow(canvas, click, y)
    local text = canvas:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    text:SetPoint("LEFT", canvas, "TOPLEFT", 24, y - 13)
    text:SetText(CLICK_NAMES[click])
    local drop = CreateFrame("DropdownButton", nil, canvas, "WowStyle1DropdownTemplate")
    drop:SetWidth(240)
    drop:SetPoint("TOPLEFT", canvas, "TOPLEFT", 260, y)
    drop:SetupMenu(function(_, root)
        local plan, class = ns.Block.Plan()
        local function picked() return (ns.db.clicks[class] or {})[click] end
        local function radio(label, key)
            root:CreateRadio(label, function() return picked() == key end, function() ns.Block.SetClick(click, key) end)
        end
        radio(L["Automatic"] .. " (" .. castName(plan.casts, plan.auto[click]) .. ")", nil)
        radio(L["Nothing"], "none")
        for _, key in ipairs(plan.order) do radio(castName(plan.casts, key), key) end
    end)
    return drop
end

local function check(canvas, label, tip, y, get, set)
    local box = CreateFrame("CheckButton", nil, canvas, "SettingsCheckboxTemplate")
    box:SetPoint("TOPLEFT", canvas, "TOPLEFT", 260, y)
    box:SetChecked(get())
    box:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
    box:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(label, 1, 1, 1)
        GameTooltip:AddLine(tip, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    box:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local text = canvas:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    text:SetPoint("LEFT", canvas, "TOPLEFT", 24, y - 13)
    text:SetText(label)
    return box
end

-- each language is named in its own words, so those names are not translated
local LANGUAGES = {
    { id = "auto", label = L["Automatic"] }, { id = "enUS", label = "English" },
    { id = "ptBR", label = "Português (Brasil)" }, { id = "ptPT", label = "Português (Portugal)" },
    { id = "esES", label = "Español (España)" }, { id = "esMX", label = "Español (Latinoamérica)" },
}

-- how the squares look, shown only where there is an interface to match
local APPEARANCE = { { id = "auto", label = L["Automatic"] }, { id = "blizzard", label = L["Blizzard"] } }
Options.APPEARANCE = APPEARANCE

local function appearanceRow(canvas, help)
    local drop = CreateFrame("DropdownButton", nil, canvas, "WowStyle1DropdownTemplate")
    drop:SetWidth(240)
    drop:SetPoint("TOPLEFT", help, "BOTTOMLEFT", 236, -52)
    drop:SetupMenu(function(_, root)
        for _, item in ipairs(APPEARANCE) do
            root:CreateRadio(item.label, function() return ns.db.appearance == item.id end, function() ns.db.appearance = item.id end)
        end
    end)
    drop:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["Square Appearance"], 1, 1, 1)
        GameTooltip:AddLine(L["Automatic makes the squares match your interface addon. A change takes effect after a reload."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    drop:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local text = canvas:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    text:SetPoint("LEFT", drop, "LEFT", -236, 0)
    text:SetText(L["Square Appearance"])
end

-- under the help text. With Organon installed the choice is on its Locale page instead.
local function languageRow(canvas, help)
    local drop = CreateFrame("DropdownButton", nil, canvas, "WowStyle1DropdownTemplate")
    drop:SetWidth(240)
    drop:SetPoint("TOPLEFT", help, "BOTTOMLEFT", 236, -16)
    drop:SetupMenu(function(_, root)
        for _, item in ipairs(LANGUAGES) do
            root:CreateRadio(item.label, function() return ns.db.language == item.id end, function() ns.db.language = item.id end)
        end
    end)
    drop:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["Language"], 1, 1, 1)
        GameTooltip:AddLine(L["The language Akos is written in. Automatic follows your game. Words the game supplies, such as spell names, stay in your game's language. A change takes effect after a reload."], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    drop:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local text = canvas:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    text:SetPoint("LEFT", drop, "LEFT", -236, 0)
    text:SetText(L["Language"])
end

local function setSolo(on)
    ns.db.solo = on
    ns.Block.Apply()
end
Options.SetSolo = setSolo

function Options.Changed() end      -- the settings window, if there is one to bring up to date

function Options.Register()
    SLASH_ORGANONAKOS1 = "/akos"
    SlashCmdList["ORGANONAKOS"] = function(text)
        if (text or ""):lower():match("solo") then
            setSolo(not ns.db.solo)
            ns:Print(ns.db.solo and L["Your square shows outside a group."] or L["Your square hides outside a group."])
            Options.Changed()
            return
        end
        ns.Block.SetEnabled(not ns.db.enabled)
        ns:Print(ns.db.enabled and L["On."] or L["Off."])
        Options.Changed()
        if ns.db.enabled and not (ns.Block.plan and next(ns.Block.plan.ownTypes))
            and not (ns.db.target and ns.Block.enemy and next(ns.Block.enemy.types)) then
            ns:Print(L["Nothing to remove yet: no spell, item or racial for it. The squares appear once you have one."])
        end
    end
    if ns.organon then return end
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local canvas = CreateFrame("Frame")
    canvas:Hide()
    local title = canvas:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(L["Organon: Akos"])
    local line = canvas:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    line:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    line:SetText(L["Debuff Removal"])
    local help = canvas:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    help:SetPoint("TOPLEFT", 24, -440)
    help:SetWidth(520)
    help:SetJustifyH("LEFT")
    help:SetText(CLICKS_HELP)
    check(canvas, L["Show Removal Squares"], L["One square for each group member, lit when you can remove their debuff."], -48,
        function() return ns.db.enabled end, ns.Block.SetEnabled)
    check(canvas, L["Show While Solo"], L["Keeps your own square up outside a group."], -82,
        function() return ns.db.solo end, setSolo)
    check(canvas, L["Show Target Square"], L["A square for your enemy target, lit when it has a buff you can remove."], -116,
        function() return ns.db.target end, ns.Block.SetTarget)
    local drops = {}
    for i, click in ipairs(ns.Spells.CLICKS) do drops[i] = clickRow(canvas, click, -156 - (i - 1) * 34) end
    if not OrganonDB then languageRow(canvas, help) end
    if ns.Synthesis.Available() then appearanceRow(canvas, help) end
    -- spells learned and items picked up since the page was last open
    local function refresh()
        for _, drop in ipairs(drops) do drop:GenerateMenu() end
    end
    canvas:SetScript("OnShow", refresh)
    canvas.OnCommit, canvas.OnRefresh = function() end, refresh
    canvas.OnDefault = function()
        ns.db.clicks, ns.db.targetClicks = {}, {}
        ns.Block.Apply()
        refresh()
    end
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(canvas, L["Organon: Akos"]))
end
