-- The Info Panel explains the option under the pointer, and every page builds.
local Helpers = dofile("tools/tests/helpers.lua")

do
    local env, ns = Helpers.load("Organon")
    Helpers.fire(env, "ADDON_LOADED", "Organon")

    table.remove(ns.SettingsUI.GetPages(), 2)       -- Locale: the preview of its option would stay up (tested in locales.lua)
    ns.SettingsWindow.Show("About")
    local frame = ns.SettingsWindow.GetFrame()
    local text = table.concat(Helpers.texts(frame), "\n")
    assert(text:find("Point at any option to see what it does.", 1, true), "resting text")
    assert(text:find("Version, license, privacy and language.", 1, true), "the header's description")

    Helpers.hoverAll(frame)
    text = table.concat(Helpers.texts(frame), "\n")
    assert(text:find("The version of Organon you are running.", 1, true), "the option's text shows on hover")

    Helpers.leaveAll(frame)
    text = table.concat(Helpers.texts(frame), "\n")
    assert(text:find("Point at any option to see what it does.", 1, true), "resting text is back")
    assert(not text:find("The version of Organon you are running.", 1, true), "the option's text is gone")

    -- every page builds without an error
    for _, page in ipairs(ns.SettingsUI.GetPages()) do
        ns.SettingsWindow.Show(page.name)
    end
end
print("PASS: info panel")
