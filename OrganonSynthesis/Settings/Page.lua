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

organon.SettingsUI.AddPage(L["Synthesis"], function(content)
    local stack = organon.Widgets.Stack(content, { x = 8, y = -8 })
    stack:Section(L["Flavour"])
    stack:Dropdown(L["Make Room Overlay"], ns.FLAVOURS, ns.GetFlavour, ns.SetFlavour, true, {
        desc = L["The look of the Make Room Overlay:\n* Blizzard: action bar slots\n* FlareUI: round slots with a bronze rim\n* EllesmereUI: its own item slots, in your theme and font"],
        tip = L["A choice other than Blizzard applies only while that addon is loaded."],
        default = "Blizzard", defaultValue = "blizzard", reload = true, preview = preview,
    })
end, organon.L["Interface"], L["Match Organon to the interface you use."])
