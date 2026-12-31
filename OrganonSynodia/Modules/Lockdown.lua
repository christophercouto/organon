-- Synodia: stepping back where the game keeps listing details from addons.
--
-- In dungeons, raids, boss fights and PvP matches the results of a search are secret: Blizzard's code may read them, an
-- addon's may not, and comparing one is an error. Filtering or splitting the list makes the game treat Blizzard's own
-- list as ours from then on (until a /reload), so there its rows fail as well. So once Synodia has worked on the list it
-- stays empty in those places, with a line that says why, and is built again afterwards. A list Synodia never worked on
-- is left to Blizzard, which can still show it.
local _, ns = ...
local L = ns.L

local Lockdown = {}
ns.Lockdown = Lockdown

local CHAT = Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Chat or 5
local ROW_EVENT = "LFG_LIST_SEARCH_RESULT_UPDATED"

local announced = false      -- the game said the restriction is starting; the check below only knows a moment later
local wasActive = false
local touched = false
local rows = setmetatable({}, { __mode = "k" })

function Lockdown.IsActive()
    if announced then return true end
    return C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() or false
end

-- Called wherever Synodia changes or rebuilds Blizzard's list.
function Lockdown.Touch() touched = true end

function Lockdown.IsBlank() return touched and Lockdown.IsActive() end

-- every row either list has made; a row that is out of use still listens for updates to its last result
function Lockdown.WatchRows()
    if type(_G.LFGBrowseSearchEntry_Init) == "function" then
        hooksecurefunc("LFGBrowseSearchEntry_Init", function(row) rows[row] = true end)
    end
end

-- Blizzard says nothing over a list that has results, so the reason goes in the place of "No groups found".
function Lockdown.ShowReason()
    local browse = _G.LFGBrowseFrame
    if not (Lockdown.IsBlank() and browse and browse.NoResultsFound) then return end
    if browse.searching or browse.searchFailed or (browse.totalResults or 0) == 0 then return end
    browse.NoResultsFound:SetText(L["The game hides listings from addons in here. They come back when you leave."])
    browse.NoResultsFound:Show()
end

-- Empties both lists without reading any result.
function Lockdown.Clear()
    local browse = _G.LFGBrowseFrame
    if not (browse and browse.ScrollBox) then return end
    if browse.selectionBehavior then browse.selectionBehavior:ClearSelections() end
    browse.ScrollBox:RemoveDataProvider()
    if ns.ExtendedWindow then ns.ExtendedWindow.Clear() end
    if browse.SearchingSpinner then browse.SearchingSpinner:SetShown(browse.searching == true) end
    if browse.UpdateButtonState then browse:UpdateButtonState() end
    Lockdown.ShowReason()
end

local function update()
    local active = Lockdown.IsActive()
    if active == wasActive then return end
    wasActive = active
    if active then
        if not touched then return end
        for row in pairs(rows) do row:UnregisterEvent(ROW_EVENT) end
        Lockdown.Clear()
    else
        for row in pairs(rows) do row:RegisterEvent(ROW_EVENT) end
        if touched then ns.GearMenu.Refresh() end
    end
end
Lockdown.Update = update

-- Sent before a restriction starts and after it ends.
function Lockdown.OnRestriction(kind, state)
    if kind == CHAT then announced = state ~= 0 end
    if announced then update() end
    C_Timer.After(0, update)
end
