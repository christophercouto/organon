-- Synodia: with Organon installed, the options are pages under a Synodia header in Organon's settings window.
local _, ns = ...
local organon = ns.organon
if not organon then return end
local L = ns.L

local function defaultLabel(option)
    if option.kind == "slider" then return string.format(option.format, option.default) end
    if option.kind == "dropdown" then
        for _, item in ipairs(option.items) do if item.id == option.default then return item.label end end
    end
    return L["Off"]
end

local function addOption(stack, option)
    local enabled = option.child and ns.Options.ExtendedOn or option.enabled or true
    local info = {
        desc = option.desc, tip = option.tip, default = defaultLabel(option), defaultValue = option.default,
        reload = option.reload, preview = ns.Previews[option.preview],
        needs = option.child and L["Extended Window"] or nil,
    }
    if option.kind == "check" then
        stack:Checkbox(option.label, option.get, option.set, enabled, info)
    elseif option.kind == "dropdown" then
        stack:Dropdown(option.label, option.items, option.get, option.set, enabled, info)
    elseif option.kind == "slider" then
        stack:Slider(option.label, option.min, option.max, option.step, option.get, option.set, option.format, enabled, info)
    elseif option.kind == "toggles" then
        stack:ToggleDropdown(option.label, option.items, option.get, option.set, option.clear, enabled, info)
        stack:Track(option.any, option.clear, info)    -- the Defaults button does not cover these by itself
    end
end

organon.SettingsUI.Describe(L["Synodia"], L["Looking For Group: filters and more room for Blizzard's own window."])
-- one page for each section of Options.lua
local function addPage(id, name, description)
    organon.SettingsUI.Describe(name, description)
    organon.SettingsUI.AddPage(name, function(content)
        local stack = organon.Widgets.Stack(content, { x = 8, y = -8 })
        for _, section in ipairs(ns.Options.Build()) do
            if section.id == id then
                for _, option in ipairs(section.options) do addOption(stack, option) end
            end
        end
    end, L["Synodia"])
end
addPage("window", L["Extended Window"], L["Looking For Group: a wider window, with groups and players side by side."])
addPage("filters", L["Filters"], L["Looking For Group: more filters for the Group Browser."])
addPage("synthesis", L["Synthesis"], L["Appearance: match the interface addon you use."])

function ns.OpenSettings() organon.SettingsWindow.Show(L["Extended Window"]) end
