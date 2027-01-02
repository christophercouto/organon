-- Organon: the Action Bars page: Sync Action Bars and its recap, and macros in the spellbook. Each option has a live preview.
local _, ns = ...
local L = ns.L
local P = ns.Preview

local GOLD = { 1, 0.82, 0 }
local WHITE = { 1, 1, 1 }
local EDGE = { 0.32, 0.30, 0.27 }

-- the same four buttons of each talent set: alike while Sync Action Bars is on
local BUTTONS = {
    { "Ability_Warrior_Charge", "Ability_Warrior_Sunder", "Ability_Warrior_BattleShout", "INV_Potion_54" },
    { "Ability_Warrior_DefensiveStance", "Ability_Warrior_ShieldBash", "Spell_Nature_Reincarnation", "INV_Misc_Bandage_12" },
}
local syncPreview = P.New(function(canvas)
    local size, gap = 32, 4
    local x0 = math.floor((canvas.width - 4 * size - 3 * gap) / 2)
    local y = 0
    for set, name in ipairs({ TALENT_SPEC_PRIMARY or L["Primary Talents"], TALENT_SPEC_SECONDARY or L["Secondary Talents"] }) do
        canvas:Text("set" .. set, name, math.floor(canvas.width / 2), y, "small", GOLD, "CENTER")
        for i, art in ipairs(BUTTONS[ns.ActionBarSync.IsEnabled() and 1 or set]) do
            local x = x0 + (i - 1) * (size + gap)
            local texture = canvas:Object("button" .. set .. i, "Texture", "ARTWORK")
            texture:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", x + 2, -(y + 18))
            texture:SetSize(size - 4, size - 4)
            texture:SetTexture("Interface\\Icons\\" .. art)
            texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            canvas:Atlas("border" .. set .. i, "UI-HUD-ActionBar-IconFrame", x, y + 16, size, size, "OVERLAY")
        end
        y = y + 16 + size + 10
    end
    return y - 10
end)

-- the recap in miniature: where, what it was, what it is
local recapPreview = P.New(function(canvas)
    local w = math.min(230, canvas.width)
    local x = math.floor((canvas.width - w) / 2)
    if not ns.db.convenience.syncRecap then return P.Hidden(canvas, "hidden", x, 0, w, 116) end
    canvas:Fill("window", x, 0, w, 116, 0.05, 0.05, 0.05, 0.95)
    canvas:Outline("edge", x, 0, w, 116, EDGE[1], EDGE[2], EDGE[3], 1)
    canvas:Text("title", L["Sync Action Bars"], x + w / 2, 8, "small", GOLD, "CENTER")
    for i, row in ipairs({ { "1", BUTTONS[2][1], BUTTONS[1][1] }, { "4", BUTTONS[2][2], BUTTONS[1][2] }, { "R", BUTTONS[2][3] } }) do
        local y = 28 + (i - 1) * 28
        canvas:Text("key" .. i, row[1], x + 30, y + 6, "small", GOLD, "CENTER")
        for column, at in ipairs({ x + 70, x + 150 }) do
            if row[column + 1] then
                local texture = canvas:Object("icon" .. i .. column, "Texture", "ARTWORK")
                texture:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", at, -y)
                texture:SetSize(24, 24)
                texture:SetTexture("Interface\\Icons\\" .. row[column + 1])
                texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            else
                canvas:Text("empty" .. i, EMPTY or L["Empty"], at, y + 6, "small", WHITE)
            end
        end
        canvas:Text("arrow" .. i, ">", x + 122, y + 6, "small", GOLD, "CENTER")
    end
    return 116
end)

local function spellIcon(canvas, id, art, x, y, size)
    local texture = canvas:Object(id, "Texture", "ARTWORK")
    texture:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", x, -y)
    texture:SetSize(size, size)
    texture:SetTexture("Interface\\Icons\\" .. art)
    texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
end

-- the recap's last two lists
local missingPreview = P.New(function(canvas)
    local w = math.min(230, canvas.width)
    local x = math.floor((canvas.width - w) / 2)
    if not ns.db.convenience.recapMissing then return P.Hidden(canvas, "hidden", x, 0, w, 134) end
    canvas:Fill("window", x, 0, w, 134, 0.05, 0.05, 0.05, 0.95)
    canvas:Outline("edge", x, 0, w, 134, EDGE[1], EDGE[2], EDGE[3], 1)
    canvas:Text("title", L["In Your Spellbook, Not on Your Bars"], x + 10, 8, "small", GOLD)
    for i, art in ipairs({ BUTTONS[2][3], BUTTONS[2][2] }) do
        spellIcon(canvas, "icon" .. i, art, x + 10, 26 + (i - 1) * 27, 22)
        canvas:Fill("name" .. i, x + 40, 34 + (i - 1) * 27, i == 1 and 90 or 120, 6, 0.6, 0.6, 0.6, 0.5)
    end
    canvas:Text("macros", L["Macros With Spells You Haven't Learned"], x + 10, 84, "small", GOLD)
    spellIcon(canvas, "icon3", BUTTONS[1][1], x + 10, 102, 22)
    canvas:Fill("name3", x + 40, 110, 105, 6, 0.6, 0.6, 0.6, 0.5)
    return 134
end)

-- a spellbook entry whose spell is in a macro on the bars: glowing and called missing, or not
local spellbookPreview = P.New(function(canvas)
    local on = ns.db.convenience.spellbookMacros == true
    local middle = math.floor(canvas.width / 2)
    local x = middle - 20
    if not on then
        canvas:Outline("glow1", x - 3, 3, 46, 46, 1, 0.85, 0.3, 0.9)
        canvas:Outline("glow2", x - 5, 1, 50, 50, 1, 0.85, 0.3, 0.45)
    end
    spellIcon(canvas, "spell", BUTTONS[1][1], x, 6, 40)
    local text = on and string.format(L["On your action bars in the macro %s"], "Charge")
        or SPELLBOOK_SPELL_NOT_ON_ACTION_BAR or L["Not on your action bars"]
    canvas:Text("line", text, middle, 60, "small", { 0.53, 0.67, 1 }, "CENTER")
    return 76
end)

ns.SettingsUI.Describe(L["Action Bars"], L["Use the same action buttons with both talent sets, and count macros in the spellbook."])
ns.SettingsUI.AddPage(L["Action Bars"], function(content)
    local stack = ns.Widgets.Stack(content, { x = 8, y = -8 })
    stack:Checkbox(L["Sync Action Bars"], ns.ActionBarSync.IsEnabled,
        function(value) ns.ActionBarSync.SetEnabled(value, function() stack:Refresh() end) end,
        ns.ActionBarSync.HasTwoSets, {
            desc = L["Both talent sets of this character use the same action buttons. Change a button with one set active, and the other set has the change too once you switch to it.\n* Turning this on asks whose buttons to use. The other set's buttons are replaced, and Organon keeps a copy of them\n* The last change wins: if one set has a spell both can use on a button, the other set gets it there, even in place of a spell of its own\n* Where the other set can't use the spell, it keeps what it has on that button\nThis option is set for each character. When you turn it off, Organon asks whether to put the replaced buttons back."],
            default = L["Off"], needs = L["Dual Specialization"], preview = syncPreview,
        })
    stack:Checkbox(L["Show Sync Action Bars Recap"], function() return ns.db.convenience.syncRecap == true end,
        function(value) ns.db.convenience.syncRecap = value end, ns.ActionBarSync.IsEnabled, {
            desc = L["After a talent switch, opens a window that lists the buttons Sync Action Bars replaced or emptied: where each one is, what it held and what it holds now. Spells that are on none of your bars any more come first. Nothing opens when no button changed."],
            default = L["On"], defaultValue = true, needs = L["Sync Action Bars"], preview = recapPreview,
        })
    local function recapOn() return ns.ActionBarSync.IsEnabled() and ns.db.convenience.syncRecap == true end
    stack:Checkbox(L["List Missing Spells in the Recap"], function() return ns.db.convenience.recapMissing == true end,
        function(value) ns.db.convenience.recapMissing = value end, recapOn, {
            desc = L["Lists two more things in the recap:\n* Your class spells that are on none of your action bars, by themselves or in a macro\n* Macros on your bars that name a spell you haven't learned, such as one only your other talents give\nIf no button changed, the recap opens only when it has something to list that it hasn't named for this talent set before."],
            default = L["On"], defaultValue = true, needs = L["Show Sync Action Bars Recap"], preview = missingPreview,
        })
    stack:Checkbox(L["Count Macros in the Spellbook"], function() return ns.db.convenience.spellbookMacros == true end,
        function(value)
            ns.db.convenience.spellbookMacros = value
            ns.SpellbookMacros.Refresh()
        end, true, {
            desc = L["Blizzard's spellbook makes a spell glow while it isn't on your action bars, even when a macro on them casts it. With this on, a spell in such a macro doesn't glow, and its tooltip names the macro.\n* The spellbook's own options menu gets `Count Spells in Macros`, next to Hide Passives, to switch it there\n* All the spells a macro can cast count, whatever its conditions are\n* A macro that names a rank counts for that rank only\nThe spellbook's own search for \"Missing from action bar\" still lists these spells."],
            default = L["Off"], preview = spellbookPreview,
        })
end)
