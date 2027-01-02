-- The Extended window: off by default and then it touches nothing; on, the window widens, Blizzard's list keeps only
-- Groups, and the second list gets the Players.
local Helpers = dofile("tools/tests/helpers.lua")
local env, ns = Helpers.load("OrganonSynodia")
local hooks = {}
env.hooksecurefunc = function(obj, name, fn)
    if type(obj) == "string" then name, fn, obj = obj, name, env end
    local original = obj[name]
    obj[name] = function(...) if original then original(...) end; fn(...) end
    hooks[#hooks + 1] = name
end
env.Menu = { ModifyMenu = function() end }
env.LFGBrowseUtil_SortSearchResults = function() end
env.LFGBrowseSearchEntry_Init = function() end
env.ZONE_COLON = "Zone:"
env.tContains = function(list, value) for _, v in ipairs(list) do if v == value then return true end end return false end
-- Blizzard's row tooltip: it sets its own size every time it is filled
local tip = { w = 0, h = 0 }
function tip.SetWidth(_, w) tip.w = w end
function tip.SetHeight(_, h) tip.h = h end
function tip.GetWidth() return tip.w end
function tip.GetHeight() return tip.h end
function tip.CreateFontString()
    assert(not tip.zone, "one line, reused")
    local line = { SetPoint = function() end, GetWidth = function(self) return 8 * #self.text end, GetHeight = function() return 12 end }
    function line:SetText(text) self.text = text end
    function line:Show() self.shown = true end
    function line:Hide() self.shown = false end
    tip.zone = line
    return line
end
env.LFGBrowseSearchEntryTooltip_UpdateAndShow = function(tooltip) tooltip:SetWidth(200); tooltip:SetHeight(100) end
env.TreeDataProviderConstants = { DoInvalidation = true }
env.ScrollBoxConstants = { RetainScrollPosition = true }
env.CreateTreeDataProvider = function()
    local provider = { nodes = {} }
    local function node(data) local n = { data = data, children = {} }
        function n:Insert(d) local c = node(d); self.children[#self.children + 1] = c; return c end
        return n end
    function provider:Insert(d) local n = node(d); self.nodes[#self.nodes + 1] = n; return n end
    return provider
end
env.CreateScrollBoxListTreeListView = function() return { SetElementFactory = function() end } end
env.ScrollUtil = { InitScrollBoxListWithScrollBar = function() end }
local setWidth
local function frameDouble() return setmetatable({}, { __index = function() return function() end end }) end
local scrollBox = frameDouble()
local browse = frameDouble()
browse.ScrollBox = scrollBox
browse.totalResults, browse.searching, browse.searchFailed = 4, false, false
local parent = frameDouble()
parent.SetWidth = function(_, w) setWidth = w end
env.LFGParentFrame, env.LFGBrowseFrame = parent, browse
env.UpdateResultListCalled = 0
browse.UpdateResultList = function() env.UpdateResultListCalled = env.UpdateResultListCalled + 1 end
browse.UpdateResults = function() browse.NoResultsFound:SetText("No groups found") end
browse.NoResultsFound = frameDouble()
browse.Inset = frameDouble()
browse.Inset.CreateTexture = function() return frameDouble() end
browse.Inset.CustomBG = frameDouble()
browse.Inset.CustomBG.GetAtlas = function() return "background" end
browse.Inset.CustomBG.SetTexCoord = function(_, l, rr) browse.shownArt = { l, rr } end
browse.NoResultsFound.SetText = function(self, text) self.text = text end
browse.NoResultsFound.Hide = function(self) self.hidden = true end
local category = 0
browse.CategoryDropdown = frameDouble()
browse.CategoryDropdown.GetValue = function() return category end
for _, key in ipairs({ "SendMessageButton", "GroupInviteButton", "BarMiddle" }) do browse[key] = frameDouble() end
local lists = {}
local listing = frameDouble()
getmetatable(listing).__index = function(_, key) if key ~= "categorySelection" then return function() end end end
listing.CategoryView, listing.ActivityView, listing.LockedView = frameDouble(), frameDouble(), frameDouble()
local locked, listed = false, false
local function button()
    local b = frameDouble()
    b.parent = listing.CategoryView
    b.categoryID = false
    b.IsShown = function() return true end
    b.GetWidth = function() return 410 end
    b.GetParent = function(self) return self.parent end
    b.SetParent = function(self, to) self.parent = to end
    b.SetEnabled = function(self, on) self.enabled = on end
    b.LockHighlight = function(self) self.lit = true end
    b.UnlockHighlight = function(self) self.lit = false end
    b.SetSize = function(self, w, h) self.w, self.h = w, h end
    b.Layout = function(self) self:SetSize(410, 57) end
    local function art(name)
        local t = frameDouble()
        t.GetAtlas = function() return name end
        t.SetSize = function(self, w) self.w = w end
        t.SetTexCoord = function(self, l, rr) self.crop = { l, rr } end
        return t
    end
    b.Cover, b.HighlightTexture, b.Icon = art("cover"), art("hover"), art("icon")
    local pushed = art("cover")
    b.GetPushedTexture = function() return pushed end
    return b
end
listing.CategoryView.CategoryButtons = { button(), button() }
listing.UpdateFrameView = function() end
listing.SetDirty = function() end
listing.IsVisible = function() return true end
local picks, hint = 0, frameDouble()
hint.SetText = function(self, text) self.text = text end
hint.SetShown = function(self, on) self.shown = on end
listing.SetCategorySelection = function(self, id) picks = picks + 1; self.categorySelection = id; self:UpdateFrameView() end
listing.BackButton = frameDouble()
listing.BackButton.SetShown = function(self, on) self.shown = on end
listing.LockedView.IsShown = function() return locked end
local placed = {}
for _, key in ipairs({ "RolesSection", "Inset", "LockedView", "BackButton", "SoloRoleButtons", "GroupRoleButtons", "ActivityView", "CategoryView" }) do
    if not rawget(listing, key) then listing[key] = frameDouble() end
    listing[key].SetPoint = function(_, point, _, _, px) placed[key] = placed[key] or {}; placed[key][point] = px end
end
env.C_Texture = { GetAtlasInfo = function(name)
    return { width = name == "hover" and 420 or 410, height = 57, leftTexCoord = 0.4, rightTexCoord = 0.6, topTexCoord = 0.2, bottomTexCoord = 0.3 }
end }
env.LFGListingCategorySelection_UpdateCategoryButtons = function() end
env.LFGListingFrame = listing
env.CreateFrame = function(kind, name, ...)
    local f = frameDouble()
    f.SetDataProvider = function(_, provider) f.provider = provider end
    f.RemoveDataProvider = function() f.provider = nil end
    f.GetFrameLevel = function() return 1 end
    f.CreateFontString = function() return hint end
    f.CustomBG = frameDouble()
    f.CustomBG.GetAtlas = function() return "background" end
    if name then lists[name] = f elseif kind == "Frame" then lists[#lists + 1] = f end
    return f
end
Helpers.fire(env, "ADDON_LOADED", "OrganonSynodia")

assert(ns.db.extendedWindow == false and not ns.ExtendedWindow.IsOn(), "off by default")
ns.ExtendedWindow.Start()
assert(setWidth == nil and #hooks == 0, "off: the window and Blizzard's frames are left alone")

ns.db.extendedWindow = true
assert(ns.GearMenu.FilterEnabled(), "the filter hooks run for the Extended window too")
env.C_LFGList = { GetSearchResultInfo = function(id) return { generalPlaystyle = 2, numMembers = id >= 11 and 1 or 5 } end }
ns.ExtendedWindow.Start()
assert(setWidth == ns.ExtendedWindow.WIDTH and setWidth > 458, "the window is wider")
assert(env.UpdateResultListCalled == 1, "the list is rebuilt once so the split shows")

-- opening the Group Browser: a hint, not "No groups found"
browse.totalResults = 0
browse.UpdateResults()
assert(browse.NoResultsFound.text == "Pick a category to see groups and players", "a hint before the first search")
category = 2
browse.UpdateResults()
assert(browse.NoResultsFound.text == "No groups found", "not once a category is picked")
category, browse.totalResults = 0, 4

-- the split: players leave Blizzard's list and land in the second list, groups stay
local results = { 1, 11, 2, 12, 13 }
env.LFGBrowseUtil_SortSearchResults(results)
assert(table.concat(results, ",") == "1,2", "Blizzard's list keeps only Groups")
assert(table.concat(ns.GearMenu.playerIds, ",") == "11,12,13", "the Players are set aside")
browse.UpdateResults()
local second = lists.OrganonSynodiaPlayersScrollBox
assert(rawget(second, "provider") and #second.provider.nodes == 1 and #second.provider.nodes[1].children == 3, "the second list shows the 3 Players under one header")
-- a player's tooltip also names their zone; a group's stays Blizzard's, and so does one without a zone
local zones = { [11] = "Westfall", [12] = "" }
local reads = 0
env.C_LFGList.GetSearchResultLeaderInfo = function(id) reads = reads + 1; return { areaName = zones[id] } end
local function hover(id) env.LFGBrowseSearchEntryTooltip_UpdateAndShow(tip, id) end
hover(1)
assert(tip.zone == nil and tip.h == 100, "a group: nothing added")
for _ = 1, 2 do
    hover(11)
    assert(tip.zone.shown and tip.zone.text == "Zone: |cffffffffWestfall|r" and tip.h == 120, "the zone, with room for it")
end
assert(tip.w == 8 * #tip.zone.text + 22, "wide enough for the zone")
for _, id in ipairs({ 1, 12, 13 }) do
    hover(id)
    assert(not tip.zone.shown and tip.h == 100 and tip.w == 200, "no zone left over")
end
env.C_ChatInfo = { InChatMessagingLockdown = function() return true end }
reads = 0
hover(11)
assert(reads == 0 and not tip.zone.shown, "where the details are secret nothing is read")
env.C_ChatInfo = nil
browse.searching = true
browse.UpdateResults()
assert(rawget(second, "provider") == nil, "while searching the Players list is empty")
assert(browse.NoResultsFound.hidden, "no hint under the Searching spinner")
browse.searching = false
browse.totalResults = 0
browse.UpdateResults()
assert(browse.NoResultsFound.text == "No groups found", "after a search Blizzard's own words stay")
browse.totalResults = 4
-- filters still apply to both sides
ns.db.gearMenu = true
ns.Filters.SetPlaystyle(3)
results = { 1, 11 }
env.LFGBrowseUtil_SortSearchResults(results)
assert(#results == 0 and #ns.GearMenu.playerIds == 0, "a playstyle filter that matches nothing empties both lists")
-- Create Listing: the category buttons live in a holder Blizzard never hides
env.C_LFGList.HasActiveEntryInfo = function() return listed end
local buttons = listing.CategoryView.CategoryButtons
buttons[1].categoryID, buttons[2].categoryID = 2, 3
listed = true; listing:UpdateFrameView()
assert(listing.categorySelection == nil and listing.BackButton.shown == true, "a live listing: no pick of ours, and Unlist is there")
listed = false; listing:UpdateFrameView()
-- picking a category from an addon makes the game refuse Blizzard's search after listing (stuck on "Searching...")
assert(listing.categorySelection == nil and picks == 0, "no category is ever picked for the player")
assert(hint.text == "Pick a category to start a listing" and hint.shown == true, "the empty side says what to do")
assert(listing.BackButton.shown == false, "no Back while the categories are in view")
listing.categorySelection = 3; listing:UpdateFrameView()
assert(listing.categorySelection == 3 and hint.shown == false, "the hint goes once a category is chosen")
listing.categorySelection = 2; listing:UpdateFrameView()
local home = buttons[1].parent
assert(home ~= listing.CategoryView and buttons[2].parent == home, "the categories stay visible beside the activities")
assert(buttons[1].lit == true and buttons[2].lit == false, "the chosen category keeps Blizzard's highlight")
buttons[3] = button()
env.LFGListingCategorySelection_UpdateCategoryButtons()
assert(buttons[3].parent == home, "a button Blizzard makes later joins them")
listed = true; listing:SetDirty()
assert(buttons[1].enabled == false, "while listed no other category can be picked")
listed = false; listing:SetDirty()
assert(buttons[1].enabled == true, "unlisting frees them again")
locked = true; listing:UpdateFrameView()
assert(buttons[1].enabled == false, "not the leader: nothing to pick")
locked = false; listing:UpdateFrameView()
-- the buttons are narrower, their borders by the same amount, and the picture is cropped
local L = ns.ExtendedWindow.Listing
buttons[1]:Layout()
assert(buttons[1].w == L.buttonWidth, "Blizzard measuring the button again does not widen it")
assert(buttons[1].Cover.w == L.buttonWidth and buttons[1].HighlightTexture.w == L.buttonWidth + 10, "borders follow")
assert(math.abs(buttons[1].Icon.crop[2] - 274 / 400) < 0.001, "cropped, not squeezed")
assert(buttons[1].Icon.crop[1] == 0, "crops count from the atlas picture, not from its place in the sheet file")
assert(L.buttonWidth + 10 <= L.column.right - L.column.left, "the highlight stays inside the column")
-- the right side is Blizzard's tab, moved by exactly the extra width
local extra = ns.ExtendedWindow.WIDTH - 458
assert(placed.ActivityView.TOPLEFT == 7 + extra and placed.ActivityView.BOTTOMRIGHT == -7, "activities keep their stock size")
assert(placed.RolesSection.TOPLEFT == 2 + extra and placed.RolesSection.BOTTOMRIGHT == -2, "so does the role strip")
assert(placed.Inset.TOPLEFT >= L.column.right, "the two panels do not overlap")
-- three 64 wide icons, 40 apart, in the middle of the strip left of its built-in divider (370 in the stock window)
assert(math.abs((placed.SoloRoleButtons.TOPLEFT - extra + 136) - 186) <= 1, "the role icons are centered")
-- the toolbar: Filter (75 wide), Send Message, Group Invite and refresh (32 wide) share the right half in that order
local at = ns.ExtendedWindow.Actions
local filterEnd = ns.ExtendedWindow.LeftPaneRight() + 22 + 75
local sendStart = at.right - 2 * at.width - at.gap
local refreshStart = ns.ExtendedWindow.WIDTH - 12 - 16 + 5 - 32
assert(filterEnd + 8 <= sendStart and at.right + 8 <= refreshStart, "no two toolbar buttons touch")
assert(browse.shownArt[1] > 0 and browse.shownArt[2] == 1, "the watermark is drawn once, without its dark left edge")
local db = ns.db
-- Window Scale
local scaled
parent.SetScale = function(_, s) scaled = s end
db.scale = 85; ns.ExtendedWindow.ApplyScale()
assert(scaled == 0.85)
-- Groups List on the right: the two lists trade halves and never overlap
local function halves(side)
    local e, n = Helpers.load("OrganonSynodia")
    e.hooksecurefunc = function(obj, name, fn)
        if type(obj) == "string" then return end
        local original = obj[name]
        obj[name] = function(...) if original then original(...) end; fn(...) end
    end
    local at = { groups = {}, players = {} }
    local function list(key) local f = frameDouble()
        f.SetPoint = function(_, point, _, _, x) at[key][point] = x end
        return f end
    for _, name in ipairs({ "CreateScrollBoxListTreeListView", "ScrollUtil", "LFGBrowseSearchEntry_Init" }) do e[name] = env[name] end
    e.LFGBrowseUtil_SortSearchResults = function() end
    e.LFGParentFrame, e.LFGBrowseFrame = frameDouble(), frameDouble()
    e.LFGBrowseFrame.ScrollBox = list("groups")
    e.LFGBrowseFrame.SendMessageButton, e.LFGBrowseFrame.GroupInviteButton = nil, nil
    e.CreateFrame = function(_, name) return name == "OrganonSynodiaPlayersScrollBox" and list("players") or frameDouble() end
    Helpers.fire(e, "ADDON_LOADED", "OrganonSynodia")
    n.db.extendedWindow, n.db.groupsSide = true, side
    for _, key in ipairs({ "SendMessageButton", "GroupInviteButton", "BarMiddle", "NoResultsFound", "Inset", "BarTop" }) do e.LFGBrowseFrame[key] = frameDouble() end
    e.LFGBrowseFrame.Inset.CustomBG = false
    n.ExtendedWindow.Start()
    e.LFGBrowseFrame.ScrollBox:SetPoint("TOPLEFT", nil, nil, 7)       -- Blizzard re-applies its own anchors
    e.LFGBrowseFrame.ScrollBox:SetPoint("BOTTOMRIGHT", nil, nil, -6)
    return at, n.ExtendedWindow.WIDTH
end
for _, side in ipairs({ "left", "right" }) do
    local at, width = halves(side)
    local first, second = at.groups, at.players
    if side == "right" then first, second = second, first end
    assert(first.TOPLEFT == 7 and second.BOTTOMRIGHT == -22, side)
    assert(width + first.BOTTOMRIGHT + 16 < second.TOPLEFT, "room for the scroll bar between them: " .. side)
end
print("PASS: Synodia extended window")
