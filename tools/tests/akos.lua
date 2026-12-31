-- Akos: what each class's clicks cast, and that the block applies it and leaves combat alone.
package.path = "tools/tests/?.lua;" .. package.path
local Helpers = require("helpers")

local NAMES = { [527] = "Dispel Magic", [528] = "Cure Disease", [552] = "Abolish Disease", [4987] = "Cleanse",
    [1152] = "Purify", [2782] = "Remove Curse", [2893] = "Abolish Poison", [8946] = "Cure Poison", [526] = "Cure Poison",
    [2870] = "Cure Disease", [475] = "Remove Lesser Curse", [19505] = "Devour Magic", [20594] = "Stoneform" }

local env, ns = Helpers.load("OrganonAkos")
local Spells = ns.Spells

local function world(class, book, bags)
    return {
        class = class,
        ranks = function(name) return book[name] or {} end,
        name = function(id) return NAMES[id] end,
        petKnows = function() return false end,
        count = function(id) return bags and bags[id] or 0 end,
    }
end

-- priest: two ranks of Dispel Magic give a light left click that casts the first rank by id
local plan = Spells.Plan(world("PRIEST", { ["Dispel Magic"] = { { id = 527 }, { id = 988 } },
    ["Cure Disease"] = { { id = 528 } }, ["Abolish Disease"] = { { id = 552 } } }))
assert(plan.clicks.left.value == "Dispel Magic")
assert(plan.clicks.shiftLeft.value == 527)
assert(plan.clicks.right.value == "Abolish Disease")
assert(plan.clicks.shiftRight.value == "Cure Disease")
assert(plan.types.Magic and plan.types.Disease and not plan.types.Curse and not plan.types.Poison)

-- before the stronger spell: right casts the simple one and there is no light click
plan = Spells.Plan(world("PRIEST", { ["Dispel Magic"] = { { id = 527 } }, ["Cure Disease"] = { { id = 528 } } }))
assert(plan.clicks.right.value == "Cure Disease")
assert(not plan.clicks.shiftLeft and not plan.clicks.shiftRight)

-- paladin: Cleanse on the left, Purify on the right
plan = Spells.Plan(world("PALADIN", { Cleanse = { { id = 4987 } }, Purify = { { id = 1152 } } }))
assert(plan.clicks.left.value == "Cleanse" and plan.clicks.right.value == "Purify")

-- a warrior with nothing lights nothing; with Anti-Venom, poison, strongest first
plan = Spells.Plan(world("WARRIOR", {}))
assert(not next(plan.types) and not next(plan.ownTypes))
plan = Spells.Plan(world("WARRIOR", {}, { [6452] = 3, [6453] = 1 }))
assert(plan.clicks.middle.value == "item:6453" and plan.clicks.shiftMiddle.value == "item:6452")
assert(plan.types.Poison and not plan.types.Disease)

-- what only works on you lights only your own square
plan = Spells.Plan(world("WARRIOR", { Stoneform = { { id = 20594 } } }, { [9030] = 1 }))
assert(not next(plan.types))
assert(plan.own.ctrlRight.value == "Stoneform" and plan.own.ctrlLeft.value == "item:9030")
assert(plan.ownTypes.Magic and plan.ownTypes.Poison)
assert(not plan.clicks.ctrlLeft)

-- an unused click is set to nothing, so Shift+click can't fall back to the plain spell
local set = Spells.Attributes({ left = { kind = "spell", value = "Cleanse" } })
assert(set["type1"] == "spell" and set["spell1"] == "Cleanse" and set["shift-type1"] == "" and set["type2"] == "")

-- the whole block, against doubles
local state = { combat = false, drivers = {}, slots = 0 }
env.InCombatLockdown = function() return state.combat end
env.UnitExists = function() return true end
env.UnitName = function(unit) return unit end
env.UnitClass = function() return "Priest", "PRIEST" end
env.RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 } }
env.RegisterStateDriver = function(frame, _, text) state.drivers[frame] = text end
env.UnregisterStateDriver = function(frame) state.drivers[frame] = nil end
env.Enum = { SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1 } }
env.C_Spell = { GetSpellName = function(id) return NAMES[id] end }
env.C_SpellBook = {
    GetNumSpellBookSkillLines = function() return 1 end,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 1 } end,
    GetSpellBookItemInfo = function() return { itemType = 1, name = "Dispel Magic", spellID = 527 } end,
}
env.C_Item = { GetItemCount = function() return 0 end }
local create = env.CreateFrame
env.CreateFrame = function(kind, name, parent, template)
    local frame = create(kind, name, parent, template)
    local attributes = {}
    rawset(frame, "attributes", attributes)
    rawset(frame, "SetAttribute", function(_, key, value) attributes[key] = value end)
    if kind == "AuraContainer" then
        local enabled = {}
        rawset(frame, "enabled", enabled)
        rawset(frame, "AddAuraSlot", function(_, key, _, options)
            state.slots = state.slots + 1
            enabled[key] = true
            local button = create("AuraButton", nil, frame)
            options.initializeFrame(button)
            return button
        end)
        rawset(frame, "SetAuraSlotEnabled", function(_, key, on) enabled[key] = on end)
    end
    return frame
end

Helpers.fire(env, "ADDON_LOADED", "OrganonAkos")
Helpers.fire(env, "PLAYER_LOGIN")
assert(ns.db.enabled == false, "off by default")
assert(#ns.Block.squares == 0, "nothing is built while off")

ns.Block.SetEnabled(true)
local squares = ns.Block.squares
assert(#squares == 45 and state.slots == 45 * 6)
local party = squares[2]
assert(party.attributes.unit == "party1" and party.attributes.spell1 == "Dispel Magic" and party.attributes.type2 == "")
assert(party.container.enabled.Magic == true and party.container.enabled.Curse == false)
assert(state.drivers[party]:find("@party1,exists", 1, true))

assert(party.corners.Magic == "TOPLEFT" and party.corners.Disease == "BOTTOMRIGHT")

-- a shaman's poison icon sits on the side that cures it
local senv, sns = Helpers.load("OrganonAkos")
senv.UnitClass = function() return "Shaman", "SHAMAN" end
senv.InCombatLockdown = function() return false end
senv.UnitExists = function() return false end
senv.RegisterStateDriver, senv.UnregisterStateDriver = function() end, function() end
senv.Enum, senv.C_Spell, senv.C_Item, senv.C_SpellBook = env.Enum, env.C_Spell, env.C_Item, env.C_SpellBook
local scre = senv.CreateFrame
senv.CreateFrame = function(kind, name, parent, template)
    local frame = scre(kind, name, parent, template)
    if kind == "AuraContainer" then
        rawset(frame, "AddAuraSlot", function(_, _, _, options)
            local button = scre("AuraButton", nil, frame)
            options.initializeFrame(button)
            return button
        end)
    end
    return frame
end
Helpers.fire(senv, "ADDON_LOADED", "OrganonAkos")
sns.Block.SetEnabled(true)
assert(sns.Block.squares[1].corners.Poison == "TOPLEFT" and sns.Block.squares[1].corners.Disease == "BOTTOMRIGHT")

state.combat = true
ns.Block.SetEnabled(false)
assert(state.drivers[party], "nothing changes in combat")
state.combat = false
Helpers.fire(env, "PLAYER_REGEN_ENABLED")
assert(not state.drivers[party], "applied once the fight is over")

print("akos: ok")
