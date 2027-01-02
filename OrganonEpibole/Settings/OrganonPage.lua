-- Epibole: with Organon installed, the options are a page under an Epibole header in Organon's settings window.
local _, ns = ...
local organon = ns.organon
if not organon then return end
local L = ns.L
local Bindings, Casting = ns.Bindings, ns.Casting

local WHITE = { 1, 1, 1 }

ns.Host = {
    IsShown = organon.SettingsWindow.IsShown,
    SetInfo = function(info) organon.SettingsWindow.SetInfo(info) end,
    ClearInfo = function() organon.SettingsWindow.ClearInfo() end,
}

-- the preview: a unit frame with the pointer on it, and what the first few keys do there
local preview = organon.Preview.New(function(canvas)
    local w = math.min(200, canvas.width - 20)
    local x = math.floor((canvas.width - w) / 2)
    canvas:Fill("frame", x, 0, w, 38, 0.05, 0.05, 0.05, 0.95)
    canvas:Fill("health", x + 2, 2, math.floor((w - 4) * 0.55), 34, 0.1, 0.55, 0.15, 1, "BORDER")
    local on = Casting.IsEnabled()
    canvas:Outline("edge", x, 0, w, 38, on and 1 or 0.35, on and 0.82 or 0.33, on and 0 or 0.30, 1)
    canvas:Text("name", L["Party Member"], x + 8, 12, "small", WHITE)
    local cursor = canvas:Object("cursor", "Texture", "OVERLAY")
    cursor:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", x + w - 40, -18)
    cursor:SetSize(24, 24)
    cursor:SetTexture("Interface\\Cursor\\Point")
    if not on then return 50 end
    local y, shown = 50, 0
    for _, entry in ipairs(Bindings.Spells()) do
        if entry.key and shown < 4 then
            shown = shown + 1
            local name = Bindings.Describe(entry)
            canvas:Text("key" .. shown, Bindings.KeyText(entry.key), x + 8, y, "small", { 1, 0.82, 0 })
            canvas:Text("spell" .. shown, name, x + w - 8, y, "small", WHITE, "RIGHT")
            y = y + 17
        end
    end
    if shown == 0 then
        canvas:Text("key1", "1", x + 8, y, "small", { 1, 0.82, 0 })
        canvas:Text("spell1", L["Your spell"], x + w - 8, y, "small", WHITE, "RIGHT")
        y = y + 17
    end
    return y
end)

organon.SettingsUI.AddPage(L["Mouseover Casting"], function(content)
    local stack = organon.Widgets.Stack(content, { x = 8, y = -8 })
    stack:Checkbox(L["Cast on the Unit You Point At"], Casting.IsEnabled, ns.Page.SetEnabled, true, {
        desc = L["While your pointer is on a unit frame, a nameplate or a character in the world, the keys and mouse buttons below cast on that unit, and your target stays as it is. Away from units, the same keys do what they always do. On nameplates and characters, healing spells leave their keys alone over enemies, attacks leave theirs alone over friends, and plain left and right clicks stay as they are."],
        tip = L["Clicks set in Blizzard's own Click Cast Bindings come first."],
        default = L["Off"], preview = preview,
    })
    local box = ns.Page.Build(content, stack.x, stack.y)
    table.insert(stack.controls, box)
    stack.last = box
end, L["Epibole"])
organon.SettingsUI.Describe(L["Epibole"], L["Cast on unit frames, nameplates and characters by pointing at them."])
organon.SettingsUI.Describe(L["Mouseover Casting"], L["Cast on unit frames, nameplates and characters by pointing at them."])

function ns.OpenSettings() organon.SettingsWindow.Show(L["Mouseover Casting"]) end
