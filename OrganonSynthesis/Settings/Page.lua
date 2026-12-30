-- Synthesis: its page in Organon's settings window.
local _, ns = ...
local organon = ns.organon
if not (organon and organon.SettingsUI and organon.Widgets and organon.Preview) then return end
local L = ns.L

local CELL, GAP = 36, 6
local ICONS = { "INV_Misc_Bone_HumanSkull_01", "INV_Misc_Bone_ElfSkull_01", "INV_Misc_Rune_01" }

-- one sample slot, built once on its own frame in one look
local function build(slot, flavour)
    slot.built = true
    slot.icon = slot:CreateTexture(nil, "ARTWORK")
    slot.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    if flavour == "FlareUI" then
        ns.flavours.FlareUI.Orb(slot, CELL, { slot.icon })
        return
    end
    local back = slot:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    if flavour == "EllesmereUI" then
        -- a likeness of its item slot: square icon, one pixel black border
        back:SetColorTexture(0, 0, 0, 1)
        slot.icon:SetPoint("TOPLEFT", 1, -1)
        slot.icon:SetPoint("BOTTOMRIGHT", -1, 1)
        return
    end
    back:SetAtlas("UI-HUD-ActionBar-IconFrame-Background")
    slot.icon:SetPoint("TOPLEFT", 2, -2)
    slot.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    local art = slot:CreateTexture(nil, "OVERLAY", nil, 1)
    art:SetAllPoints()
    art:SetAtlas("UI-HUD-ActionBar-IconFrame")
end

local preview = organon.Preview.New(function(canvas)
    local flavour = ns.GetFlavour()
    local x = math.floor((canvas.width - (#ICONS * CELL + (#ICONS - 1) * GAP)) / 2)
    for i, icon in ipairs(ICONS) do
        local slot = canvas:Object(flavour .. i, "Frame")
        slot:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", x + (i - 1) * (CELL + GAP), -4)
        slot:SetSize(CELL, CELL)
        if not slot.built then build(slot, flavour) end
        slot.icon:SetTexture("Interface\\Icons\\" .. icon)
    end
    return CELL + 8
end)

-- two of the Extended window's filter toggles, one ticked and one not
local ROLES = { "groupfinder-icon-role-large-tank", "groupfinder-icon-role-large-heal" }
local function buildToggle(toggle, index, eui)
    toggle.built = true
    local icon = toggle:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetAtlas(ROLES[index])
    local box = toggle:CreateTexture(nil, "ARTWORK", nil, 2)
    box:SetPoint("CENTER", toggle, "BOTTOMLEFT", 3, 4)
    local check = toggle:CreateTexture(nil, "ARTWORK", nil, 3)
    check:SetPoint("CENTER", box, "CENTER")
    if eui then
        box:SetSize(12, 12)
        box:SetColorTexture(0.02, 0.02, 0.02, 1)
        check:SetSize(6, 6)
        check:SetColorTexture(0.05, 0.82, 0.62, 1)     -- EllesmereUI's default accent
    else
        box:SetSize(19, 19)
        box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
        check:SetSize(19, 19)
        check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    end
    check:SetShown(index == 1)
end

local lfgPreview = organon.Preview.New(function(canvas)
    local flavour = ns.GetLFGFlavour()
    for i = 1, #ROLES do
        local toggle = canvas:Object(flavour .. i, "Frame")
        toggle:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", math.floor(canvas.width / 2) - 34 + (i - 1) * 40, -4)
        toggle:SetSize(26, 26)
        if not toggle.built then buildToggle(toggle, i, flavour == "EllesmereUI") end
    end
    return 40
end)

organon.SettingsUI.AddPage(L["Synthesis"], function(content)
    local stack = organon.Widgets.Stack(content, { x = 8, y = -8 })
    stack:Section(L["Flavour"])
    stack:Dropdown(L["Make Room Overlay Flavour"], ns.FLAVOURS, ns.GetFlavour, ns.SetFlavour, true, {
        desc = L["How the Make Room Overlay looks. What it does stays the same:\n* Blizzard: action bar slots, as Organon comes\n* FlareUI: round slots with a bronze rim\n* EllesmereUI: its own item slots, in your theme and font\nThe overlay itself is turned on under Bags & Looting."],
        tip = L["FlareUI and EllesmereUI apply only while that addon is loaded. Otherwise the overlay keeps Blizzard's look."],
        default = "Blizzard", defaultValue = "blizzard", reload = true, preview = preview,
    })
    stack:Dropdown(L["Looking For Group Flavour"], ns.LFG_FLAVOURS, ns.GetLFGFlavour, ns.SetLFGFlavour, true, {
        desc = L["How the parts Synodia adds to the Looking For Group window look:\n* Blizzard: as Synodia comes\n* EllesmereUI: the filters, the Players list and the categories match its Looking For Group skin"],
        tip = L["Needs Synodia and EllesmereUI, with EllesmereUI's own Looking For Group skin on."],
        default = "Blizzard", defaultValue = "blizzard", reload = true, preview = lfgPreview,
    })
end, organon.L["Interface"], L["Match Organon to the interface you use."])
