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

    -- an option shows where it is, what it is set to, its default and what it needs; the value follows a change
    ns.db.junk.enabled = true
    ns.SettingsWindow.Show("Item Lists")
    for _, entry in ipairs(ns.Widgets.index) do
        if entry.title == "Include White Items" then entry.plate:RunScript("OnEnter") end
    end
    local function panel() return table.concat(Helpers.texts(frame), "\n") end
    assert(panel():find("Make Room Overlay > Listed Items", 1, true), "where it is")
    assert(panel():find("\nNow\nOff\nDefault\nOff\nNeeds\nMake Room Overlay\n", 1, true), "its table")
    ns.db.junk.includeWhite = true
    ns.SettingsWindow.InfoChanged()
    assert(panel():find("\nNow\nOn\nDefault\nOff\n", 1, true), "the table follows the option")

    -- every page builds without an error
    for _, page in ipairs(ns.SettingsUI.GetPages()) do
        ns.SettingsWindow.Show(page.name)
    end
end
print("PASS: info panel")
