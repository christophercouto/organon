-- Synodia's skin: Automatic paints what Synodia adds through EllesmereUI's skinning API, only while EllesmereUI skins
-- that window.
local Helpers = dofile("tools/tests/helpers.lua")

local function session(options)
    local env, ns = Helpers.load("OrganonSynodia")
    env.C_AddOns.IsAddOnLoaded = function(name) return not (options.missing == name) end
    env.C_Timer = { After = function(_, fn) fn() end }
    env.hooksecurefunc = function(obj, name, fn)
        if type(obj) == "string" then name, fn, obj = obj, name, env end
        local original = obj[name]
        obj[name] = function(...) if original then original(...) end; fn(...) end
    end
    local game = {}
    env.EllesmereUI = {
        RegisterSkin = function(name, fn) if name == "OrganonSynodia" then game.apply = fn end end,
        GetBlizzWindowStyle = function() return options.style or "eui" end,
    }
    Helpers.fire(env, "ADDON_LOADED", "OrganonSynodia")
    if options.appearance then ns.db.appearance = options.appearance end
    ns.Synthesis.Start()
    local row
    for _, section in ipairs(ns.Options.Build()) do
        for _, option in ipairs(section.options) do if option.id == "appearance" then row = option end end
    end
    return env, ns, game, row
end

local env, ns, game, row = session({ missing = "EllesmereUI" })
assert(not game.apply and not row.enabled() and row.tip:find("EllesmereUI", 1, true), "nothing to match: greyed out, with the reason")
env, ns, game, row = session({ style = "off" })
assert(not game.apply and not row.enabled(), "its own Looking For Group skin is off")
env, ns, game, row = session({ appearance = "blizzard" })
assert(not game.apply and row.enabled(), "Blizzard picked")
env, ns, game, row = session({})
assert(ns.db.appearance == "auto" and game.apply and row.enabled(), "Automatic by default")
-- Blizzard's window and what Synodia adds to it
local function frame() return Helpers.newFrame() end
local function texture()
    local t = frame()
    t.SetColorTexture = function(self, r, g, b) self.color = { r, g, b } end
    t.SetAlpha = function(self, a) self.alpha = a end
    return t
end
env.LFGParentFrame, env.LFGBrowseFrame, env.LFGListingFrame = frame(), frame(), frame()
local groups = frame()
groups.GetBottom = function() return 40 end
env.LFGBrowseFrame.ScrollBox = groups

local toggle = frame()
toggle.box, toggle.check, toggle.glow = texture(), texture(), texture()
local row = frame()
row.labels, row.toggles, row.classes = { frame() }, { toggle }, frame()
env.OrganonSynodiaFilterRow = row

local header, result = frame(), frame()
header.CategoryLabel, header.ResultBG, header.Highlight = frame(), texture(), texture()
result.ResultBG, result.Highlight, result.Name = texture(), texture(), frame()
-- the doubles answer any capitalised name, so say what a result row has not got
result.CategoryLabel, result.Comment, result.Selected = false, false, false
result.ResultBG.GetAtlas = function() return "Button-List-Row" end
result.Name.GetObjectType = function() return "FontString" end
local level = frame()
level.GetObjectType = function() return "FontString" end
result.GetRegions = function() return result.Name, level end

local players, bottom = frame(), 10
players.ForEachFrame = function(_, fn) fn(header); fn(result) end
players.Update = function() end
players.GetBottom = function() return bottom end
players.GetNumPoints = function() return 1 end
players.GetPoint = function() return "BOTTOMRIGHT", env.LFGBrowseFrame, "BOTTOMRIGHT", -22, 10 end
players.SetPoint = function(_, _, _, _, _, y) bottom = y end
env.OrganonSynodiaPlayersScrollBox = players
env.OrganonSynodiaPlayersScrollBar = frame()
env.OrganonSynodiaCategories = frame()
local category = frame()
category.Icon = texture()
env.LFGListingFrame.CategoryView = { CategoryButtons = { category } }

local painted = { panels = 0, fonts = {} }
local S = {
    Panel = function() painted.panels = painted.panels + 1 end,
    Dropdown = function(dd) painted[dd] = true end,
    ScrollBar = function(bar) painted.bar = bar end,
    Font = function(text) painted.fonts[text] = (painted.fonts[text] or 0) + 1 end,
    GetAccentColor = function() return 1, 0, 0 end,
}
game.apply(S)
assert(painted[row.classes] and painted.fonts[row.labels[1]], "class dropdown and labels")
assert(toggle.check.color[1] == 1 and toggle.box.color, "toggle in the accent colour")
assert(header.ResultBG.alpha == 0 and result.ResultBG.alpha == 0, "Blizzard's row art goes")
assert(painted.fonts[level] and not painted.fonts[result.Name], "names keep Blizzard's font")
assert(painted.bar == env.OrganonSynodiaPlayersScrollBar)
assert(bottom == 40, "both lists end at the same height")
assert(painted.panels == 3, "toggle edge, category column, category button")
env.LFGParentFrame:RunScript("OnShow")
assert(painted.panels == 3 and painted.fonts[level] == 1, "each piece is painted once")
print("PASS: Synodia skin")
