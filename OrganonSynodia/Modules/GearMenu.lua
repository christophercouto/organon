-- Synodia: adds Playstyle, No bosses defeated and Reset filters to the gear menu of Blizzard's Group Browser
-- (LFGBrowseFrameOptionsButton), under "Show All Level Ranges". Off by default (OrganonSynodiaDB.gearMenu).
--
-- Blizzard's own extension point is Menu.ModifyMenu(tag, callback): the menu system calls our callback with
-- the menu root every time it builds that menu, and nothing of Blizzard's is replaced. (Never wrap the
-- button's menu generator instead: that taints the Group Browser's code and its list stops loading.) The gear menu's tag is not documented, so we read it from the menu the first time it opens and
-- keep it in OrganonSynodiaDB.menuTag.
local _, ns = ...
local L = ns.L

local GearMenu = {}
ns.GearMenu = GearMenu

local PLAYSTYLES = { 1, 2, 3, 4 }
local FALLBACK_PLAYSTYLE = { L["Learning"], L["Relaxed"], L["Competitive"], L["Carry offered"] }

local function playstyleName(id)
    return _G["GROUP_FINDER_GENERAL_PLAYSTYLE" .. id] or FALLBACK_PLAYSTYLE[id] or tostring(id)
end

function GearMenu.IsEnabled()
    return ns.db and ns.db.gearMenu == true
end

-- Adds our entries to a menu root (Blizzard's rootDescription).
function GearMenu.Extend(root)
    local Filters = ns.Filters
    root:CreateDivider()

    if Filters.GearShown("playstyle") then
        local style = root:CreateButton(L["Playstyle"])
        style:CreateRadio(L["All"], function() return Filters.GetPlaystyle() == nil end, function() Filters.SetPlaystyle(nil) end)
        for _, id in ipairs(PLAYSTYLES) do
            style:CreateRadio(playstyleName(id), function() return Filters.GetPlaystyle() == id end, function() Filters.SetPlaystyle(id) end)
        end
    end
    if Filters.GearShown("noBosses") then
        root:CreateCheckbox(L["No bosses defeated"], Filters.GetNoBosses, function() Filters.SetNoBosses(not Filters.GetNoBosses()) end)
    end

    root:CreateDivider()
    root:CreateButton(L["Reset filters"], function() Filters.Reset() end)
end

-- The filtering itself (the sort hook) runs when any feature that trims or splits the results is on.
function GearMenu.FilterEnabled()
    local db = ns.db
    return db and (db.gearMenu == true or db.inlineFilter == true or db.filterToggles == true or db.extendedWindow == true
        or db.hideDelisted == true or db.matchRoles == true or (db.levelRange or 0) > 0)
end

local registered = {}

local function register(tag)
    if type(tag) ~= "string" or registered[tag] then return false end
    if not (Menu and Menu.ModifyMenu) then return false end
    registered[tag] = true
    Menu.ModifyMenu(tag, function(_, root)
        if not GearMenu.IsEnabled() then return end
        local ok, err = pcall(GearMenu.Extend, root)
        if not ok then geterrorhandler()(err) end
    end)
    return true
end
GearMenu.Register = register

local function readTag(button)
    if type(button.GetMenuDescription) ~= "function" then return nil end
    local ok, description = pcall(button.GetMenuDescription, button)
    if not ok or type(description) ~= "table" then return nil end
    return description.tag
end

-- Hooks are secure post-hooks: they run after Blizzard's code and cannot taint it.
function GearMenu.Hook(button)
    button = button or _G.LFGBrowseFrameOptionsButton
    if not button then return false end
    if button.synodiaGearMenu then return true end
    local saved = ns.db and ns.db.menuTag
    if saved then register(saved) end
    local function learn(self)
        local tag = readTag(self)
        if tag and tag ~= ns.db.menuTag then
            ns.db.menuTag = tag
            register(tag)
        end
    end
    local hooked = false
    for _, name in ipairs({ "OpenMenu", "GenerateMenu", "ToggleMenu" }) do
        if type(button[name]) == "function" then
            hooksecurefunc(button, name, learn)
            hooked = true
        end
    end
    button.synodiaGearMenu = hooked
    return hooked
end

-- Playstyle: each search result carries generalPlaystyle. Blizzard sorts the result list right before it
-- builds the rows (LFGBrowseUtil_SortSearchResults), so a secure post-hook there can drop the groups that
-- do not match; the rows are then built from the trimmed list. Only a plain list of result ids is changed.
-- Does a group pass the ticked Group Filters? Roles still open come from the member counts when the game
-- gives them (TANK_REMAINING and so on); otherwise a five-player group needs 1 tank, 1 healer and 3 damage.
local FIVE_PLAYER_ROLES = { TANK = 1, HEALER = 1, DAMAGER = 3 }

local function roleOpen(counts, role, size)
    local remaining = counts[role .. "_REMAINING"]
    if type(remaining) == "number" then return remaining > 0 end
    if size == 5 then return (counts[role] or 0) < FIVE_PLAYER_ROLES[role] end
    return true
end

function GearMenu.GroupMatches(id)
    local F = ns.Filters
    local counts = {}
    if C_LFGList.GetSearchResultMemberCounts then
        local ok, value = pcall(C_LFGList.GetSearchResultMemberCounts, id)
        if ok and type(value) == "table" then counts = value end
    end
    local size = 5
    if F.GetGroup("tankAvailable") and not roleOpen(counts, "TANK", size) then return false end
    if F.GetGroup("healerAvailable") and not roleOpen(counts, "HEALER", size) then return false end
    if F.GetGroup("damageAvailable") and not roleOpen(counts, "DAMAGER", size) then return false end
    if F.GetGroup("hasTank") and (counts.TANK or 0) < 1 then return false end
    if F.GetGroup("hasHealer") and (counts.HEALER or 0) < 1 then return false end
    return true
end

local function bossDefeated(id)
    if not C_LFGList.GetSearchResultEncounterInfo then return false end
    local ok, encounters = pcall(C_LFGList.GetSearchResultEncounterInfo, id)
    return ok and type(encounters) == "table" and #encounters > 0
end

-- Players (category 1) or Groups (category 2), read the way Blizzard's own list does it: a result with one member is
-- a solo player, more than one is a group, and your own listing (hasSelf) is neither.
local function categoryFor(info)
    if info.hasSelf then return nil end
    return (info.numMembers or 0) <= 1 and 1 or 2
end

local function offersRole(leader, key)
    local roles = leader.lfgRoles
    if type(roles) == "table" then
        local value = roles[key] or roles[key:upper()]
        if key == "damage" then value = value or roles.dps or roles.DPS or roles.DAMAGER end
        if key == "tank" then value = value or roles.TANK end
        if key == "healer" then value = value or roles.HEALER end
        if value then return true end
    end
    local assigned = leader.assignedRole
    return (key == "tank" and assigned == "TANK") or (key == "healer" and assigned == "HEALER") or (key == "damage" and assigned == "DAMAGER")
end

function GearMenu.PlayerMatches(id)
    local F = ns.Filters
    if not C_LFGList.GetSearchResultLeaderInfo then return true end
    local ok, leader = pcall(C_LFGList.GetSearchResultLeaderInfo, id)
    if not ok or type(leader) ~= "table" then return true end
    if F.ClassesRestricted() and leader.classFilename and not F.ClassEnabled(leader.classFilename) then return false end
    local wantRoles = false
    local match = false
    for _, key in ipairs(F.PLAYER_ROLES) do
        if F.GetPlayerRole(key) then
            wantRoles = true
            if offersRole(leader, key) then match = true end
        end
    end
    if wantRoles and not match then return false end
    return true
end

-- Settings > Player Level Range: is this player within so many levels of you? An unknown level counts as yes.
local function levelMatches(id, range)
    if not C_LFGList.GetSearchResultLeaderInfo then return true end
    local ok, leader = pcall(C_LFGList.GetSearchResultLeaderInfo, id)
    local level = ok and type(leader) == "table" and leader.level
    local own = UnitLevel and UnitLevel("player")
    if type(level) ~= "number" or level <= 0 or type(own) ~= "number" or own <= 0 then return true end
    return math.abs(level - own) <= range
end

-- Settings > Only Groups That Need My Role(s): the roles ticked on Create Listing, or nil while none is (then nothing is left out).
local ROLE_FIELDS = { tank = "TANK", healer = "HEALER", dps = "DAMAGER" }
local function ownRoles()
    if not (C_LFGListRoles and C_LFGListRoles.GetRoles) then return nil end
    local ok, roles = pcall(C_LFGListRoles.GetRoles)
    if not ok or type(roles) ~= "table" then return nil end
    local mine = {}
    for field, role in pairs(ROLE_FIELDS) do
        if roles[field] then mine[#mine + 1] = role end
    end
    return #mine > 0 and mine or nil
end

local function hasRoomFor(id, roles)
    if not C_LFGList.GetSearchResultMemberCounts then return true end
    local ok, counts = pcall(C_LFGList.GetSearchResultMemberCounts, id)
    if not ok or type(counts) ~= "table" then return true end
    for _, role in ipairs(roles) do
        if roleOpen(counts, role, 5) then return true end
    end
    return false
end

-- The Players that were taken out of Blizzard's list on the last pass (Extended window only): the second list shows them.
GearMenu.playerIds = {}

function GearMenu.FilterResults(results)
    local F = ns.Filters
    GearMenu.sortCalls = (GearMenu.sortCalls or 0) + 1
    if not GearMenu.FilterEnabled() or type(results) ~= "table" then return end
    GearMenu.lastTotal = #results
    -- Playstyle and No bosses defeated can only be seen and changed in the gear menu, so with that feature off a
    -- saved pick does nothing
    local want, fresh = nil, false
    if F.GearShown("playstyle") then want = F.GetPlaystyle() end
    if F.GearShown("noBosses") then fresh = F.GetNoBosses() end
    local db = ns.db
    local hideDelisted = db.hideDelisted == true
    local range = db.levelRange or 0
    local roles = db.matchRoles == true and ownRoles() or nil
    -- group and player filters only apply while the button or the toggles that show them are there
    local shown = ns.InlineFilter.IsOn()
    local groupFilters = shown and F.GroupCount() > 0
    local playerFilters = shown and F.PlayerCount() > 0
    local split = ns.ExtendedWindow and ns.ExtendedWindow.IsOn()
    local players = {}
    GearMenu.playerIds = players
    if want == nil and not fresh and not groupFilters and not playerFilters and not split
        and not hideDelisted and range <= 0 and not roles then return end
    local kept = 0
    local count = #results
    for i = 1, count do
        local id = results[i]
        local ok, info = pcall(C_LFGList.GetSearchResultInfo, id)
        local keep = true
        if ok and type(info) == "table" then
            if want ~= nil and info.generalPlaystyle ~= want then keep = false end
            local category = categoryFor(info)
            if hideDelisted and info.isDelisted and not info.hasSelf then keep = false end
            if keep and category == 2 and roles and not hasRoomFor(id, roles) then keep = false end
            if keep and category == 1 and range > 0 and not levelMatches(id, range) then keep = false end
            if keep and category == 2 and fresh and bossDefeated(id) then keep = false end
            if keep and category == 2 and groupFilters then keep = GearMenu.GroupMatches(id) end
            if keep and category == 1 and playerFilters then keep = GearMenu.PlayerMatches(id) end
            if keep and split and category == 1 then
                players[#players + 1] = id   -- shown in the second list instead
                keep = false
            end
        end
        if keep then
            kept = kept + 1
            results[kept] = id
        end
    end
    for i = count, kept + 1, -1 do results[i] = nil end
    GearMenu.lastKept = kept
end

local sortHooked = false
function GearMenu.IsSortHooked() return sortHooked end
function GearMenu.HookResults()
    if sortHooked then return true end
    if type(_G.LFGBrowseUtil_SortSearchResults) ~= "function" then return false end
    hooksecurefunc("LFGBrowseUtil_SortSearchResults", GearMenu.FilterResults)
    local frame = _G.LFGBrowseFrame
    if frame and type(frame.UpdateResults) == "function" then hooksecurefunc(frame, "UpdateResults", function() if ns.ExtendedWindow then ns.ExtendedWindow.Fill() end end) end
    sortHooked = true
    return true
end

-- Rebuild the visible list from the current results, so a new pick shows without searching again.
function GearMenu.Refresh()
    local frame = _G.LFGBrowseFrame
    if (GearMenu.FilterEnabled() or sortHooked) and frame and frame:IsShown() and type(frame.UpdateResultList) == "function" then
        local ok, err = pcall(frame.UpdateResultList, frame)
        if not ok then geterrorhandler()(err) end
    end
end
ns.Filters.OnChanged(function() GearMenu.Refresh() end)

-- Hide Delisted Groups: Blizzard only greys a listing that is taken down while you look at the list, so the list is
-- built again a moment later. That clears the selected row and moves the others, so it waits while a row is
-- selected or the pointer is over the window.
local pending = false
local function dropDelisted()
    local frame = _G.LFGBrowseFrame
    if ns.db.hideDelisted ~= true or not (frame and frame:IsShown()) then pending = false return end
    local selection = frame.selectionBehavior
    if frame.searching or frame:IsMouseOver() or (selection and selection:HasSelection()) then
        C_Timer.After(2, dropDelisted)
        return
    end
    pending = false
    GearMenu.Refresh()
end

function GearMenu.OnResultUpdated(id)
    if pending or not (ns.db and ns.db.hideDelisted == true) or not C_LFGList then return end
    local ok, info = pcall(C_LFGList.GetSearchResultInfo, id)
    if ok and type(info) == "table" and info.isDelisted and not info.hasSelf then
        pending = true
        C_Timer.After(1, dropDelisted)
    end
end

-- Only touches Blizzard's frame when the feature is on. The Group Browser may load after us, so retry a few times.
function GearMenu.Start(attempt)
    if not GearMenu.FilterEnabled() then return end
    attempt = attempt or 1
    local hooked = (not GearMenu.IsEnabled()) or GearMenu.Hook()
    local sorted = GearMenu.HookResults()
    if hooked and sorted then return end
    if attempt < 10 then
        C_Timer.After(2, function() GearMenu.Start(attempt + 1) end)
    end
end

-- /synodia filters: whether the filtering is wired up, for reporting a problem. Prints no personal data.
function ns.commands.filters()
    local F = ns.Filters
    ns:Print("gear button:", _G.LFGBrowseFrameOptionsButton and "found" or "missing", "menu tag:", tostring(ns.db.menuTag))
    ns:Print("enabled:", tostring(GearMenu.IsEnabled()), "sort hooked:", tostring(GearMenu.IsSortHooked()),
        "| active group:", F.GroupCount(), "player:", F.PlayerCount(), "playstyle:", tostring(F.GetPlaystyle()), "no bosses:", tostring(F.GetNoBosses()))
    ns:Print("sort calls:", tostring(GearMenu.sortCalls or 0), "last kept/total:", tostring(GearMenu.lastKept), "/", tostring(GearMenu.lastTotal),
        "players in second list:", #(GearMenu.playerIds or {}))
    local db = ns.db
    ns:Print("level range:", tostring(db.levelRange), "| hide delisted:", tostring(db.hideDelisted), "| only groups that need my roles:", tostring(db.matchRoles))
end
