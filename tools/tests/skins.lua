-- Organon's skins: Automatic matches a loaded interface, Blizzard leaves the overlay alone, each slot is dressed once,
-- and EllesmereUI paints through its own skinning API.
local Helpers = dofile("tools/tests/helpers.lua")

local function session(appearance, loaded, skins)
    local env, ns = Helpers.load("Organon")
    env.hooksecurefunc = function(obj, name, fn)
        local original = obj[name]
        obj[name] = function(...) original(...); fn(...) end
    end
    env.C_AddOns.IsAddOnLoaded = function(name) return name == loaded end
    env.EllesmereUI = skins
    local function piece()
        local t = Helpers.newFrame()
        rawset(t, "masks", 0)
        t.AddMaskTexture = function(self) self.masks = self.masks + 1 end
        return t
    end
    local cell = Helpers.newFrame()
    cell.icon, cell.hover, cell.armed, cell.back, cell.frame = piece(), piece(), piece(), piece(), piece()
    cell.count, cell.price = piece(), piece()
    cell.CreateMaskTexture = function() return piece() end
    cell.back:Show(); cell.frame:Show()
    local button, free = Helpers.newFrame(), Helpers.newFrame()
    local window = { Refresh = function() end, Cells = function() return { cell } end,
        IncinerateButton = function() return button end, FreeText = function() return free end }
    ns.realWindow = ns.JunkWindow
    ns.JunkWindow = window
    Helpers.fire(env, "ADDON_LOADED", "Organon")
    if appearance then ns.db.junk.appearance = appearance end
    ns.Synthesis.Start()
    return env, ns, window, cell, button, free
end

local env, ns, window, cell = session(nil, nil)
assert(ns.db.junk.appearance == "auto" and not ns.Synthesis.Active(), "Automatic, with nothing to match")
assert(cell.back:IsShown() and cell.icon.masks == 0, "Blizzard's slot is left alone")

env, ns, window, cell = session("blizzard", "FlareUI")
window.Refresh()
assert(cell.back:IsShown() and cell.icon.masks == 0, "Blizzard picked")

env, ns, window, cell = session(nil, "FlareUI")
assert(not cell.back:IsShown() and not cell.frame:IsShown(), "the square slot art goes")
assert(cell.icon.masks == 1 and cell.hover.masks == 1 and cell.armed.masks == 1, "cropped to the circle")
window.Refresh(); window.Refresh()
assert(cell.icon.masks == 1, "dressed once")

local calls, apply = {}, nil
local S = {
    ItemButton = function(button, opts) calls.item = (calls.item or 0) + 1; assert(opts.icon == button.icon) end,
    Button = function(button) calls.button = button end,
    Font = function(text) calls[text] = true end,
}
local eui = { RegisterSkin = function(name, fn) assert(name == "Organon"); apply = fn end }
local button, free
env, ns, window, cell, button, free = session(nil, "EllesmereUI", eui)
assert(apply and cell.back:IsShown(), "nothing changes until EllesmereUI runs the skin")
apply(S)
window.Refresh()
assert(calls.item == 1 and calls.button == button, "slot and button painted by EllesmereUI")
assert(calls[cell.count] and calls[cell.price] and calls[free], "its font on the overlay's text")
assert(not cell.back:IsShown())

-- the Make Room Overlay page greys the choice out, and says why, without an interface to match, and its preview draws either way
local function appearanceRow(loaded)
    local env, ns = session(nil, loaded)
    ns.JunkWindow = ns.realWindow
    local found, usable
    local stack = setmetatable({ Dropdown = function(_, label, _, _, _, enabled, info)
        if label == "Overlay Appearance" then found, usable = info, enabled end
    end }, { __index = function() return function() end end })
    ns.Widgets.Stack = function() return stack end
    ns.ItemList.Add = function() end
    for _, page in ipairs(ns.SettingsUI.GetPages()) do
        if page.name == "Make Room Overlay" then page.build(Helpers.newFrame()) end
    end
    ns.db.junk.enabled = true
    return found, ns, usable()
end
local info, _, usable = appearanceRow(nil)
assert(not usable and info.tip:find("EllesmereUI, FlareUI", 1, true), "greyed out without an interface to match")
for _, addon in ipairs({ "FlareUI", "EllesmereUI" }) do
    local info, ns, usable = appearanceRow(addon)
    assert(usable, addon)
    assert(info and info.reload and info.defaultValue == "auto")
    for _, choice in ipairs({ "auto", "blizzard" }) do
        ns.db.junk.appearance = choice
        assert(info.preview:Render(Helpers.newFrame()))
    end
end
print("PASS: Organon skins")
