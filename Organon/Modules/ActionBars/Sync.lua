-- Organon: Sync Action Bars. Both talent sets of a character keep the same action buttons.
-- The buttons of the active set are remembered as they change; after a switch, the ones that differ are put back.
-- On and off per character: OrganonDB.actionBars[GUID] = { set, slots = { [slot] = { kind, id, ... } }, kept = {}, spells, source }.
local _, ns = ...
local L = ns.L

local Sync = {}
ns.ActionBarSync = Sync

local PAGE = 12
local PAGES = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 13, 14, 15 } -- 11 and 12 are the game's own, for vehicles and possession
local SETTLE = 1                      -- seconds without an event before the bars are read: a talent switch changes them in bursts
local RANDOM_FAVORITE = 268435455     -- the mount number of Summon Random Favorite Mount
local EMPTY = { "empty" }

local asked, started, due, spellsCame -- this session only

local function entry()
    local guid = UnitGUID and UnitGUID("player")
    if not guid or not ns.db then return nil end
    return ns.db.actionBars[guid], guid
end

local function talentSets() return GetNumSpecGroups and GetNumSpecGroups() or 1 end
local function activeSet()
    return C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup and C_SpecializationInfo.GetActiveSpecGroup()
end

function Sync.HasTwoSets() return (talentSets() or 1) > 1 and activeSet() ~= nil end
function Sync.IsEnabled() return entry() ~= nil end

-- Macros ---------------------------------------------------------------------------------------
-- A button names its macro by the macro's number, or by the spell or item it uses right now. Numbers move when a
-- macro is added or deleted, and names can be blank or shared, so a macro is saved as { "macro", name, list, text }.
local macros        -- every macro, in the game's order; read once per look at the bars

local function plain(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

local function allMacros()
    if macros then return macros end
    macros = {}
    local first = Constants and Constants.MacroConsts and Constants.MacroConsts.MAX_ACCOUNT_MACROS or 120
    local account, character = GetNumMacros()
    local function add(from, count, list)
        for index = from + 1, from + (count or 0) do
            local name, icon, text = GetMacroInfo(index)
            name, icon, text = plain(name), plain(icon), plain(text)
            if name then macros[#macros + 1] = { index = index, name = name, icon = icon, list = list, text = text or "" } end
        end
    end
    add(0, account, "account")
    add(first, character, "character")
    return macros
end

local function blank(name) return not name or not name:find("%S") end

local function uses(macro, kind, id)
    if kind == "spell" then return plain(GetMacroSpell(macro.index)) == id end
    local _, link = GetMacroItem(macro.index)
    link = plain(link)
    return link ~= nil and C_Item.GetItemInfoInstant(link) == id
end

-- the macro on a button, or nil when two different ones fit equally well
local function macroOn(slot, id, useKind)
    local label = plain(C_ActionBar.GetActionText(slot))
    local byUse = useKind == "spell" or useKind == "item"
    local icon = plain(C_ActionBar.GetActionTexture(slot))
    local best, found, unsure = -1, nil, nil
    for _, macro in ipairs(allMacros()) do
        if macro.name == label or (blank(label) and blank(macro.name)) then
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
local function macroNumber(want)
    local best, found = 0, nil
    for _, macro in ipairs(allMacros()) do
        local named, texted = macro.name == want[2], macro.text == want[4]
        if (named and not blank(want[2])) or texted then
            local fit = (named and 4 or 0) + (texted and 2 or 0) + (macro.list == want[3] and 1 or 0)
            if fit > best then best, found = fit, macro.index end
        end
    end
    return found
end

-- Spells only one set has --------------------------------------------------------------------
-- By name, so that ranks don't matter: both sets share what a trainer teaches, and differ in what talents give.
local function spellName(id) return plain(C_Spell.GetSpellName(id)) end

-- the names in the spellbook now, or nil when it can't be read
local function spellbook()
    local Book, Bank, Types = C_SpellBook, Enum and Enum.SpellBookSpellBank, Enum and Enum.SpellBookItemType
    if not (Book and Book.GetNumSpellBookSkillLines and Bank and Types) then return nil end
    local names = {}
    for line = 1, Book.GetNumSpellBookSkillLines() do
        local info = Book.GetSpellBookSkillLineInfo(line)
        if info and not info.offSpecID then
            for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local item = Book.GetSpellBookItemInfo(slot, Bank.Player)
                local name = item and item.itemType == Types.Spell and not item.isOffSpec and plain(item.name)
                if name then names[name] = true end
            end
        end
    end
    return next(names) and names or nil
end

local function learn(saved, set)
    saved.spells = saved.spells or {}
    saved.spells[set] = spellbook() or saved.spells[set]
end

-- true when the button is, or casts, a spell that set has and the other one doesn't
local function onlyIn(saved, set, button)
    local mine, others = saved.spells and saved.spells[set], saved.spells and saved.spells[3 - set]
    local name = button.casts
    return name ~= nil and mine ~= nil and others ~= nil and mine[name] == true and not others[name]
end

-- Reading and placing one button --------------------------------------------------------------
-- { kind, id, ... }, comparable and safe to save. "other" is a button that can't be put back, so it is left alone.
local function read(slot)
    local kind, id, subType = GetActionInfo(slot)
    if issecretvalue and (issecretvalue(kind) or issecretvalue(id)) then return { "other" } end
    if not kind then return EMPTY end
    if kind == "macro" then
        local macro = macroOn(slot, id, plain(subType))
        if macro then
            return { "macro", macro.name, macro.list, macro.text, casts = plain(subType) == "spell" and spellName(id) or nil }
        end
        return { "other" }
    end
    if (kind == "spell" or kind == "item" or kind == "summonmount" or kind == "summonpet" or kind == "equipmentset") and id then
        return { kind, id, casts = kind == "spell" and spellName(id) or nil }
    end
    return { "other" }
end

local function same(a, b) return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4] end

-- its name and icon, for the recap
local function describe(slot, button)
    local kind, id, name = button[1], button[2], nil
    if kind == "spell" then name = spellName(id)
    elseif kind == "item" then name = plain(C_Item.GetItemNameByID(id))
    elseif kind == "macro" then name = blank(id) and (MACRO or L["Macro"]) or id
    elseif kind == "equipmentset" then name = id
    elseif kind == "summonmount" and id ~= RANDOM_FAVORITE then name = plain((C_MountJournal.GetMountInfoByID(id))) end
    return { name = name or L["Another Action"], icon = plain(C_ActionBar.GetActionTexture(slot)) }
end

local PICKUP = {
    spell = function(id) C_Spell.PickupSpell(id) end,
    item = function(id) C_Item.PickupItem(id) end,
    macro = function(_, want)
        local index = macroNumber(want)
        if index then PickupMacro(index) end
    end,
    summonmount = function(id)
        if id == RANDOM_FAVORITE then C_MountJournal.Pickup(0) return end
        local _, spell = C_MountJournal.GetMountInfoByID(id)
        if spell then C_Spell.PickupSpell(spell) end
    end,
    summonpet = function(id) C_PetJournal.PickupPet(id) end,
    equipmentset = function(name)
        local id = C_EquipmentSet.GetEquipmentSetID(name)
        if id then C_EquipmentSet.PickupEquipmentSet(id) end
    end,
}

-- true once the slot holds what it should
local function place(slot, want)
    if want[1] == "empty" then
        PickupAction(slot)
    else
        pcall(PICKUP[want[1]], want[2], want)
        -- nothing on the cursor: these talents don't have the spell, or the macro is gone
        if not GetCursorInfo() then return false end
        PlaceAction(slot)
    end
    ClearCursor()
    return same(read(slot), want)
end

local function eachSlot(run)
    for _, page in ipairs(PAGES) do
        for i = 1, PAGE do run((page - 1) * PAGE + i) end
    end
end

-- Both directions -----------------------------------------------------------------------------
-- kept[slot] is a button that stays on the active set because the shared one can't be used with these talents, or a
-- spell only this set has where the shared bars are empty. It isn't shared, and taking it off isn't either.
local function remember(saved)
    local slots, any, early = {}, false, false
    eachSlot(function(slot)
        local now = read(slot)
        if now[1] == "other" and plain((GetActionInfo(slot))) == "macro" and #allMacros() == 0 then early = true end
        if now[1] ~= "empty" then any = true end
        slots[slot] = now
    end)
    -- nothing on any bar, or macros on them but none in the list: the game hasn't loaded them yet
    if not any or early then return end
    saved.slots, saved.kept = saved.slots or {}, saved.kept or {}
    learn(saved, saved.set)
    for slot, now in pairs(slots) do
        local kept = saved.kept[slot]
        if kept and now[1] == "empty" then
            if kept[1] ~= "empty" then saved.kept[slot] = { "empty", cleared = true } end
        elseif not (kept and same(kept, now) and saved.slots[slot]) then
            saved.kept[slot] = nil
            saved.slots[slot] = now
        end
    end
end

-- only: just the buttons that couldn't be placed before, not the places the player cleared
local function put(saved, set, only)
    local kept, changes = {}, {}
    learn(saved, set)
    eachSlot(function(slot)
        local want = saved.slots[slot]
        if only and (not only[slot] or only[slot].cleared) then
            kept[slot] = only[slot]
            return
        end
        local now = read(slot)
        if not want then return end
        if want[1] == "empty" and onlyIn(saved, set, now) then kept[slot] = now return end
        -- the shared button can't be put here: this set's own stays, and is not taken for a new shared one
        if want[1] == "other" or onlyIn(saved, 3 - set, want) then kept[slot] = now return end
        if same(now, want) then return end
        local was = now[1] ~= "empty" and describe(slot, now) or nil
        if not place(slot, want) then kept[slot] = read(slot) end
        local after = read(slot)
        if was and not same(after, now) then
            changes[#changes + 1] = { slot = slot, button = now, was = was, now = after[1] ~= "empty" and describe(slot, after) or nil }
        end
    end)
    saved.kept = kept
    if #changes == 0 then return end
    for _, change in ipairs(changes) do change.gone = true end
    eachSlot(function(slot)
        local now = read(slot)
        for _, change in ipairs(changes) do
            if same(change.button, now) then change.gone = false end
        end
    end)
    C_Timer.After(0, function() ns.ActionBarRecap.Show(changes) end)     -- once the switch is settled
end

local function update()
    local saved = entry()
    if not saved or not Sync.HasTwoSets() then return end
    macros = nil
    if InCombatLockdown() then return end        -- PLAYER_REGEN_ENABLED comes back here
    local active = activeSet()
    if saved.source then
        -- the player chose the other set's buttons: they are read the first time that set is active
        if saved.source ~= active then return end
        saved.source, saved.set, saved.slots, saved.kept = nil, active, nil, nil
        asked = true
    end
    if saved.set ~= active then
        if not asked then
            -- the talents were switched while Organon wasn't running, so nobody knows which buttons are newer
            asked = true
            Sync.Ask()
            return
        end
        if Sync.asking or not saved.slots then return end
        if GetCursorInfo() then Sync.Schedule() return end    -- the player is holding something
        put(saved, active)
        saved.set, spellsCame = active, nil
        remember(saved)
        return
    end
    asked = true
    remember(saved)
    if spellsCame and saved.kept and next(saved.kept) and not GetCursorInfo() then
        -- a spell that was missing may have been learned
        put(saved, active, saved.kept)
    end
    spellsCame = nil
end

-- one look after the last event, however many came
function Sync.Schedule()
    due = (due or 0) + 1
    local mine = due
    C_Timer.After(SETTLE, function()
        if mine == due then update() end
    end)
end

-- Turning it on -------------------------------------------------------------------------------
local function choose(set)
    local _, guid = entry()
    if not guid then return end
    Sync.asking, asked, macros = nil, true, nil
    if set == activeSet() then
        local saved = { set = set }
        ns.db.actionBars[guid] = saved
        if InCombatLockdown() then Sync.Schedule() else remember(saved) end
    else
        ns.db.actionBars[guid] = { source = set }
        ns:Print(L["Sync Action Bars starts the next time you switch talents."])
    end
end

local function registerPopup()
    if not _G.StaticPopupDialogs then return end
    StaticPopupDialogs["ORGANON_SYNC_BARS"] = {
        text = L["Sync Action Bars: whose action buttons should both talent sets use?\nThe other set's buttons are replaced. Organon can't bring them back."],
        button1 = TALENT_SPEC_PRIMARY or L["Primary Talents"],
        button2 = CANCEL or "Cancel",
        button3 = TALENT_SPEC_SECONDARY or L["Secondary Talents"],
        OnAccept = function(_, data) choose(1); if data then data.done() end end,
        OnAlt = function(_, data) choose(2); if data then data.done() end end,
        OnCancel = function(_, data)
            Sync.asking = nil
            if Sync.IsEnabled() then
                Sync.SetEnabled(false)
                ns:Print(L["Sync Action Bars is now off for this character."])
            end
            if data then data.done() end
        end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
end

function Sync.Ask(done)
    Sync.asking = true
    StaticPopup_Show("ORGANON_SYNC_BARS", nil, nil, { done = done or function() end })
end

-- done runs once it is settled: at once, or after the player has chosen
function Sync.SetEnabled(value, done)
    local _, guid = entry()
    if value then
        if guid and Sync.HasTwoSets() and not Sync.IsEnabled() then Sync.Ask(done) return end
    elseif guid then
        ns.db.actionBars[guid] = nil
    end
    if done then done() end
end

function Sync.Start()
    if started then return end
    started = true
    registerPopup()
    local function look() if Sync.IsEnabled() then Sync.Schedule() end end
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIVE_TALENT_GROUP_CHANGED", "ACTIONBAR_SLOT_CHANGED",
        "UPDATE_MACROS", "PLAYER_REGEN_ENABLED" }) do
        ns:RegisterEvent(event, look)
    end
    ns:RegisterEvent("SPELLS_CHANGED", function()
        spellsCame = true
        look()
    end)
end
