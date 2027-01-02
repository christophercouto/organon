-- Synodia: a safety net for the Group Browser's "Searching...".
--
-- After you list yourself Blizzard's code searches by itself. If an addon has changed anything on Create Listing, the
-- game refuses that search, yet Blizzard's code goes on waiting for the results and the browser hangs. Synodia changes
-- nothing there; should a search be refused all the same, this ends the waiting.
local _, ns = ...
local L = ns.L

local Guard = {}
ns.SearchGuard = Guard

local function stopWaiting()
    local browse = _G.LFGBrowseFrame
    if not (browse and browse.searching and type(browse.UpdateResultList) == "function") then return end
    browse.searching = false
    ns.Lockdown.Touch()
    if ns.Lockdown.IsActive() then ns.Lockdown.Clear() return end
    browse:UpdateResultList()    -- whatever the last search found; the refresh button works again
    if (browse.totalResults or 0) == 0 and browse.NoResultsFound then
        browse.NoResultsFound:SetText(L["Click the refresh button to search"])
    end
end

-- The game reports the refusal before Blizzard's code starts waiting, so this looks a moment later.
function Guard.OnBlocked(_, name)
    -- with nothing of Synodia's at work, another addon's refused search is none of its business
    if not (ns.GearMenu.FilterEnabled() or ns.GearMenu.IsSortHooked()) then return end
    if type(name) == "string" and name:find("Search()", 1, true) then C_Timer.After(0, stopWaiting) end
end
