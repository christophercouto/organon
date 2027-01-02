-- Organon: Count Macros in the Spellbook. Blizzard's spellbook makes a spell glow, and says so in its tooltip, when it
-- isn't on the action bars; a macro there that casts it doesn't count. Here it does.
local _, ns = ...
local L = ns.L

local Book = {}
ns.SpellbookMacros = Book

local hooked

local function inMenu() return ns.db.convenience.spellbookMacros == true end
function Book.IsEnabled() return inMenu() and ns.db.convenience.spellbookMacrosOn == true end

-- the macro that casts an entry Blizzard calls missing; nil when it isn't missing, or really is
local function macroFor(item)
    if not Book.IsEnabled() then return nil end
    local status = ActionButtonUtil and ActionButtonUtil.ActionBarActionStatus
    local info = item.spellBookItemInfo
    if not (status and info and item.actionBarStatus == status.MissingFromAllBars) then return nil end
    return ns.BarMacros.Casting(info.name, info.subName)
end

-- after Blizzard has started the glow. Its own notes on the entry are left alone.
local function afterGlow(item)
    if macroFor(item) then item.Button.ActionBarHighlight.Anim:Stop() end
end

-- "You haven't added this to your action bar" gives way to the macro
local function afterTooltip(item)
    local macro = macroFor(item)
    if not macro then return end
    for i = 2, GameTooltip:NumLines() do
        local line = _G["GameTooltipTextLeft" .. i]
        local text = line and ns.BarMacros.plain(line:GetText())
        if text and text == SPELLBOOK_SPELL_NOT_ON_ACTION_BAR then
            line:SetText(ns.BarMacros.blank(macro) and L["On your action bars in a macro"]
                or string.format(L["On your action bars in the macro %s"], macro))
            GameTooltip:Show()
            return
        end
    end
end

-- draw the open page's glows again, after a macro changed or the option did
function Book.Refresh()
    ns.BarMacros.Forget()
    local frame = PlayerSpellsFrame and PlayerSpellsFrame.SpellBookFrame
    if not (hooked and frame and frame.PagedSpellsFrame and frame:IsVisible()) then return end
    for _, item in frame.PagedSpellsFrame:EnumerateFrames() do
        if item.UpdateActionBarAnim then item:UpdateActionBarAnim() end
    end
end

-- the spellbook loads when it is first opened; its entries are made after that, from the hooked mixin
local function hook()
    if hooked or not SpellBookItemMixin then return end
    hooked = true
    hooksecurefunc(SpellBookItemMixin, "UpdateActionBarAnim", afterGlow)
    hooksecurefunc(SpellBookItemMixin, "ShowSpellBookTooltip", afterTooltip)
end

-- next to Hide Passives and Show All Spell Ranks, through the menu system's own way in for addons
local function addOption(_, root)
    if not inMenu() then return end
    local option = root:CreateCheckbox(L["Count Spells in Macros"], Book.IsEnabled, function()
        ns.db.convenience.spellbookMacrosOn = not Book.IsEnabled()
        Book.Refresh()
    end)
    option:SetTooltip(function(tooltip)
        GameTooltip_SetTitle(tooltip, L["Count Spells in Macros"])
        GameTooltip_AddNormalLine(tooltip, L["A spell that a macro on your action bars casts no longer glows as missing. Its tooltip names the macro."])
    end)
end

function Book.Start()
    hook()
    if Menu and Menu.ModifyMenu then Menu.ModifyMenu("MENU_SPELL_BOOK_SETTINGS", addOption) end
    ns:RegisterEvent("ADDON_LOADED", function(_, name) if name == "Blizzard_PlayerSpells" then hook() end end)
    local waiting
    local function changed()
        ns.BarMacros.Forget()
        if waiting or not Book.IsEnabled() then return end
        waiting = true
        C_Timer.After(0, function()
            waiting = nil
            Book.Refresh()
        end)
    end
    ns:RegisterEvent("ACTIONBAR_SLOT_CHANGED", changed)
    ns:RegisterEvent("UPDATE_MACROS", changed)
end
