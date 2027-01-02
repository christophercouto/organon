-- Organon: what the macros on the action bars are and what they cast, for Sync Action Bars and the spellbook.
local _, ns = ...

local Macros = {}
ns.BarMacros = Macros

local PAGE = 12
local PAGES = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 13, 14, 15 } -- 11 and 12 are the game's own, for vehicles and possession

function Macros.EachSlot(run)
    for _, page in ipairs(PAGES) do
        for i = 1, PAGE do run((page - 1) * PAGE + i) end
    end
end

-- Macros ---------------------------------------------------------------------------------------
-- A button names its macro by the macro's number, or by the spell or item it uses right now. Numbers move when a
-- macro is added or deleted, and names can be blank or shared, so a macro is saved as { "macro", name, list, text }.
local macros        -- every macro, in the game's order; read again after Macros.Forget()

function Macros.plain(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

function Macros.All()
    if macros then return macros end
    macros = {}
    local first = Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_ACCOUNT_MACROS or 120
    local account, character = GetNumMacros()
    local function add(from, count, list)
        for index = from + 1, from + (count or 0) do
            local name, icon, text = GetMacroInfo(index)
            name, icon, text = Macros.plain(name), Macros.plain(icon), Macros.plain(text)
            if name then macros[#macros + 1] = { index = index, name = name, icon = icon, list = list, text = text or "" } end
        end
    end
    add(0, account, "account")
    add(first, character, "character")
    return macros
end

function Macros.blank(name) return not name or not name:find("%S") end

local function uses(macro, kind, id)
    if kind == "spell" then return Macros.plain(GetMacroSpell(macro.index)) == id end
    local _, link = GetMacroItem(macro.index)
    link = Macros.plain(link)
    return link ~= nil and C_Item.GetItemInfoInstant(link) == id
end

-- the macro on a button, or nil when two different ones fit equally well
function Macros.On(slot, id, useKind)
    local label = Macros.plain(C_ActionBar.GetActionText(slot))
    local byUse = useKind == "spell" or useKind == "item"
    local icon = Macros.plain(C_ActionBar.GetActionTexture(slot))
    local best, found, unsure = -1, nil, nil
    for _, macro in ipairs(Macros.All()) do
        if macro.name == label or (Macros.blank(label) and Macros.blank(macro.name)) then
            local fit = icon and macro.icon == icon and 1 or 0
            if byUse then
                if uses(macro, useKind, id) then fit = fit + 2 end
            elseif macro.index == id then
                fit = fit + 4
            end
            if fit > best then best, found, unsure = fit, macro, nil
            elseif fit == best and macro.text ~= found.text then unsure = true end
        end
    end
    if not unsure then return found end
end

-- the number a saved macro has now: the same one if it is there, else the one of its name, as after an edit
function Macros.Number(want)
    local best, found = 0, nil
    for _, macro in ipairs(Macros.All()) do
        local named, texted = macro.name == want[2], macro.text == want[4]
        if (named and not Macros.blank(want[2])) or texted then
            local fit = (named and 4 or 0) + (texted and 2 or 0) + (macro.list == want[3] and 1 or 0)
            if fit > best then best, found = fit, macro.index end
        end
    end
    return found
end

-- What a macro casts -------------------------------------------------------------------------
-- Blizzard's own commands that cast, in the game's language and in English (SLASH_CAST1, SLASH_CAST2, ...)
local CASTS = { CAST = "one", USE = "one", CASTSEQUENCE = "list", CASTRANDOM = "list", USERANDOM = "list" }
local commands
local function command(word)
    if not commands then
        commands = {}
        for name, kind in pairs(CASTS) do
            local i = 1
            while _G["SLASH_" .. name .. i] do
                commands[_G["SLASH_" .. name .. i]:lower()] = kind
                i = i + 1
            end
        end
    end
    return commands[word:lower()]
end

local function trim(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end

-- one spelling for a name with a rank: "Heal( Rank 2 )" -> "heal(rank 2)"
local function tidy(name) return (name:lower():gsub("%s*%(%s*", "("):gsub("%s*%)$", ")")) end

-- true when a choice is meant for the other talent set, or for a spell known or not: [spec:2], [known:...]
local function elsewhere(choice, set)
    local any = false
    for conditions in choice:gmatch("%[(.-)%]") do
        any = true
        local wanted = conditions:match("%f[%a]spec:([%d/]+)")
        if not conditions:find("known:", 1, true) and (not wanted or wanted:find(set, 1, true)) then return false end
    end
    return any
end

-- adds every spell or item a macro's text can cast to names, in lower case, whatever its conditions say now.
-- With a talent set, leaves out the choices that are only for the other one.
function Macros.Read(text, names, set)
    for line in text:gmatch("[^\r\n]+") do
        local word, rest = line:match("^%s*(/[^%s%[]+)([%s%[].+)$")     -- "/cast[mod] Heal" needs no space
        local kind = word and command(word)
        if kind then
            for choice in rest:gmatch("[^;]+") do
                if set and elsewhere(choice, set) then choice = "" end
                choice = choice:gsub("%[.-%]", "")
                if kind == "list" then choice = trim(choice):gsub("^reset=%S+%s*", "") end
                for name in choice:gmatch(kind == "list" and "[^,]+" or ".+") do
                    name = trim(name):gsub("^!", "")
                    local id = tonumber(name)                   -- up to 19 it is a worn item: /use 13
                    if id and id > 19 then name = Macros.plain(C_Spell.GetSpellName(id)) or name end
                    if name ~= "" then names[tidy(name)] = true end
                end
            end
        end
    end
end

-- every name the macros on the bars can cast -> the macro's name; kept until Macros.Forget()
local cast
function Macros.Cast()
    if cast then return cast end
    cast = {}
    Macros.EachSlot(function(slot)
        local kind, id, subType = GetActionInfo(slot)
        kind, id, subType = Macros.plain(kind), Macros.plain(id), Macros.plain(subType)
        if kind ~= "macro" or not id then return end
        local macro, names = Macros.On(slot, id, subType), {}
        if subType == "spell" then
            local name = Macros.plain(C_Spell.GetSpellName(id))
            if name and not macro then names[name:lower()] = true end
        end
        if macro then Macros.Read(macro.text, names) end
        for name in pairs(names) do cast[name] = cast[name] or macro and macro.name or "" end
    end)
    return cast
end

-- the macro on the bars that casts a spell, or nil. A macro that names a rank counts for that rank only.
function Macros.Casting(name, rank)
    name, rank = Macros.plain(name), Macros.plain(rank)
    if not name then return nil end
    local found = Macros.Cast()
    return found[name:lower()] or (rank and rank ~= "" and found[name:lower() .. "(" .. rank:lower() .. ")"]) or nil
end

function Macros.Forget() macros, cast = nil, nil end

-- the macros on the bars that name a spell this talent set doesn't have: { { name, icon } }. known and seen are spell
-- names: the ones it has, and every one this character has had or can learn. Any other name may be an item, so it isn't listed.
function Macros.Unlearned(set, known, seen)
    local has, real, listed, done = {}, {}, {}, {}
    for name in pairs(known) do has[tidy(name)] = true end
    for name in pairs(seen) do real[tidy(name)] = name end
    Macros.EachSlot(function(slot)
        local kind, id, subType = GetActionInfo(slot)
        kind, id, subType = Macros.plain(kind), Macros.plain(id), Macros.plain(subType)
        local macro = kind == "macro" and id and Macros.On(slot, id, subType)
        if not macro or done[macro] then return end
        done[macro] = true
        local names, lacks = {}, {}
        Macros.Read(macro.text, names, tostring(set))
        for name in pairs(names) do
            local base = name:gsub("%(.-%)$", "")
            local spell = real[name] or real[base]
            if spell and not has[name] and not has[base] then lacks[spell] = true end
        end
        local sorted = {}
        for spell in pairs(lacks) do sorted[#sorted + 1] = spell end
        table.sort(sorted)
        for _, spell in ipairs(sorted) do
            listed[#listed + 1] = { name = Macros.blank(macro.name) and spell or macro.name .. ": " .. spell, icon = Macros.plain(C_ActionBar.GetActionTexture(slot)) }
        end
    end)
    return listed
end

-- What is missing ----------------------------------------------------------------------------
-- the class spells that Blizzard's spellbook calls missing from the bars, less those a macro there casts
function Macros.Missing()
    local missing, seen = {}, {}
    local Book, Util = C_SpellBook, ActionButtonUtil
    if not (Book and Util and Util.GetActionBarStatusForSpell and Enum.SpellBookSkillLineIndex) then return missing end
    local bank = Enum.SpellBookSpellBank.Player
    for line = Enum.SpellBookSkillLineIndex.Class, Book.GetNumSpellBookSkillLines() do
        local info = Book.GetSpellBookSkillLineInfo(line)
        if info and not info.offSpecID and not info.shouldHide and not info.isGuild then
            for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local spell = Book.GetSpellBookItemInfo(slot, bank)
                local name = spell and Macros.plain(spell.name)
                if name and not seen[name] and spell.itemType == Enum.SpellBookItemType.Spell and not spell.isPassive and not spell.isOffSpec
                    and not Book.IsSpellBookItemLooseFlyoutMember(slot, bank)
                    and not C_Spell.IsAutoAttackSpell(spell.actionID) and not C_Spell.IsRangedAutoAttackSpell(spell.actionID)
                    and Util.GetActionBarStatusForSpell(spell.actionID, true, false) == Util.ActionBarActionStatus.MissingFromAllBars
                    and not Macros.Casting(name, spell.subName) then
                    seen[name] = true
                    missing[#missing + 1] = { name = name, icon = Macros.plain(spell.iconID) }
                end
            end
        end
    end
    return missing
end
