-- Organon, FlareUI skin: each slot of the Make Room Overlay is a round "orb", the picture cropped to a
-- circle inside a bronze rim, like FlareUI's bag slots. Blizzard atlases only; the first pair the client has
-- is used, with a drawn bronze ring when it has neither.
local _, ns = ...

local STYLES = {
    { mask = "talents-node-circle-mask", rim = "talents-node-circle-gray", tint = { 0.92, 0.76, 0.52 }, iconFactor = 1.00 },
    { mask = "CircleMaskScalable", rim = "Azerite-Trait-Ring", iconFactor = 0.74 },
}
local FALLBACK_COLOR = { 0.50, 0.38, 0.21 }
local FALLBACK_BORDER = 3

local function atlasExists(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

local function rimStyle()
    for _, style in ipairs(STYLES) do
        if atlasExists(style.mask) and atlasExists(style.rim) then return style end
    end
end

-- Dresses `parent` (a frame `size` across) as an orb: every texture in `arts` is cropped to the circle and
-- centred at the icon size; the rim goes over them.
local function orb(parent, size, arts)
    local look = rimStyle()
    local iconSize = look and size * look.iconFactor or size - FALLBACK_BORDER * 2
    local mask = parent.CreateMaskTexture and parent:CreateMaskTexture()
    if type(mask) == "table" then mask:SetAtlas(look and look.mask or "CircleMaskScalable") end
    for _, art in ipairs(arts) do
        art:ClearAllPoints()
        art:SetPoint("CENTER", parent, "CENTER")
        art:SetSize(iconSize, iconSize)
        if type(mask) == "table" then
            mask:SetAllPoints(art)
            art:AddMaskTexture(mask)
        end
    end
    local rim
    if look then
        rim = parent:CreateTexture(nil, "OVERLAY", nil, 3)
        rim:SetAtlas(look.rim)
        if look.tint then rim:SetVertexColor(look.tint[1], look.tint[2], look.tint[3]) end
    else
        rim = parent:CreateTexture(nil, "BACKGROUND")
        rim:SetColorTexture(1, 1, 1)
        rim:SetVertexColor(FALLBACK_COLOR[1], FALLBACK_COLOR[2], FALLBACK_COLOR[3])
        local rimMask = parent.CreateMaskTexture and parent:CreateMaskTexture()
        if type(rimMask) == "table" then
            rimMask:SetAtlas("CircleMaskScalable")
            rimMask:SetAllPoints(rim)
            rim:AddMaskTexture(rimMask)
        end
    end
    rim:SetSize(size, size)
    rim:SetPoint("CENTER", parent, "CENTER")
    return rim
end

local done = setmetatable({}, { __mode = "k" })

local function dress(window)
    for _, cell in ipairs(window.Cells()) do
        if not done[cell] then
            done[cell] = true
            if cell.back then cell.back:Hide() end
            if cell.frame then cell.frame:Hide() end
            cell.hover:SetColorTexture(1, 1, 1, 0.2)
            orb(cell, cell:GetWidth(), { cell.icon, cell.hover, cell.armed })
        end
    end
end

ns.Synthesis.Add({
    addon = "FlareUI",
    Apply = function() ns.Synthesis.OnOverlay(dress) end,
    Sample = function(slot, size) orb(slot, size, { slot.icon }) end,
})
