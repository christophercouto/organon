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
print("PASS: Sync Action Bars")
