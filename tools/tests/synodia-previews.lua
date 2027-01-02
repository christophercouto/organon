-- The Looking for Group options each show a preview in the Info Panel, built without error.
local Helpers = dofile("tools/tests/helpers.lua")
do
    local env, ns, organon = Helpers.load("OrganonSynodia", { with = "Organon" })
    Helpers.fire(env, "ADDON_LOADED", "Organon")
    Helpers.fire(env, "ADDON_LOADED", "OrganonSynodia")
    ns.db.gearMenu, ns.db.inlineFilter = true, true
    organon.SettingsWindow.Show("Filters")
organon.SettingsWindow.BuildAll()
    local frame = organon.SettingsWindow.GetFrame()
    Helpers.hoverAll(frame)
    local text = table.concat(Helpers.texts(frame), "\n")
    for _, expected in ipairs({ "Groups", "Players", "Playstyle", "Filter" }) do
        assert(text:find(expected, 1, true), "preview text: " .. expected)
    end
end
-- with the Extended window on, the Inline Filter preview shows the toggles instead of the button's menu
local env, ns, organon = Helpers.load("OrganonSynodia", { with = "Organon" })
Helpers.fire(env, "ADDON_LOADED", "Organon")
Helpers.fire(env, "ADDON_LOADED", "OrganonSynodia")
ns.db.extendedWindow, ns.db.filterToggles = true, true
ns.Filters.SetGroup("hasTank", true)
organon.SettingsWindow.Show("Filters")
organon.SettingsWindow.BuildAll()
Helpers.hoverAll(organon.SettingsWindow.GetFrame())
assert(table.concat(Helpers.texts(organon.SettingsWindow.GetFrame()), "\n"):find("Already has", 1, true), "toggle preview")
print("PASS: Synodia previews")
