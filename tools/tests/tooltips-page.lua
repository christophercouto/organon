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
    assert(seen["Crate Price and Favor"] and seen["Writ Prices"] and seen["Show Price Age"] and seen["Show How Many You Have"] and seen["Crates and Writs"], "Content options")
end

-- the two extras for both kinds are greyed out until one of the price options they add to is on
do
    local e, n = Helpers.load("Organon")
    Helpers.fire(e, "ADDON_LOADED", "Organon")
    n.SettingsWindow.Show("Tooltips")
    local enabled = {}
    local function walk(root)
        for _, kid in ipairs(rawget(root, "kids") or {}) do
            local label = rawget(kid, "settingLabel")
            if label then enabled[rawget(label, "text")] = rawget(kid, "settingEnabled") end
            walk(kid)
        end
    end
    walk(n.SettingsWindow.GetFrame())
    local db = n.db.tooltips
    for _, name in ipairs({ "Show How Many You Have", "Show Price Age" }) do
        local on = assert(enabled[name], name)
        assert(type(on) == "function", name .. " follows the price options")
        db.waylaidCrates, db.craftsmansWrits = false, false
        assert(not on(), name .. ": greyed with both off")
        db.waylaidCrates = true
        assert(on(), name .. ": crates on")
        db.waylaidCrates, db.craftsmansWrits = false, true
        assert(on(), name .. ": writs on")
    end
end
print("PASS: Tooltips page")
