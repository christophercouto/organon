-- Akos: what each class's clicks cast, and that the block applies it and leaves combat alone.
package.path = "tools/tests/?.lua;" .. package.path
local Helpers = require("helpers")

local NAMES = { [527] = "Dispel Magic", [528] = "Cure Disease", [552] = "Abolish Disease", [4987] = "Cleanse",
    [1152] = "Purify", [2782] = "Remove Curse", [2893] = "Abolish Poison", [8946] = "Cure Poison", [526] = "Cure Poison",
    [2870] = "Cure Disease", [475] = "Remove Lesser Curse", [19505] = "Devour Magic", [20594] = "Stoneform",
    [1299026] = "Quebrar Maldição" }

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

-- the Orc racial is found by its id, whatever the client calls it
plan = Spells.Plan(world("WARRIOR", { ["Quebrar Maldição"] = { { id = 1299026 } } }))
assert(plan.own.ctrlLeft.value == "Quebrar Maldição" and plan.ownTypes.Curse and not plan.clicks.ctrlLeft)

-- the player's own choice wins, "none" empties a click, and the icons follow the button that removes them
local book = { Cleanse = { { id = 4987 } }, Purify = { { id = 1152 } } }
plan = Spells.Plan(world("PALADIN", book), { left = "purify", right = "cleanse" })
assert(plan.clicks.left.value == "Purify" and plan.clicks.right.value == "Cleanse")
assert(Spells.Corners(plan.clicks).Magic == "TOPRIGHT", "only the right button removes magic now")
plan = Spells.Plan(world("PALADIN", book), { left = "none" })
assert(not plan.clicks.left and plan.auto.left == "cleanse")
assert(not plan.types.Magic and plan.types.Poison)
plan = Spells.Plan(world("SHAMAN", { ["Cure Poison"] = { { id = 526 } }, ["Cure Disease"] = { { id = 2870 } } }))
local corners = Spells.Corners(plan.clicks)
assert(corners.Poison:find("LEFT") and corners.Disease:find("RIGHT"))
-- a potion put on a plain click still works only on yourself
plan = Spells.Plan(world("WARRIOR", {}, { [9030] = 1 }), { left = "restorative" })
assert(plan.own.left and not plan.clicks.left and not next(plan.types))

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
local function listening(event)
    for _, frame in ipairs(env.frames) do if frame.events[event] then return true end end
    return false
end
assert(not listening("BAG_UPDATE_DELAYED") and not listening("SPELLS_CHANGED"), "nothing is watched while off")

ns.Block.SetEnabled(true)
local squares = ns.Block.squares
assert(#squares == 45 and state.slots == 45 * 9 + 2)
local party = squares[2]
assert(party.attributes.unit == "party1" and party.attributes.spell1 == "Dispel Magic" and party.attributes.type2 == "")
assert(party.container.enabled.Magic == true and party.container.enabled.Curse == false)
assert(party.container.enabled.crowdMagic == true and party.container.enabled.crowdCurse == false)
assert(state.drivers[party]:find("@party1,exists", 1, true))

assert(party.corners.Magic == "TOPLEFT" and party.corners.Disease == "BOTTOMRIGHT")

-- a shaman's poison icon sits on the side that cures it
local senv, sns = Helpers.load("OrganonAkos")
senv.UnitClass = function() return "Shaman", "SHAMAN" end
senv.InCombatLockdown = function() return false end
senv.UnitExists = function() return false end
senv.RegisterStateDriver, senv.UnregisterStateDriver = function() end, function() end
senv.Enum, senv.C_Spell, senv.C_Item = env.Enum, env.C_Spell, env.C_Item
senv.C_SpellBook = {
    GetNumSpellBookSkillLines = env.C_SpellBook.GetNumSpellBookSkillLines,
    GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 2 } end,
    GetSpellBookItemInfo = function(slot)
        return slot == 1 and { itemType = 1, name = "Cure Poison", spellID = 526 } or { itemType = 1, name = "Cure Disease", spellID = 2870 }
    end,
}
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

-- a loot that changes nothing sets nothing again
assert(listening("BAG_UPDATE_DELAYED"))
env.C_Timer = { After = function(_, fn) fn() end }
local writes, set = 0, party.SetAttribute
rawset(party, "SetAttribute", function(...) writes = writes + 1; set(...) end)
Helpers.fire(env, "BAG_UPDATE_DELAYED")
assert(writes == 0, "nothing changed, nothing set")
ns.db.clicks.PRIEST = { right = "dispelMagic" }
Helpers.fire(env, "BAG_UPDATE_DELAYED")
assert(writes > 0 and party.attributes.spell2 == "Dispel Magic", "a change is applied")
ns.db.clicks.PRIEST = nil
rawset(party, "SetAttribute", set)

ns.Block.SetClick("right", "dispelMagic")
assert(party.attributes.spell2 == "Dispel Magic")
ns.Block.SetClick("right", nil)
assert(party.attributes.type2 == "")

state.combat = true
ns.Block.SetEnabled(false)
assert(state.drivers[party], "nothing changes in combat")
state.combat = false
Helpers.fire(env, "PLAYER_REGEN_ENABLED")
assert(not state.drivers[party], "applied once the fight is over")

print("akos: ok")

-- the settings page builds, and every click's list offers what the character has
local rows, picked = {}, {}
local cre = env.CreateFrame
env.CreateFrame = function(kind, name, parent, template)
    local frame = cre(kind, name, parent, template)
    if kind == "DropdownButton" then
        rawset(frame, "SetupMenu", function(_, fn) rows[#rows + 1] = fn end)
    end
    return frame
end
env.Settings = { RegisterCanvasLayoutCategory = function(c) return c end, RegisterAddOnCategory = function() end }
ns.Options.Register()
assert(#rows == 9)   -- eight clicks and, without Organon, the language
rows[1](nil, { CreateRadio = function(_, label) picked[#picked + 1] = label end })
assert(picked[1] == "Automatic (Dispel Magic)" and picked[2] == "Nothing" and picked[3] == "Dispel Magic")
print("akos settings: ok")

-- with Organon the page is in its window, under an Akos header, and Blizzard's Options gets none
local game, akos, organon = Helpers.load("OrganonAkos", { with = "Organon" })
Helpers.fire(game, "ADDON_LOADED", "Organon")
Helpers.fire(game, "ADDON_LOADED", "OrganonAkos")
game.UnitClass, game.Enum, game.C_Spell, game.C_Item = env.UnitClass, env.Enum, env.C_Spell, env.C_Item
game.C_SpellBook = env.C_SpellBook
akos.Block.Apply = function() end
local found
for _, page in ipairs(organon.SettingsUI.GetPages()) do
    if page.section == "Akos" then found = page.name end
end
assert(found == "Debuff Removal", "a page under its own header")
organon.SettingsWindow.Show(found)
local shown = table.concat(Helpers.texts(organon.SettingsWindow.GetFrame()), "\n")
assert(shown:find("Show Removal Squares", 1, true) and shown:find("Control + Right-Click", 1, true), "its options")
local added = 0
game.Settings = { RegisterCanvasLayoutCategory = function(c) return c end, RegisterAddOnCategory = function() added = added + 1 end }
akos.Options.Register()
assert(added == 0, "nothing in Blizzard's Options")
print("akos in organon: ok")


-- the skins: Automatic matches a loaded interface, Blizzard leaves the squares alone
local function skinned(loaded, appearance)
    local env, ns = Helpers.load("OrganonAkos")
    env.C_AddOns.IsAddOnLoaded = function(name) return name == loaded end
    local S = { Panel = function() end, Font = function(text) text.refonted = true end,
        GetPanelColor = function() return 0.1, 0.1, 0.1, 1 end }
    env.EllesmereUI = { RegisterSkin = function(name, fn) assert(name == "OrganonAkos"); ns.run = function() fn(S) end end }
    Helpers.fire(env, "ADDON_LOADED", "OrganonAkos")
    if appearance then ns.db.appearance = appearance end
    ns.Synthesis.Start()
    local square, icon = Helpers.newFrame(), Helpers.newFrame()
    square.back, square.fill, square.name = Helpers.newFrame(), Helpers.newFrame(), Helpers.newFrame()
    for _, piece in ipairs({ square.back, square.fill }) do
        rawset(piece, "SetTexture", function(self, path) self.path = path end)
        rawset(piece, "SetColorTexture", function(self) self.path = "colour" end)
    end
    rawset(icon, "SetTexCoord", function(self) self.cropped = true end)
    ns.Synthesis.Square(square)
    ns.Synthesis.Icon(icon)
    return ns, square, icon
end
local sk, square, icon = skinned(nil)
assert(not sk.Synthesis.Active() and not square.fill.path and not icon.cropped, "nothing to match")
sk, square, icon = skinned("FlareUI", "blizzard")
assert(not square.fill.path and not icon.cropped, "Blizzard picked")
sk, square, icon = skinned("FlareUI")
assert(square.fill.path and square.back.path == "colour" and icon.cropped, "matched at once")
sk, square, icon = skinned("EllesmereUI")
assert(not square.fill.path and not icon.cropped, "nothing until EllesmereUI runs the skin")
sk.run()
assert(square.fill.path and square.name.refonted and icon.cropped, "then what was already built is painted")
print("akos skins: ok")

-- the target square: what each class takes off an enemy, off until asked for, and read again with each target
local enemy = Spells.Enemy(world("PRIEST", { ["Dispel Magic"] = { { id = 527 }, { id = 988 } } }))
assert(enemy.clicks.left.value == "Dispel Magic" and enemy.clicks.shiftLeft.value == 527 and enemy.types.Magic)
assert(not next(Spells.Enemy(world("MAGE", {})).types), "nothing for a mage")
NAMES[19801] = "Tranquilizing Shot"
enemy = Spells.Enemy(world("HUNTER", { ["Tranquilizing Shot"] = { { id = 19801 } } }))
assert(enemy.types.Enrage and not enemy.types.Magic and not enemy.clicks.shiftLeft)
enemy = Spells.Enemy(world("HUNTER", { ["Tranquilizing Shot"] = { { id = 19801 } } }), { left = "none" })
assert(not next(enemy.types))

local target = ns.Block.target
local read = 0
rawset(target.container, "UpdateAllAuras", function() read = read + 1 end)
ns.Block.SetEnabled(true)
assert(not state.drivers[target], "off until asked for")
Helpers.fire(env, "PLAYER_TARGET_CHANGED")
assert(read == 0)
ns.Block.SetTarget(true)
assert(state.drivers[target] == "[@target,harm,nodead] show; hide")
assert(target.attributes.unit == "target" and target.attributes.spell1 == "Dispel Magic")
assert(target.container.enabled.Magic == true and target.container.enabled.Enrage == false)
Helpers.fire(env, "PLAYER_TARGET_CHANGED")
assert(read == 1, "the new target is read")
ns.Block.SetTargetClick("left", "none")
assert(not state.drivers[target] and target.attributes.type1 == "")
print("akos target: ok")
