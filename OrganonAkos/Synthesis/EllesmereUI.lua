-- Akos, EllesmereUI skin: a flat bar, and EllesmereUI's own panel colour, border and font through its public skinning
-- API (SKINNING_API.md), so they follow the player's theme. Nothing of its code or art is here. EllesmereUI can also
-- switch this off, under its third-party skins.
local ADDON_NAME, ns = ...

local S

local function paint(square)
    if S.GetPanelColor then square.back:SetColorTexture(S.GetPanelColor()) end
    square.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
    if S.Panel then
        local edge = CreateFrame("Frame", nil, square)
        edge:SetAllPoints(square)
        edge:EnableMouse(false)
        S.Panel(edge, { noBg = true })
    end
    if S.Font then S.Font(square.name) end
end

ns.Synthesis.Add({
    addon = "EllesmereUI",
    Paint = paint,
    Apply = function(ready)
        local eui = _G.EllesmereUI
        if not (eui and eui.RegisterSkin) then return end
        eui.RegisterSkin(ADDON_NAME, function(api)
            S = api
            ready()
        end)
    end,
})
