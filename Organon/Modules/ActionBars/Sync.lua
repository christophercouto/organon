-- Organon: Sync Action Bars. Both talent sets of a character keep the same action buttons.
-- The buttons of the active set are remembered as they change; after a switch, the ones that differ are put back.
-- On and off per character: OrganonDB.actionBars[GUID] = { set, slots = { [slot] = { kind, id, ... } }, kept = {}, spells, seen, named, source, before }.
-- before = { set, slots } is the copy of the buttons the other set had, taken before the first ones are replaced.
local _, ns = ...
local L = ns.L

local Sync = {}
ns.ActionBarSync = Sync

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

local plain, blank = ns.BarMacros.plain, ns.BarMacros.blank
local allMacros, macroOn, macroNumber = ns.BarMacros.All, ns.BarMacros.On, ns.BarMacros.Number

-- Spells only one set has --------------------------------------------------------------------
-- By name, so that ranks don't matter: both sets share what a trainer teaches, and differ in what talents give.
local function spellName(id) return plain(C_Spell.GetSpellName(id)) end

-- the names in the spellbook now, or nil when it can't be read; and those it shows as still to be learned
local function spellbook()
    local Book, Bank, Types = C_SpellBook, Enum and Enum.SpellBookSpellBank, Enum and Enum.SpellBookItemType
    if not (Book and Book.GetNumSpellBookSkillLines and Bank and Types) then return nil end
    local names, later = {}, {}
    for line = 1, Book.GetNumSpellBookSkillLines() do
        local info = Book.GetSpellBookSkillLineInfo(line)
        if info and not info.offSpecID then
            for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local item = Book.GetSpellBookItemInfo(slot, Bank.Player)
                local name = item and item.itemType == Types.Spell and not item.isOffSpec and plain(item.name)
                if name then names[name] = true end
                local future = item and item.itemType == Types.FutureSpell and not item.isOffSpec and plain(item.name)
                if future then later[future] = true end
            end
        end
    end
    return next(names) and names or nil, later
end

local book   -- the last reading, { set, names }; forgotten when the spells or the talent set change

local function learn(saved, set)
    if not (book and book.set == set) then
        local names, later = spellbook()
        book = names and { set = set, names = names }
        saved.seen = saved.seen or {}
        for name in pairs(names or {}) do saved.seen[name] = true end
        for name in pairs(names and later or {}) do saved.seen[name] = true end
    end
    saved.spells = saved.spells or {}
    saved.spells[set] = book and book.names or saved.spells[set]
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

local eachSlot = ns.BarMacros.EachSlot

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

-- The other set's own buttons -----------------------------------------------------------------
local function copyBars(before)
    before.slots = {}
    eachSlot(function(slot) before.slots[slot] = read(slot) end)
end

-- the copy goes back on its set; the number of buttons that couldn't be
local function putBack(before)
    local failed = 0
    eachSlot(function(slot)
        local want = before.slots[slot]
        if want and want[1] ~= "other" and not same(read(slot), want) and not place(slot, want) then failed = failed + 1 end
    end)
    return failed
end

-- after turning it off: now, or as soon as that set is active, out of combat, with nothing on the cursor
local function restore()
    local _, guid = entry()
    local before = guid and ns.db.actionBarsBefore[guid]
    if not before or InCombatLockdown() or before.set ~= activeSet() then return end
    if GetCursorInfo() then Sync.Schedule() return end
    ns.BarMacros.Forget()
    ns.db.actionBarsBefore[guid] = nil
    local failed = putBack(before)
    ns:Print(L["Your old action buttons are back."])
    if failed > 0 then ns:Print(string.format(L["Buttons that couldn't be put back: %d"], failed)) end
end

-- only: just the buttons that couldn't be placed before, not the places the player cleared
local function put(saved, set, only)
    local kept, changes = {}, {}
    learn(saved, set)
    if saved.before and saved.before.set == set and not saved.before.slots then copyBars(saved.before) end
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
    for _, change in ipairs(changes) do change.gone = true end
    eachSlot(function(slot)
        local now = read(slot)
        for _, change in ipairs(changes) do
            if same(change.button, now) then change.gone = false end
        end
    end)
    return changes
end

-- The recap opens for buttons that changed, and for spells missing from the bars and macros with a
-- spell not learned that it hasn't named for this set yet
local function report(saved, set, changes)
    local options = ns.db.convenience
    if not options.syncRecap then return end
    C_Timer.After(0, function()             -- once the switch is settled
        ns.BarMacros.Forget()
        local missing, macros, named, new = {}, {}, {}, false
        if options.recapMissing then
            missing = ns.BarMacros.Missing()
            local known, seen = saved.spells and saved.spells[set], {}
            for name in pairs(saved.seen or {}) do seen[name] = true end
            for name in pairs(saved.spells and saved.spells[3 - set] or {}) do seen[name] = true end
            if known then macros = ns.BarMacros.Unlearned(set, known, seen) end
        end
        saved.named = saved.named or {}
        for _, names in ipairs({ missing, macros }) do
            for _, spell in ipairs(names) do
                named[spell.name] = true
                if not (saved.named[set] and saved.named[set][spell.name]) then new = true end
            end
        end
        if options.recapMissing then saved.named[set] = named end
        if #changes > 0 or new then ns.ActionBarRecap.Show(changes, missing, macros) end
    end)
end

local function update()
    local saved = entry()
    if not saved then restore() return end
    if not Sync.HasTwoSets() then return end
    ns.BarMacros.Forget()
    if InCombatLockdown() then return end        -- PLAYER_REGEN_ENABLED comes back here
    local active, adopted = activeSet(), false
    if saved.source then
        -- the player chose the other set's buttons: they are read the first time that set is active
        if saved.source ~= active then return end
        saved.source, saved.set, saved.slots, saved.kept = nil, active, nil, nil
        asked, adopted = true, true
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
        local changes = put(saved, active)
        saved.set, spellsCame = active, nil
        remember(saved)
        report(saved, active, changes)
        return
    end
    asked = true
    remember(saved)
    if adopted then report(saved, active, {}) end
    if spellsCame and saved.kept and next(saved.kept) and not GetCursorInfo() then
        -- a spell that was missing may have been learned
        local changes = put(saved, active, saved.kept)
        if #changes > 0 then report(saved, active, changes) end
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
    local old, guid = entry()
    if not guid then return end
    Sync.asking, asked = nil, true
    -- asked again, or turned on before the old buttons came back: the first copy is still the one from before
    local before = old and old.before or ns.db.actionBarsBefore[guid] or { set = 3 - set }
    ns.db.actionBarsBefore[guid] = nil
    ns.BarMacros.Forget()
    if set == activeSet() then
        local saved = { set = set, before = before }
        ns.db.actionBars[guid] = saved
        if InCombatLockdown() then Sync.Schedule() else remember(saved) end
    else
        ns.db.actionBars[guid] = { source = set, before = before }
        ns:Print(L["Sync Action Bars starts the next time you switch talents."])
    end
end

local function registerPopup()
    if not _G.StaticPopupDialogs then return end
    StaticPopupDialogs["ORGANON_SYNC_BARS"] = {
        text = L["Sync Action Bars: whose action buttons should both talent sets use?\nThe other set's buttons are replaced. Organon keeps a copy, to put back when you turn this off."],
        button1 = TALENT_SPEC_PRIMARY or L["Primary Talents"],
        button2 = CANCEL or "Cancel",
        button3 = TALENT_SPEC_SECONDARY or L["Secondary Talents"],
        OnAccept = function(_, data) choose(1); if data then data.done() end end,
        OnAlt = function(_, data) choose(2); if data then data.done() end end,
        OnCancel = function(_, data)
            Sync.asking = nil
            if Sync.IsEnabled() then
                Sync.TurnOff()
                ns:Print(L["Sync Action Bars is now off for this character."])
            end
            if data then data.done() end
        end,
        timeout = 0, whileDead = 1, hideOnEscape = 1,
    }
    StaticPopupDialogs["ORGANON_SYNC_BARS_OFF"] = {
        text = L["Sync Action Bars is now off for this character.\nPut back the action buttons it replaced? Changes made to them since then are lost."],
        button1 = L["Put Back"],
        button2 = L["Keep Current"],
        OnAccept = function(_, data)
            if Sync.IsEnabled() then return end
            ns.db.actionBarsBefore[data.guid] = data.before
            if data.before.set ~= activeSet() then ns:Print(L["Your old action buttons come back the next time you switch talents."])
            elseif InCombatLockdown() then ns:Print(L["Your old action buttons come back after combat."]) end
            restore()
        end,
        timeout = 0, whileDead = 1,
    }
end

function Sync.Ask(done)
    Sync.asking = true
    StaticPopup_Show("ORGANON_SYNC_BARS", nil, nil, { done = done or function() end })
end

-- off, and the player decides about the copy, if anything was replaced
function Sync.TurnOff()
    local saved, guid = entry()
    if not saved then return end
    ns.db.actionBars[guid] = nil
    local before = saved.before
    if before and before.slots then StaticPopup_Show("ORGANON_SYNC_BARS_OFF", nil, nil, { guid = guid, before = before }) end
end

-- done runs once it is settled: at once, or after the player has chosen
function Sync.SetEnabled(value, done)
    local _, guid = entry()
    if value then
        if guid and Sync.HasTwoSets() and not Sync.IsEnabled() then Sync.Ask(done) return end
    else
        Sync.TurnOff()
    end
    if done then done() end
end

function Sync.Start()
    if started then return end
    started = true
    registerPopup()
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIVE_TALENT_GROUP_CHANGED", "SPELLS_CHANGED" }) do
        ns:RegisterEvent(event, function() book = nil end)
    end
    -- in combat there is nothing to do: PLAYER_REGEN_ENABLED looks once it is over
    local function waiting()
        local saved, guid = entry()
        return saved or guid and ns.db.actionBarsBefore[guid]
    end
    local function look() if waiting() and not InCombatLockdown() then Sync.Schedule() end end
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ACTIVE_TALENT_GROUP_CHANGED", "ACTIONBAR_SLOT_CHANGED",
        "UPDATE_MACROS", "PLAYER_REGEN_ENABLED" }) do
        ns:RegisterEvent(event, look)
    end
    ns:RegisterEvent("SPELLS_CHANGED", function()
        spellsCame = true
        look()
    end)
end
