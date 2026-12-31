-- Organon: Color Item Stats. The stat lines of an item tooltip in a color per kind of stat.
-- A line is recognized by Blizzard's own text for it, with the numbers taken out, so it works in every game language.
local _, ns = ...

local Stats = {}
ns.StatColors = Stats

-- Families share a color: what Intellect gives looks like Intellect
local COLORS = {
    strength  = { 0.93, 0.66, 0.42 },
    agility   = { 1.00, 0.94, 0.45 },
    stamina   = { 0.67, 0.86, 0.42 },     -- with Health
    intellect = { 0.36, 0.74, 1.00 },     -- with Mana
    spirit    = { 0.72, 0.74, 1.00 },
    attack    = { 1.00, 0.56, 0.22 },     -- Attack Power, critical strikes, hit, haste
    spell     = { 0.84, 0.60, 1.00 },     -- Spell Power, healing
    defense   = { 0.68, 0.80, 0.86 },     -- Armor, Defense, dodge, parry, block, All Resistances
    holy      = { 1.00, 0.90, 0.60 },
    fire      = { 1.00, 0.50, 0.30 },
    nature    = { 0.45, 0.90, 0.45 },
    frost     = { 0.55, 0.92, 1.00 },
    shadow    = { 0.72, 0.56, 0.95 },
    arcane    = { 1.00, 0.62, 0.90 },
}
Stats.COLORS = COLORS

local SCHOOLS = { "holy", "fire", "nature", "frost", "shadow", "arcane" }      -- the game's school numbers, 1 to 6

-- names inside Blizzard's TOOLTIP_ITEM_STAT_<name>_INCREASE and _DECREASE
local LONG = {
    strength = { "STRENGTH" }, agility = { "AGILITY" }, spirit = { "SPIRIT" },
    stamina = { "STAMINA", "HEALTH", "HEALTH_REGEN" }, intellect = { "INTELLECT", "MANA", "MANA_REGEN" },
    attack = { "ATTACK_POWER", "RANGED_ATTACK_POWER", "WEAPON_DAMAGE", "CRIT_PERCENT", "HIT_PERCENT", "HASTE_PCT",
        "EXPERTISE_PCT", "ARMOR_PENETRATION", "AP_VS_BEAST", "AP_VS_DEMON", "AP_VS_DRAGONKIN", "AP_VS_ELEMENTAL",
        "AP_VS_GIANT", "AP_VS_HUMANOID", "AP_VS_MECHANICAL", "AP_VS_UNDEAD" },
    spell = { "SPELL_POWER", "SPELL_DAMAGE", "SPELL_HEALING", "SPELL_PENETRATION", "SPELL_HEALING_INCREASE_DAMAGE",
        "SPELL_HEALING_DECREASE_DAMAGE",         "SD_VS_BEAST", "SD_VS_DEMON", "SD_VS_DRAGONKIN", "SD_VS_ELEMENTAL", "SD_VS_GIANT", "SD_VS_HUMANOID",
        "SD_VS_MECHANICAL", "SD_VS_UNDEAD" },
    defense = { "ARMOR", "DEFENSE", "DODGE_PCT", "PARRY_PCT", "BLOCK_CHANCE", "BLOCK_VALUE", "SPELL_RESISTANCE_ALL_SCHOOLS" },
}
for _, school in ipairs(SCHOOLS) do
    LONG[school] = { school:upper() .. "_DAMAGE", school:upper() .. "_PENETRATION" }
end

-- names inside ITEM_MOD_<name> (a whole line) and ITEM_MOD_<name>_SHORT (the stat's name, as in "+12 Spell Power")
local MODS = {
    strength = { "STRENGTH" }, agility = { "AGILITY" }, spirit = { "SPIRIT" },
    stamina = { "STAMINA", "HEALTH", "HEALTH_REGEN", "HEALTH_REGENERATION" },
    intellect = { "INTELLECT", "MANA", "MANA_REGENERATION", "POWER_REGEN0" },
    attack = { "ATTACK_POWER", "MELEE_ATTACK_POWER", "RANGED_ATTACK_POWER", "CRIT_RATING", "HIT_RATING", "HASTE_RATING",
        "EXPERTISE_RATING", "ARMOR_PENETRATION_RATING", "CRIT_MELEE_RATING", "CRIT_RANGED_RATING", "HIT_MELEE_RATING",
        "HIT_RANGED_RATING" },
    spell = { "SPELL_POWER", "SPELL_DAMAGE_DONE", "SPELL_HEALING_DONE", "SPELL_PENETRATION", "CRIT_SPELL_RATING", "HIT_SPELL_RATING" },
    defense = { "EXTRA_ARMOR", "DEFENSE_SKILL_RATING", "DODGE_RATING", "PARRY_RATING", "BLOCK_RATING", "BLOCK_VALUE",
        "SPELL_RESISTANCE_ALL_SCHOOLS" },
}
for _, school in ipairs(SCHOOLS) do
    MODS[school] = { school:upper() .. "_DAMAGE_DONE", school:upper() .. "_PENETRATION" }
end

-- "Equip: Improves your chance to hit by 1.0%." and "+7 Stamina" become "Equip: Improves your chance to hit by #%" and "+# Stamina"
local function plain(text)
    return (text:gsub("%d[%d.,]*%d", "#"):gsub("%d", "#"):gsub("%s+", " "):gsub("^ ", ""):gsub("[. ]+$", ""))
end
-- the same for Blizzard's text, where %1$d, %.1f and %s stand for the number and %c for its sign
local function plainFormat(text, sign)
    text = text:gsub("%%%%", "\1"):gsub("%%%d?%$?c", sign):gsub("%%%d?%s?%$?[%d.]*[dsf]", "#"):gsub("\1", "%%")
    return plain(text)
end

local known
local function learn()
    known = {}
    local function add(text, color)
        if type(text) ~= "string" or text == "" then return end
        for _, sign in ipairs({ "+", "-" }) do
            local line = plainFormat(text, sign)
            -- a text that is nothing but a number would match far too much
            if line:find("#", 1, true) and line:find("[^#%%%s%-+.]") then known[line] = known[line] or color end
        end
    end
    local equip = ITEM_SPELL_TRIGGER_ONEQUIP
    for family, names in pairs(LONG) do
        for _, name in ipairs(names) do
            add(_G["TOOLTIP_ITEM_STAT_" .. name .. "_INCREASE"], COLORS[family])
            add(_G["TOOLTIP_ITEM_STAT_" .. name .. "_DECREASE"], COLORS[family])
        end
    end
    for family, names in pairs(MODS) do
        for _, name in ipairs(names) do
            local whole, short = _G["ITEM_MOD_" .. name], _G["ITEM_MOD_" .. name .. "_SHORT"]
            add(whole, COLORS[family])
            if type(whole) == "string" and type(equip) == "string" then add(equip .. " " .. whole, COLORS[family]) end
            if type(short) == "string" then
                add("%c%d " .. short, COLORS[family])
                add("%c%d%% " .. short, COLORS[family])
            end
        end
    end
    add(ITEM_RESIST_ALL, COLORS.defense)
    for i, school in ipairs(SCHOOLS) do
        local name = _G["RESISTANCE" .. i .. "_NAME"]
        if type(name) == "string" then add("%c%d " .. name, COLORS[school]) end
        for _, key in ipairs({ "_NAME", "_CAP" }) do
            local called = _G["SPELL_SCHOOL" .. i .. key]
            if type(called) == "string" and type(ITEM_RESIST_SINGLE) == "string" then
                add((ITEM_RESIST_SINGLE:gsub("%%%d?%$?s", function() return called end)), COLORS[school])
            end
        end
    end
end

-- the color for a line of text, or nil when it is not a stat
function Stats.For(text)
    if not text:find("%d") then return nil end
    if not known then learn() end
    return known[plain(text)]
end

function Stats.IsEnabled() return ns.db.tooltips.colorStats == true end

-- grey is a bonus that doesn't count now, red something you can't use: those say more than a stat's color
local function free(r, g, b)
    local high, low = math.max(r, g, b), math.min(r, g, b)
    if high < 0.7 and high - low < 0.05 then return false end
    return not (r > 0.9 and g < 0.3 and b < 0.3)
end

function Stats.Paint(tooltip)
    local name = tooltip.GetName and tooltip:GetName()
    if not name then return end
    for i = 2, tooltip:NumLines() do
        local line = _G[name .. "TextLeft" .. i]
        local text = line and line:GetText()
        if text and not (issecretvalue and issecretvalue(text)) then
            local color = Stats.For(text)
            if color and free(line:GetTextColor()) then line:SetTextColor(color[1], color[2], color[3]) end
        end
    end
end

function Stats.Start()
    if Stats.started then return end
    Stats.started = true
    if not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType) then return end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
        if not Stats.IsEnabled() then return end
        -- the item, a linked item, and the equipped ones beside them
        if tooltip == GameTooltip or tooltip == ItemRefTooltip or tooltip == ShoppingTooltip1 or tooltip == ShoppingTooltip2
            or tooltip == ItemRefShoppingTooltip1 or tooltip == ItemRefShoppingTooltip2 then
            Stats.Paint(tooltip)
        end
    end)
end
