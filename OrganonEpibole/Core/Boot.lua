-- Epibole: startup order. Loaded last so every file has registered itself.
local ADDON_NAME, ns = ...

ns:RegisterEvent("ADDON_LOADED", function(_, name)
    if name == ADDON_NAME then ns.Database:Initialize() end
end)

ns:RegisterEvent("PLAYER_LOGIN", function()
    ns.Casting.Start()
    if ns.Window then ns.Window.RegisterLauncher() end
end)
