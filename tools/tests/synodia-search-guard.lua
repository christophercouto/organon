-- A search the game refuses must not leave the Group Browser on "Searching...", and a running one is left alone.
local Helpers = dofile("tools/tests/helpers.lua")
local env, ns = Helpers.load("OrganonSynodia")
local later = {}
env.C_Timer = { After = function(_, fn) later[#later + 1] = fn end }
Helpers.fire(env, "ADDON_LOADED", "OrganonSynodia")
local rebuilt = 0
local browse = { searching = false, totalResults = 4, NoResultsFound = Helpers.newFrame(), UpdateResultList = function() rebuilt = rebuilt + 1 end }
env.LFGBrowseFrame = browse
local function nextFrame() local due = later; later = {}; for _, fn in ipairs(due) do fn() end end

-- as Blizzard's code goes: the search is refused, then it starts waiting
local function refused() Helpers.fire(env, "ADDON_ACTION_BLOCKED", "OrganonSynodia", "Search()"); browse.searching = true end
refused(); nextFrame()
assert(browse.searching == true and rebuilt == 0, "with every feature off, the window is left alone")
ns.db.extendedWindow = true
refused(); nextFrame()
assert(browse.searching == false and rebuilt == 1 and browse.NoResultsFound.text == nil, "the last results are back")
browse.totalResults = 0
refused(); nextFrame()
assert(browse.NoResultsFound.text == "Click the refresh button to search", "nothing to show: says what to do")

browse.searching = true
Helpers.fire(env, "ADDON_ACTION_BLOCKED", "Other", "CastSpellByName()"); nextFrame()
assert(browse.searching == true and rebuilt == 2, "another refused action does not end a real search")
print("PASS: Synodia search guard")
