-- Synthesis: startup. Loaded last so every file has registered itself. Organon has loaded before this addon.
local ADDON_NAME, ns = ...

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON_NAME then return end
        if type(OrganonSynthesisDB) ~= "table" then OrganonSynthesisDB = {} end
        ns.db = OrganonSynthesisDB
    else
        ns.Start()
        ns.StartLFG()
    end
end)
