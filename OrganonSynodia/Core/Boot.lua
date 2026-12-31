-- Synodia: startup order. Loaded last so every file has registered itself.
local ADDON_NAME, ns = ...

ns:RegisterEvent("ADDON_LOADED", function(_, name)
    if name == ADDON_NAME then ns.Database:Initialize() end
end)

ns:RegisterEvent("PLAYER_ENTERING_WORLD", function(_, isInitialLogin)
    ns.Lockdown.Update()
    ns.Filters.OnEnteringWorld(isInitialLogin)
end)
ns:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", function(_, kind, state) ns.Lockdown.OnRestriction(kind, state) end)
ns:RegisterEvent("LFG_LIST_SEARCH_RESULT_UPDATED", function(_, id) ns.GearMenu.OnResultUpdated(id) end)

ns:RegisterEvent("ADDON_ACTION_BLOCKED", function(_, addon, name) ns.SearchGuard.OnBlocked(addon, name) end)

ns:RegisterEvent("PLAYER_LOGIN", function()
    ns.GearMenu.Start()
    ns.InlineFilter.Start()
    ns.ExtendedWindow.Start()
    ns.Synthesis.Start()
    if ns.BlizzardPage then ns.BlizzardPage.Register() end
end)
