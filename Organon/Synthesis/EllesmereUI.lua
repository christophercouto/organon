-- Organon, EllesmereUI skin: the Make Room Overlay is painted by EllesmereUI itself, through its public skinning API
-- (SKINNING_API.md), so it follows the player's theme and font. Nothing of its code or art is here. EllesmereUI can
-- also switch this off, under its third-party skins.
local ADDON_NAME, ns = ...

local done = setmetatable({}, { __mode = "k" })

local function skinCell(S, cell)
    if cell.back then cell.back:Hide() end
    if cell.frame then cell.frame:Hide() end
    cell.hover:SetColorTexture(1, 1, 1, 0.08)
    if S.ItemButton then
        S.ItemButton(cell, { icon = cell.icon })
    elseif S.SquareIcon then
        S.SquareIcon(cell.icon, cell)
    end
    if S.Font then
        S.Font(cell.count)
        S.Font(cell.price)
    end
end

local function dresser(S)
    return function(window)
        for _, cell in ipairs(window.Cells()) do
            if not done[cell] then
                done[cell] = true
                skinCell(S, cell)
            end
        end
        -- both are idempotent: EllesmereUI ignores a frame it has already painted
        local button = window.IncinerateButton()
        if button and S.Button then S.Button(button) end
        local free = window.FreeText()
        if free and S.Font then S.Font(free) end
    end
end

local function apply()
    local eui = _G.EllesmereUI
    if not (eui and eui.RegisterSkin) then return end
    eui.RegisterSkin(ADDON_NAME, function(S) ns.Synthesis.OnOverlay(dresser(S)) end)
end

-- a likeness of its item slot for the settings preview: square icon, one pixel black border
local function sample(slot)
    local back = slot:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0, 0, 0, 1)
    slot.icon:SetPoint("TOPLEFT", 1, -1)
    slot.icon:SetPoint("BOTTOMRIGHT", -1, 1)
end

ns.Synthesis.Add({ addon = "EllesmereUI", Apply = apply, Sample = sample })
