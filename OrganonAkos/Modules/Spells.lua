-- Akos: what this character can remove, and what each click on a square casts.
-- Until the player picks otherwise: left is magic or curse, right is poison or disease, Shift is the lighter cast,
-- middle is Anti-Venom, and on your own square Control uses what only works on you.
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
    purge = { id = 370, types = { "Magic" } },
    tranquilizingShot = { id = 19801, types = { "Enrage" } },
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

-- what takes a buff off an enemy
local ENEMY = { PRIEST = "dispelMagic", SHAMAN = "purge", WARLOCK = "devourMagic", HUNTER = "tranquilizingShot" }

-- strongest first. The tier up to level 45 is left out: its item id is not confirmed.
local ANTI_VENOM = { 19440, 6453, 6452 }

-- what only works on yourself. `side` is the Control click of your own square.
local SELF_ITEMS = {
    jungle = { id = 2633, types = { "Poison", "Disease" } },
    purification = { id = 13462, types = { "Curse", "Poison", "Disease" } },
    restorative = { id = 9030, types = { "Magic", "Curse", "Poison", "Disease" } },
}
local STONEFORM = { id = 20594, types = { "Poison", "Disease" } }
local SHATTER_CURSE = { id = 1299026, types = { "Curse" } }     -- the Orc racial, once called Curse Breaking
local SELF_ORDER = {
    ctrlLeft = { "shatterCurse", "purification", "restorative" },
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

-- a cast: { kind = "spell" | "item", value, types, self, id (of an item) }
local function item(id, types) return { kind = "item", value = "item:" .. id, types = types, id = id } end

-- everything this character can put on a click right now: { [key] = cast }, and the keys in the order to list them
local function available(world)
    local casts, order = {}, {}
    local function add(key, cast)
        casts[key] = cast
        order[#order + 1] = key
    end
    local listed = {}
    for _, choice in pairs(CLICKS[world.class] or {}) do
        for _, key in ipairs(choice) do listed[key] = true end
        if choice.light then listed[choice.light] = true end
    end
    local keys = {}
    for key in pairs(listed) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b) return SPELL[a].id < SPELL[b].id end)
    for _, key in ipairs(keys) do
        local name, spell, ranks = knownSpell(world, key)
        if name then
            add(key, { kind = "spell", value = name, types = spell.types })
            if #ranks > 1 then add(key .. ":light", { kind = "spell", value = ranks[1].id, types = spell.types }) end
        end
    end
    local have = {}
    for _, id in ipairs(ANTI_VENOM) do
        if world.count(id) > 0 then have[#have + 1] = id end
    end
    if #have > 0 then add("antiVenom", item(have[1], { "Poison" })) end
    if #have > 1 then add("antiVenom:light", item(have[#have], { "Poison" })) end
    local stoneform = world.name(STONEFORM.id)
    if stoneform and #world.ranks(stoneform) > 0 then
        add("stoneform", { kind = "spell", value = stoneform, types = STONEFORM.types, self = true })
    end
    local shatter = world.name(SHATTER_CURSE.id)
    if shatter and #world.ranks(shatter) > 0 then
        add("shatterCurse", { kind = "spell", value = shatter, types = SHATTER_CURSE.types, self = true })
    end
    for _, key in ipairs({ "jungle", "purification", "restorative" }) do
        local it = SELF_ITEMS[key]
        if world.count(it.id) > 0 then
            local cast = item(it.id, it.types)
            cast.self = true
            add(key, cast)
        end
    end
    return casts, order
end

-- what each click casts until the player says otherwise: { [click] = key }
local function automatic(world, casts)
    local keys = {}
    for click, choice in pairs(CLICKS[world.class] or {}) do
        if not choice.after or casts[choice.after] then
            if choice.light then
                local key = choice.light .. ":light"
                if casts[key] then keys[click] = key end
            else
                for _, key in ipairs(choice) do
                    if casts[key] then keys[click] = key break end
                end
            end
        end
    end
    if casts.antiVenom then keys.middle = "antiVenom" end
    if casts["antiVenom:light"] then keys.shiftMiddle = "antiVenom:light" end
    for side, order in pairs(SELF_ORDER) do
        for _, key in ipairs(order) do
            if casts[key] then keys[side] = key break end
        end
    end
    return keys
end

Spells.CLICKS = { "left", "right", "middle", "shiftLeft", "shiftRight", "shiftMiddle", "ctrlLeft", "ctrlRight" }

-- chosen: { [click] = key or "none" }, only for the clicks the player changed.
-- Returns { clicks (on others), own (on your own square), types, ownTypes, casts, order, auto }
function Spells.Plan(world, chosen)
    local casts, order = available(world)
    local auto = automatic(world, casts)
    local clicks, own, types, ownTypes = {}, {}, {}, {}
    for _, click in ipairs(Spells.CLICKS) do
        local key = auto[click]
        if chosen and chosen[click] then key = chosen[click] end
        local cast = key and casts[key]
        if cast then
            own[click] = cast
            addTypes(ownTypes, cast.types)
            if not cast.self then        -- what only works on you does nothing on another's square
                clicks[click] = cast
                addTypes(types, cast.types)
            end
        end
    end
    return { clicks = clicks, own = own, types = types, ownTypes = ownTypes, casts = casts, order = order, auto = auto }
end

Spells.TARGET_CLICKS = { "left", "shiftLeft", "right" }

-- the target square, for your enemy target: { clicks, types = { Magic | Enrage }, casts, order, auto }
function Spells.Enemy(world, chosen)
    local casts, order, auto, clicks, types = {}, {}, {}, {}, {}
    local key = ENEMY[world.class]
    if key then
        local name, spell, ranks = knownSpell(world, key)
        if name then
            casts[key], order[1], auto.left = { kind = "spell", value = name, types = spell.types }, key, key
            if #ranks > 1 then
                local light = key .. ":light"
                casts[light], order[2], auto.shiftLeft = { kind = "spell", value = ranks[1].id, types = spell.types }, light, light
            end
        end
    end
    for _, click in ipairs(Spells.TARGET_CLICKS) do
        local picked = auto[click]
        if chosen and chosen[click] then picked = chosen[click] end
        local cast = picked and casts[picked]
        if cast then
            clicks[click] = cast
            addTypes(types, cast.types)
        end
    end
    return { clicks = clicks, types = types, casts = casts, order = order, auto = auto }
end

-- Where each type's icon sits: on the half whose mouse button removes it. Magic and curses lean left, poisons and
-- diseases right, unless only the other button removes them.
local HOME = { Magic = { "LEFT", "TOP" }, Curse = { "LEFT", "BOTTOM" },
               Poison = { "RIGHT", "TOP" }, Disease = { "RIGHT", "BOTTOM" } }
local BUTTON_CLICKS = { LEFT = { "left", "shiftLeft", "ctrlLeft" }, RIGHT = { "right", "shiftRight", "ctrlRight" } }

local function removes(clicks, side, dispelType)
    for _, click in ipairs(BUTTON_CLICKS[side]) do
        for _, t in ipairs(clicks[click] and clicks[click].types or {}) do
            if t == dispelType then return true end
        end
    end
    return false
end

-- { [type] = "TOPLEFT" ... }, no two alike
function Spells.Corners(clicks)
    local corners, taken = {}, {}
    -- the types a click removes choose their places first
    local first, rest = {}, {}
    for _, dispelType in ipairs(Spells.TYPES) do
        local list = (removes(clicks, "LEFT", dispelType) or removes(clicks, "RIGHT", dispelType)) and first or rest
        list[#list + 1] = dispelType
    end
    for _, dispelType in ipairs(rest) do first[#first + 1] = dispelType end
    for _, dispelType in ipairs(first) do
        local side, row = HOME[dispelType][1], HOME[dispelType][2]
        local other = side == "LEFT" and "RIGHT" or "LEFT"
        if not removes(clicks, side, dispelType) and removes(clicks, other, dispelType) then side, other = other, side end
        local otherRow = row == "TOP" and "BOTTOM" or "TOP"
        for _, corner in ipairs({ row .. side, otherRow .. side, row .. other, otherRow .. other }) do
            if not taken[corner] then
                corners[dispelType], taken[corner] = corner, true
                break
            end
        end
    end
    return corners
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
