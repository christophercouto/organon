-- Inline Filter in the Extended window: a row of toggles above the two lists instead of the Filter button.
local Helpers = dofile("tools/tests/helpers.lua")
local env, ns = Helpers.load("OrganonSynodia")
Helpers.fire(env, "ADDON_LOADED", "OrganonSynodia")

local created = {}
local function double(left, top, width, height)
    local f = { scripts = {}, shown = true, points = {} }
    f.GetLeft = function() return left end
    f.GetTop = function() return top end
    f.GetRight = function() return (left or 0) + (width or 0) end
    f.GetWidth = function() return width end
    f.GetHeight = function() return height or 24 end
    f.GetFrameLevel = function() return 1 end
    f.IsShown = function() return f.shown end
    f.Show = function() f.shown = true end
    f.Hide = function() f.shown = false end
    f.SetShown = function(_, on) f.shown = on and true or false end
    f.SetAlpha = function(_, a) f.alpha = a end
    f.SetDesaturated = function(_, on) f.grey = on end
    f.SetAtlas = function(_, a) f.atlas = a end
    f.SetTexture = function(_, t) f.file = t end
    f.SetText = function(_, t) f.text = t end
    f.OverrideText = f.SetText
    f.SetWidth = function(_, w) f.setWidth = w end
    f.SetScript = function(_, event, fn) f.scripts[event] = fn end
    f.SetPoint = function(_, ...) f.points[#f.points + 1] = { ... } end
    f.ClearAllPoints = function() f.points = {} end
    f.SetupMenu = function(_, fn) f.menu = fn end
    f.textures = {}
    f.CreateTexture = function() local t = double(); f.textures[#f.textures + 1] = t; return t end
    f.CreateFontString = function() local t = double(); created[#created + 1] = t; return t end
    for _, name in ipairs({ "SetSize", "SetFrameLevel", "SetBlendMode", "SetAllPoints", "SetHitRectInsets", "HookScript" }) do
        f[name] = function() end
    end
    return f
end
env.CreateFrame = function(kind, name, _, template)
    local f = double(0, 480, 758, 26)
    f.kind, f.name, f.template = kind, name, template
    created[#created + 1] = f
    if name then created[name] = f end
    return f
end
env.C_Timer = { After = function() end }
env.hooksecurefunc = function() end
env.GameTooltip = double()
env.GameTooltip.SetOwner = function() end
env.PlaySound = function() end
env.SOUNDKIT = {}

local category, activity, refresh = double(60, 540, 115), double(190, 540, 170), double(700, 540, 24)
local browse = double(0, 600, 758)
browse.ScrollBox, browse.BarTop = double(7, 488, 360), double(0, 500, 758)
browse.GetChildren = function() return category, activity, refresh, created.OrganonSynodiaFilterRow end
env.LFGBrowseFrame = browse
env.LFGBrowseFrameOptionsButton = double(730, 560, 20)

ns.db.extendedWindow, ns.db.inlineFilter = true, true
assert(not ns.InlineFilter.IsOn(), "the button's setting does nothing in the Extended window")
ns.db.inlineFilter, ns.db.filterToggles = false, true
ns.InlineFilter.Update()
local row = created.OrganonSynodiaFilterRow
assert(row and not created.OrganonSynodiaInlineFilter, "the row takes the place of the Filter button")
assert(#row.toggles == 8, "3 open roles, 2 already has, 3 player roles")
assert(browse.BarTop.alpha == 0, "the line behind the toggles is hidden")
assert(activity.setWidth and activity.setWidth > 60, "the toolbar is still found and laid out with the row there")
assert(row.classes.text == "Filter by class")
-- the lists start 112 below the top with your own listing; the 19 high checkboxes hang from the icons' corners
local middle = (row.points[1][5] + row.points[2][5]) / 2
assert(middle + row.toggles[1].textures[2].points[1][5] - 19 / 2 >= -115, "the toggles stay clear of the first row")

-- a click switches the filter and the look
local tank = row.toggles[1]
local icon, check = tank.textures[1], tank.textures[3]
assert(icon.atlas == "groupfinder-icon-role-large-tank" and icon.grey == true and not check.shown, "off: grey, no check mark")
tank.scripts.OnClick(tank)
assert(ns.Filters.GetGroup("tankAvailable") and icon.grey == false and check.shown, "on")
tank.scripts.OnClick(tank)
assert(not ns.Filters.GetGroup("tankAvailable") and not check.shown, "off again")
row.toggles[7].scripts.OnClick()
assert(ns.Filters.GetPlayerRole("healer"), "the players' toggles set the player filter")
row.toggles[1].scripts.OnEnter(tank)
assert(env.GameTooltip.text == "Tank role available", "the tooltip names the filter")
ns.Filters.Reset()
assert(not row.toggles[7].textures[3].shown, "Reset in the gear menu clears the toggles")

-- the Classes text
ns.Filters.SetAllClasses(false)
assert(row.classes.text == "No classes selected")
ns.Filters.SetClass("MAGE", true)
assert(row.classes.text == "Mage")
ns.Filters.SetClass("DRUID", true)
assert(row.classes.text == "2 classes selected")
ns.Filters.SetAllClasses(true)

-- off again: the row goes and Blizzard's line is back
ns.db.filterToggles = false
ns.InlineFilter.Update()
assert(not row.shown and browse.BarTop.alpha == 1)

ns.db.extendedWindow, ns.db.filterToggles = false, true
assert(not ns.InlineFilter.IsOn(), "the toggles' setting does nothing in the normal window")
print("PASS: Synodia filter row")
