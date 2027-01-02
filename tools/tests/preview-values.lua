-- Each option's preview looks different for each of its values, and changing an option brings it up in the Info Panel.
local Helpers = dofile("tools/tests/helpers.lua")

-- these need another addon or a popup's answer before they change; Automatic may be the same language as the next
local SKIP = { ["Sync Action Bars"] = true, ["Overlay Appearance"] = true, ["Window Appearance"] = true, ["Square Appearance"] = true, ["Language"] = true }

-- what a preview shows: its pieces and their words
local function picture(preview)
    local pieces = {}
    preview:Render(Helpers.newFrame())
    for id, piece in pairs(preview.canvas.objects) do
        local red = rawget(piece, "red")        -- an overlay slot that waits for its second click
        if piece:IsShown() then
            pieces[#pieces + 1] = id .. "=" .. tostring(rawget(piece, "text")) .. " " .. tostring(rawget(piece, "textColor")) .. (red and red:IsShown() and " red" or "")
        end
    end
    table.sort(pieces)
    return table.concat(pieces, "\n")
end

local function check(addon)
    local env, ns, organon = Helpers.load(addon, addon ~= "Organon" and { with = "Organon" } or nil)
    organon = organon or ns
    Helpers.fire(env, "ADDON_LOADED", "Organon")
    if addon ~= "Organon" then Helpers.fire(env, "ADDON_LOADED", addon) end
    if addon == "OrganonEpibole" then ns.Casting.Apply = function() end end        -- needs the game's own bindings
    if addon == "OrganonAkos" then      -- a priest with one spell, and the squares left unbuilt
        ns.Block.Apply = function() end
        env.C_SpellBook = {
            GetNumSpellBookSkillLines = function() return 1 end,
            GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 1 } end,
            GetSpellBookItemInfo = function() return { itemType = 1, name = "Dispel Magic", spellID = 527 } end,
        }
        env.Enum = { SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1 } }
        env.C_Spell = { GetSpellName = function(id) return id == 527 and "Dispel Magic" or nil end }
        env.C_Item = { GetItemCount = function() return 0 end }
    end
    local options, makeStack = {}, organon.Widgets.Stack
    organon.Widgets.Stack = function(...)
        local stack = makeStack(...)
        local function record(name, pick)
            local original = stack[name]
            stack[name] = function(self, ...)
                local option = pick(...)
                options[#options + 1] = option
                option.control = original(self, ...)
                return option.control
            end
        end
        record("Checkbox", function(title, get, set, _, info) return { title, get, set, { true, false, true }, info } end)
        record("Dropdown", function(title, items, get, set, _, info)
            local values = {}
            for i, item in ipairs(items) do values[i] = item.id end
            return { title, get, set, values, info }
        end)
        record("Slider", function(title, min, max, _, get, set, _, _, info) return { title, get, set, { min, max }, info } end)
        record("ToggleDropdown", function(title, items, get, set, _, _, info)
            return { title, function() return get(items[1].id) end, function(v) set(items[1].id, v) end, { true, false }, info }
        end)
        record("Tabs", function(items, get, set, info) return { info.title, get, set, { items[1].id, items[2].id, items[3].id }, info } end)
        return stack
    end
    organon.SettingsWindow.Show(organon.SettingsUI.GetPages()[1].name)
    organon.SettingsWindow.BuildAll()
    -- changing an option brings it up, whatever the panel was showing
    if addon == "Organon" then
        organon.SettingsWindow.Show("Edit Mode")
        for _, option in ipairs(options) do
            if option[1] == "Mark Crate Items" then
                option.control.GetChecked = function() return true end
                option.control:RunScript("OnClick")
            end
        end
        local text = table.concat(Helpers.texts(organon.SettingsWindow.GetFrame()), "\n")
        assert(text:find("Mark Crate Items\nTooltips > Waylaid Crates", 1, true), "the changed option is the one shown")
        ns.db.tooltips.markCrateItems = false
    end
    for _, option in ipairs(options) do
        if option[4][1] == true and not SKIP[option[1]] then option[3](true) end
    end
    local seen = 0
    for _, option in ipairs(options) do
        local title, get, set, values, info = option[1], option[2], option[3], option[4], option[5]
        if info and info.preview and not SKIP[title] then
            local before
            for _, value in ipairs(values) do
                set(value)
                assert(get() == value, title .. ": could not be set to " .. tostring(value))
                local now = picture(info.preview)
                assert(now ~= before, title .. ": its preview is the same with " .. tostring(value))
                before = now
            end
            seen = seen + 1
        end
    end
    return seen
end

local core, synodia, epibole = check("Organon"), check("OrganonSynodia"), check("OrganonEpibole")
local akos = check("OrganonAkos")
assert(akos == core + 14, "the squares and every click: " .. akos - core)
assert(core >= 20 and synodia >= 8 and epibole >= 1, "options checked")
print("PASS: previews follow their options (" .. core .. ", " .. synodia .. ", " .. epibole .. ", " .. akos - core .. ")")
