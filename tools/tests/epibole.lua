-- Epibole: what each key does, the secure attributes and code that carry it, frames, combat, and the page's key capture.
local Helpers = dofile("tools/tests/helpers.lua")

local NAMES = { [527] = "Dispel Magic", [528] = "Cure Disease", [2006] = "Resurrection", [2061] = "Flash Heal", [9474] = "Flash Heal", [139] = "Renew" }
local BOOK = {      -- slot -> spell; the first Flash Heal is a lower rank
    { spellID = 2061, name = "Flash Heal", subName = "Rank 1", low = true }, { spellID = 9474, name = "Flash Heal", subName = "Rank 4" },
    { spellID = 139, name = "Renew", subName = "Rank 1" }, { spellID = 527, name = "Dispel Magic", subName = "Rank 1" },
    { spellID = 1, name = "Spirit", isPassive = true },
}

-- a client with a spellbook, combat, modifiers and secure frames that keep their attributes and wraps
local function client(saved)
    local game, ns, organon = Helpers.load("OrganonEpibole", { saved = saved, with = "Organon" })
    local state = { combat = false, shift = false, group = 1, wraps = {}, hooks = {} }
    game.InCombatLockdown = function() return state.combat end
    game.Enum = { SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1 } }
    for _, item in ipairs(BOOK) do item.itemType = 1 end
    game.C_SpellBook = {
        GetNumSpellBookSkillLines = function() return 1 end,
        GetSpellBookSkillLineInfo = function() return { name = "Holy", itemIndexOffset = 0, numSpellBookItems = #BOOK } end,
        GetSpellBookItemInfo = function(slot) return BOOK[slot] end,
        IsSpellBookItemLowRank = function(slot) return BOOK[slot].low == true end,
    }
    game.C_Spell = {
        GetSpellName = function(id) return NAMES[id] end, GetSpellTexture = function(id) return id end,
        GetSpellSubtext = function() return "Rank 1" end,
    }
    game.C_SpecializationInfo = { GetActiveSpecGroup = function() return state.group end }
    game.hooksecurefunc = function(name, fn) state.hooks[name] = fn end
    game.CompactUnitFrame_SetUnit = function() end
    game.ClearOverrideBindings = function() end
    game.RegisterStateDriver = function(_, name, values) state.driver = name .. " " .. values end
    game.UnregisterStateDriver = function() state.driver = nil end
    state.events = {}
    game.SecureStateDriverManager = {
        IsEventRegistered = function(_, event) return state.events[event] == true end,
        RegisterEvent = function(_, event) state.events[event] = true end,
        UnregisterEvent = function(_, event) state.events[event] = nil end,
    }
    game.SecureHandlerWrapScript = function(frame, script, header, body) state.wraps[frame] = state.wraps[frame] or {}; state.wraps[frame][script] = body end
    game.GetCursorInfo = function() end
    game.ClearCursor = function() end
    game.IsKeyPressIgnoredForBinding = function(key) return key == "LSHIFT" end
    game.GetConvertedKeyOrButton = function(key) return ({ LeftButton = "BUTTON1", Button4 = "BUTTON4" })[key] or key end
    game.CreateKeyChordStringUsingMetaKeyState = function(key) return (state.shift and "SHIFT-" or "") .. key end
    local make = game.CreateFrame
    local function secure(frame)
        rawset(frame, "attributes", {})
        rawset(frame, "GetAttribute", function(self, name) return self.attributes[name] end)
        rawset(frame, "SetAttribute", function(self, name, value)
            assert(not state.combat, "attribute set in combat: " .. name)
            self.attributes[name] = value
        end)
        return frame
    end
    game.CreateFrame = function(kind, name, ...)
        local frame = secure(make(kind, name, ...))
        if name then game[name] = frame end
        return frame
    end
    function state.unitFrame(name)
        local frame = secure(Helpers.newFrame())
        rawset(frame, "IsProtected", function() return true end)
        rawset(frame, "IsForbidden", function() return false end)
        rawset(frame, "RegisterForClicks", function() end)
        if name then game[name] = frame end
        return frame
    end
    Helpers.fire(game, "ADDON_LOADED", "Organon")
    Helpers.fire(game, "ADDON_LOADED", "OrganonEpibole")
    return game, ns, state, organon
end

-- off until turned on, and nothing is made or touched before that
do
    local game, ns, state = client()
    local player = state.unitFrame("PlayerFrame")
    ns.Casting.Apply()
    assert(not ns.Casting.IsEnabled() and not game.OrganonEpiboleButton and not next(player.attributes) and not state.wraps[player], "off by default")
end

-- keys go to the hidden button, mouse buttons to the frame
do
    local game, ns, state = client()
    local B, H = ns.Bindings, ns.Casting
    local player = state.unitFrame("PlayerFrame")
    ns.db.enabled = true
    local heal = B.AddSpell(9474, false)
    B.SetKey(heal, "1")
    B.SetKey(B.AddSpell(2061, true), "SHIFT-1")
    B.SetKey(B.AddSpell(139, false), "SHIFT-BUTTON4")
    local plan = B.Plan()
    assert(plan["1"].value == "Flash Heal", "the highest rank is cast by name")
    assert(plan["SHIFT-1"].value == 2061, "a chosen rank by its own id")
    local button, header = game.OrganonEpiboleButton, game.OrganonEpiboleHeader
    assert(button.attributes.unit == "mouseover", "on the unit under the pointer")
    assert(player.attributes["shift-type4"] == "spell" and player.attributes["shift-spell4"] == "Renew", "mouse button on the frame")
    assert(player.attributes.type1 == nil and player.attributes.type2 == nil, "the frame keeps its own target and menu clicks")
    assert(state.wraps[player].OnEnter and state.wraps[player].OnLeave and state.wraps[player].OnHide, "the frame is watched")

    -- run the secure code the way the game does
    local bound, header_ = {}, {}
    function header_:SetBindingClick(_, key, name, click) bound[key] = { name, click } end
    function header_:ClearBindings() for key in pairs(bound) do bound[key] = nil end end
    function header_:SetAttribute() end
    function header_:RunAttribute(name) setfenv(assert(loadstring("local self = ...; " .. header.attributes[name])), {})(header_) end
    local shared, a, b = { owner = header_ }, {}, {}
    local function run(script, frame) setfenv(assert(loadstring("local self = ...; " .. state.wraps[player][script])), shared)(frame) end
    run("OnEnter", a)
    assert(bound["1"] and bound["SHIFT-1"] and not bound["SHIFT-BUTTON4"], "bound while the pointer is on the frame")
    assert(button.attributes["*spell-" .. bound["1"][2]] == "Flash Heal" and button.attributes["*spell-" .. bound["SHIFT-1"][2]] == 2061, "each key casts its own")
    run("OnLeave", b)
    assert(bound["1"], "another frame hiding changes nothing")
    run("OnHide", a)
    assert(not next(bound), "the keys are free again")

    -- a key does one thing
    local renew = B.Spells()[3]
    B.SetKey(renew, "1")
    assert(heal.key == nil and B.Plan()["1"].value == "Renew", "the new owner of a key takes it")
    assert(player.attributes["shift-type4"] == nil, "and the old button is let go")

    -- a spell over a global binding, and the frame's own clicks once moved
    B.SetGlobal("dispel", "1")
    assert(B.Plan()["1"].value == "Renew", "a spell wins over a global binding")
    B.SetKey(renew, nil)
    assert(B.Plan()["1"].value == "Dispel Magic", "which has the key back when the spell lets go")
    B.SetGlobal("target", "SHIFT-BUTTON1")
    assert(player.attributes.type1 == "" and player.attributes["shift-macrotext1"] == "/target [@mouseover]", "target moved off left click")
    B.SetGlobal("target", "BUTTON1")
    assert(player.attributes.type1 == nil and player.attributes["shift-type1"] == nil, "and back")

    -- two keys, for a spell and for a global one; the first is never the empty one
    B.SetKey(renew, "2")
    B.SetKey(renew, "BUTTON5", 2)
    assert(B.Plan()["2"].value == "Renew" and player.attributes.spell5 == "Renew", "both keys cast")
    B.SetKey(heal, "2")
    assert(renew.key == "BUTTON5" and renew.key2 == nil, "a taken first key leaves the second in its place")
    B.SetKey(renew, "BUTTON5", 2)
    assert(renew.key == "BUTTON5" and renew.key2 == nil, "the same key twice is one key")
    B.SetGlobal("target", "F1", 2)
    assert(B.Plan()["F1"].kind == "target" and B.Plan()["BUTTON1"].kind == "target", "a global one too")
    B.SetGlobal("menu", "F1", 2)
    assert(select(2, B.GlobalKeys("target")) == nil and B.Plan()["F1"].kind == "menu", "and it can be taken")
    B.SetGlobal("menu", nil, 2)
    B.SetKey(renew, nil)

    -- off: nothing left on the frame or the keys
    ns.db.enabled = false
    H.Apply()
    assert(not next(player.attributes) and header.attributes.bind == "return", "off clears everything")
end

-- nameplates and characters in the world: bound by what is under the pointer, each spell only where it is of use
do
    local game, ns, state = client()
    local B, H = ns.Bindings, ns.Casting
    NAMES[585] = "Smite"
    table.insert(BOOK, { spellID = 585, name = "Smite", itemType = 1 })
    game.C_Spell.IsSpellHelpful = function(spell) return spell ~= "Smite" end
    game.C_Spell.IsSpellHarmful = function(spell) return spell == "Smite" or spell == "Dispel Magic" end
    local player = state.unitFrame("PlayerFrame")
    ns.db.enabled = true
    for id, key in pairs({ [9474] = "1", [585] = "2", [527] = "3", [139] = "SHIFT-BUTTON1" }) do B.SetKey(B.AddSpell(id, false), key) end
    B.SetGlobal("target", "BUTTON1")
    local header = game.OrganonEpiboleHeader
    assert(state.driver == "world [@mouseover,harm] 2; [@mouseover,exists] 1; 0" and state.events.UPDATE_MOUSEOVER_UNIT, "the game watches the pointer")
    -- run the secure code the way the game does, in the one environment the header has
    local bound, shared, handle = {}, {}, {}
    function handle:SetBindingClick(_, key, _, click) bound[key] = click end
    function handle:ClearBindings() for key in pairs(bound) do bound[key] = nil end end
    function handle:RunAttribute(name) setfenv(assert(loadstring("local self = ...; " .. header.attributes[name])), shared)(self) end
    function handle:SetAttribute(name, value)
        assert(name == "state-world")
        setfenv(assert(loadstring("local self, stateid, newstate = ...; " .. header.attributes["_onstate-world"])), shared)(self, "world", value)
    end
    shared.owner = handle
    local function run(script, frame) setfenv(assert(loadstring("local self = ...; " .. state.wraps[player][script])), shared)(frame) end
    local function keys() local list = {} for key in pairs(bound) do list[#list + 1] = key end table.sort(list) return table.concat(list, " ") end
    handle:SetAttribute("state-world", 1)
    assert(keys() == "1 3 SHIFT-BUTTON1", "over a friend: " .. keys())
    handle:SetAttribute("state-world", 2)
    assert(keys() == "2 3", "over an enemy: " .. keys())
    handle:SetAttribute("state-world", 0)
    assert(keys() == "", "over nothing")
    -- a unit frame has its own keys, whatever the game says is under the pointer, and hands over when left
    run("OnEnter", player)
    handle:SetAttribute("state-world", 1)
    assert(keys() == "1 2 3", "on a frame: " .. keys())
    run("OnLeave", player)
    assert(keys() == "", "free once left")
    handle:SetAttribute("state-world", 2)
    assert(keys() == "2 3", "and the world has its turn again")
    ns.db.enabled = false
    H.Apply()
    assert(state.driver == nil and not state.events.UPDATE_MOUSEOVER_UNIT and header.attributes["bind-1"] == "return", "off: nothing watched")
    table.remove(BOOK)
end

-- one plan reads the spellbook once, however many bindings there are
do
    local game, ns = client()
    local B = ns.Bindings
    ns.db.enabled = true
    for _, id in ipairs({ 9474, 139, 527 }) do B.AddSpell(id, false).key = tostring(id) end
    local reads, lines = 0, game.C_SpellBook.GetNumSpellBookSkillLines
    game.C_SpellBook.GetNumSpellBookSkillLines = function() reads = reads + 1; return lines() end
    assert(B.Plan()["139"].value == "Renew" and reads == 1, "read " .. reads .. " times")
    B.Ranks("Renew")
    assert(reads == 2, "and read afresh outside a plan")
    reads = 0
    B.Together(function()
        for _, entry in ipairs(B.Spells()) do B.Describe(entry) end
        for _, id in ipairs(B.Globals()) do B.DescribeGlobal(id) end
    end)
    assert(reads == 1, "a redraw of the list reads it once, not " .. reads .. " times")
end

-- in combat nothing secure is touched; it is done when combat ends, frames that appeared included
do
    local _, ns, state = client()
    local B, H = ns.Bindings, ns.Casting
    ns.db.enabled = true
    H.Apply()
    state.combat = true
    B.SetKey(B.AddSpell(139, false), "BUTTON4")
    local raid = state.unitFrame()
    state.hooks.CompactUnitFrame_SetUnit(raid, "raid1")
    assert(H.IsWaiting() and not next(raid.attributes), "waits")
    state.combat = false
    H.Apply()
    assert(raid.attributes.spell4 == "Renew", "then catches up")
    -- another addon's frame, through the list they share
    local _, game = nil, getfenv(H.Apply)
    local other = state.unitFrame()
    game.ClickCastFrames[other] = true
    assert(other.attributes.spell4 == "Renew", "frames of other addons")
end

-- any addon's unit frames are found by what they are, and get their own clicks back
do
    local game, ns, state = client()
    local B, H = ns.Bindings, ns.Casting
    local world = {}
    local function made(kind, attributes, forbidden, protected)
        local frame = state.unitFrame()
        rawset(frame, "IsObjectType", function(_, asked) return asked == kind end)
        rawset(frame, "IsForbidden", function() return forbidden == true end)
        rawset(frame, "IsProtected", function() return protected ~= false end)
        for name, value in pairs(attributes) do frame.attributes[name] = value end
        world[#world + 1] = frame
        return frame
    end
    game.EnumerateFrames = function(after)
        if not after then return world[1] end
        for i, frame in ipairs(world) do if frame == after then return world[i + 1] end end
    end
    local proxy = {}
    local addon = made("Button", { ["*type1"] = "target", unit = "party1", ["shift-type1"] = "click", ["shift-clickbutton1"] = proxy })
    local others = {
        made("Button", { type = "spell" }), made("Frame", { ["*type1"] = "target" }), made("Button", { ["*type1"] = "target" }, true),
        made("Button", { ["*type1"] = "target" }, false, false), made("Button", { ["*type1"] = "target", unit = "nameplate3" }),
    }
    ns.db.enabled = true
    H.Apply()
    assert(state.wraps[addon], "found")
    for i, frame in ipairs(others) do assert(not state.wraps[frame], "left alone: " .. i) end
    local entry = B.AddSpell(139, false)
    B.SetKey(entry, "SHIFT-BUTTON1")
    assert(addon.attributes["shift-type1"] == "spell", "ours while bound")
    B.SetKey(entry, "BUTTON4")
    assert(addon.attributes["shift-type1"] == "click" and addon.attributes["shift-clickbutton1"] == proxy, "the addon's own click is back")
    -- frames that turn up later, in combat included
    local late = made("Button", { ["*type1"] = "target", unit = "raid7" })
    state.combat = true
    H.Apply(true)
    assert(not state.wraps[late], "not in combat")
    state.combat = false
    H.Apply()
    assert(late.attributes.spell4 == "Renew", "searched for after it")
end

-- one list for both talent groups: what the talents in use lack waits, and leaves its key to others
do
    local game, ns, state = client()
    local B, H = ns.Bindings, ns.Casting
    NAMES[47540] = "Penance"
    game.GetNumSpecGroups = function() return 2 end
    game.C_Spell.IsSpellPassive = function(id) return id == 1 end
    game.C_SpecializationInfo.GetCombatConfigIDForSpecGroup = function(group) return group end
    game.C_Traits = {      -- Penance is learned in the first group only
        GetConfigInfo = function() return { treeIDs = { 5 } } end,
        GetGroupDisplayInfoByTreeID = function()
            return { { groupID = 8, displayName = "Holy", orderIndex = 2 }, { groupID = 7, displayName = "Discipline", orderIndex = 1 } }
        end,
        GetGroupCurrencyInfo = function(config)
            return { { traitNodeGroupID = 7, currencyInfos = { { spent = config == 1 and 31 or 0 } } }, { traitNodeGroupID = 8, currencyInfos = { { spent = config == 2 and 31 or 5 } } } }
        end,
        GetTreeNodes = function() return { 1 } end,
        GetNodeInfo = function(config) return { groupIDs = { 7 }, entryIDs = { 3 }, activeEntry = { entryID = 3 }, activeRank = config == 1 and 1 or 0 } end,
        GetEntryInfo = function() return { definitionID = 4 } end,
        GetDefinitionInfo = function() return { spellID = 47540 } end,
    }
    ns.db.enabled = true
    state.group = 2
    assert(B.GroupName(1) == "Discipline" and B.GroupName(2) == "Holy", "named after their trees")
    local offered
    for _, tab in ipairs(B.Choices()) do
        for _, spell in ipairs(tab.spells) do if spell.id == 47540 then offered = tab.name == "Discipline" and spell.unlearned end end
    end
    assert(offered, "a talent not learned now can be bound")
    local penance, renew = B.AddSpell(47540, false), B.AddSpell(139, false)
    B.SetKey(penance, "1")
    assert(B.Plan()["1"] == nil and select(4, B.Describe(penance)) == "Used in Discipline", "waits")
    B.SetGroup(renew, 2)
    B.SetKey(renew, "1")
    assert(penance.key == "1" and B.Plan()["1"].value == "Renew", "the same key for each group")
    state.group = 1
    table.insert(BOOK, { spellID = 47540, name = "Penance", itemType = 1 })
    H.Apply()
    assert(#B.Spells() == 2 and B.Plan()["1"].value == "Penance", "all still there after the change")
    B.SetGroup(renew, nil)
    assert(renew.key == "1" and penance.key == nil, "for both groups they clash")
    table.remove(BOOK)
end

-- the first version's list for each group become one
do
    local _, ns = client()
    local B = ns.Bindings
    ns.db.characters[UnitGUID and UnitGUID("player") or getfenv(ns.Casting.Apply).UnitGUID("player")] = {
        { { spell = 139, key = "1" }, { spell = 527, key = "2" } }, { { spell = 139, key = "1" }, { spell = 9474, key = "2" }, { spell = 2061, rank = true, key = "3" } },
    }
    local list = B.Spells()
    assert(#list == 4 and list[1].group == nil and list[2].group == 1 and list[3].group == 2 and list[4].group == nil, "joined, clashes kept apart")
    assert(B.Spells() == list, "once")
end

-- macros: picked from the game's own, found again after they move or change
do
    local game, ns = client()
    local B, page = ns.Bindings, ns.Page
    local macros = { { "Heal", "/cast [@mouseover] Heal" }, { "Heal", "/cast Heal" } }
    game.UnitName = function() return "Tester" end
    game.GetNumMacros = function() return #macros, 0 end
    game.GetMacroInfo = function(i) if macros[i] then return macros[i][1], 99, macros[i][2] end end
    game.GetMacroBody = function(i) return macros[i] and macros[i][2] end
    assert(#B.Macros() == 1 and #B.Macros()[1].macros == 2, "listed")
    ns.db.enabled = true
    local entry = B.AddMacro(2)
    B.SetKey(entry, "5")
    assert(B.Plan()["5"].kind == "macro" and B.Plan()["5"].value == 2, "the right one of two with one name")
    table.insert(macros, 1, { "Alpha", "/dance" })
    assert(B.Plan()["5"].value == 3, "after it moved")
    macros[3][2] = "/cast Greater Heal"; table.remove(macros, 2)
    assert(B.Plan()["5"].value == 2, "after it was rewritten")
    macros[2] = nil
    assert(not B.Plan()["5"] and select(4, B.Describe(entry)) == "Macro Not Found", "deleted")
    -- the menu
    local names = {}
    local node = {}
    function node:CreateTitle(t) names[#names + 1] = t end
    function node:CreateButton(t) names[#names + 1] = t return node end
    function node:SetScrollMode() end
    game.MenuUtil = { CreateContextMenu = function(_, fill) fill(nil, node) end }
    page.AddMenu({})
    assert(table.concat(names, "\n"):find("Alpha", 1, true), "in the Add Binding menu")
end

-- a class sees only the global bindings it has a use for
do
    local game, ns = client()
    game.UnitClass = function() return "Warrior", "WARRIOR" end
    assert(#ns.Bindings.Globals() == 4, "no Dispel or Resurrect for a warrior")
end

-- the page: click a row, press a key; Escape leaves it; Quick Bind takes the spell under the pointer
do
    local game, ns, state, organon = client()
    local B, page = ns.Bindings, ns.Page
    ns.db.enabled = true
    organon.SettingsWindow.Show("Mouseover Casting")
    local text = table.concat(Helpers.texts(organon.SettingsWindow.GetFrame()), "\n")
    for _, part in ipairs({ "Unit", "Target Unit", "All Characters", "Quick Bind" }) do assert(text:find(part, 1, true), part) end
    local keys, propagate = Helpers.newFrame(), nil
    rawset(keys, "SetPropagateKeyboardInput", function(_, value) propagate = value end)
    local entry = B.AddSpell(139, false)
    page.ListenFor({ entry = entry })
    page.OnKey(keys, "LSHIFT")
    assert(entry.key == nil, "a modifier alone is not a key")
    state.shift = true
    page.OnKey(keys, "R")
    assert(entry.key == "SHIFT-R" and propagate == false, "the key pressed, and the game does not see it")
    page.ListenFor({ entry = entry })
    page.OnKey(keys, "ESCAPE")
    assert(entry.key == "SHIFT-R", "Escape leaves it")
    local spell = Helpers.newFrame()
    rawset(spell, "spellBookItemInfo", BOOK[1]); rawset(spell, "slotIndex", 1)
    game.GetMouseFoci = function() return { spell } end
    page.OnKey(keys, "4")
    assert(B.Plan()["SHIFT-4"].value == 2061, "Quick Bind, with the rank pointed at")
    game.GetMouseFoci = function() return {} end
    page.OnKey(keys, "P")
    assert(propagate == true and not B.Plan()["SHIFT-P"], "away from a spell the key does what it always does")
    page.ListenFor({ entry = entry, slot = 2 })
    state.shift = false
    page.OnKey(keys, "G")
    assert(entry.key == "SHIFT-R" and entry.key2 == "G", "the second key")
    page.Clear({ entry = entry }, 1)
    assert(entry.key == "G" and not entry.key2, "a cleared first key")
    page.Fold("spells")
    assert(ns.db.folded.spells, "folded")
    page.Fold("spells")
    assert(not ns.db.folded.spells, "and open again")
    -- dragging a spell in
    game.GetCursorInfo = function() return "spell", 2, "spell", 139 end
    local before = #B.Spells()
    assert(page.TakeCursor() and #B.Spells() == before + 1, "a dragged spell becomes a row")
    organon.SettingsWindow.Select("Mouseover Casting")
    Helpers.hoverAll(organon.SettingsWindow.GetFrame())
end

-- its settings and bindings come over from Organon once, by either of the names they had there
do
    local function old() return { enabled = true, global = { target = "F1" }, characters = { me = { list = { { spell = 1, key = "2" } } } } } end
    for _, name in ipairs({ "epibole", "hoverCast" }) do
        local game, ns = client({ OrganonDB = { [name] = old() } })
        assert(ns.db.enabled and ns.db.global.target == "F1" and ns.db.global.menu == "BUTTON2" and ns.db.characters.me.list[1].key == "2", name)
        assert(game.OrganonDB[name] == nil and ns.db == game.OrganonEpiboleDB, "moved, not copied")
    end
    local _, late = client({ OrganonDB = { epibole = old() }, OrganonEpiboleDB = { enabled = false, characters = {} } })
    assert(late.db.enabled, "also when it first ran without Organon")
    local game, own = client({ OrganonDB = { epibole = old() }, OrganonEpiboleDB = { characters = { me = { list = {} } } } })
    assert(not own.db.enabled and game.OrganonDB.epibole, "bindings made since are not replaced")
end

-- Organon alone has no page for it; without Organon it has a window of its own
do
    local _, plain = Helpers.load("Organon")
    for _, page in ipairs(plain.SettingsUI.GetPages()) do assert(page.section ~= "Epibole") end
    local game, ns = Helpers.load("OrganonEpibole")
    local registered
    game.Settings = { RegisterCanvasLayoutCategory = function(_, name) return name end, RegisterAddOnCategory = function(name) registered = name end }
    game.ScrollUtil = { InitScrollFrameWithScrollBar = function() end }
    game.UISpecialFrames = {}
    game.GameTooltip = Helpers.newFrame()
    for _, part in ipairs({ "HidePortrait", "HideButtonBar", "HideAttic" }) do game["ButtonFrameTemplate_" .. part] = function() end end
    local make = game.CreateFrame
    game.CreateFrame = function(...)
        local frame = make(...)
        rawset(frame, "Inset", {})
        return frame
    end
    Helpers.fire(game, "ADDON_LOADED", "OrganonEpibole")
    Helpers.fire(game, "PLAYER_LOGIN")
    assert(registered == "Organon: Epibole" and not ns.db.enabled, "in Blizzard's list, and off")
    game.SlashCmdList.ORGANONEPIBOLE("")
    local text = table.concat(Helpers.texts(ns.Window.GetFrame()), "\n")
    for _, part in ipairs({ "Cast on the Unit You Point At", "Language", "Target Unit", "Quick Bind" }) do assert(text:find(part, 1, true), part) end
    Helpers.hoverAll(ns.Window.GetFrame())
    assert(ns.Host.IsShown(), "/epibole opens it")
end
print("PASS: Epibole")
