-- Akos: the block of squares. One secure button per group unit, each with Blizzard's aura container inside: the
-- game itself decides what lights up, so nothing here reads a debuff, in combat or out of it. What a click casts and
-- where a square sits are set out of combat.
local _, ns = ...
local L = ns.L
local Spells = ns.Spells

local Block = {}
ns.Block = Block

local SIZE, GAP, ICON, PER_ROW = 72, 4, 30, 5
local DEFAULT = { point = "CENTER", x = -420, y = 0 }
local TARGET_DEFAULT = { point = "CENTER", x = -172, y = 0 }
local TARGET_ICON = 44
-- the art for each thing an enemy's buff can be, and the names the game may give it
local BUFFS = {
    Magic = { border = "ui-debuff-border-magic-noicon", mark = "RaidFrame-Icon-DebuffMagic", names = { Magic = true } },
    Enrage = { border = "ui-debuff-border-default-noicon", mark = "icons_16x16_enrage", names = { [""] = true, Enrage = true } },
}
-- how far an icon sits in from its corner
local INSET = { TOPLEFT = { 4, -16 }, BOTTOMLEFT = { 4, 4 }, TOPRIGHT = { -4, -16 }, BOTTOMRIGHT = { -4, 4 } }

local anchor, targetAnchor, target, layoutName
local squares = {}
local pending, editing = false, false

-- The character, as Spells.Plan reads it -----------------------------------------------------
local function spellbook()
    local byName = {}
    local Book, Bank = C_SpellBook, Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    if not (Book and Bank) then return byName end
    for line = 1, Book.GetNumSpellBookSkillLines() do
        local info = Book.GetSpellBookSkillLineInfo(line)
        if info and not info.offSpecID then
            for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local entry = Book.GetSpellBookItemInfo(slot, Bank)
                if entry and entry.itemType == Enum.SpellBookItemType.Spell and not entry.isOffSpec then
                    byName[entry.name] = byName[entry.name] or {}
                    table.insert(byName[entry.name], { id = entry.spellID or entry.actionID })
                end
            end
        end
    end
    return byName
end

local function world()
    local book = spellbook()
    local _, class = UnitClass("player")
    return {
        class = class,
        ranks = function(name) return book[name] or {} end,
        name = function(id) return C_Spell.GetSpellName(id) end,
        petKnows = function(id) return IsSpellKnown and IsSpellKnown(id, true) or false end,
        count = function(id) return C_Item.GetItemCount(id) or 0 end,
    }
end

-- One square ----------------------------------------------------------------------------------
local function decorate(button, borderAtlas, markAtlas, size, markSize, markX, markY)
    button:SetSize(size, size)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    button:SetIcon(icon)
    ns.Synthesis.Icon(icon)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetPoint("TOPLEFT", -3, 3)
    border:SetPoint("BOTTOMRIGHT", 3, -3)
    border:SetAtlas(borderAtlas)
    local mark = button:CreateTexture(nil, "OVERLAY", nil, 1)
    mark:SetSize(markSize, markSize)
    mark:SetPoint(markX and "BOTTOMLEFT" or "TOPLEFT", markX or -3, markY or 3)
    mark:SetAtlas(markAtlas)
    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints()
    cooldown:SetReverse(true)
    button:SetDurationCooldown(cooldown)
    local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    count:SetPoint("BOTTOMRIGHT", 2, -2)
    button:SetApplicationCount(count, {})
    button:SetMouseClickEnabled(false)      -- clicks and the pointer go to the square underneath
    button:SetMouseMotionEnabled(false)
end

local function debuff(button, dispelType)
    decorate(button, "ui-debuff-border-" .. dispelType:lower() .. "-noicon", "RaidFrame-Icon-Debuff" .. dispelType, ICON, 12)
end

-- a boss debuff edges the whole frame
local function glow(button, square)
    button:SetAllPoints(square)
    local edge = button:CreateTexture(nil, "OVERLAY")
    edge:SetAllPoints()
    edge:SetAtlas("RaidFrame-DispelHighlight")
    button:SetMouseClickEnabled(false)
    button:SetMouseMotionEnabled(false)
end

-- crowd control takes its type's icon: a second icon over the first, above its cooldown, with a gold glow of its own
local function crowd(button, dispelType, level)
    debuff(button, dispelType)
    button:SetFrameLevel(level)
    local gold = button:CreateTexture(nil, "OVERLAY", nil, 2)
    gold:SetPoint("TOPLEFT", -6, 6)
    gold:SetPoint("BOTTOMRIGHT", 6, -6)
    gold:SetAtlas("bags-glow-artifact")
    gold:SetBlendMode("ADD")
end

local function addAuras(square)
    local container = CreateFrame("AuraContainer", nil, square, "CustomAuraContainerTemplate")
    container:SetAllPoints(square)
    container:SetUnit(square.unit)
    square.container = container
    square.buttons, square.crowd, square.corners = {}, {}, {}
    for _, dispelType in ipairs(Spells.TYPES) do
        local only = { [dispelType] = true }
        square.buttons[dispelType] = container:AddAuraSlot(dispelType, "HARMFUL", {
            candidateFilters = { includeDispelTypes = only },
            initializeFrame = function(b) debuff(b, dispelType) end,
        })
        square.crowd[dispelType] = container:AddAuraSlot("crowd" .. dispelType, "HARMFUL|CROWD_CONTROL", {
            candidateFilters = { includeDispelTypes = only },
            initializeFrame = function(b) crowd(b, dispelType, square:GetFrameLevel() + 10) end,
        })
    end
    container:AddAuraSlot("boss", "HARMFUL", {
        candidateFilters = { includeDispelTypes = {}, isBossAura = true },
        initializeFrame = function(b) glow(b, square) end,
    })
end

local function addBuffs(square)
    local container = CreateFrame("AuraContainer", nil, square, "CustomAuraContainerTemplate")
    container:SetAllPoints(square)
    container:SetUnit(square.unit)
    square.container = container
    for _, kind in ipairs({ "Magic", "Enrage" }) do
        local art = BUFFS[kind]
        container:AddAuraSlot(kind, "HELPFUL", {
            candidateFilters = { includeDispelTypes = art.names },
            initializeFrame = function(b)
                decorate(b, art.border, art.mark, TARGET_ICON, 20, -11, -7)
                b:SetPoint("CENTER", square, "CENTER", 0, -4)
            end,
        })
    end
end

local function newSquare(unit, visibility, parent, auras)
    local square = CreateFrame("Button", "OrganonAkos_" .. unit, parent or anchor, "SecureActionButtonTemplate")
    square.unit, square.visibility = unit, visibility
    square:SetSize(SIZE, SIZE)
    square:SetAttribute("unit", unit)
    square:SetAttribute("useOnKeyDown", false)
    square:RegisterForClicks("AnyUp")
    square.back = square:CreateTexture(nil, "BACKGROUND")
    square.back:SetAllPoints()
    square.back:SetTexture("Interface\\RaidFrame\\Raid-Bar-Hp-Bg")
    square.fill = square:CreateTexture(nil, "BORDER")
    square.fill:SetAllPoints()
    square.fill:SetTexture("Interface\\RaidFrame\\Raid-Bar-Hp-Fill")
    square.name = square:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    square.name:SetPoint("TOPLEFT", 2, -3)
    square.name:SetPoint("TOPRIGHT", -2, -3)
    square.name:SetWordWrap(false)
    ns.Synthesis.Square(square)
    ;(auras or addAuras)(square)
    return square
end

-- the target's square is the enemy's red, whatever they are
local function paintTarget()
    if not UnitExists("target") then return end
    target.name:SetText(UnitName("target"))
    target.fill:SetVertexColor(0.5, 0.08, 0.08)
end

local function paintName(square)
    local unit = square.unit
    if not UnitExists(unit) then return end
    square.name:SetText(UnitName(unit))
    local _, class = UnitClass(unit)
    local ok, color = pcall(function() return RAID_CLASS_COLORS[class] end)
    if ok and color then square.fill:SetVertexColor(color.r * 0.5, color.g * 0.5, color.b * 0.5) end
end

-- the game can refuse this while auras are secret; the icon then keeps its place until the next change
local function arrange(square, corners)
    for dispelType, button in pairs(square.buttons) do
        local corner = corners[dispelType]
        if square.corners[dispelType] ~= corner then
            local ok = pcall(function()
                for _, icon in ipairs({ button, square.crowd[dispelType] }) do
                    icon:ClearAllPoints()
                    icon:SetPoint(corner, square, corner, INSET[corner][1], INSET[corner][2])
                end
            end)
            if ok then square.corners[dispelType] = corner end
        end
    end
end

-- what this character's clicks are now, with the player's choices
function Block.Plan()
    local character = world()
    return Spells.Plan(character, ns.db.clicks[character.class]), character.class
end

-- key: a cast of the plan, "none", or nil for automatic
function Block.SetClick(click, key)
    local _, class = UnitClass("player")
    ns.db.clicks[class] = ns.db.clicks[class] or {}
    ns.db.clicks[class][click] = key
    Block.Apply()
end

function Block.EnemyPlan()
    local character = world()
    return Spells.Enemy(character, ns.db.targetClicks[character.class]), character.class
end

function Block.SetTargetClick(click, key)
    local _, class = UnitClass("player")
    ns.db.targetClicks[class] = ns.db.targetClicks[class] or {}
    ns.db.targetClicks[class][click] = key
    Block.Apply()
end

-- the squares of a party and of a raid are separate, so changing between them in a fight needs nothing from us
local function build()
    anchor = CreateFrame("Frame", "OrganonAkosBlock", UIParent)
    anchor:SetSize(PER_ROW * (SIZE + GAP) - GAP, SIZE)
    anchor.editModeName = L["Akos"]
    squares[1] = newSquare("player", "solo")
    for i = 1, 4 do squares[#squares + 1] = newSquare("party" .. i, "[group:raid] hide; [@party" .. i .. ",exists] show; hide") end
    for i = 1, 40 do squares[#squares + 1] = newSquare("raid" .. i, "[group:raid,@raid" .. i .. ",exists] show; hide") end
    for i, square in ipairs(squares) do
        local place = square.unit:match("^raid(%d+)$")
        place = place and (tonumber(place) - 1) or (i - 1)
        square:SetPoint("TOPLEFT", anchor, "TOPLEFT",
            (place % PER_ROW) * (SIZE + GAP), -math.floor(place / PER_ROW) * (SIZE + GAP))
    end
    targetAnchor = CreateFrame("Frame", "OrganonAkosTarget", UIParent)
    targetAnchor:SetSize(SIZE, SIZE)
    targetAnchor.editModeName = L["Akos: Target Square"]
    target = newSquare("target", nil, targetAnchor, addBuffs)
    target:SetPoint("TOPLEFT", targetAnchor, "TOPLEFT", 0, 0)
    target:Hide()
    Block.target = target
end

local function applyPosition()
    for _, at in ipairs({ { anchor, ns.db.layouts, DEFAULT }, { targetAnchor, ns.db.targetLayouts, TARGET_DEFAULT } }) do
        local pos = (layoutName and at[2][layoutName]) or at[3]
        at[1]:ClearAllPoints()
        at[1]:SetPoint(pos.point, UIParent, pos.point, pos.x, pos.y)
    end
end

-- Applying ------------------------------------------------------------------------------------
-- everything Apply would set, as one line, so that a loot or a spell change that alters nothing costs nothing
local function signature(plan, on, enemy, onTarget)
    local parts = { tostring(on), tostring(ns.db.solo), tostring(onTarget), tostring(enemy.types.Magic), tostring(enemy.types.Enrage) }
    for _, set in ipairs({ Spells.Attributes(plan.clicks), Spells.Attributes(plan.own), Spells.Attributes(enemy.clicks) }) do
        local names = {}
        for name in pairs(set) do names[#names + 1] = name end
        table.sort(names)
        for _, name in ipairs(names) do parts[#parts + 1] = name .. "=" .. tostring(set[name]) end
    end
    for _, dispelType in ipairs(Spells.TYPES) do
        parts[#parts + 1] = tostring(plan.types[dispelType]) .. tostring(plan.ownTypes[dispelType])
    end
    return table.concat(parts, ";")
end

local listen    -- the events and the ticker the squares need, set up once there are squares

local function lights(plan)
    for _ in pairs(plan.ownTypes) do return true end
    return false
end

function Block.Apply()
    if not (anchor or ns.db.enabled) then return end
    if InCombatLockdown() then pending = true return end
    pending = false
    if not anchor then build(); applyPosition() end
    local plan = Block.Plan()
    Block.plan = plan
    local on = ns.db.enabled and lights(plan)
    local enemy = Block.EnemyPlan()
    local onTarget = ns.db.enabled and ns.db.target and next(enemy.types) ~= nil
    Block.enemy = enemy
    local now = signature(plan, on, enemy, onTarget)
    if now == Block.applied then
        -- an icon the game would not let move last time gets another try
        for _, square in ipairs(squares) do
            arrange(square, Spells.Corners(square.unit == "player" and plan.own or plan.clicks))
        end
        return
    end
    for _, square in ipairs(squares) do
        local own = square.unit == "player"
        local types = own and plan.ownTypes or plan.types
        for name, value in pairs(Spells.Attributes(own and plan.own or plan.clicks)) do
            square:SetAttribute(name, value or nil)
        end
        for _, dispelType in ipairs(Spells.TYPES) do
            square.container:SetAuraSlotEnabled(dispelType, types[dispelType] == true)
            square.container:SetAuraSlotEnabled("crowd" .. dispelType, types[dispelType] == true)
        end
        local loud = {}
        for t in pairs(types) do loud[t] = true end
        square.container:SetAuraSlotCandidateFilters("boss", { includeDispelTypes = loud, isBossAura = true })
        UnregisterStateDriver(square, "visibility")
        local visibility = square.visibility
        if visibility == "solo" then
            visibility = ns.db.solo and "[group:raid] hide; show" or "[group:raid] hide; [group] show; hide"
        end
        if on and next(types) then
            RegisterStateDriver(square, "visibility", visibility)
        else
            square:Hide()
        end
        arrange(square, Spells.Corners(own and plan.own or plan.clicks))
        paintName(square)
    end
    for name, value in pairs(Spells.Attributes(enemy.clicks)) do target:SetAttribute(name, value or nil) end
    for kind in pairs(BUFFS) do target.container:SetAuraSlotEnabled(kind, enemy.types[kind] == true) end
    UnregisterStateDriver(target, "visibility")
    if onTarget then
        RegisterStateDriver(target, "visibility", "[@target,harm,nodead] show; hide")
        paintTarget()
    else
        target:Hide()
    end
    Block.applied = now
    listen()
end

-- in range or faded. The answer is secret in a fight, so the game is handed it as it is.
local function range()
    if not ns.db.enabled then return end
    for _, square in ipairs(squares) do
        if square.unit ~= "player" and square:IsShown() then
            local inRange = UnitInRange(square.unit)
            if square.SetAlphaFromBoolean then square:SetAlphaFromBoolean(inRange, 1, 0.4) end
        end
    end
end

-- Edit Mode -----------------------------------------------------------------------------------
local function preview(show)
    editing = show
    if not anchor then return end
    if not anchor.preview then
        anchor.preview = anchor:CreateTexture(nil, "BACKGROUND")
        anchor.preview:SetAllPoints()
        anchor.preview:SetTexture("Interface\\RaidFrame\\Raid-Bar-Hp-Bg")
    end
    anchor.preview:SetShown(show)
    if not targetAnchor.preview then
        targetAnchor.preview = targetAnchor:CreateTexture(nil, "BACKGROUND")
        targetAnchor.preview:SetAllPoints()
        targetAnchor.preview:SetTexture("Interface\\RaidFrame\\Raid-Bar-Hp-Bg")
    end
    targetAnchor.preview:SetShown(show and ns.db.target == true)
end

local function place()
    local lib = ns.LibEditMode
    if not (lib and lib.AddFrame) then return end
    lib:AddFrame(anchor, function(_, layout, point, x, y)
        ns.db.layouts[layout] = { point = point, x = x, y = y }
    end, DEFAULT, L["Akos"])
    lib:AddFrame(targetAnchor, function(_, layout, point, x, y)
        ns.db.targetLayouts[layout] = { point = point, x = x, y = y }
    end, TARGET_DEFAULT, L["Akos: Target Square"])
    lib:RegisterCallback("layout", function(name)
        layoutName = name
        if not InCombatLockdown() then applyPosition() end
    end)
    lib:RegisterCallback("enter", function() preview(true) end)
    lib:RegisterCallback("exit", function() preview(false) end)
end

function Block.SetTarget(on)
    ns.db.target = on and true or false
    Block.Apply()
    if anchor then preview(editing) end
end

function Block.SetEnabled(on)
    ns.db.enabled = on and true or false
    local first = not anchor
    Block.Apply()
    if first and anchor then place(); preview(editing) end
end

local listening, queued = false, false
local function later()
    if queued or not ns.db.enabled then return end
    queued = true
    C_Timer.After(0.3, function() queued = false; Block.Apply() end)
end

local function paintNames()
    for _, square in ipairs(squares) do paintName(square) end
end

-- nothing here runs for a player who has never turned the squares on
function listen()
    if listening then return end
    listening = true
    -- the game is told to read the new target's buffs, as Blizzard's own target frame tells it
    ns:RegisterEvent("PLAYER_TARGET_CHANGED", function()
        if not (ns.db.enabled and ns.db.target) then return end
        pcall(paintTarget)
        pcall(function() target.container:UpdateAllAuras() end)
    end)
    ns:RegisterEvent("SPELLS_CHANGED", later)
    ns:RegisterEvent("BAG_UPDATE_DELAYED", later)
    ns:RegisterEvent("UNIT_PET", later)
    ns:RegisterEvent("GROUP_ROSTER_UPDATE", function() if ns.db.enabled then paintNames() end end)
    ns:RegisterEvent("UNIT_NAME_UPDATE", function(_, unit)       -- the game sends this for nameplates too
        if not ns.db.enabled then return end
        for _, square in ipairs(squares) do
            if square.unit == unit then paintName(square) end
        end
    end)
    if C_Timer.NewTicker then C_Timer.NewTicker(0.25, range) end
end

function Block.Start()
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", function() if pending then Block.Apply() end end)
    Block.SetEnabled(ns.db.enabled)
end

Block.squares = squares
