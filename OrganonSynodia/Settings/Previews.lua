-- Synodia: the live preview each option shows in the Info Panel of Organon's settings window, drawn from the options
-- and filters as they are set now. Organon supplies the drawing kit (its Settings/Preview.lua); without Organon there
-- is no Info Panel and nothing here is needed.
local _, ns = ...
if not ns.organon then return end
local L = ns.L
local P = ns.organon.Preview

local Previews = {}     -- by the preview name an option gives in Settings/Options.lua
ns.Previews = Previews

local PLAYSTYLE_NAMES = { L["Learning"], L["Relaxed"], L["Competitive"], L["Carry offered"] }

local function playstyleName()
    local id = ns.Filters.GetPlaystyle()
    if not id then return L["All"] end
    return _G["GROUP_FINDER_GENERAL_PLAYSTYLE" .. id] or PLAYSTYLE_NAMES[id] or tostring(id)
end

-- the gear menu as it opens with the feature on: Blizzard's own entry, then ours
Previews.gear = P.New(function(canvas)
    local F = ns.Filters
    local rows = { { text = L["Show All Level Ranges"], kind = "check" } }
    if ns.GearMenu.IsEnabled() then
        rows[#rows + 1] = { kind = "divider" }
        if F.GearShown("playstyle") then rows[#rows + 1] = { text = L["Playstyle"], kind = "submenu", value = playstyleName(), hot = true } end
        if F.GearShown("noBosses") then rows[#rows + 1] = { text = L["No bosses defeated"], kind = "check", checked = F.GetNoBosses() } end
        rows[#rows + 1] = { kind = "divider" }
        rows[#rows + 1] = { text = L["Reset filters"], kind = "button" }
    end
    return P.Menu(canvas, "gear", 4, { width = 220, rows = rows }) + 4
end)

local categoryHeader

-- Extended window: the toggles that sit above the lists, one line for each group of them
local ROLE_ICONS = { "groupfinder-icon-role-large-tank", "groupfinder-icon-role-large-heal", "groupfinder-icon-role-large-dps" }
Previews.toggles = P.New(function(canvas)
    local F = ns.Filters
    if not ns.db.filterToggles then return P.Hidden(canvas, "hidden", 0, 4, canvas.width, 84) + 4 end
    local lines = {
        { L["Open roles"], F.GetGroup("tankAvailable"), F.GetGroup("healerAvailable"), F.GetGroup("damageAvailable") },
        { L["Already has"], F.GetGroup("hasTank"), F.GetGroup("hasHealer") },
        { L["Roles"], F.GetPlayerRole("tank"), F.GetPlayerRole("healer"), F.GetPlayerRole("damage") },
    }
    for index, line in ipairs(lines) do
        local y = 6 + (index - 1) * 30
        canvas:Text("row.label" .. index, line[1], 10, y + 5, "heading", { 1, 0.82, 0 })
        for role = 1, #line - 1 do
            local id, x, on = "row." .. index .. "." .. role, 100 + (role - 1) * 34, line[role + 1]
            local icon = canvas:Atlas(id .. ".icon", ROLE_ICONS[role], x, y, 22, 22)
            if icon and icon.SetDesaturated then icon:SetDesaturated(not on); icon:SetAlpha(on and 1 or 0.6) end
            canvas:Atlas(id .. ".box", "checkbox-minimal", x - 5, y + 13, 12, 12, "OVERLAY")
            if on then canvas:Atlas(id .. ".mark", "checkmark-minimal", x - 5, y + 13, 12, 12, "OVERLAY") end
        end
    end
    canvas:Text("row.classes", ns.InlineFilter.ClassesText(), 10, 101, "small", { 1, 1, 1 })
    return 122
end)

-- the band above the list: Blizzard's Activity dropdown, beside it the Filter button, and the menu that opens
-- (Groups, Players)
Previews.inline = P.New(function(canvas)
    local F = ns.Filters
    local w, h = 118, 22
    local x = canvas.width - w - 8
    canvas:Fill("inline.activity", 8, 4, x - 16, h, 0.05, 0.05, 0.05, 1)
    canvas:Outline("inline.activityedge", 8, 4, x - 16, h, 0.35, 0.33, 0.30, 1)
    canvas:Text("inline.activityarrow", "v", x - 16, 9, "small", { 1, 0.82, 0 }, "RIGHT")
    if not ns.db.inlineFilter then return categoryHeader(canvas, "inline.list", 34, L["Groups"]) + 4 end
    canvas:Fill("inline.btn", x, 4, w, h, 0.10, 0.07, 0.04, 1)
    canvas:Outline("inline.btnedge", x, 4, w, h, 0.55, 0.40, 0.20, 1)
    local count = F.InlineCount()
    canvas:Text("inline.label", L["Filter"], x + 12, 9, "heading", { 1, 0.82, 0 })
    if count > 0 then canvas:Text("inline.x", "x", x + w - 6, 0, "small", { 0.9, 0.15, 0.1 }, "RIGHT") end
    canvas:Text("inline.arrow", ">", x + w - 14, 9, "small", { 0.85, 0.55, 0.16 }, "RIGHT")
    return P.Menu(canvas, "inline.menu", 32, { width = 200, rows = {
        { text = L["Groups"], kind = "submenu", value = F.GroupCount() > 0 and tostring(F.GroupCount()) or nil },
        { text = L["Players"], kind = "submenu", value = F.PlayerCount() > 0 and tostring(F.PlayerCount()) or nil, hot = true },
        { kind = "divider" },
        { text = L["Reset filters"], kind = "button" },
    } }) + 4
end)

-- the wider Group Browser: Blizzard's list of Groups on one side, the Players list on the other
local GAP = 6
local function pane(canvas, id, x, w, title)
    canvas:Fill(id .. ".bg", x, 4, w, 112, 0.06, 0.04, 0.03, 1)
    canvas:Outline(id .. ".edge", x, 4, w, 112, 0.35, 0.25, 0.12, 1)
    canvas:Fill(id .. ".head", x + 3, 8, w - 6, 18, 0.24, 0.11, 0.04, 0.95)
    canvas:Text(id .. ".title", title, x + 8, 11, "heading", { 1, 0.82, 0 })
    for row = 0, 2 do
        local y = 31 + row * 28
        canvas:Fill(id .. ".row" .. row, x + 3, y, w - 6, 24, 0.10, 0.07, 0.05, 1)
        canvas:Outline(id .. ".rowedge" .. row, x + 3, y, w - 6, 24, 0.28, 0.20, 0.10, 1)
    end
end
Previews.sides = P.New(function(canvas)
    local half = math.floor((canvas.width - GAP) / 2)
    local swapped = ns.ExtendedWindow.GroupsOnRight()
    pane(canvas, "ext.left", 0, half, swapped and L["Players"] or L["Groups"])
    pane(canvas, "ext.right", half + GAP, half, swapped and L["Groups"] or L["Players"])
    return 120
end)
-- with the option off, Blizzard's own window: as narrow as one of the two, and one list
Previews.extended = P.New(function(canvas)
    if ns.Options.ExtendedOn() then return Previews.sides.draw(canvas) end
    local half = math.floor((canvas.width - GAP) / 2)
    pane(canvas, "stock", math.floor((canvas.width - half) / 2), half, L["Groups"])
    return 120
end)

-- a category header row of Blizzard's Group Browser ("Groups", "Players"): the brown bar, gold name, arrow and collapse
-- dash. Returns the y under it.
function categoryHeader(canvas, id, y, name)
    local w, h = canvas.width, 24
    canvas:Fill(id .. ".bg", 0, y, w, h, 0.24, 0.11, 0.04, 0.95)
    canvas:Fill(id .. ".shine", 0, y, w, 1, 0.55, 0.36, 0.16, 1, "BORDER")
    canvas:Fill(id .. ".shade", 0, y + h - 1, w, 1, 0.08, 0.04, 0.02, 1, "BORDER")
    canvas:Text(id .. ".name", name, 8, y + 6, "heading", { 1, 0.82, 0 })
    canvas:Fill(id .. ".dash", w - 16, y + 11, 9, 2, 1, 0.65, 0.15, 1, "ARTWORK")
    local arrow = canvas:Atlas(id .. ".arrow", "minimal-scrollbar-arrow-bottom", w - 36, y + 5, 14, 14)
    if not arrow then canvas:Text(id .. ".arrowtext", "v", w - 30, y + 5, "small", { 1, 0.82, 0 }) end
    return y + h
end

-- a short list of listings, as the Group Browser shows them; rows = { { name, right text, state } } with state
-- "grey" (taken down) or "gone" (left out by the option)
local function listPreview(title, rowsOf)
    return P.New(function(canvas)
        local y = categoryHeader(canvas, "list", 4, title) + 4
        for index, row in ipairs(rowsOf()) do
            local id = "list.row" .. index
            local gone, dim = row[3] == "gone", row[3] ~= nil
            canvas:Fill(id .. ".bg", 0, y, canvas.width, 24, 0.10, 0.07, 0.05, gone and 0.35 or 1)
            canvas:Outline(id .. ".edge", 0, y, canvas.width, 24, 0.28, 0.20, 0.10, gone and 0.35 or 1)
            local color = dim and { 0.35, 0.35, 0.35 } or { 1, 1, 1 }
            canvas:Text(id .. ".name", row[1], 8, y + 7, "small", color)
            canvas:Text(id .. ".info", gone and L["Hidden"] or row[2], canvas.width - 8, y + 7, "small", dim and color or { 1, 0.82, 0 }, "RIGHT")
            y = y + 27
        end
        return y + 2
    end)
end

Previews.delisted = listPreview(L["Groups"], function()
    return {
        { L["Dire Maul"], L["3 of 5"] },
        { L["Scholomance"], L["Delisted"], ns.db.hideDelisted and "gone" or "grey" },
        { L["Stratholme"], L["4 of 5"] },
    }
end)

Previews.level = listPreview(L["Players"], function()
    local range = ns.db.levelRange or 0
    local own = UnitLevel and UnitLevel("player")
    if type(own) ~= "number" or own < 1 then own = 60 end
    local rows, step = {}, own > 12 and -1 or 1
    for _, apart in ipairs({ 0, 2, 4, 8, 12 }) do
        rows[#rows + 1] = { apart == 0 and L["Your level"] or string.format(L["%d levels apart"], apart),
            string.format(L["Level %d"], own + apart * step), range > 0 and apart > range and "gone" or nil }
    end
    return rows
end)

Previews.reset = P.New(function(canvas)
    local clear = ns.db.resetOnLogin == true
    return P.Menu(canvas, "reset", 4, { width = 210, title = L["After logging in"], rows = {
        { text = L["Tank role available"], kind = "check", checked = not clear },
        { text = L["Has healer"], kind = "check", checked = not clear },
        { text = L["No bosses defeated"], kind = "check", checked = not clear },
    } }) + 4
end)

Previews.scale = P.New(function(canvas)
    local scale = (ns.db.scale or 100) / 100
    local w, h = 150 * scale, 85 * scale
    local x, y = (canvas.width - w) / 2, 4 + (110 - h) / 2
    canvas:Fill("scale.bg", x, y, w, h, 0.06, 0.04, 0.03, 1)
    canvas:Outline("scale.edge", x, y, w, h, 0.55, 0.40, 0.20, 1)
    canvas:Fill("scale.title", x + 1, y + 1, w - 2, 12 * scale, 0.24, 0.11, 0.04, 1, "BORDER")
    canvas:Fill("scale.split", x + w / 2, y + 16 * scale, 1, h - 20 * scale, 0.35, 0.25, 0.12, 1, "BORDER")
    canvas:Text("scale.text", string.format("%d%%", scale * 100 + 0.5), canvas.width / 2, y + h / 2, "heading", { 1, 0.82, 0 }, "CENTER")
    return 118
end)

-- two of the Extended window's filter toggles, one ticked and one not, as Appearance would draw them now
local TOGGLE_ROLES = { "groupfinder-icon-role-large-tank", "groupfinder-icon-role-large-heal" }
Previews.appearance = P.New(function(canvas)
    local skin = ns.Synthesis.Active()
    for i, role in ipairs(TOGGLE_ROLES) do
        local toggle = canvas:Object((skin and skin.addon or "blizzard") .. i, "Frame")
        toggle:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", math.floor(canvas.width / 2) - 34 + (i - 1) * 40, -4)
        toggle:SetSize(26, 26)
        if not toggle.built then
            toggle.built = true
            local icon = toggle:CreateTexture(nil, "ARTWORK")
            icon:SetAllPoints()
            icon:SetAtlas(role)
            local box = toggle:CreateTexture(nil, "ARTWORK", nil, 2)
            box:SetPoint("CENTER", toggle, "BOTTOMLEFT", 3, 4)
            local check = toggle:CreateTexture(nil, "ARTWORK", nil, 3)
            check:SetPoint("CENTER", box, "CENTER")
            if skin then
                skin.Sample(toggle, box, check)
            else
                box:SetSize(19, 19)
                box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
                check:SetSize(19, 19)
                check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
            end
            check:SetShown(i == 1)
        end
    end
    return 40
end)
