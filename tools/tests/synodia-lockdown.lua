-- Where the game keeps listing details secret (dungeons, boss fights, PvP matches) Synodia reads none of them, a list it
-- has worked on is emptied with the reason, and everything is back afterwards.
local Helpers = dofile("tools/tests/helpers.lua")
local CHAT = 5

local function session(filtering)
    local env, ns = Helpers.load("OrganonSynodia")
    local t = { env = env, ns = ns, locked = false, later = {}, cleared = 0, rebuilt = 0 }
    env.C_Timer = { After = function(_, fn) t.later[#t.later + 1] = fn end }
    function t.nextFrame() local due = t.later; t.later = {}; for _, fn in ipairs(due) do fn() end end
    env.hooksecurefunc = function(obj, name, fn)
        if type(obj) == "string" then name, fn, obj = obj, name, env end
        local original = obj[name]
        obj[name] = function(...) original(...); fn(...) end
    end
    env.C_ChatInfo = { InChatMessagingLockdown = function() return t.locked end }
    env.C_LFGList = { GetSearchResultInfo = function(id)
        assert(not t.locked, "a secret result was read")
        return { numMembers = 5, generalPlaystyle = id }
    end }
    env.LFGBrowseUtil_SortSearchResults = function() end
    env.LFGBrowseSearchEntry_Init = function() end
    local browse = { totalResults = 3, NoResultsFound = Helpers.newFrame(), IsShown = function() return true end,
        ScrollBox = { RemoveDataProvider = function() t.cleared = t.cleared + 1 end },
        selectionBehavior = { ClearSelections = function() end } }
    function browse.UpdateResults(self) self.NoResultsFound:Hide() end
    function browse.UpdateResultList(self)
        t.rebuilt = t.rebuilt + 1
        self.results = { 1, 2, 3 }
        env.LFGBrowseUtil_SortSearchResults(self.results)
        self:UpdateResults()
    end
    env.LFGBrowseFrame, t.browse = browse, browse
    Helpers.fire(env, "ADDON_LOADED", "OrganonSynodia")
    ns.db.gearMenu = true
    ns.GearMenu.HookResults()
    if filtering then ns.Filters.SetPlaystyle(2) end
    t.row = Helpers.newFrame()
    t.row:RegisterEvent("LFG_LIST_SEARCH_RESULT_UPDATED")
    t.row.UnregisterEvent = function(self, event) self.events[event] = nil end
    env.LFGBrowseSearchEntry_Init(t.row)
    function t.enter() Helpers.fire(env, "ADDON_RESTRICTION_STATE_CHANGED", CHAT, 1); t.locked = true; t.nextFrame() end
    function t.leave() t.locked = false; Helpers.fire(env, "ADDON_RESTRICTION_STATE_CHANGED", CHAT, 0); t.nextFrame() end
    return t
end

local t = session(true)
local browse, row = t.browse, t.row
assert(#browse.results == 1, "filtered as usual outside")
t.enter()
assert(t.cleared == 1 and row.events.LFG_LIST_SEARCH_RESULT_UPDATED == nil, "emptied, and its rows no longer listen")
assert(browse.NoResultsFound.shown and browse.NoResultsFound.text:find("hides listings from addons", 1, true), "says why")
browse:UpdateResultList()    -- a search answered inside
assert(#browse.results == 0 and browse.NoResultsFound.shown, "no row is made from a secret result")
local before = t.rebuilt
t.ns.Filters.SetPlaystyle(3)
t.ns.db.hideDelisted = true
Helpers.fire(t.env, "LFG_LIST_SEARCH_RESULT_UPDATED", 1)
assert(t.rebuilt == before, "a filter change or a delisted result waits")
browse.searching = true
Helpers.fire(t.env, "ADDON_ACTION_BLOCKED", "OrganonSynodia", "Search()"); t.nextFrame()
assert(browse.searching == false and t.rebuilt == before and browse.NoResultsFound.shown, "a refused search reads nothing either")
t.leave()
assert(row.events.LFG_LIST_SEARCH_RESULT_UPDATED and #browse.results == 1 and browse.results[1] == 3, "back, with the new pick")
assert(not browse.NoResultsFound.shown, "and the reason is gone")

-- a list Synodia never worked on stays Blizzard's, inside too
t = session(false)
t.enter()
t.browse:UpdateResultList()
assert(t.cleared == 0 and #t.browse.results == 3 and not t.browse.NoResultsFound.shown, "left to Blizzard")
assert(t.row.events.LFG_LIST_SEARCH_RESULT_UPDATED, "its rows as well")
print("PASS: Synodia lockdown")
