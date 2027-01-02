-- Synodia: every option, described once. Settings/OrganonPage.lua shows them in Organon's settings window and
-- Settings/BlizzardPage.lua in Blizzard's own Options when Organon is not installed.
--
-- A section is { id, title, options }: in Organon's window a page, in Blizzard's a heading. An option is a table with:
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
    local sections = {
        { id = "window", title = L["Extended Window"], options = {
            check("extendedWindow", function() ns.ExtendedWindow.Start() end, {
                id = "extendedWindow", label = L["Extended Window"], reload = true, preview = "extended",
                desc = L["Makes the Looking For Group window wider on every tab. The Group Browser shows Groups and Players side by side, with Send Message and Group Invite at the top. Create Listing keeps its categories in view."],
                tip = L["Every listing still shows only once. The rows and their right-click menu stay as they are. A player's tooltip also shows their zone."],
            }),
            { id = "groupsSide", kind = "dropdown", label = L["Groups List Side"], child = true, reload = true, preview = "sides",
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
        { id = "filters", title = L["Filters"], options = {
            check("filterToggles", function() ns.InlineFilter.Update() end, {
                id = "filterToggles", label = L["Inline Filter Toggles"], child = true, reload = true, preview = "toggles",
                desc = L["Shows the filters as toggles above the two lists of the Extended Window:\n* Groups: which roles are still open, and whether the group already has a tank or healer\n* Players: Tank, Healer, Damage, and the Classes to show"],
                tip = L["The toggles only hide listings from the results. They do not change what the game searches for."],
            }),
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
                desc = L["Which filters are added to the Group Browser's gear menu, under `Show All Level Ranges`:\n* Playstyle: only listings of the playstyle you pick, groups and players alike\n* No Bosses Defeated: only groups that have not defeated a boss yet. Players are not affected\n`Reset filters` is added with them. It clears every filter you picked in the Group Browser, but none of the options on this page."],
                tip = L["If the filters are missing the first time you open the gear menu, close it and open it once more."],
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
            check("hideDelisted", applyFilter, {
                id = "hideDelisted", label = L["Hide Delisted Listings"], preview = "delisted",
                desc = L["Hides the greyed-out listings, groups and players alike, that were taken down since your search. Your own listing is never hidden."],
                tip = L["A listing taken down while you look at the list is hidden once your pointer leaves the window and no row is selected."],
            }),
        } },
    }
    -- greyed out, with the reason, while there is no interface to match
    local skin = ns.Synthesis.Available()
    sections[#sections + 1] = { id = "synthesis", title = L["Synthesis"], options = {
        { id = "appearance", kind = "dropdown", label = L["Window Appearance"], reload = true, preview = "appearance",
            enabled = function() return skin ~= nil end,
            items = { { id = "auto", label = L["Automatic"] }, { id = "blizzard", label = "Blizzard" } }, default = "auto",
            get = function() return ns.db.appearance end,
            set = function(value) ns.db.appearance = value end,
            desc = L["How the parts Synodia adds to the Looking For Group window look:\n* Automatic: matches the interface addon you have loaded\n* Blizzard: as Synodia comes"],
            tip = skin and string.format(L["Automatic is matching %s. A skin that addon puts on Blizzard's own window is switched off there, not here."], skin.addon)
                or string.format(L["Greyed out because there is nothing to match. It can match %s, while that addon's own Looking For Group skin is on."], ns.Synthesis.Names()),
        },
    } }
    -- without Organon, whose Locale page has this choice, Synodia offers it itself
    if not _G.Organon then
        sections[#sections + 1] = { id = "language", title = L["Language"], options = {
            { id = "language", kind = "dropdown", label = L["Language"], reload = true,
                items = { { id = "auto", label = L["Automatic"] }, { id = "enUS", label = "English" },
                    { id = "ptBR", label = "Português (Brasil)" }, { id = "ptPT", label = "Português (Portugal)" },
                    { id = "esES", label = "Español (España)" }, { id = "esMX", label = "Español (Latinoamérica)" } },
                default = "auto",
                get = function() return ns.db.language end,
                set = function(value) ns.db.language = value end,
                desc = L["The language Synodia is written in. Automatic follows your game. Words the game supplies, such as class and playstyle names, stay in your game's language. A change takes effect after a reload."],
            },
        } }
    end
    return sections
end
