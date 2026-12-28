-- Synodia: without Organon, the options are a page in Blizzard's own Options, under AddOns, built from Blizzard's own
-- checkboxes, dropdowns and slider.
local _, ns = ...
if ns.organon then return end
local L = ns.L

local Page = {}
ns.BlizzardPage = Page

local category

local function plain(text) return (text:gsub("`", ""):gsub("\n%* ", "\n- ")) end

local function tooltip(option)
    local parts = { plain(option.desc) }
    if option.tip then parts[#parts + 1] = plain(option.tip) end
    if option.reload then parts[#parts + 1] = L["Type /reload for a change to take full effect."] end
    return table.concat(parts, "\n\n")
end

local function proxy(id, kind, label, default, get, set)
    return Settings.RegisterProxySetting(category, "OrganonSynodia_" .. id, kind, label, default, get, set)
end

-- Blizzard keeps one type per setting, and a dropdown may mix numbers and words, so its choices go by position.
local function addDropdown(option)
    local function indexOf(id)
        for index, item in ipairs(option.items) do if item.id == id then return index end end
        return 1
    end
    local setting = proxy(option.id, Settings.VarType.Number, option.label, indexOf(option.default),
        function() return indexOf(option.get()) end,
        function(index) if option.items[index] then option.set(option.items[index].id) end end)
    return Settings.CreateDropdown(category, setting, function()
        local choices = Settings.CreateControlTextContainer()
        for index, item in ipairs(option.items) do choices:Add(index, item.label) end
        return choices:GetData()
    end, tooltip(option))
end

local function addOption(option)
    if option.kind == "check" then
        local setting = proxy(option.id, Settings.VarType.Boolean, option.label, option.default, option.get, option.set)
        return Settings.CreateCheckbox(category, setting, tooltip(option))
    elseif option.kind == "dropdown" then
        return addDropdown(option)
    elseif option.kind == "slider" then
        local setting = proxy(option.id, Settings.VarType.Number, option.label, option.default, option.get, option.set)
        local range = Settings.CreateSliderOptions(option.min, option.max, option.step)
        range:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value) return string.format(option.format, value) end)
        return Settings.CreateSlider(category, setting, range, tooltip(option))
    end
    for _, item in ipairs(option.items) do      -- "toggles": Blizzard has no such control, so one checkbox each
        local setting = proxy(option.id .. "_" .. item.id, Settings.VarType.Boolean, item.long, option.default,
            function() return option.get(item.id) end, function(value) option.set(item.id, value) end)
        Settings.CreateCheckbox(category, setting, tooltip(option))
    end
end

-- Dependent options look like every other row (no indent, no smaller text), only greyed out.
local function no() return false end

function Page.Register()
    if category or not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterProxySetting) then return end
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory(L["Organon: Synodia"])
    local extended
    for _, section in ipairs(ns.Options.Build()) do
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(section.title))
        for _, option in ipairs(section.options) do
            local row = addOption(option)
            if option.id == "extendedWindow" then extended = row end
            local enabled = option.child and ns.Options.ExtendedOn or option.enabled
            if row and enabled then
                row:SetParentInitializer(extended, enabled)     -- greys out as soon as Extended Window changes
                row.IsParentInitializerInLayout = no
            end
        end
    end
    Settings.RegisterAddOnCategory(category)
end

function ns.OpenSettings()
    if not category then ns:Print(L["The options are not available in this version of the game."]) return end
    if InCombatLockdown and InCombatLockdown() then ns:Print(L["The options can be opened after combat."]) return end
    Settings.OpenToCategory(category:GetID())
end
