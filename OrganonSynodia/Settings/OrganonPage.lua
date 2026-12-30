-- Synodia: with Organon installed, the options are the Looking For Group page of Organon's settings window.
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
        stack:Track(option.get, option.set, info)      -- the section's Reset does not cover sliders by itself...
    elseif option.kind == "toggles" then
        stack:ToggleDropdown(option.label, option.items, option.get, option.set, option.clear, enabled, info)
        stack:Track(option.any, option.clear, info)    -- ...nor these
    end
end

organon.SettingsUI.AddPage(L["Looking For Group"], function(content)
    local stack = organon.Widgets.Stack(content, { x = 8, y = -8 })
    for _, section in ipairs(ns.Options.Build()) do
        stack:Section(section.title)
        for _, option in ipairs(section.options) do addOption(stack, option) end
    end
end, organon.L["Interface"], L["Filters and a wider window for Blizzard's own Looking For Group."])

function ns.OpenSettings() organon.SettingsWindow.Show(L["Looking For Group"]) end
