-- Sync Action Bars, against a small copy of the game's bars: two talent sets, a cursor, spells only one set knows.
local Helpers = dofile("tools/tests/helpers.lua")

local function game(saved)
    local env, ns = Helpers.load("Organon", { saved = saved })
    local G = { set = 1, sets = 2, bars = { {}, {} }, known = { {}, {} }, macros = { { "Pull", 1, "/cast Taunt" } }, own = {}, moves = 0 }
    local timers = {}
    env.C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    function G.settle()
        for _ = 1, 20 do
            if #timers == 0 then return end
            local now = timers
            timers = {}
            for _, fn in ipairs(now) do fn() end
        end
        assert(G.held, "it never comes to rest")
        timers = {}
    end
    local function changed() Helpers.fire(env, "ACTIONBAR_SLOT_CHANGED", 0) end
    env.UnitGUID = function() return "Player-1" end
    env.GetNumSpecGroups = function() return G.sets end
    env.C_SpecializationInfo = { GetActiveSpecGroup = function() return G.set end }
    env.InCombatLockdown = function() return G.combat end
    env.GetActionInfo = function(slot)
        local b = G.bars[G.set][slot]
        if not b then return end
        if b[1] ~= "macro" then return b[1], b[2] end
        -- a macro that casts something is reported by its spell, any other by its number
        local m = b[2]
        if m.spell then return "macro", m.spell, "spell" end
        return "macro", G.number(m), ""
    end
    env.C_ActionBar = { GetActionText = function(slot) return G.bars[G.set][slot][2][1] end,
        GetActionTexture = function(slot) local b = G.bars[G.set][slot] return b and b[1] == "macro" and b[2][2] or 1 end }
    local function macro(i) return i > 120 and G.own[i - 120] or i <= 120 and G.macros[i] or nil end
    function G.number(m)
        for i, other in ipairs(G.macros) do if other == m then return i end end
        for i, other in ipairs(G.own) do if other == m then return 120 + i end end
    end
    env.GetNumMacros = function() if G.unloaded then return 0, 0 end return #G.macros, #G.own end
    env.GetMacroInfo = function(i) local m = macro(i) if m then return m[1], m[2], m[3] end end
    env.GetMacroSpell = function(i) return macro(i).spell end
    env.GetMacroItem = function() end
    env.GetCursorInfo = function() local c = G.cursor or G.held; if c then return c[1], c[2] end end
    env.ClearCursor = function() G.cursor = nil end
    env.Enum = { SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1, FutureSpell = 2 } }
    local function book()
        local all = { { itemType = 1, name = "Smite" }, { itemType = 2, name = "Not Learned" } }
        for id in pairs(G.known[G.set]) do all[#all + 1] = { itemType = 1, name = "Spell " .. id } end
        return all
    end
    env.C_SpellBook = { GetNumSpellBookSkillLines = function() return 1 end,
        GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = #book() } end,
        GetSpellBookItemInfo = function(i) return book()[i] end }
    env.C_Spell = { GetSpellName = function(id) return "Spell " .. id end, PickupSpell = function(id) if not G.known[3 - G.set][id] or G.known[G.set][id] then G.cursor = { "spell", id } end end }
    env.C_Item = { GetItemNameByID = function(id) return "Item " .. id end, PickupItem = function(id) G.cursor = { "item", id } end }
    env.PickupMacro = function(i) G.cursor = { "macro", macro(i) } end
    env.PlaceAction = function(slot)
        assert(not G.combat, "never in combat")
        G.moves = G.moves + 1
        G.bars[G.set][slot], G.cursor = G.cursor, G.bars[G.set][slot]
        changed()
    end
    env.PickupAction = function(slot)
        assert(not G.combat, "never in combat")
        G.moves = G.moves + 1
        G.cursor, G.bars[G.set][slot] = G.bars[G.set][slot], nil
        changed()
    end
    env.StaticPopupDialogs = {}
    env.StaticPopup_Show = function(name, _, _, data) G.popup = { env.StaticPopupDialogs[name], data } end
    function G.answer(button) local p = G.popup; G.popup = nil; p[1][button](nil, p[2]) end
    function G.switch(set) G.set = set; Helpers.fire(env, "ACTIVE_TALENT_GROUP_CHANGED", set, 3 - set); G.settle() end
    function G.edit(slot, button) G.bars[G.set][slot] = button; changed(); G.settle() end
    function G.at(set, slot) local b = G.bars[set][slot]; return b and b[2] end
    function G.login()
        Helpers.fire(env, "ADDON_LOADED", "Organon")
        ns.ActionBarSync.Start()
        Helpers.fire(env, "PLAYER_ENTERING_WORLD")
        G.settle()
    end
    return G, ns, env
end

-- off: nothing is read, asked or moved
local G, ns, env = game()
G.bars = { { [1] = { "spell", 10 }, [2] = { "item", 20 }, [150] = { "macro", G.macros[1] } }, { [1] = { "spell", 11 }, [5] = { "spell", 12 } } }
G.login()
G.switch(2) G.switch(1)
assert(G.moves == 0 and not G.popup and not ns.ActionBarSync.IsEnabled(), "off by default")

-- turning it on asks; Cancel keeps it off
local done = 0
local function settled() done = done + 1 end
ns.ActionBarSync.SetEnabled(true, settled)
assert(G.popup and done == 0, "asks first")
G.answer("OnCancel")
assert(not ns.ActionBarSync.IsEnabled() and done == 1, "cancel keeps it off")
G.switch(2) G.switch(1)
assert(G.moves == 0, "and moves nothing")

-- the primary set's buttons, on both
ns.ActionBarSync.SetEnabled(true, settled)
G.answer("OnAccept")
assert(ns.ActionBarSync.IsEnabled() and done == 2, "on")
G.switch(2)
assert(G.at(2, 1) == 10 and G.at(2, 2) == 20 and G.at(2, 150) == G.macros[1] and G.at(2, 5) == nil, "the second set matches")
assert(not G.cursor, "nothing left on the cursor")
-- a change made here follows back
G.edit(7, { "spell", 13 })
G.edit(2, nil)
G.switch(1)
assert(G.at(1, 7) == 13 and G.at(1, 2) == nil, "changes and removals follow")

-- a talent spell only the first set knows: the second keeps its own button there, and both survive the switches
G.known[1][50], G.known[2][60] = true, true
G.bars[2][3] = { "spell", 60 }
G.edit(3, { "spell", 50 })
G.edit(4, { "spell", 50 })
G.switch(2)
assert(G.at(2, 3) == 60 and G.at(2, 4) == nil, "its own button stays")
G.edit(8, { "spell", 14 })
G.edit(3, nil)
G.switch(1)
assert(G.at(1, 3) == 50 and G.at(1, 4) == 50 and G.at(1, 8) == 14, "the first set's own spells stay")
-- learned later: it is shared from then on
G.switch(2)
G.known[2][50] = true
Helpers.fire(env, "SPELLS_CHANGED")
G.settle()
G.switch(1) G.switch(2)
assert(G.at(2, 4) == 50, "placed once it is learned")

-- in combat it waits, and with something on the cursor too
G.edit(9, { "spell", 15 })
G.combat = true
G.switch(1)
assert(G.at(1, 9) == nil, "waits for the end of the fight")
G.combat, G.held = nil, { "item", 1 }
Helpers.fire(env, "PLAYER_REGEN_ENABLED")
G.settle()
assert(G.at(1, 9) == nil, "waits while the player holds something")
G.held = nil
Helpers.fire(env, "PLAYER_REGEN_ENABLED")
G.settle()
assert(G.at(1, 9) == 15, "then catches up")

-- bars the game hasn't loaded yet are not taken for empty ones
local full = G.bars[1]
G.bars[1] = {}
Helpers.fire(env, "PLAYER_ENTERING_WORLD") G.settle()
G.bars[1] = full
G.switch(2)
assert(G.at(2, 9) == 15, "an empty reading changes nothing")

-- off again: the buttons stay, and nothing moves any more
ns.ActionBarSync.SetEnabled(false, settled)
local moves = G.moves
G.edit(9, nil)
G.switch(1)
assert(G.moves == moves and G.at(1, 9) == 15 and next(ns.db.actionBars) == nil, "off stops it and forgets the buttons")

-- the other set's buttons: read the first time that set is active
G, ns = game()
G.bars = { { [1] = { "spell", 1 } }, { [1] = { "spell", 2 } } }
G.login()
ns.ActionBarSync.SetEnabled(true)
G.answer("OnAlt")
G.edit(6, { "spell", 3 })
G.switch(2)
assert(G.at(2, 1) == 2, "the chosen set is left as it is")
G.switch(1)
assert(G.at(1, 1) == 2 and G.at(1, 6) == nil, "the first set takes the second's")

-- switched while Organon wasn't running: it asks again before it touches anything
local saved = { OrganonDB = { actionBars = { ["Player-1"] = { set = 1, slots = { [1] = { "spell", 1 } } } } } }
G, ns = game(saved)
G.set, G.bars = 2, { { [1] = { "spell", 1 } }, { [1] = { "spell", 9 } } }
G.login()
assert(G.popup and G.moves == 0, "asks, moves nothing")
G.edit(2, { "spell", 8 })
assert(G.moves == 0, "nor while the question is open")
G.answer("OnAlt")
G.switch(1)
assert(G.at(1, 1) == 9 and G.at(1, 2) == 8, "goes on with the chosen set")

-- one talent set: can't be turned on
G, ns = game()
G.sets = 1
G.login()
ns.ActionBarSync.SetEnabled(true)
assert(not G.popup and not ns.ActionBarSync.IsEnabled() and not ns.ActionBarSync.HasTwoSets(), "needs two sets")

-- Holy (1) and Discipline (2): 50 is Prayer of Mending, 60 is Penance, 1 to 9 are spells both have
local function priest()
    G, ns, env = game()
    G.known = { { [50] = true }, { [60] = true } }
    G.login()
    G.recap = {}
    ns.ActionBarRecap.Show = function(changes)
        G.recap = {}
        for _, c in ipairs(changes) do
            G.recap[c.slot] = c.was.name .. ">" .. (c.now and c.now.name or "") .. (c.gone and " gone" or "")
        end
    end
end
for from, answer in ipairs({ "OnAccept", "OnAlt" }) do
    priest()
    G.bars = { { { "spell", 50 }, { "spell", 2 }, { "spell", 3 } }, { { "spell", 60 }, { "spell", 2 }, { "spell", 3 }, { "spell", 60 } } }
    ns.ActionBarSync.SetEnabled(true)
    G.answer(answer)
    G.switch(2) G.switch(1) G.switch(2) G.switch(1)
    assert(G.at(1, 1) == 50 and G.at(2, 1) == 60, "each keeps its own on the same key, chosen set " .. from)
    assert(G.at(1, 4) == nil and G.at(2, 4) == 60 and next(G.recap) == nil, "an empty place takes nothing away")
end

-- Discipline has Flash Heal (1) where Holy has its own spell: Holy gets Flash Heal, and is told
priest()
G.bars = { { { "spell", 50 }, { "spell", 2 }, { "spell", 3 }, { "spell", 50 }, { "spell", 6 }, [7] = { "spell", 50 } },
    { { "spell", 1 }, { "spell", 4 }, { "spell", 3 }, { "spell", 60 }, nil, { "spell", 2 } } }
ns.ActionBarSync.SetEnabled(true)
G.answer("OnAlt")
G.switch(2)
assert(next(G.recap) == nil, "nothing changes on the chosen set")
G.switch(1)
assert(G.at(1, 1) == 1 and G.at(1, 2) == 4 and G.at(1, 4) == 50 and G.at(1, 5) == nil and G.at(1, 6) == 2, "overwritten to match")
assert(G.recap[1] == "Spell 50>Spell 1" and G.recap[2] == "Spell 2>Spell 4" and G.recap[5] == "Spell 6> gone", "says what changed and what is gone")
assert(not G.recap[3] and not G.recap[4] and not G.recap[6], "and nothing else")
-- the last change wins, both ways
G.edit(4, { "spell", 8 })
G.switch(2)
assert(G.at(2, 4) == 8 and G.recap[4] == "Spell 60>Spell 8 gone", "Penance replaced by a spell both can use")
G.edit(3, { "spell", 60 })
G.recap = {}
G.switch(1)
assert(G.at(1, 3) == 3 and next(G.recap) == nil, "Holy can't use Penance, so it keeps what it has")
G.switch(2)
assert(G.at(2, 3) == 60, "and Penance is still there")
-- taken off again: a cleared place isn't filled while playing
G.edit(3, nil)
Helpers.fire(env, "SPELLS_CHANGED") G.settle()
assert(G.at(2, 3) == nil, "stays cleared")

-- the window itself
G, ns, env = game()
G.login()
env.GetBindingKey = function(name) return name == "ACTIONBUTTON1" and "E" or nil end
env.BINDING_NAME_MULTIACTIONBAR1BUTTON2 = "Action Bar 2 Button 2"
assert(ns.ActionBarRecap.Where(1) == "E" and ns.ActionBarRecap.Where(73) == "E" and ns.ActionBarRecap.Where(62) == "Action Bar 2 Button 2", "key, or name")
ns.ActionBarRecap.Show({})
assert(not ns.ActionBarRecap.GetFrame(), "no window for nothing")
local changes = { { slot = 1, was = { name = "Penance" }, now = { name = "Flash Heal" }, gone = true }, { slot = 62, was = { name = "Smite" } } }
ns.db.convenience.syncRecap = false
ns.ActionBarRecap.Show(changes)
assert(not ns.ActionBarRecap.GetFrame(), "none when it is off")
ns.db.convenience.syncRecap = true
ns.ActionBarRecap.Show(changes)
local shown = table.concat(Helpers.texts(ns.ActionBarRecap.GetFrame()), "|")
for _, text in ipairs({ "No Longer on These Bars", "Penance", "Flash Heal", "Changed, Still on Another Button", "Smite", "Empty" }) do
    assert(shown:find(text, 1, true), "the window shows " .. text)
end

-- macros: blank names, shared names, numbers for names, ones known by their spell, and a list that changes
G, ns, env = game()
local list = { { " ", 5, "/say one" }, { " ", 5, "/say two" }, { "Heal", 6, "/cast A", spell = 71 }, { "Heal", 6, "/cast B", spell = 72 },
    { "3", 7, "/dance" }, { "", 8, "/cast C", spell = 73 } }
G.macros, G.own = list, { { "Heal", 6, "/cast D" } }
for i, m in ipairs(list) do G.bars[1][i] = { "macro", m } end
G.bars[1][7] = { "macro", G.own[1] }
G.bars[2][1] = { "macro", list[2] }
G.login()
ns.ActionBarSync.SetEnabled(true)
G.answer("OnAccept")
G.switch(2)
for i, m in ipairs(list) do assert(G.at(2, i) == m, "macro " .. i .. " carries over") end
assert(G.at(2, 7) == G.own[1], "a character's own macro too")
-- one deleted ahead of the others, one edited, before the switch back
table.remove(G.macros, 1)
G.bars[1][1], G.bars[2][1] = nil, nil
list[2][3] = "/cast A2"
Helpers.fire(env, "UPDATE_MACROS")
G.settle()
G.edit(10, { "macro", list[2] })
G.switch(1)
assert(G.at(1, 1) == nil and G.at(1, 10) == list[2] and G.at(1, 2) == list[1] and G.at(1, 3) == list[2], "by what they are, not by number")

-- two macros nothing tells apart: each set keeps its own button, and neither is written over the other
local twins = { { "Same", 5, "/say 1", spell = 80 }, { "Same", 5, "/say 2", spell = 80 } }
G, ns, env = game()
G.macros, G.bars = twins, { { { "macro", twins[2] } }, { { "spell", 4 } } }
G.login()
ns.ActionBarSync.SetEnabled(true)
G.answer("OnAccept")
G.switch(2)
G.edit(9, { "spell", 5 })
G.switch(1)
assert(G.at(1, 1) == twins[2] and G.at(2, 1) == 4 and G.at(1, 9) == 5, "unsure: left alone on both")

-- the macro list comes later than the bars at login: nothing is recorded until it is there
G, ns, env = game({ OrganonDB = { actionBars = { ["Player-1"] = { set = 1, slots = { [1] = { "macro", "Pull", "account", "/cast Taunt" } } } } } })
G.bars[1][1] = { "macro", G.macros[1] }
G.unloaded = true
G.login()
assert(ns.db.actionBars["Player-1"].slots[1][1] == "macro", "waits for the list")
G.unloaded = nil
Helpers.fire(env, "UPDATE_MACROS")
G.settle()
G.switch(2)
assert(G.at(2, 1) == G.macros[1], "then it carries over")

-- what a macro casts: conditions, choices, sequences, ranks; not what it only shows or says
G, ns, env = game()
for name, words in pairs({ CAST = { "/zauber", "/cast" }, USE = { "/use" }, CASTSEQUENCE = { "/castsequence" }, CASTRANDOM = { "/castrandom" }, USERANDOM = { "/userandom" } }) do
    for i, word in ipairs(words) do env["SLASH_" .. name .. i] = word end
end
local names = {}
ns.BarMacros.Read("#showtooltip Shield\n/say Renew\n/cast [@mouseover,help] Flash Heal; [mod:alt]!Shadowform ; Smite\n/cast[mod] Fade\n/Zauber 300\n"
    .. "/use 13\n/castsequence [combat] reset=10/target Mind Blast, Holy Fire\n/cast Heal( Rank 2 )\n/stopcasting", names)
for _, name in ipairs({ "flash heal", "shadowform", "smite", "fade", "spell 300", "mind blast", "holy fire", "heal(rank 2)" }) do
    assert(names[name], "casts " .. name)
    names[name] = nil
end
names["13"] = nil
assert(next(names) == nil, "and nothing else")

-- a spellbook with two class spells in macros, one on a button and one nowhere
local function bookGame()
    G, ns, env = game()
    for i, word in ipairs({ "/cast" }) do env["SLASH_CAST" .. i] = word end
    env.Enum.SpellBookSkillLineIndex = { General = 1, Class = 2 }
    G.book = { { "Dodge", 1 }, { "Smite", 2 }, { "Heal", 3, "Rank 3" }, { "Fade", 4 }, { "Renew", 5 }, { "Spirit", 6, passive = true } }
    env.C_SpellBook = { GetNumSpellBookSkillLines = function() return 3 end,
        GetSpellBookSkillLineInfo = function(line)
            return ({ { itemIndexOffset = 0, numSpellBookItems = 1 }, { itemIndexOffset = 1, numSpellBookItems = 5 },
                { itemIndexOffset = 1, numSpellBookItems = 5, offSpecID = 3 } })[line]
        end,
        IsSpellBookItemLooseFlyoutMember = function() return false end,
        GetSpellBookItemInfo = function(i)
            local b = G.book[i]
            return { itemType = 1, name = b[1], actionID = b[2], spellID = b[2], subName = b[3], iconID = b[2], isPassive = b.passive == true }
        end }
    env.C_Spell.IsAutoAttackSpell = function() return false end
    env.C_Spell.IsRangedAutoAttackSpell = function() return false end
    env.ActionButtonUtil = { ActionBarActionStatus = { NotMissing = 1, MissingFromAllBars = 2 }, GetActionBarStatusForSpell = function(id)
        for _, b in pairs(G.bars[G.set]) do if b[1] == "spell" and b[2] == id then return 1 end end
        return 2
    end }
    G.macros = { { "Mouse", 1, "/cast [@mouseover] Smite" }, { "Low", 2, "/cast Heal(Rank 1)" } }
    G.bars = { { { "macro", G.macros[1] }, { "macro", G.macros[2] }, { "spell", 4 } }, {} }
    G.login()
    G.shown = 0
    ns.ActionBarRecap.Show = function(_, missing)
        G.shown, G.missing = G.shown + 1, {}
        for _, spell in ipairs(missing) do G.missing[#G.missing + 1] = spell.name end
        G.missing = table.concat(G.missing, ",")
    end
end
bookGame()
ns.ActionBarSync.SetEnabled(true)
G.answer("OnAccept")
G.switch(2)
assert(G.shown == 1 and G.missing == "Heal,Renew", "missing: a lower rank in a macro doesn't count, the rest do")
G.switch(1) G.switch(2) G.switch(1)
assert(G.shown == 2, "each set is told once")
G.edit(1, nil)
assert(G.shown == 2, "not while playing")
G.switch(2)
assert(G.shown == 3 and G.missing == "Smite,Heal,Renew", "told again when another one is missing")
ns.db.convenience.recapMissing = false
G.edit(3, nil)
G.switch(1)
assert(G.shown == 4 and G.missing == "", "the option off: only the buttons")

-- the window names them
G, ns, env = game()
G.login()
ns.ActionBarRecap.Show({}, { { name = "Renew", icon = 1 } })
shown = table.concat(Helpers.texts(ns.ActionBarRecap.GetFrame()), "|")
assert(shown:find("In Your Spellbook, Not on Your Bars", 1, true) and shown:find("Renew", 1, true), "the window lists the spell")

-- Blizzard's spellbook: the glow stops and the tooltip names the macro, only with the option on
bookGame()
local glow, line = {}, { text = "" }
env.SPELLBOOK_SPELL_NOT_ON_ACTION_BAR = "Not added"
line.GetText = function() return line.text end
line.SetText = function(_, text) line.text = text end
env.GameTooltipTextLeft2 = line
env.GameTooltip = { NumLines = function() return 2 end, Show = function() end }
env.hooksecurefunc = function(object, name, after)
    local original = object[name]
    object[name] = function(...) original(...) after(...) end
end
env.SpellBookItemMixin = {
    UpdateActionBarAnim = function(item) glow[item] = item.actionBarStatus == 2 end,
    ShowSpellBookTooltip = function(item) line.text = item.actionBarStatus == 2 and "Not added" or "" end,
}
local option, tag, open
env.Menu = { ModifyMenu = function(name, add)
    tag = name
    open = function() option = nil add(nil, { CreateCheckbox = function(_, label, get, toggle)
        option = { label = label, get = get, toggle = toggle, SetTooltip = function(self, fill) self.fill = fill end }
        return option
    end }) end
end }
ns.SpellbookMacros.Start()
open()
assert(tag == "MENU_SPELL_BOOK_SETTINGS" and not option, "off: nothing in the spellbook's own menu")
Helpers.fire(env, "ADDON_LOADED", "Blizzard_PlayerSpells")
local entries = {}
for i, b in ipairs(G.book) do
    local item = { spellBookItemInfo = { name = b[1], subName = b[3] }, actionBarStatus = b[1] == "Fade" and 1 or 2 }
    item.Button = { ActionBarHighlight = { Anim = { Stop = function() glow[item] = false end } } }
    for name, run in pairs(env.SpellBookItemMixin) do item[name] = run end
    entries[i], entries[b[1]] = item, item
end
env.PlayerSpellsFrame = { SpellBookFrame = { IsVisible = function() return true end, PagedSpellsFrame = { EnumerateFrames = function() return ipairs(entries) end } } }
for _, item in ipairs(entries) do item:UpdateActionBarAnim() end
entries.Smite:ShowSpellBookTooltip()
assert(glow[entries.Smite] and line.text == "Not added", "off: as Blizzard has it")
ns.db.convenience.spellbookMacros = true
ns.SpellbookMacros.Refresh()
open()
assert(option.label == "Count Spells in Macros" and option.fill and option.get(), "on: in the menu, ticked")
assert(not glow[entries.Smite] and glow[entries.Heal] and glow[entries.Renew] and not glow[entries.Fade], "on: the macro's spell doesn't glow")
entries.Smite:ShowSpellBookTooltip()
assert(line.text == "On your action bars in the macro Mouse", "and the tooltip names the macro")
entries.Renew:ShowSpellBookTooltip()
assert(line.text == "Not added", "a missing one is still called missing")
G.macros[1][3] = "/cast Renew"
Helpers.fire(env, "UPDATE_MACROS")
G.settle()
assert(glow[entries.Smite] and not glow[entries.Renew], "follows an edited macro")
option.toggle()
assert(glow[entries.Renew] and not option.get() and ns.db.convenience.spellbookMacros == true, "unticked there: as it was, and still in the menu")
option.toggle()
assert(not glow[entries.Renew], "ticked again")
ns.db.convenience.spellbookMacros = false
ns.SpellbookMacros.Refresh()
open()
assert(glow[entries.Renew] and not option, "the option off: as it was")
-- the spellbook is read again only after the spells or the talent set change
do
    local G, ns, env = game()
    G.bars = { { { "spell", 1 } }, { { "spell", 1 } } }
    G.login()
    ns.ActionBarSync.SetEnabled(true)
    G.answer("OnAccept")
    local reads, info = 0, env.C_SpellBook.GetSpellBookItemInfo
    env.C_SpellBook.GetSpellBookItemInfo = function(i) reads = reads + 1 return info(i) end
    G.edit(2, { "spell", 2 })
    G.edit(3, { "spell", 3 })
    assert(reads == 0, "bar changes alone read no spellbook")
    Helpers.fire(env, "SPELLS_CHANGED")
    G.settle()
    assert(reads > 0, "new spells are read")
end

-- the copy of the other set's buttons: put back at once, or once that set is active; kept only if wanted
for _, where in ipairs({ "there", "later", "keep" }) do
    local G, ns, env = game()
    G.known = { { [50] = true }, { [60] = true } }
    local own = { { "spell", 60 }, { "item", 20 }, nil, { "macro", G.macros[1] } }
    G.bars = { { { "spell", 1 }, { "spell", 2 }, { "spell", 3 } }, { own[1], own[2], nil, own[4] } }
    G.login()
    ns.ActionBarSync.SetEnabled(true)
    G.answer("OnAccept")
    G.switch(2)
    assert(G.at(2, 2) == 2 and G.at(2, 3) == 3 and G.at(2, 4) == nil, "replaced")
    G.edit(1, { "spell", 9 })
    G.switch(1) G.switch(2)
    if where == "later" then G.switch(1) end
    ns.ActionBarSync.SetEnabled(false)
    assert(G.popup and not ns.ActionBarSync.IsEnabled(), "off, and asks about the old buttons")
    if where == "keep" then
        G.popup = nil
        G.switch(1) G.switch(2)
        assert(G.at(2, 2) == 2 and next(ns.db.actionBarsBefore) == nil, "kept as they are")
    else
        if where == "there" then G.combat = true end
        G.answer("OnAccept")
        if where == "there" then
            assert(G.at(2, 2) == 2, "not in combat")
            G.combat = nil
            Helpers.fire(env, "PLAYER_REGEN_ENABLED") G.settle()
        else
            assert(G.at(1, 2) == 2, "the chosen set isn't touched")
            G.switch(2)
        end
        assert(G.at(2, 1) == 60 and G.at(2, 2) == 20 and G.at(2, 3) == nil and G.at(2, 4) == G.macros[1], "the old buttons are back: " .. where)
        assert(next(ns.db.actionBarsBefore) == nil and not G.cursor, "once")
        G.edit(2, nil)
        G.switch(1) G.switch(2)
        assert(G.at(2, 2) == nil and G.at(1, 2) == 2, "and nothing moves after that")
    end
end
-- on and off again before anything was replaced: nothing to ask. Turned on again while the old ones wait: they are still the copy
do
    local G, ns = game()
    G.bars = { { { "spell", 1 } }, { { "spell", 2 } } }
    G.login()
    ns.ActionBarSync.SetEnabled(true) G.answer("OnAccept")
    ns.ActionBarSync.SetEnabled(false)
    assert(not G.popup, "nothing replaced, nothing to ask")
    ns.ActionBarSync.SetEnabled(true) G.answer("OnAccept")
    G.switch(2) G.switch(1)
    ns.ActionBarSync.SetEnabled(false) G.answer("OnAccept")
    ns.ActionBarSync.SetEnabled(true) G.answer("OnAccept")
    G.switch(2)
    assert(G.at(2, 1) == 1, "shared again")
    ns.ActionBarSync.SetEnabled(false) G.answer("OnAccept")
    assert(G.at(2, 1) == 2, "the first copy")
end

-- macros that name a spell this set doesn't have
do
    local G, ns, env = game()
    env.SLASH_CAST1 = "/cast"
    G.known = { { [50] = true }, { [60] = true } }
    G.macros = { { "Pen", 1, "/cast [@mouseover] Spell 60; Smite" }, { "Both", 2, "/cast [spec:1] Spell 50; [spec:2] Spell 60" },
        { "Item", 3, "/cast Healthstone" }, { "Soon", 4, "/cast Not Learned(Rank 2)" }, { "Fine", 5, "/cast Spell 50(Rank 1)" } }
    for i, m in ipairs(G.macros) do G.bars[1][i], G.bars[2][i] = { "macro", m }, { "macro", m } end
    G.login()
    local shown, list = 0, nil
    ns.ActionBarRecap.Show = function(_, _, macros)
        shown, list = shown + 1, {}
        for _, m in ipairs(macros) do list[#list + 1] = m.name end
        list = table.concat(list, ",")
    end
    ns.ActionBarSync.SetEnabled(true) G.answer("OnAccept")
    G.switch(2)
    assert(list == "Soon: Not Learned,Fine: Spell 50", "set 2: " .. tostring(list))
    G.switch(1)
    assert(list == "Pen: Spell 60,Soon: Not Learned", "set 1: " .. tostring(list))
    G.switch(2) G.switch(1)
    assert(shown == 2, "each set is told once")
end
G, ns, env = game()
G.login()
ns.ActionBarRecap.Show({}, {}, { { name = "Pen: Penance", icon = 1 } })
shown = table.concat(Helpers.texts(ns.ActionBarRecap.GetFrame()), "|")
assert(shown:find("Macros With Spells You Haven't Learned", 1, true) and shown:find("Pen: Penance", 1, true), "the window lists the macro")

print("PASS: Sync Action Bars")
