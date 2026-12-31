-- Color Item Stats: Blizzard's own stat texts are recognized with any number in them, and nothing else is painted.
local Helpers = dofile("tools/tests/helpers.lua")
local env, ns = Helpers.load("Organon")
local S = ns.StatColors
local C = S.COLORS
for name, text in pairs({
    ITEM_SPELL_TRIGGER_ONEQUIP = "Equip:",
    ITEM_MOD_STAMINA = "%c%s Stamina", ITEM_MOD_STAMINA_SHORT = "Stamina", ITEM_MOD_SPELL_POWER_SHORT = "Spell Power",
    ITEM_MOD_SPELL_POWER = "Increases spell power by %s.",
    TOOLTIP_ITEM_STAT_CRIT_PERCENT_INCREASE = "Equip: Improves your chance to get a critical strike by %1$.1f%%.",
    TOOLTIP_ITEM_STAT_MANA_REGEN_INCREASE = "Equip: Restores %1$d Mana per 5 sec.",
    TOOLTIP_ITEM_STAT_HASTE_PCT_INCREASE = "Equipar: Aumenta un %1$.1f%% de velocidad.",
    TOOLTIP_ITEM_STAT_SPELL_RESISTANCE_ALL_SCHOOLS_INCREASE = "+%1 $d a todas as resistências",
    TOOLTIP_ITEM_STAT_SPELL_HEALING_INCREASE_DAMAGE_INCREASE = "Equip: Increases healing done by up to %1$d and damage done by up to %2$d.",
    ITEM_RESIST_SINGLE = "%c%d %s Resistance", SPELL_SCHOOL2_CAP = "Fire", RESISTANCE4_NAME = "Frost Resistance",
}) do env[name] = text end

local function is(text, color, why) assert(S.For(text) == color, why or text) end
is("+7 Stamina", C.stamina)
is("-12 Stamina", C.stamina)
is("+1,204 Stamina", C.stamina)
is("+18 Spell Power", C.spell, "a shortened line")
is("Equip: Increases spell power by 30.", C.spell)
is("Equip: Improves your chance to get a critical strike by 1.0%.", C.attack)
is("Equip: Restores 4 Mana per 5 sec.", C.intellect)
is("Equipar: Aumenta un 1.5% de velocidad.", C.attack, "a percent sign before a word")
is("+5 a todas as resistências", C.defense)
is("Equip: Increases healing done by up to 44 and damage done by up to 15.", C.spell)
is("+10 Fire Resistance", C.fire)
is("+10 Frost Resistance", C.frost)
for _, text in ipairs({ "Requires Level 40", "Durability 80 / 80", "12 - 20 Damage", "Set: +20 Stamina", "(2) Set: +20 Stamina",
    "Item Level 45", "Stamina", "Use: Restores 4 Mana per 5 sec. for an hour." }) do
    is(text, nil)
end

-- on a tooltip: off by default, never the name, and grey or red lines keep their color
local post
env.Enum = { TooltipDataType = { Item = 0 } }
env.TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) post = fn end }
Helpers.fire(env, "ADDON_LOADED", "Organon")
S.Start()
local lines = { { "+7 Stamina", 0, 1, 0 }, { "+7 Stamina", 1, 1, 1 }, { "+7 Stamina", 0.5, 0.5, 0.5 }, { "+7 Stamina", 1, 0.13, 0.13 },
    { "+7 Stamina", 0, 1, 0 }, { "Binds when picked up", 1, 1, 1 } }
local painted = {}
for i, line in ipairs(lines) do
    env["GameTooltipTextLeft" .. i] = {
        GetText = function() return line[1] end, GetTextColor = function() return line[2], line[3], line[4] end,
        SetTextColor = function(_, r) painted[i] = r end }
end
env.GameTooltip = { GetName = function() return "GameTooltip" end, NumLines = function() return #lines end }
post(env.GameTooltip)
assert(next(painted) == nil, "off by default")
ns.db.tooltips.colorStats = true
post({ GetName = function() return "GameTooltip" end, NumLines = function() return #lines end })
assert(next(painted) == nil, "only item tooltips it knows")
post(env.GameTooltip)
assert(painted[2] == C.stamina[1] and painted[5] == C.stamina[1], "white and green stats are painted")
assert(not painted[1] and not painted[3] and not painted[4] and not painted[6], "name, grey, red and other text are not")
painted = {}
env.issecretvalue = function() return true end
post(env.GameTooltip)
assert(next(painted) == nil, "protected text is left alone")
print("PASS: Color Item Stats")
