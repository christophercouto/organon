-- The Looking For Group options that trim the results: Player Level Range, Hide Delisted Listings, Only Groups That Need My Role(s); which
-- filters the gear menu shows; Reset Filters On Login; and the settings page's own Reset buttons.
local Helpers = dofile("tools/tests/helpers.lua")
local env, ns = Helpers.load("OrganonSynodia")
env.hooksecurefunc = function(obj, name, fn)
    if type(obj) == "string" then name, fn, obj = obj, name, env end
    local original = obj[name]
    obj[name] = function(...) original(...); fn(...) end
end
env.LFGBrowseUtil_SortSearchResults = function() end
Helpers.fire(env, "ADDON_LOADED", "OrganonSynodia")
local db, F, Gear = ns.db, ns.Filters, ns.GearMenu
assert(not Gear.FilterEnabled(), "everything is off by default")

-- 1-3 groups, 11-13 players, 20 is your own listing
local delisted, level = {}, { [11] = 58, [12] = 50, [13] = nil }
env.C_LFGList = {
    GetSearchResultInfo = function(id)
        return { numMembers = id >= 11 and 1 or 4, isDelisted = delisted[id] == true, hasSelf = id == 20, generalPlaystyle = 2 }
    end,
    GetSearchResultMemberCounts = function(id)
        return { TANK_REMAINING = id == 1 and 1 or 0, HEALER_REMAINING = id == 2 and 1 or 0, DAMAGER_REMAINING = id == 3 and 1 or 0 }
    end,
    GetSearchResultLeaderInfo = function(id) return { level = level[id] } end,
    GetSearchResultEncounterInfo = function(id) if id == 1 then return { "Boss" } end end,
}
env.UnitLevel = function() return 60 end
local roles = {}
env.C_LFGListRoles = { GetRoles = function() return roles end }
local function run() local list = { 20, 1, 2, 3, 11, 12, 13 }; env.LFGBrowseUtil_SortSearchResults(list); return table.concat(list, ",") end
local ALL = "20,1,2,3,11,12,13"

db.levelRange = 5
assert(Gear.FilterEnabled()); Gear.Start()
assert(run() == "20,1,2,3,11,13", "only players near your level; an unknown level stays")
db.levelRange = 10
assert(run() == ALL)
db.levelRange = 0

db.matchRoles = true
assert(run() == ALL, "no role ticked: nothing is left out")
roles = { tank = true, dps = true }
assert(run() == "20,1,3,11,12,13", "groups with room for a tank or damage")
roles = { healer = true }
assert(run() == "20,2,11,12,13")
db.matchRoles = false

db.hideDelisted = true
delisted = { [2] = true, [12] = true, [20] = true }
assert(run() == "20,1,3,11,13", "delisted ones go, your own listing stays")
-- taken down while the list is open: rebuilt once, but not under the pointer or a selected row
local timers, rebuilt, over, selected = {}, 0, true, false
env.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
env.LFGBrowseFrame = { IsShown = function() return true end, IsMouseOver = function() return over end,
    selectionBehavior = { HasSelection = function() return selected end }, UpdateResultList = function() rebuilt = rebuilt + 1 end }
local function tick() local due = timers; timers = {}; for _, fn in ipairs(due) do fn() end end
Helpers.fire(env, "LFG_LIST_SEARCH_RESULT_UPDATED", 1)
assert(#timers == 0, "a listing that only changed is left alone")
Helpers.fire(env, "LFG_LIST_SEARCH_RESULT_UPDATED", 2)
Helpers.fire(env, "LFG_LIST_SEARCH_RESULT_UPDATED", 12)
assert(#timers == 1, "one timer for both")
tick(); assert(rebuilt == 0 and #timers == 1, "waits for the pointer")
over, selected = false, true
tick(); assert(rebuilt == 0 and #timers == 1, "waits for the selection")
selected = false
tick(); assert(rebuilt == 1 and #timers == 0, "then rebuilds once")
db.hideDelisted = false
delisted = {}
Gear.Refresh()
assert(rebuilt == 2, "switching the last option off brings everything back at once")
env.LFGBrowseFrame = nil

-- the gear menu's filters, each on its own
F.SetGearShown("noBosses", true)
assert(db.gearMenu and F.GearShown("noBosses") and not F.GearShown("playstyle"))
F.SetPlaystyle(3); F.SetNoBosses(true)
assert(run() == "20,2,3,11,12,13", "a playstyle that is not in the menu does nothing")
F.SetGearShown("playstyle", true)
assert(run() == "", "with both shown both apply")
F.SetGearShown("noBosses", false); F.SetGearShown("playstyle", false)
assert(db.gearMenu == false and run() == ALL, "none shown is off")
db.gearMenu = true
assert(F.GearShown("playstyle") and F.GearShown("noBosses"), "a player who had the feature on keeps both")

-- login
F.SetPlaystyle(3)
Helpers.fire(env, "PLAYER_ENTERING_WORLD", true, false)
assert(F.GetPlaystyle() == 3, "remembered while the option is off")
db.resetOnLogin = true
Helpers.fire(env, "PLAYER_ENTERING_WORLD", false, true)
assert(F.GetPlaystyle() == 3, "a reload keeps them")
Helpers.fire(env, "PLAYER_ENTERING_WORLD", true, false)
assert(F.GetPlaystyle() == nil and F.GroupCount() + F.PlayerCount() == 0 and db.gearMenu, "a login clears the filters, not the options")

-- the page in Organon's window: every section and option is there
do
    local e, n, organon = Helpers.load("OrganonSynodia", { with = "Organon" })
    Helpers.fire(e, "ADDON_LOADED", "Organon")
    Helpers.fire(e, "ADDON_LOADED", "OrganonSynodia")
    organon.SettingsWindow.Show("Looking For Group")
    local text = table.concat(Helpers.texts(organon.SettingsWindow.GetFrame()), "\n")
    for _, want in ipairs({ "Extended Window", "Inline Filter Toggles", "Groups List Side", "Window Scale", "Filters",
        "Inline Filter Button", "Gear Menu Filters", "Player Level Range", "Reset Filters On Login",
        "Hide Delisted Listings", "Only Groups That Need My Role(s)" }) do
        assert(text:find(want, 1, true), want)
    end
end
print("PASS: Synodia options")
