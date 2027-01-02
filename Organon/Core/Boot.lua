-- Organon: startup order. Loaded last so every file has registered itself.
local ADDON_NAME, ns = ...

ns:RegisterEvent("ADDON_LOADED", function(_, name)
    if name == ADDON_NAME then ns.Database:Initialize() end
end)

ns:RegisterEvent("PLAYER_LOGIN", function()
    ns.SettingsUI.RegisterLauncher()
    ns.JunkWindow.Start()
    ns.Synthesis.Start()
    ns.Incinerator.Start()
    ns.JunkBaganator.Start()
    ns.Positioning.Start()
    ns.WaylaidCrates.Start()
    ns.StatColors.Start()
    ns.ActionBarSync.Start()
    ns.SpellbookMacros.Start()
end)
