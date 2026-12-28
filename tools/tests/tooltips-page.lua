-- Tooltips page: one page.
local Helpers = dofile("tools/tests/helpers.lua")
local function visible(root, found)
    found = found or {}
    for _, kid in ipairs(rawget(root, "kids") or {}) do
        if rawget(kid, "shown") ~= false then
            if type(rawget(kid, "text")) == "string" then found[kid.text] = true end
            visible(kid, found)
        end
    end
    return found
end
do
    local e, n = Helpers.load("Organon")
    Helpers.fire(e, "ADDON_LOADED", "Organon")
    n.SettingsWindow.Show("Tooltips")
    local frame = n.SettingsWindow.GetFrame()
    Helpers.hoverAll(frame)
    local seen = visible(frame)
    assert(seen["Crate Prices"] and seen["Turn-In Location"] and seen["Show Price Age"], "Content options")
end
print("PASS: Tooltips page")
