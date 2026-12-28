-- The gear menu feature: off by default and then it touches nothing of Blizzard's; on, it extends the menu
-- through Menu.ModifyMenu (never by replacing Blizzard's functions, which would taint the Group Browser).
local Helpers = dofile("tools/tests/helpers.lua")

local function newRoot()
    local log = {}
    local function node(path)
        local self = {}
        function self:CreateDivider() table.insert(log, path .. "|divider") end
        function self:CreateButton(text) table.insert(log, path .. "|button:" .. text); return node(path .. "/" .. text) end
        function self:CreateRadio(text) table.insert(log, path .. "|radio:" .. text); return self end
        function self:CreateCheckbox(text) table.insert(log, path .. "|check:" .. text); return self end
        return self
    end
    return node(""), log
end

local env, ns = Helpers.load("OrganonSynodia")
local modifiers, hooks = {}, 0
env.Menu = { ModifyMenu = function(tag, cb) modifiers[tag] = cb end }
env.hooksecurefunc = function(obj, name, fn)
    if type(obj) == "string" then name, fn, obj = obj, name, env end
    local original = obj[name]
    obj[name] = function(...) original(...); fn(...) end
    hooks = hooks + 1
end
local original = function() end
env.LFGBrowseUtil_SortSearchResults = function() end
env.C_LFGList = { GetSearchResultInfo = function(id) return { generalPlaystyle = id % 2 == 0 and 2 or 3 } end }
local stockFunctions = {}
local button = { tag = "MENU_TEST_TAG", OpenMenu = original }
function button.GetMenuDescription(self) return { tag = self.tag } end
env.LFGBrowseFrameOptionsButton = button
Helpers.fire(env, "ADDON_LOADED", "OrganonSynodia")
assert(ns.db.gearMenu == false, "off by default")

-- off: nothing of Blizzard's is touched
ns.GearMenu.Start()
assert(hooks == 0 and button.OpenMenu == original and button.synodiaGearMenu == nil, "off: the button is left alone")

-- on: a secure hook learns the tag when the menu opens, then registers with Menu.ModifyMenu
ns.db.gearMenu = true
ns.GearMenu.Start()
assert(hooks == 2, "hooked with hooksecurefunc (menu and result sort)")
assert(next(modifiers) == nil, "the tag is not known before the menu opens")
button:OpenMenu()
assert(modifiers.MENU_TEST_TAG, "tag learned and registered")
assert(ns.db.menuTag == "MENU_TEST_TAG", "tag is remembered")

local root, log = newRoot()
modifiers.MENU_TEST_TAG(nil, root)
local text = table.concat(log, "\n")
assert(text:find("button:Playstyle", 1, true) and text:find("button:Reset filters", 1, true) and not text:find("Languages", 1, true), "our entries")
assert(text:find("check:No bosses defeated", 1, true), "No bosses defeated is in the gear menu")

ns.db.gearMenu = false
root, log = newRoot()
modifiers.MENU_TEST_TAG(nil, root)
assert(#log == 0, "switched off: adds nothing")
ns.db.gearMenu = true

-- a remembered tag registers at once next session
local env2, ns2 = Helpers.load("OrganonSynodia")
local seen = {}
env2.Menu = { ModifyMenu = function(tag) seen[tag] = true end }
env2.hooksecurefunc = function() end
env2.LFGBrowseFrameOptionsButton = { OpenMenu = function() end }
Helpers.fire(env2, "ADDON_LOADED", "OrganonSynodia")
ns2.db.gearMenu, ns2.db.menuTag = true, "SAVED"
ns2.GearMenu.Start()
assert(seen.SAVED, "saved tag registers on start")

-- playstyle: only matching groups stay in the list Blizzard builds its rows from
ns.Filters.SetPlaystyle(2)
local results = { 1, 2, 3, 4, 5, 6 }
env.LFGBrowseUtil_SortSearchResults(results)
assert(#results == 3 and results[1] == 2 and results[3] == 6, "kept the Relaxed groups")
ns.Filters.SetPlaystyle(nil)
results = { 1, 2, 3 }
env.LFGBrowseUtil_SortSearchResults(results)
assert(#results == 3, "All keeps everything")
env.C_LFGList = nil

ns.db.inlineFilter = true    -- group and player filters apply while their button is on
-- group filters: roles still open, who is in the group, no bosses defeated
env.C_LFGList = {
    GetSearchResultInfo = function(id) return { generalPlaystyle = 2, numMembers = id >= 11 and 1 or 5 } end,
    GetSearchResultMemberCounts = function(id)
        if id == 1 then return { TANK = 1, HEALER = 1, DAMAGER = 2 } end    -- one damage slot open
        if id == 2 then return { TANK = 0, HEALER = 1, DAMAGER = 3 } end    -- a tank is open
        return { TANK = 1, HEALER = 0, DAMAGER = 1, HEALER_REMAINING = 1, TANK_REMAINING = 0, DAMAGER_REMAINING = 0 }
    end,
    GetSearchResultEncounterInfo = function(id) if id == 3 then return { "Boss" } end end,
}
ns.Filters.Reset()
local function run(...) local list = { ... }; env.LFGBrowseUtil_SortSearchResults(list); return table.concat(list, ",") end
ns.Filters.SetGroup("tankAvailable", true)
 assert(run(1, 2, 3) == "2", "tank available keeps only the group with a free tank slot")
ns.Filters.Reset()
ns.Filters.SetGroup("healerAvailable", true)
assert(run(1, 2, 3) == "3", "the game's own remaining counts win")
ns.Filters.Reset()
ns.Filters.SetGroup("damageAvailable", true)
assert(run(1, 2, 3) == "1", "damage available")
ns.Filters.Reset()
ns.Filters.SetGroup("hasTank", true); ns.Filters.SetNoBosses(true)
assert(run(1, 2, 3) == "1", "two filters narrow further")
assert(ns.Filters.GroupCount() == 1 and ns.Filters.GetNoBosses())
ns.Filters.Reset()
assert(run(1, 2, 3) == "1,2,3" and ns.Filters.GroupCount() == 0, "reset clears them")
-- Player Filters: roles offered and classes, applied to Players rows only
env.C_LFGList.GetSearchResultLeaderInfo = function(id)
    if id == 11 then return { classFilename = "MAGE", assignedRole = "DAMAGER", lfgRoles = { damage = true } } end
    if id == 12 then return { classFilename = "PRIEST", assignedRole = "HEALER", lfgRoles = { healer = true, damage = true } } end
    return { classFilename = "WARRIOR", assignedRole = "TANK", lfgRoles = { tank = true } }
end
ns.Filters.Reset()
ns.Filters.SetPlayerRole("healer", true)
assert(run(11, 12, 13) == "12", "healer filter keeps players offering healer")
ns.Filters.Reset()
ns.Filters.SetClass("MAGE", false)
assert(run(11, 12, 13) == "12,13" and ns.Filters.PlayerCount() == 1, "an unticked class drops its players")
ns.Filters.SetAllClasses(false)
assert(run(11, 12, 13) == "" and ns.Filters.PlayerCount() == 1, "unselect all hides every player")
ns.Filters.SetAllClasses(true)
assert(run(11, 12, 13) == "11,12,13" and ns.Filters.PlayerCount() == 0, "select all restores")
ns.Filters.SetGroup("hasTank", true)
ns.Filters.Reset()

env.C_LFGList = nil

-- the Inline Filter button: built only when wanted, placed in the band, counts the active filters
local scrollBox = { ForEachFrame = function() end, GetNumPoints = function() return 0 end }
env.LFGBrowseFrame = { ScrollBox = scrollBox, GetFrameLevel = function() return 1 end, IsShown = function() return false end,
    HookScript = function() end, GetTop = function() return 500 end, GetRight = function() return 900 end,
    BarTop = { GetBottom = function() return 440 end, GetRight = function() return 900 end, GetTop = function() return 470 end } }
env.LFGBrowseFrame.ScrollBox.GetTop = function() return 400 end
ns.db.inlineFilter = false
assert(not ns.InlineFilter.IsOn(), "off by default")
ns.db.inlineFilter = true
ns.InlineFilter.Start()
ns.Filters.SetGroup("hasTank", true)
assert(ns.InlineFilter.Label() == "Filter" and not ns.InlineFilter.IsDefault(), "the button stays Filter and shows its X when a filter is on")
ns.Filters.Reset()
assert(ns.InlineFilter.IsDefault(), "and is at its default with none")
ns.Filters.SetGroup("hasTank", true)
ns.Filters.Reset()
assert(ns.GearMenu.FilterEnabled(), "the filtering runs for the Inline Filter alone")

-- Playstyle is the gear menu's alone: not in the Filter menu, its X or its reset, and idle with the gear menu off
root, log = newRoot()
ns.InlineFilter.BuildMenu(root)
text = table.concat(log, "\n")
assert(text:find("button:Groups", 1, true) and text:find("button:Players", 1, true) and not text:find("Playstyle", 1, true) and not text:find("bosses", 1, true), "neither gear menu filter in the Filter menu")
ns.Filters.SetPlaystyle(2)
assert(ns.InlineFilter.IsDefault(), "a playstyle does not light the Filter button's X")
ns.Filters.SetGroup("hasTank", true)
ns.Filters.ResetInline()
assert(ns.Filters.GetPlaystyle() == 2 and ns.Filters.GroupCount() == 0, "the Filter reset leaves the playstyle")
env.C_LFGList = { GetSearchResultInfo = function() return { generalPlaystyle = 3, numMembers = 5 } end }
assert(run(1, 2) == "", "the gear menu's playstyle still filters")
ns.db.gearMenu = false
assert(run(1, 2) == "1,2", "with the gear menu off a saved playstyle does nothing")
ns.db.gearMenu = true
env.C_LFGList = nil

-- No bosses defeated: gear menu only, groups only, untouched by the Filter reset
env.C_LFGList = { GetSearchResultInfo = function(id) return { generalPlaystyle = 2, numMembers = id == 3 and 1 or 5 } end,
    GetSearchResultEncounterInfo = function(id) if id ~= 1 then return { "Boss" } end end }
ns.Filters.SetNoBosses(true)
ns.Filters.ResetInline()
assert(ns.Filters.GetNoBosses() and ns.InlineFilter.IsDefault())
assert(run(1, 2, 3) == "1,3", "drops groups with a boss down, keeps players")
ns.db.gearMenu = false
assert(run(1, 2, 3) == "1,2,3", "idle with the gear menu off")
ns.db.gearMenu = true
ns.Filters.SetNoBosses(false)
env.C_LFGList = nil

-- filters
assert(ns.Filters.GetPlaystyle() ~= nil)
local heard = 0
ns.Filters.OnChanged(function() heard = heard + 1 end)
ns.Filters.Reset()
assert(ns.Filters.GetPlaystyle() == nil and heard == 1)

Helpers.fire(env, "PLAYER_LOGIN")
assert(#env.sent == 0, "no addon messages")
print("PASS: Synodia gear menu")
