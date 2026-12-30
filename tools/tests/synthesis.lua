-- Synthesis: off by default, a flavour applies only with its addon loaded, each slot is dressed once, and
-- EllesmereUI paints through its own skinning API.
local Helpers = dofile("tools/tests/helpers.lua")

local function session(flavour, loaded, skins)
    local env, ns, organon = Helpers.load("OrganonSynthesis", { with = "Organon" })
    env.hooksecurefunc = function(obj, name, fn)
        local original = obj[name]
        obj[name] = function(...) original(...); fn(...) end
    end
    env.C_AddOns.IsAddOnLoaded = function(name) return name == loaded end
    env.OrganonSynthesisDB = flavour and { flavour = flavour } or nil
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
    organon.JunkWindow = window
    -- only Synthesis's own startup runs: its frame is the last one made
    local boot = env.frames[#env.frames]
    boot.scripts.OnEvent(boot, "ADDON_LOADED", "OrganonSynthesis")
    boot.scripts.OnEvent(boot, "PLAYER_LOGIN")
    return env, ns, window, cell, button, free, organon
end

local env, ns, window, cell = session(nil, "FlareUI")
assert(ns.GetFlavour() == "blizzard" and not ns.active, "off by default")
window.Refresh()
assert(cell.back:IsShown() and cell.icon.masks == 0, "Blizzard's slot is left alone")

env, ns, window, cell = session("FlareUI", nil)
assert(not ns.active and cell.icon.masks == 0, "a flavour needs its addon")

env, ns, window, cell = session("FlareUI", "FlareUI")
assert(ns.active == "FlareUI")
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
local eui = { RegisterSkin = function(name, fn) assert(name == "OrganonSynthesis"); apply = fn end }
local button, free, organon
env, ns, window, cell, button, free, organon = session("EllesmereUI", "EllesmereUI", eui)
assert(apply and cell.back:IsShown(), "nothing changes until EllesmereUI runs the skin")
apply(S)
window.Refresh()
assert(calls.item == 1 and calls.button == button, "slot and button painted by EllesmereUI")
assert(calls[cell.count] and calls[cell.price] and calls[free], "its font on the overlay's text")
assert(not cell.back:IsShown())

-- the settings page builds, and its preview draws in every flavour
local found
for _, page in ipairs(organon.SettingsUI.GetPages()) do if page.name == "Synthesis" then found = page end end
assert(found, "a Synthesis page in Organon's settings")
local previews, New = {}, organon.Widgets.Stack
organon.Widgets.Stack = function()
    return { Section = function() end, Dropdown = function(_, _, items, _, _, _, info)
        assert((items == ns.FLAVOURS or items == ns.LFG_FLAVOURS) and info.reload and info.defaultValue == "blizzard")
        previews[#previews + 1] = info.preview
    end }
end
found.build(Helpers.newFrame())
assert(#previews == 2)
for _, flavour in ipairs(ns.LFG_FLAVOURS) do
    ns.SetLFGFlavour(flavour.id)
    assert(previews[2]:Render(Helpers.newFrame()) and ns.GetLFGFlavour() == flavour.id)
end
for _, flavour in ipairs(ns.FLAVOURS) do
    ns.SetFlavour(flavour.id)
    local ok = previews[1]:Render(Helpers.newFrame())
    assert(ok and ns.GetFlavour() == flavour.id)
    for _, piece in pairs(previews[1].canvas.objects) do assert(piece.built, "the sample slot was drawn") end
end
print("PASS: Synthesis flavours")
