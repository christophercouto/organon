-- Akos, FlareUI skin: its bar texture, as FlareUI shares it with other addons, on a dark ground with a thin black border.
-- Nothing of its code or art is here.
local _, ns = ...

local BAR, PLAIN = "FlareUI Dark", "Interface\\TargetingFrame\\UI-StatusBar"

local function bar()
    local media = LibStub and LibStub("LibSharedMedia-3.0", true)
    return media and media:IsValid("statusbar", BAR) and media:Fetch("statusbar", BAR) or PLAIN
end

ns.Synthesis.Add({
    addon = "FlareUI",
    Apply = function(ready) ready() end,
    Paint = function(square)
        square.back:SetColorTexture(0, 0, 0, 0.7)
        square.fill:SetTexture(bar())
        ns.Synthesis.Edge(square)
    end,
})
