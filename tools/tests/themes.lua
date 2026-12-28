-- The window looks like Blizzard's own Settings and opens on a page.
local Helpers = dofile("tools/tests/helpers.lua")

do
    local env, ns = Helpers.load("Organon")
    Helpers.fire(env, "ADDON_LOADED", "Organon")
    ns.SettingsWindow.Show()
    assert(ns.SettingsWindow.IsShown(), "the window opens")
    assert(ns.SettingsWindow.Selected() == "Home", "the window opens on Home")
    local texts = table.concat(Helpers.texts(ns.SettingsWindow.GetFrame()), "\n")
    assert(texts:find("MIT License", 1, true), "Home shows the license")
end
print("PASS: themes")
