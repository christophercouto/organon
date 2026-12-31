-- Akos: what this character can remove, and what each click on a square casts.
-- The rule of the clicks: left is magic or curse, right is poison or disease. Shift is the lighter cast, middle is
-- Anti-Venom, and on your own square Control uses what only works on you.
local _, ns = ...

local Spells = {}
ns.Spells = Spells

Spells.TYPES = { "Magic", "Curse", "Poison", "Disease" }

local SPELL = {
    dispelMagic = { id = 527, types = { "Magic" } },
    cureDisease = { id = 528, types = { "Disease" } },
    abolishDisease = { id = 552, types = { "Disease" } },
    cleanse = { id = 4987, types = { "Magic", "Poison", "Disease" } },
    purify = { id = 1152, types = { "Poison", "Disease" } },
    removeCurse = { id = 2782, types = { "Curse" } },
    abolishPoison = { id = 2893, types = { "Poison" } },
    curePoisonDruid = { id = 8946, types = { "Poison" } },
    curePoisonShaman = { id = 526, types = { "Poison" } },
    cureDiseaseShaman = { id = 2870, types = { "Disease" } },
    removeLesserCurse = { id = 475, types = { "Curse" } },
    devourMagic = { id = 19505, types = { "Magic" }, pet = true },
}

-- each click takes the first of its list that the character knows; `light` of a spell means its own lowest rank
local CLICKS = {
    PRIEST = { left = { "dispelMagic" }, right = { "abolishDisease", "cureDisease" },
               shiftLeft = { light = "dispelMagic" }, shiftRight = { "cureDisease", after = "abolishDisease" } },
    PALADIN = { left = { "cleanse", "purify" }, right = { "purify" } },
    DRUID = { left = { "removeCurse" }, right = { "abolishPoison", "curePoisonDruid" },
              shiftRight = { "curePoisonDruid", after = "abolishPoison" } },
    SHAMAN = { left = { "curePoisonShaman" }, right = { "cureDiseaseShaman" } },
    MAGE = { left = { "removeLesserCurse" } },
    WARLOCK = { left = { "devourMagic" } },
}

-- strongest first. The tier up to level 45 is left out: its item id is not confirmed.
local ANTI_VENOM = { 19440, 6453, 6452 }

-- what only works on yourself. `side` is the Control click of your own square.
local SELF_ITEMS = {
    jungle = { id = 2633, types = { "Poison", "Disease" } },
    purification = { id = 13462, types = { "Curse", "Poison", "Disease" } },
    restorative = { id = 9030, types = { "Magic", "Curse", "Poison", "Disease" } },
}
local STONEFORM = { id = 20594, types = { "Poison", "Disease" } }
local CURSE_BREAKING = "Curse Breaking"     -- id not confirmed, so found by its English name
local SELF_ORDER = {
    ctrlLeft = { "curseBreaking", "purification", "restorative" },
    ctrlRight = { "stoneform", "jungle", "purification", "restorative" },
}

-- world: { class, ranks(name) -> list of { id } lowest first, name(id), petKnows(id), count(itemID) }
local function knownSpell(world, key)
    local spell = SPELL[key]
    local name = world.name(spell.id)
    if not name then return end
    if spell.pet then
        if world.petKnows(spell.id) then return name, spell, {} end
        return
    end
    local ranks = world.ranks(name)
    if #ranks > 0 then return name, spell, ranks end
end

local function addTypes(set, list)
    for _, t in ipairs(list) do set[t] = true end
end

-- a click's cast: { kind = "spell" | "item", value, types }
local function spellClick(world, choice)
    if not choice then return end
    if choice.after and not knownSpell(world, choice.after) then return end
    if choice.light then
        local _, spell, ranks = knownSpell(world, choice.light)
        if ranks and #ranks > 1 then return { kind = "spell", value = ranks[1].id, types = spell.types } end
        return
    end
    for _, key in ipairs(choice) do
        local name, spell = knownSpell(world, key)
        if name then return { kind = "spell", value = name, types = spell.types } end
    end
end

local function item(id, types) return { kind = "item", value = "item:" .. id, types = types, id = id } end

local function selfCast(world, key)
    if key == "stoneform" then
        local name = world.name(STONEFORM.id)
        if name and #world.ranks(name) > 0 then return { kind = "spell", value = name, types = STONEFORM.types } end
    elseif key == "curseBreaking" then
        if #world.ranks(CURSE_BREAKING) > 0 then return { kind = "spell", value = CURSE_BREAKING, types = { "Curse" } } end
    else
        local it = SELF_ITEMS[key]
        if world.count(it.id) > 0 then return item(it.id, it.types) end
    end
end

-- Returns { clicks = { left, right, ... }, own = the same for your own square, types = { Magic = true }, ownTypes }
function Spells.Plan(world)
    local clicks, types = {}, {}
    for key, choice in pairs(CLICKS[world.class] or {}) do
        local cast = spellClick(world, choice)
        if cast then clicks[key] = cast; addTypes(types, cast.types) end
    end
    local have = {}
    for _, id in ipairs(ANTI_VENOM) do
        if world.count(id) > 0 then have[#have + 1] = id end
    end
    if #have > 0 then
        clicks.middle = item(have[1], { "Poison" })
        if #have > 1 then clicks.shiftMiddle = item(have[#have], { "Poison" }) end
        types.Poison = true
    end
    local own, ownTypes = {}, {}
    for key, cast in pairs(clicks) do own[key] = cast end
    for t in pairs(types) do ownTypes[t] = true end
    for side, order in pairs(SELF_ORDER) do
        for _, key in ipairs(order) do
            local cast = selfCast(world, key)
            if cast then
                own[side] = own[side] or cast
                addTypes(ownTypes, cast.types)
            end
        end
    end
    -- light up only for what a click on the square can actually remove
    local reach = {}
    for _, cast in pairs(own) do addTypes(reach, cast.types) end
    for t in pairs(ownTypes) do if not reach[t] then ownTypes[t] = nil end end
    return { clicks = clicks, own = own, types = types, ownTypes = ownTypes }
end

local CLICK_ATTRIBUTES = {
    left = { "", 1 }, right = { "", 2 }, middle = { "", 3 },
    shiftLeft = { "shift-", 1 }, shiftRight = { "shift-", 2 }, shiftMiddle = { "shift-", 3 },
    ctrlLeft = { "ctrl-", 1 }, ctrlRight = { "ctrl-", 2 },
}

-- every attribute a square may carry, so one left over from before is cleared. An unused click is set to nothing,
-- or a Shift click would fall back to the plain one and cast the strong spell.
function Spells.Attributes(clicks)
    local set = {}
    for key, at in pairs(CLICK_ATTRIBUTES) do
        local prefix, button = at[1], at[2]
        local cast = clicks[key]
        set[prefix .. "type" .. button] = cast and cast.kind or ""
        set[prefix .. "spell" .. button] = cast and cast.kind == "spell" and cast.value or false
        set[prefix .. "item" .. button] = cast and cast.kind == "item" and cast.value or false
    end
    return set
end
