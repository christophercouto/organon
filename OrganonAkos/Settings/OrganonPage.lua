-- Akos: with Organon installed, the options are a page under an Akos header in Organon's settings window.
-- Without it they are a page in Blizzard's Options (Options.lua).
local _, ns = ...
local organon = ns.organon
if not organon then return end
local L = ns.L
local Options, Spells = ns.Options, ns.Spells

local WHITE, GREY, GOLD = { 1, 1, 1 }, { 0.55, 0.55, 0.55 }, { 1, 0.82, 0 }
local SIZE, ICON = 72, 30
-- how far an icon sits in from its corner, as on the squares themselves
local CORNER = { TOPLEFT = { 4, 16 }, BOTTOMLEFT = { 4, SIZE - ICON - 4 },
    TOPRIGHT = { SIZE - ICON - 4, 16 }, BOTTOMRIGHT = { SIZE - ICON - 4, SIZE - ICON - 4 } }

-- one square as it stands: its bar, a name, and an icon for each type a click removes
local function square(canvas, y)
    local x = math.floor((canvas.width - SIZE) / 2)
    canvas:Fill("back", x, y, SIZE, SIZE, 0.05, 0.05, 0.05, 0.95)
    local fill = canvas:Object("fill", "Texture", "BORDER")
    fill:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", x, -y)
    fill:SetSize(SIZE, SIZE)
    fill:SetTexture("Interface\\RaidFrame\\Raid-Bar-Hp-Fill")
    fill:SetVertexColor(0.5, 0.5, 0.5)
    canvas:Text("name", L["Party Member"], x + SIZE / 2, y + 3, "small", WHITE, "CENTER")
    local plan = ns.Block.Plan()
    local corners = Spells.Corners(plan.clicks)
    for _, dispelType in ipairs(Spells.TYPES) do
        if plan.types[dispelType] then
            local at = CORNER[corners[dispelType]]
            canvas:Atlas("border" .. dispelType, "ui-debuff-border-" .. dispelType:lower() .. "-noicon",
                x + at[1] - 3, y + at[2] - 3, ICON + 6, ICON + 6)
            canvas:Atlas("mark" .. dispelType, "RaidFrame-Icon-Debuff" .. dispelType,
                x + at[1] + 8, y + at[2] + 8, 14, 14, "OVERLAY")
        end
    end
    return y + SIZE
end

local function hidden(canvas, y)
    return organon.Preview.Hidden(canvas, "square", math.floor((canvas.width - SIZE) / 2), y, SIZE, SIZE)
end

local onPreview = organon.Preview.New(function(canvas)
    if ns.db.enabled then return square(canvas, 0) end
    return hidden(canvas, 0)
end)

local soloPreview = organon.Preview.New(function(canvas)
    canvas:Text("when", L["Outside a Group"], canvas.width / 2, 0, "small", GREY, "CENTER")
    if ns.db.solo then return square(canvas, 18) end
    return hidden(canvas, 18)
end)

-- the target's square: red, and the buff your click takes off
local function enemySquare(canvas, y)
    local x = math.floor((canvas.width - SIZE) / 2)
    canvas:Fill("back", x, y, SIZE, SIZE, 0.05, 0.05, 0.05, 0.95)
    local fill = canvas:Object("fill", "Texture", "BORDER")
    fill:SetPoint("TOPLEFT", canvas.frame, "TOPLEFT", x, -y)
    fill:SetSize(SIZE, SIZE)
    fill:SetTexture("Interface\\RaidFrame\\Raid-Bar-Hp-Fill")
    fill:SetVertexColor(0.5, 0.08, 0.08)
    canvas:Text("name", L["Your Target"], x + SIZE / 2, y + 3, "small", WHITE, "CENTER")
    local types = ns.Block.EnemyPlan().types
    if types.Magic or types.Enrage then
        canvas:Atlas("border", types.Magic and "ui-debuff-border-magic-noicon" or "ui-debuff-border-default-noicon",
            x + 11, y + 15, 50, 50)
        canvas:Atlas("mark", types.Magic and "RaidFrame-Icon-DebuffMagic" or "icons_16x16_enrage",
            x + 3, y + SIZE - 23, 20, 20, "OVERLAY")
    end
    return y + SIZE
end

local targetPreview = organon.Preview.New(function(canvas)
    if ns.db.target then return enemySquare(canvas, 0) end
    return hidden(canvas, 0)
end)

-- the two squares a click can belong to
local GROUP = {
    plan = function() return ns.Block.Plan() end, draw = square, chosen = "clicks",
    set = function(click, key) ns.Block.SetClick(click, key) end,
    desc = L["What this click on a square casts."],
    tip = L["Automatic follows your class: left for magic or curse, right for poison or disease, Shift for the lighter cast, middle for Anti-Venom. Potions and racials only work on your own square."],
}
local TARGET = {
    plan = function() return ns.Block.EnemyPlan() end, draw = enemySquare, chosen = "targetClicks",
    set = function(click, key) ns.Block.SetTargetClick(click, key) end,
    desc = L["What this click on the target square casts."],
    tip = L["Automatic: left casts your spell for it, Shift the lighter cast."],
}

-- what a click is set to now, in words
local function picked(plan, class, click, of)
    local key = (ns.db[of.chosen][class] or {})[click]
    if key == "none" then return L["Nothing"] end
    if not key then return Options.CastName(plan.casts, plan.auto[click]) .. " (" .. L["Automatic"] .. ")" end
    return plan.casts[key] and Options.CastName(plan.casts, key) or L["Not available now"]
end

local function clickPreview(click, of)
    return organon.Preview.New(function(canvas)
        local y = of.draw(canvas, 0) + 10
        local plan, class = of.plan()
        canvas:Text("click", Options.CLICK_NAMES[click], canvas.width / 2, y, "small", GOLD, "CENTER")
        canvas:Text("cast", picked(plan, class, click, of), canvas.width / 2, y + 17, "small", WHITE, "CENTER")
        return y + 34
    end)
end

-- the square as Blizzard draws it, or flat with a black border when a skin would be on
local appearancePreview = organon.Preview.New(function(canvas)
    local skin = ns.Synthesis.Active()
    canvas:Text("look", skin and skin.addon or L["Blizzard"], canvas.width / 2, 0, "small", GREY, "CENTER")
    local bottom = square(canvas, 18)
    if skin then
        local x = math.floor((canvas.width - SIZE) / 2)
        canvas.objects.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
        canvas:Outline("edge", x, 18, SIZE, SIZE, 0, 0, 0, 1)
    end
    return bottom
end)

-- a click's menu: what this character has now. The table is refilled in place, as the menu keeps hold of it.
local function fill(items, click, of)
    local plan, class = of.plan()
    for i = #items, 1, -1 do items[i] = nil end
    items[1] = { id = "auto", label = L["Automatic"] .. " (" .. Options.CastName(plan.casts, plan.auto[click]) .. ")" }
    items[2] = { id = "none", label = L["Nothing"] }
    for _, key in ipairs(plan.order) do items[#items + 1] = { id = key, label = Options.CastName(plan.casts, key) } end
    local chosen = (ns.db[of.chosen][class] or {})[click]
    if chosen and chosen ~= "none" and not plan.casts[chosen] then
        items[#items + 1] = { id = chosen, label = L["Not available now"] }
    end
end

local function clickRow(stack, click, of)
    local items = {}
    local function get()
        local _, class = UnitClass("player")
        return (ns.db[of.chosen][class] or {})[click] or "auto"
    end
    local function set(id)
        local key = id ~= "auto" and id or nil
        of.set(click, key)
    end
    fill(items, click, of)
    local drop = stack:Dropdown(Options.CLICK_NAMES[click], items, get, set, true, {
        desc = of.desc, tip = of.tip,
        default = L["Automatic"], defaultValue = "auto", preview = clickPreview(click, of),
    })
    -- spells learned and items picked up since the page was built
    local refresh = drop.Refresh
    if refresh then
        function drop:Refresh()
            fill(items, click, of)
            refresh(self)
        end
    end
end

local ABOUT = L["Remove debuffs from your group with a click on their square."]

organon.SettingsUI.AddPage(L["Debuff Removal"], function(content)
    local stack = organon.Widgets.Stack(content, { x = 8, y = -8 })
    stack:Section(L["Squares"])
    stack:Checkbox(L["Show Removal Squares"], function() return ns.db.enabled end, ns.Block.SetEnabled, true, {
        desc = L["One square for each group member, lit when you can remove their debuff."],
        tip = L["Move the squares in Edit Mode."],
        default = L["Off"], preview = onPreview,
    })
    stack:Checkbox(L["Show While Solo"], function() return ns.db.solo end, Options.SetSolo, true, {
        desc = L["Keeps your own square up outside a group."],
        default = L["Off"], preview = soloPreview,
    })
    stack:Section(L["Clicks"])
    for _, click in ipairs(Spells.CLICKS) do clickRow(stack, click, GROUP) end
    stack:Section(L["Target Square"])
    stack:Checkbox(L["Show Target Square"], function() return ns.db.target end, ns.Block.SetTarget, true, {
        desc = L["A square for your enemy target, lit when it has a buff you can remove."],
        tip = L["For priests, shamans, hunters, and warlocks with a Felhunter. Needs `Show Removal Squares`."],
        default = L["Off"], preview = targetPreview,
    })
    for _, click in ipairs(Spells.TARGET_CLICKS) do clickRow(stack, click, TARGET) end
    stack:Section(L["Synthesis"])
    local match = ns.Synthesis.Available() ~= nil
    stack:Dropdown(L["Square Appearance"], Options.APPEARANCE, function() return ns.db.appearance end,
        function(value) ns.db.appearance = value end, match, {
            desc = L["Automatic makes the squares match your interface addon. A change takes effect after a reload."],
            tip = not match and string.format(L["Greyed out because there is nothing to match. It can match: %s."],
                ns.Synthesis.Names()) or nil,
            default = L["Automatic"], defaultValue = "auto", reload = true, preview = appearancePreview,
        })
end, L["Akos"])
organon.SettingsUI.Describe(L["Akos"], ABOUT)
organon.SettingsUI.Describe(L["Debuff Removal"], ABOUT)

-- /akos switched something while the window is open
function Options.Changed() organon.SettingsWindow.Refresh() end
