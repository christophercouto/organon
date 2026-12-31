-- Synodia without Organon and beside it.
local Helpers = dofile("tools/tests/helpers.lua")

-- Blizzard's Settings, as far as Synodia uses it: it keeps the types strict, as the game does.
local function blizzardSettings(env)
    local made = { rows = {}, headers = {}, settings = {} }
    local function row(kind, setting, extra, tooltip)
        local r = { kind = kind, setting = setting, extra = extra, tooltip = tooltip }
        function r:SetParentInitializer(parent, predicate) assert(parent and parent ~= self); self.parent, self.predicate = parent, predicate end
        function r:IsParentInitializerInLayout() return self.parent ~= nil end
        table.insert(made.rows, r)
        return r
    end
    env.Settings = {
        VarType = { Boolean = "boolean", Number = "number", String = "string" },
        RegisterVerticalLayoutCategory = function(name)
            made.name = name
            return { GetID = function() return 7 end }, { AddInitializer = function(_, header) table.insert(made.headers, header.name) end }
        end,
        RegisterProxySetting = function(_, variable, kind, name, default, get, set)
            assert(not made.settings[variable], "one variable, one setting")
            assert(type(default) == kind and type(get()) == kind, variable .. " keeps its type")
            local s = { name = name, default = default, get = get, set = set }
            made.settings[variable] = s
            return s
        end,
        RegisterAddOnCategory = function() made.registered = (made.registered or 0) + 1 end,
        CreateCheckbox = function(_, s, tip) assert(type(s.default) == "boolean"); return row("check", s, nil, tip) end,
        CreateDropdown = function(_, s, options, tip) return row("dropdown", s, options, tip) end,
        CreateSlider = function(_, s, options, tip) return row("slider", s, options, tip) end,
        CreateSliderOptions = function(min, max, step) return { min = min, max = max, step = step, SetLabelFormatter = function(self, _, fn) self.text = fn end } end,
        CreateControlTextContainer = function()
            local data = {}
            return { Add = function(_, value, label) table.insert(data, { value = value, label = label }) end, GetData = function() return data end }
        end,
        OpenToCategory = function(id) made.opened = id end,
    }
    env.CreateSettingsListSectionHeaderInitializer = function(name) return { name = name } end
    env.MinimalSliderWithSteppersMixin = { Label = { Right = 1 } }
    return made
end

-- alone ---------------------------------------------------------------------
local env, ns = Helpers.load("OrganonSynodia")
local made = blizzardSettings(env)
assert(env.Organon == nil and ns.organon == nil and ns.Previews == nil)
Helpers.fire(env, "ADDON_LOADED", "OrganonSynodia")
Helpers.fire(env, "PLAYER_LOGIN")
for key, value in pairs({ extendedWindow = false, inlineFilter = false, gearMenu = false, scale = 100 }) do
    assert(env.OrganonSynodiaDB[key] == value, "default: " .. key)
end
assert(made.name == "Organon: Synodia" and made.registered == 1)
assert(table.concat(made.headers, ",") == "Extended Window,Filters,Synthesis,Language")
assert(#made.rows == 12, "11 options, the gear menu one as two checkboxes, got " .. #made.rows)
local byName = {}
for _, row in ipairs(made.rows) do
    byName[row.setting.name] = row
    assert(row.tooltip and not row.tooltip:find("`", 1, true), "plain tooltip: " .. row.setting.name)
end
local function option(name) return assert(byName[name], name) end

-- dependent options grey out, without an indent
local child = option("Groups List Side")
assert(child.parent == option("Extended Window") and child.predicate() == false and not child:IsParentInitializerInLayout())
assert(option("Inline Filter Button").predicate() == true)
option("Extended Window").setting.set(true)
assert(ns.db.extendedWindow == true and child.predicate() == true and option("Inline Filter Button").predicate() == false)
option("Extended Window").setting.set(false)

-- a dropdown goes by position and stores the real value
assert(option("Player Level Range").extra()[3].label == "Within 5 Levels")
option("Player Level Range").setting.set(3)
assert(ns.db.levelRange == 5)
option("Window Scale").setting.set(85)
assert(ns.db.scale == 85 and option("Window Scale").extra.text(85) == "85%")
option("Gear Menu: No Bosses Defeated").setting.set(true)
assert(ns.Filters.GearShown("noBosses") and not ns.Filters.GearShown("playstyle"))

-- Blizzard's Defaults button puts every default back
for _, row in ipairs(made.rows) do row.setting.set(row.setting.default) end
assert(ns.db.levelRange == 0 and ns.db.scale == 100 and ns.db.gearMenu == false)

env.SlashCmdList.ORGANONSYNODIA("")
assert(made.opened == 7, "/synodia opens the page")
made.opened = nil
env.InCombatLockdown = function() return true end
env.SlashCmdList.ORGANONSYNODIA("")
assert(made.opened == nil, "not in combat")

-- beside Organon -------------------------------------------------------------
local both, synodia, organon = Helpers.load("OrganonSynodia", { with = "Organon" })
local added = blizzardSettings(both)
assert(synodia.organon == organon and synodia.BlizzardPage == nil)
Helpers.fire(both, "ADDON_LOADED", "Organon")
Helpers.fire(both, "ADDON_LOADED", "OrganonSynodia")
assert(synodia.db.scale == 100, "defaults")
both.SlashCmdList.ORGANONSYNODIA("")
local text = table.concat(Helpers.texts(organon.SettingsWindow.GetFrame()), "\n")
assert(text:find("Groups List Side", 1, true), "/synodia opens the page in Organon's window")
assert(#added.rows == 0, "and there is no second page in Blizzard's options")
organon.SettingsWindow.BuildAll()
local pages = 0
for _, page in ipairs(organon.SettingsUI.GetPages()) do if page.section == "Synodia" then pages = pages + 1 end end
assert(pages == 3, "a page for each section, under one header")

-- Organon alone has no page for it
local _, plain = Helpers.load("Organon")
for _, page in ipairs(plain.SettingsUI.GetPages()) do assert(page.section ~= "Synodia") end

print("PASS: Synodia alone and beside Organon")
