-- Akos: two switches, on a page under AddOns in Blizzard's Options, and /akos.
local _, ns = ...
local L = ns.L

local Options = {}
ns.Options = Options

local CLICKS_HELP = L["Left-click: magic or curse. Right-click: poison or disease. Shift: the lighter cast. Middle: Anti-Venom. Control on your own square: potions and racials. Move the squares in Edit Mode."]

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

local function setSolo(on)
    ns.db.solo = on
    ns.Block.Apply()
end

function Options.Register()
    SLASH_ORGANONAKOS1 = "/akos"
    SlashCmdList["ORGANONAKOS"] = function(text)
        if (text or ""):lower():match("solo") then
            setSolo(not ns.db.solo)
            ns:Print(ns.db.solo and L["Your square shows outside a group."] or L["Your square hides outside a group."])
            return
        end
        ns.Block.SetEnabled(not ns.db.enabled)
        ns:Print(ns.db.enabled and L["On."] or L["Off."])
        if ns.db.enabled and not (ns.Block.plan and next(ns.Block.plan.ownTypes)) then
            ns:Print(L["Nothing to remove yet: no spell, item or racial for it. The squares appear once you have one."])
        end
    end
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
    help:SetPoint("TOPLEFT", 24, -130)
    help:SetWidth(520)
    help:SetJustifyH("LEFT")
    help:SetText(CLICKS_HELP)
    check(canvas, L["Show Removal Squares"], L["One square for each group member, lit when you can remove their debuff."], -48,
        function() return ns.db.enabled end, ns.Block.SetEnabled)
    check(canvas, L["Show While Solo"], L["Keeps your own square up outside a group."], -82,
        function() return ns.db.solo end, setSolo)
    canvas.OnCommit, canvas.OnDefault, canvas.OnRefresh = function() end, function() end, function() end
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(canvas, L["Organon: Akos"]))
end
