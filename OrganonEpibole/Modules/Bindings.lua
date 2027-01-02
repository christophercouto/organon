-- Epibole: the bindings: what the player bound, and what each binding does right now.
--   Global bindings are shared by every character: { [id] = key } for the ids in ORDER, and a second table for second keys.
--   Spell bindings belong to one character, in one list for all its talents: { spell = id, rank = true | nil, key = "SHIFT-1" }
--   or { macro = "name", body = "its text", key = ... }. rank is set when the player chose that exact rank; without it the
--   highest known is cast. group is set when the binding is for one talent group only. A spell that the talents in use
--   don't have stays in the list and leaves its key to others. key2 is the second key, as the game's own bindings have.
-- Keys are written the way the game writes them: "1", "SHIFT-R", "ALT-CTRL-BUTTON4", "MOUSEWHEELUP".
local _, ns = ...
local L = ns.L

local Bindings = {}
ns.Bindings = Bindings

-- the first of these the player knows is the one that is cast; ones the game lacks are skipped
local CLASS_SPELLS = {
    dispel = {
        PRIEST = { 527, 552, 528 },         -- Dispel Magic, Abolish Disease, Cure Disease
        PALADIN = { 4987, 1152 },           -- Cleanse, Purify
        DRUID = { 2782, 2893, 8946 },       -- Remove Curse, Abolish Poison, Cure Poison
        SHAMAN = { 526, 2870 },             -- Cure Poison, Cure Disease
        MAGE = { 475 },                     -- Remove Lesser Curse
    },
    resurrect = {
        PRIEST = { 2006 },                  -- Resurrection
        PALADIN = { 7328 },                 -- Redemption
        DRUID = { 20484 },                  -- Rebirth
        SHAMAN = { 2008 },                  -- Ancestral Spirit
    },
}

local GLOBAL = {
    target = { name = L["Target Unit"], icon = 132212 },           -- the icons of Blizzard's Click Cast Bindings
    menu = { name = L["Context Menu"], icon = 134331 },
    dispel = { name = L["Dispel"], icon = 135894 },
    resurrect = { name = L["Resurrect"], icon = 135955 },
    trinket1 = { name = L["Trinket 1"], slot = 13 },
    trinket2 = { name = L["Trinket 2"], slot = 14 },
}
local ORDER = { "target", "menu", "dispel", "resurrect", "trinket1", "trinket2" }

local function db() return ns.db end

-- The spellbook ----------------------------------------------------------------------------
-- { { name, spells = { { id, name, rank (text), low } } } }, a group per tab of the spellbook
function Bindings.Spellbook()
    local groups = {}
    local Book, Bank = C_SpellBook, Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    if not (Book and Bank) then return groups end
    for line = 1, Book.GetNumSpellBookSkillLines() do
        local info = Book.GetSpellBookSkillLineInfo(line)
        if info and not info.shouldHide and not info.offSpecID then
            local group = { name = info.name, spells = {} }
            for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local item = Book.GetSpellBookItemInfo(slot, Bank)
                if item and item.itemType == Enum.SpellBookItemType.Spell and not item.isPassive and not item.isOffSpec then
                    group.spells[#group.spells + 1] = {
                        id = item.spellID or item.actionID, name = item.name, rank = item.subName,
                        low = Book.IsSpellBookItemLowRank(slot, Bank) and true or false,
                    }
                end
            end
            if #group.spells > 0 then groups[#groups + 1] = group end
        end
    end
    return groups
end

local shared       -- during one reading: { book, talents = { [group] = trees } }, so each is read once

-- runs fn with the spellbook and the talents read at most once, however many bindings ask
function Bindings.Together(fn)
    if shared then return fn() end
    shared = { talents = {} }
    local ok, result = pcall(fn)
    shared = nil
    if not ok then error(result, 0) end
    return result
end

-- every rank the player knows of the spell with this name
function Bindings.Ranks(name)
    local ranks = {}
    if shared then shared.book = shared.book or Bindings.Spellbook() end
    for _, group in ipairs(shared and shared.book or Bindings.Spellbook()) do
        for _, spell in ipairs(group.spells) do
            if spell.name == name then ranks[#ranks + 1] = spell end
        end
    end
    return ranks
end

-- Talents --------------------------------------------------------------------------------------
-- the talent group in use: 1, or 2 on a character with dual talents
function Bindings.Group()
    local Info = C_SpecializationInfo
    return Info and Info.GetActiveSpecGroup and Info.GetActiveSpecGroup() or 1
end

function Bindings.Groups() return GetNumSpecGroups and GetNumSpecGroups() or 1 end

-- a talent group's trees in order, { { name, spent, spells = { { id, name, learned } } } }: every active spell in them,
-- learned or not. Empty when the game doesn't say.
local function readTalents(group)
    local config = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(group)
    local info = config and C_Traits.GetConfigInfo(config)
    local id = info and info.treeIDs and info.treeIDs[1]
    if not id then return {} end
    local trees, byGroup, ids = {}, {}, {}
    local shown = C_Traits.GetGroupDisplayInfoByTreeID(id)
    table.sort(shown, function(a, b) return a.orderIndex < b.orderIndex end)
    for i, display in ipairs(shown) do
        trees[i] = { name = display.displayName, spent = 0, spells = {} }
        byGroup[display.groupID], ids[i] = trees[i], display.groupID
    end
    for _, points in ipairs(C_Traits.GetGroupCurrencyInfo(config, ids) or {}) do
        local currency, tree = points.currencyInfos and points.currencyInfos[1], byGroup[points.traitNodeGroupID]
        if currency and tree then tree.spent = currency.spent or 0 end
    end
    for _, nodeID in ipairs(C_Traits.GetTreeNodes(id) or {}) do
        local node = C_Traits.GetNodeInfo(config, nodeID)
        local tree
        for _, groupID in ipairs(node and node.groupIDs or {}) do tree = tree or byGroup[groupID] end
        for _, entryID in ipairs(tree and node.entryIDs or {}) do
            local entry = C_Traits.GetEntryInfo(config, entryID)
            local definition = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
            local spell = definition and definition.spellID
            local name = spell and C_Spell.GetSpellName(spell)
            if name and not C_Spell.IsSpellPassive(spell) then
                local active = node.activeEntry and node.activeEntry.entryID == entryID
                tree.spells[#tree.spells + 1] = { id = spell, name = name, learned = active and (node.activeRank or 0) > 0 or false }
            end
        end
    end
    return trees
end
function Bindings.Talents(group)
    if not (C_Traits and C_SpecializationInfo and C_SpecializationInfo.GetCombatConfigIDForSpecGroup) then return {} end
    if shared and shared.talents[group] then return shared.talents[group] end
    local ok, trees = pcall(readTalents, group)
    trees = ok and trees or {}
    if shared then shared.talents[group] = trees end
    return trees
end

-- what a talent group is called: the tree with the most points in it, or the game's own word when that says nothing
function Bindings.GroupName(group)
    local function main(which)
        local best
        for _, tree in ipairs(Bindings.Talents(which)) do
            if tree.spent > (best and best.spent or 0) then best = tree end
        end
        return best and best.name
    end
    local plain = group == 2 and DUAL_SPEC_SECONDARY or DUAL_SPEC_PRIMARY or tostring(group)
    local name = main(group)
    if not name or name == main(3 - group) then return plain end
    return name
end

-- can this talent group cast the spell? The spellbook only answers for the group in use; for the other the talents do.
function Bindings.IsKnown(id, group)
    local name = C_Spell.GetSpellName(id)
    if not name then return false end
    if group ~= Bindings.Group() then
        for _, tree in ipairs(Bindings.Talents(group)) do
            for _, spell in ipairs(tree.spells) do      -- any other spell is the same in both
                if spell.name == name then return spell.learned end
            end
        end
    end
    return #Bindings.Ranks(name) > 0
end

-- what can be bound: the spellbook, and in it the talents this character has not learned now, marked unlearned
function Bindings.Choices()
    local tabs, byName, known = Bindings.Spellbook(), {}, {}
    for _, tab in ipairs(tabs) do
        byName[tab.name] = tab
        for _, spell in ipairs(tab.spells) do known[spell.name] = true end
    end
    for _, tree in ipairs(Bindings.Talents(Bindings.Group())) do
        for _, spell in ipairs(tree.spells) do
            if not known[spell.name] then
                known[spell.name] = true
                local tab = byName[tree.name]
                if not tab then
                    tab = { name = tree.name, spells = {} }
                    byName[tree.name], tabs[#tabs + 1] = tab, tab
                end
                tab.spells[#tab.spells + 1] = { id = spell.id, name = spell.name, low = false, unlearned = true }
            end
        end
    end
    return tabs
end

-- Macros -----------------------------------------------------------------------------------------
-- { { name, macros = { { index, name, icon } } } }: the shared ones, then this character's
function Bindings.Macros()
    if not GetNumMacros then return {} end
    local first = Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_ACCOUNT_MACROS or 120
    local shared, own = GetNumMacros()
    local lists = {}
    local function read(name, from, count)
        local list = { name = name, macros = {} }
        for index = from + 1, from + (count or 0) do
            local title, icon = GetMacroInfo(index)
            if title then list.macros[#list.macros + 1] = { index = index, name = title, icon = icon } end
        end
        if #list.macros > 0 then lists[#lists + 1] = list end
    end
    read(GENERAL_MACROS or L["Macros"], 0, shared)
    read(string.format(CHARACTER_SPECIFIC_MACROS or "%s", UnitName("player") or ""), first, own)
    return lists
end

-- where the macro of a binding is now. Macros move as others come and go, and names can be shared: the text tells two of
-- the same name apart, and a macro that was rewritten is still found by its name.
local function findMacro(entry)
    local byName
    for _, list in ipairs(Bindings.Macros()) do
        for _, macro in ipairs(list.macros) do
            if macro.name == entry.macro then
                if entry.body and GetMacroBody(macro.index) == entry.body then return macro.index, macro.icon end
                byName = byName or macro
            end
        end
    end
    if not byName then return nil end
    entry.body = GetMacroBody(byName.index)
    return byName.index, byName.icon
end

local function spellName(id) return C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) end
local function spellIcon(id) return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id) end

local function classSpells(id)
    local lists = CLASS_SPELLS[id]
    local _, class = UnitClass("player")
    return lists and lists[class]
end

-- the spell a Dispel or Resurrect binding casts for this character, or nil
local function classSpell(id)
    for _, spell in ipairs(classSpells(id) or {}) do
        local name = spellName(spell)
        if name and #Bindings.Ranks(name) > 0 then return spell, name end
    end
end

-- Lists --------------------------------------------------------------------------------------
-- each talent group had a list of its own at first. Joined into one, only what clashes stays with its group.
local function join(lists)
    local list = {}
    for group = 1, 2 do
        for _, entry in ipairs(lists[group] or {}) do
            local same, clash
            for _, other in ipairs(list) do
                if entry.key and other.key == entry.key then clash = other end
                if other.key == entry.key and other.spell == entry.spell and other.rank == entry.rank and other.macro == entry.macro then same = true end
            end
            if not same then
                if clash then clash.group, entry.group = 1, 2 end
                list[#list + 1] = entry
            end
        end
    end
    return { list = list }
end

-- this character's spell bindings, made on first use
function Bindings.Spells()
    local characters = db().characters
    local guid = UnitGUID("player") or "player"
    local mine = characters[guid]
    if not (mine and mine.list) then
        mine = join(mine or {})
        characters[guid] = mine
    end
    return mine.list
end

-- does the binding do its job with these talents? Where it doesn't, it leaves its key alone.
function Bindings.Works(entry, group)
    if entry.group and entry.group ~= group and Bindings.Groups() > 1 then return false end
    return entry.macro ~= nil or Bindings.IsKnown(entry.spell, group)
end

-- two bindings can have the same key as long as no talents have use for both
local function clash(a, b)
    for group = 1, Bindings.Groups() do
        if Bindings.Works(a, group) and Bindings.Works(b, group) then return true end
    end
    return false
end

-- the global rows this class has a use for
function Bindings.Globals()
    local list = {}
    for _, id in ipairs(ORDER) do
        if not CLASS_SPELLS[id] or classSpells(id) then list[#list + 1] = id end
    end
    return list
end

-- Changing them --------------------------------------------------------------------------------
-- key may be nil: unbound. A key does one thing at a time, so whatever had it in the same list loses it, unless the two
-- are never of use with the same talents. Where a spell and a global
-- binding share a key the spell wins, and the global one has it back for the characters that don't use it.
-- slot is 1 or 2: every binding has room for two keys, and the first is filled first.
function Bindings.GlobalKeys(id) return db().global[id] or nil, db().second[id] or nil end

local function setGlobalKeys(id, first, second)
    if not first then first, second = second, nil end
    db().global[id] = first or false        -- false, not nil: the defaults fill what is missing
    db().second[id] = second
end

function Bindings.SetGlobal(id, key, slot)
    for _, other in ipairs(key and ORDER or {}) do
        local first, second = Bindings.GlobalKeys(other)
        if first == key or second == key then
            setGlobalKeys(other, first ~= key and first or nil, second ~= key and second or nil)
        end
    end
    local first, second = Bindings.GlobalKeys(id)
    if slot == 2 then second = key else first = key end
    setGlobalKeys(id, first, second)
    ns.Casting.Apply()
end

local function setKeys(entry, first, second)
    if not first then first, second = second, nil end
    entry.key, entry.key2 = first, second
end

-- takes the key from whatever else has use for it at the same time
local function claim(entry, key)
    for _, other in ipairs(key and Bindings.Spells() or {}) do
        if (other.key == key or other.key2 == key) and (other == entry or clash(entry, other)) then
            setKeys(other, other.key ~= key and other.key or nil, other.key2 ~= key and other.key2 or nil)
        end
    end
end

function Bindings.SetKey(entry, key, slot)
    claim(entry, key)
    if slot == 2 then setKeys(entry, entry.key, key) else setKeys(entry, key, entry.key2) end
    ns.Casting.Apply()
end

-- group: the only talent group the binding is for, or nil for both
function Bindings.SetGroup(entry, group)
    entry.group = group
    local first, second = entry.key, entry.key2
    claim(entry, first)                     -- it may meet another one with its key now
    claim(entry, second)
    setKeys(entry, first, second)
    ns.Casting.Apply()
end

-- low: this is a lower rank, chosen on purpose
function Bindings.AddSpell(id, low)
    local entry = { spell = id, rank = low or nil }
    table.insert(Bindings.Spells(), entry)
    ns.Casting.Apply()
    return entry
end

function Bindings.AddMacro(index)
    local entry = { macro = GetMacroInfo(index), body = GetMacroBody(index) }
    table.insert(Bindings.Spells(), entry)
    ns.Casting.Apply()
    return entry
end

-- Quick Bind: gives the key to this spell, on a row of it with room for one, or on a new one
function Bindings.Quick(id, low, key)
    local found
    for _, entry in ipairs(Bindings.Spells()) do
        if entry.spell == id and (entry.rank or false) == (low or false) then
            if entry.key == key or entry.key2 == key then return entry end
            if not entry.key2 then found = found or entry end
        end
    end
    found = found or Bindings.AddSpell(id, low)
    Bindings.SetKey(found, key, found.key and 2 or 1)
    return found
end

function Bindings.SetRank(entry, id, low)
    entry.spell, entry.rank = id, low or nil
    ns.Casting.Apply()
end

function Bindings.Remove(entry)
    local list = Bindings.Spells()
    for i, other in ipairs(list) do
        if other == entry then table.remove(list, i) break end
    end
    ns.Casting.Apply()
end

-- Reading them -----------------------------------------------------------------------------------
function Bindings.KeyText(key)
    if not key then return nil end
    return GetBindingText and GetBindingText(key) or key
end

local function idle(entry)
    local group = Bindings.Group()
    if Bindings.Works(entry, group) then return nil end
    local other = 3 - group
    if Bindings.Groups() > 1 and Bindings.Works(entry, other) then return string.format(L["Used in %s"], Bindings.GroupName(other)) end
    return L["Not Learned"]
end

-- name, icon, rank text (only for a chosen rank), and why it does nothing with the talents in use
function Bindings.Describe(entry)
    if entry.macro then
        local index, icon = findMacro(entry)
        return entry.macro, icon or 134400, nil, not index and L["Macro Not Found"] or idle(entry)
    end
    local rank = entry.rank and C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(entry.spell)
    return spellName(entry.spell) or L["Unknown Spell"], spellIcon(entry.spell) or 134400, rank ~= "" and rank or nil,
        idle(entry)
end

-- name, icon, the spell or item it uses now, its keys, and the names of the bindings that have taken them, as { first, second }
function Bindings.DescribeGlobal(id)
    local info = GLOBAL[id]
    local keys = { Bindings.GlobalKeys(id) }
    local icon, uses = info.icon, nil
    if info.slot then
        icon = GetInventoryItemTexture and GetInventoryItemTexture("player", info.slot) or 136528
    elseif CLASS_SPELLS[id] then
        local spell, name = classSpell(id)
        if spell then icon, uses = spellIcon(spell) or icon, name end
    end
    local taken = {}
    for _, entry in ipairs(Bindings.Spells()) do
        for slot = 1, 2 do
            local key = keys[slot]
            if key and (entry.key == key or entry.key2 == key) and Bindings.Works(entry, Bindings.Group()) then
                taken[slot] = Bindings.Describe(entry)
            end
        end
    end
    return info.name, icon, uses, keys, taken
end

-- what every key does now: { [key] = { kind = "target" | "menu" | "spell" | "macro" | "trinket", value } }
local function plan()
    local plan = {}
    local function put(action, first, second)
        if first then plan[first] = action end
        if second then plan[second] = action end
    end
    for _, id in ipairs(ORDER) do
        if CLASS_SPELLS[id] then
            local _, name = classSpell(id)
            if name then put({ kind = "spell", value = name }, Bindings.GlobalKeys(id)) end
        elseif GLOBAL[id].slot then
            put({ kind = "trinket", value = GLOBAL[id].slot }, Bindings.GlobalKeys(id))
        else
            put({ kind = id }, Bindings.GlobalKeys(id))
        end
    end
    for _, entry in ipairs(Bindings.Spells()) do
        local value
        if entry.key and Bindings.Works(entry, Bindings.Group()) then
            if entry.macro then
                value = findMacro(entry)
            else
                -- a name casts the highest rank known, a number that very rank
                value = entry.rank and entry.spell or spellName(entry.spell)
            end
        end
        if value then put({ kind = entry.macro and "macro" or "spell", value = value }, entry.key, entry.key2) end
    end
    return plan
end

function Bindings.Plan() return Bindings.Together(plan) end
