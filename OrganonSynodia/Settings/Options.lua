-- Synodia: every option, described once. Settings/OrganonPage.lua shows them in Organon's settings window and
-- Settings/BlizzardPage.lua in Blizzard's own Options when Organon is not installed.
--
-- A section is { title, options }. An option is a table with:
--   kind       "check", "dropdown", "slider" or "toggles" (several switches behind one dropdown)
--   label, desc, tip
--   get, set   for "toggles": get(id), set(id, value) and clear()
--   default    the value Reset puts back
--   items      dropdown: { id, label }; toggles: { id, label, long = the label when it stands alone }
--   min, max, step, format   slider
--   child      true: belongs to Extended Window and is greyed out while that is off
--   enabled    a function, for an option that is greyed out for another reason
--   reload     true: a change needs a /reload to take full effect
--   preview    the name of its picture in Settings/Previews.lua
-- Backticks around a name are Organon's highlight; Blizzard's page leaves them out.
local _, ns = ...
local L = ns.L

local Options = {}
ns.Options = Options

function Options.ExtendedOn() return ns.db.extendedWindow == true end
local function normalWindow() return not Options.ExtendedOn() end

-- an on/off option that is stored under one key; after(value) applies the change
local function check(key, after, option)
    option.kind, option.default = "check", false
    option.get = function() return ns.db[key] == true end
    option.set = function(value)
        ns.db[key] = value
        if after then after() end
    end
    return option
end

-- an option that trims the results: hook up the filtering if it was not yet, and show the change at once
local function applyFilter()
    ns.GearMenu.Start()
    ns.GearMenu.Refresh()
end

local function within(levels) return { id = levels, label = string.format(L["Within %d Levels"], levels) } end

-- Built when a page is: the saved settings and Blizzard's category names have to be there.
function Options.Build()
    local F = ns.Filters
    return {
        { title = L["Extended Window"], options = {
            check("extendedWindow", function() ns.ExtendedWindow.Start() end, {
                id = "extendedWindow", label = L["Extended Window"], reload = true, preview = "extended",
                desc = L["Makes the Looking For Group window wider on every tab. The Group Browser shows Groups and Players side by side, and Create Listing keeps its categories in view."],
                tip = L["Uses only Blizzard's own list, rows and scroll bar. Every listing shows once, and the filters apply to both sides."],
            }),
            check("filterToggles", function() ns.InlineFilter.Update() end, {
                id = "filterToggles", label = L["Inline Filter Toggles"], child = true, reload = true, preview = "toggles",
                desc = L["Shows the filters as toggles above the two lists of the Extended Window:\n* Groups: which roles are still open, and whether the group already has a tank or healer\n* Players: Tank, Healer, Damage, and the Classes to show"],
                tip = L["The filters apply to Blizzard's own list, so nothing is listed twice."],
            }),
            { id = "groupsSide", kind = "dropdown", label = L["Groups List"], child = true, reload = true, preview = "extended",
                items = { { id = "left", label = L["Left"] }, { id = "right", label = L["Right"] } }, default = "left",
                get = function() return ns.db.groupsSide end,
                set = function(value) ns.db.groupsSide = value end,
                desc = L["The side of the Group Browser the Groups are on. Players take the other side, and the filter toggles move with their list."],
            },
            { id = "scale", kind = "slider", label = L["Window Scale"], child = true, preview = "scale",
                min = 70, max = 130, step = 5, format = "%.0f%%", default = 100,
                get = function() return ns.db.scale or 100 end,
                set = function(value) ns.db.scale = math.floor(value + 0.5); ns.ExtendedWindow.ApplyScale() end,
                desc = L["The size of the whole Looking For Group window. Open the window beside the settings to see it change."],
            },
        } },
        { title = L["Filters"], options = {
            check("inlineFilter", function() ns.InlineFilter.Update() end, {
                id = "inlineFilter", label = L["Inline Filter Button"], enabled = normalWindow, reload = true, preview = "inline",
                desc = L["Adds a Filter button beside the Activity dropdown in the standard window. Its menu:\n* Groups: which roles are still open, and whether the group already has a tank or healer\n* Players: Tank, Healer, Damage, and the Classes to show"],
                tip = L["For the standard window only. With `Extended Window` on, use `Inline Filter Toggles` instead."],
            }),
            { id = "gear", kind = "toggles", label = L["Gear Menu Filters"], reload = true, preview = "gear", default = false,
                items = {
                    { id = "playstyle", label = L["Playstyle"], long = L["Gear Menu: Playstyle"] },
                    { id = "noBosses", label = L["No Bosses Defeated"], long = L["Gear Menu: No Bosses Defeated"] },
                },
                get = F.GearShown, set = F.SetGearShown, any = ns.GearMenu.IsEnabled,
                clear = function() for _, key in ipairs(F.GEAR_KEYS) do F.SetGearShown(key, false) end end,
                desc = L["Which filters Synodia adds to the Group Browser's gear menu, under `Show All Level Ranges`:\n* Playstyle: only groups of one playstyle\n* No Bosses Defeated: only groups on a fresh run\nA `Reset filters` entry comes with them and clears every Synodia filter."],
                tip = L["The first time you open the gear menu after a reload, close it and open it once more."],
            },
            { id = "levelRange", kind = "dropdown", label = L["Player Level Range"], preview = "level",
                items = { { id = 0, label = L["Any Level"] }, within(3), within(5), within(10) }, default = 0,
                get = function() return ns.db.levelRange or 0 end,
                set = function(value) ns.db.levelRange = value; applyFilter() end,
                desc = L["Only lists Players whose level is this close to yours. Groups are not affected."],
            },
            check("resetOnLogin", nil, {
                id = "resetOnLogin", label = L["Reset Filters On Login"], preview = "reset",
                desc = L["Clears the filters you picked in the Group Browser each time you log in. While this is off, they are remembered."],
                tip = L["A /reload keeps them. The options on this page are never cleared."],
            }),
        } },
        { title = L["Tweaks"], options = {
            check("hideDelisted", applyFilter, {
                id = "hideDelisted", label = L["Hide Delisted Groups"], preview = "delisted",
                desc = L["Leaves out the greyed-out listings, groups and players alike, that were taken down since your search."],
                tip = L["A listing that goes while you look at the list is removed once your pointer leaves the window and no row is selected."],
            }),
            check("matchRoles", applyFilter, {
                id = "matchRoles", label = L["Match My Roles"], preview = "roles",
                desc = L["Only lists Groups that still have room for one of the roles you ticked at the top of Create Listing. Players are not affected."],
                tip = L["With no role ticked, every group shows."],
            }),
        } },
    }
end
