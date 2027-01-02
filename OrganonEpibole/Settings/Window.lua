-- Epibole: without Organon, the options are in a window of its own, so it can stay open beside the spellbook. Blizzard's
-- Options has a page under AddOns with a button that opens it, and so does /epibole.
local _, ns = ...
if ns.organon then return end
local L = ns.L
local Kit, Casting = ns.Kit, ns.Casting

local Window = {}
ns.Window = Window

local FRAME_NAME = "OrganonEpiboleWindow"
local WIDTH, HEIGHT = 680, 600

-- each language is named in its own words, so those names are not translated
local LANGUAGES = {
    { id = "auto", label = L["Automatic"] }, { id = "enUS", label = "English" },
    { id = "ptBR", label = "Português (Brasil)" }, { id = "ptPT", label = "Português (Portugal)" },
    { id = "esES", label = "Español (España)" }, { id = "esMX", label = "Español (Latinoamérica)" },
}

local frame

ns.Host = {
    IsShown = function() return frame ~= nil and frame:IsShown() end,
    SetInfo = function(info, owner)
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        GameTooltip:SetText(info.title, 1, 1, 1)
        GameTooltip:AddLine(info.desc, nil, nil, nil, true)
        if info.tip then GameTooltip:AddLine(info.tip, 0.6, 0.6, 0.6, true) end
        GameTooltip:Show()
    end,
    ClearInfo = function() GameTooltip:Hide() end,
}

local function describe(target, info)
    target:HookScript("OnEnter", function(self) ns.Host.SetInfo(info, self) end)
    target:HookScript("OnLeave", ns.Host.ClearInfo)
end

-- Blizzard's thin scroll bar, shown only when there is something to scroll
local function scrollArea(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - 60, 1)
    scroll:SetScrollChild(content)
    local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
    bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, -3)
    bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 3)
    ScrollUtil.InitScrollFrameWithScrollBar(scroll, bar)
    scroll:HookScript("OnScrollRangeChanged", function(_, _, range) bar:SetShown((range or 0) > 0) end)
    return scroll, content
end

local function fill(content)
    local title = L["Cast on the Unit You Point At"]
    local check = CreateFrame("CheckButton", nil, content, "SettingsCheckboxTemplate")    -- the one of Blizzard's Options
    if type(check.HoverBackground) == "table" then check.HoverBackground:SetAlpha(0) end       -- made for a Blizzard list row, too wide here
    check:SetPoint("TOPLEFT", content, "TOPLEFT", 240, -6)
    check:SetChecked(Casting.IsEnabled())
    check:SetScript("OnClick", function(self)
        Kit.Click()
        ns.Page.SetEnabled(self:GetChecked() and true or false)
        content.box:Refresh()
    end)
    describe(check, { title = title,
        desc = L["While your pointer is on a unit frame, a nameplate or a character in the world, the keys and mouse buttons below cast on that unit, and your target stays as it is. Away from units, the same keys do what they always do. On nameplates and characters, healing spells leave their keys alone over enemies, attacks leave theirs alone over friends, and plain left and right clicks stay as they are."],
        tip = L["Clicks set in Blizzard's own Click Cast Bindings come first."] })
    Kit.Label(content, "heading", title):SetPoint("LEFT", content, "TOPLEFT", 8, -19)

    local language = CreateFrame("DropdownButton", nil, content, "WowStyle1DropdownTemplate")
    language:SetWidth(200)
    language:SetPoint("TOPLEFT", content, "TOPLEFT", 240, -40)
    language:SetupMenu(function(_, root)
        for _, item in ipairs(LANGUAGES) do
            root:CreateRadio(item.label, function() return ns.db.language == item.id end, function() ns.db.language = item.id end)
        end
    end)
    describe(language, { title = L["Language"],
        desc = L["The language Epibole is written in. Automatic follows your game. Words the game supplies, such as spell names, stay in your game's language. A change takes effect after a reload."] })
    Kit.Label(content, "heading", L["Language"]):SetPoint("LEFT", content, "TOPLEFT", 8, -53)

    local top = 80
    function content:Remeasure()
        if self.box then self:SetHeight(top + self.box:GetHeight()) end
    end
    content.box = ns.Page.Build(content, 8, -top)
    content:Remeasure()
end

local function create()
    frame = CreateFrame("Frame", FRAME_NAME, UIParent, "ButtonFrameTemplate")
    frame:Hide()
    ButtonFrameTemplate_HidePortrait(frame)
    ButtonFrameTemplate_HideButtonBar(frame)
    ButtonFrameTemplate_HideAttic(frame)
    frame:SetTitle(L["Organon: Epibole"])
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        ns.db.window = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    local at = ns.db.window or { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 }
    frame:SetPoint(at.point, UIParent, at.relPoint, at.x, at.y)
    table.insert(UISpecialFrames, FRAME_NAME)       -- Escape closes it
    local scroll, content = scrollArea(frame)
    scroll:SetPoint("TOPLEFT", frame.Inset, "TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", frame.Inset, "BOTTOMRIGHT", -26, 8)
    fill(content)
end

function ns.OpenSettings()
    if not frame then create() end
    if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
    frame:Show()
    ns.Page.Refresh()
end

function Window.GetFrame() return frame end

function Window.RegisterLauncher()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local canvas = CreateFrame("Frame")
    canvas:Hide()
    local title = Kit.Label(canvas, "title", L["Organon: Epibole"])
    title:SetPoint("TOPLEFT", 16, -16)
    local text = Kit.Label(canvas, "body", L["Epibole settings open in their own window, which you can move."])
    text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)
    local button = Kit.Button(canvas, L["Open Epibole settings"], 220, 28)
    button:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -18)
    button:SetScript("OnClick", ns.OpenSettings)
    canvas.OnCommit, canvas.OnDefault, canvas.OnRefresh = function() end, function() end, function() end
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(canvas, L["Organon: Epibole"]))
end
