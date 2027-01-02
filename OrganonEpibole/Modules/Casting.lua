-- Epibole ("a casting upon"), mouseover casting: keys and mouse buttons that cast on the unit under the pointer, without changing the target.
--   Keys: while the pointer is on a unit frame, the bound keys click a hidden secure button that casts on
--   "mouseover". They act on press or release as the game's own setting for action bars says.
--   Mouse buttons: secure attributes on the unit frame itself, which its click handler already reads.
--   Nameplates and characters in the world are no frames to click: there the game itself says what is under the pointer
--   ("mouseover"), and keys and mouse buttons alike are bound to the hidden button while it is a unit they can act on.
-- Blizzard's Click Cast Bindings keep their place: a click bound there is handled before ours.
-- Everything here can only change out of combat; a change made in combat waits for its end.
local _, ns = ...
local Bindings = ns.Bindings

local Casting = {}
ns.Casting = Casting

local BUTTON_NAME = "OrganonEpiboleButton"
local MODIFIERS = { "ALT-", "CTRL-", "SHIFT-" }

local header, keyButton, menuButton     -- made the first time the feature is on
local NONE = {}         -- stands for "the frame had nothing there"
local frames = {}       -- unit frame -> the attributes we set on it, { [name] = what the frame had there before }
local waiting = {}      -- unit frames met in combat
local pending = false   -- something changed in combat
local searchLater = false
local painted = {}      -- what the unit frames were last given

function Casting.IsEnabled() return ns.db.enabled == true end

-- "ALT-SHIFT-BUTTON4" -> "alt-shift-", "4"; nil for a key
function Casting.SplitButton(key)
    local prefix = ""
    for _, modifier in ipairs(MODIFIERS) do
        if key:sub(1, #modifier) == modifier then
            prefix, key = prefix .. modifier:lower(), key:sub(#modifier + 1)
        end
    end
    local number = key:match("^BUTTON(%d+)$")
    if number then return prefix, number end
end

-- the secure attributes of an action, by their plain names
local function attributes(action, isMouse)
    local kind, value = action.kind, action.value
    if kind == "spell" then return { type = "spell", spell = value } end
    if kind == "macro" then return { type = "macro", macro = value } end
    if kind == "trinket" then return { type = "macro", macrotext = "/use [@mouseover] " .. value } end
    -- a unit frame drops "target" and "menu" on a button Blizzard hasn't given them, so there they go another way
    if kind == "target" then
        if isMouse then return { type = "macro", macrotext = "/target [@mouseover]" } end
        return { type = "target" }
    end
    if isMouse then return { type = "click", clickbutton = menuButton } end
    return { type = "togglemenu" }
end

-- what a unit frame gets for the mouse buttons in the plan
function Casting.FrameAttributes(plan)
    local set = {}
    for key, action in pairs(plan) do
        local prefix, number = Casting.SplitButton(key)
        local own = (key == "BUTTON1" and action.kind == "target") or (key == "BUTTON2" and action.kind == "menu")
        if number and not own then
            for name, value in pairs(attributes(action, true)) do set[prefix .. name .. number] = value end
        end
    end
    -- the frame's own target and menu clicks, once the player has moved them elsewhere
    for number = 1, 2 do
        if not plan["BUTTON" .. number] then set["type" .. number] = "" end
    end
    return set
end

-- Unit frames ------------------------------------------------------------------------------------
local ENTER = [[
    owner:ClearBindings()
    owner:RunAttribute("bind")
    hovered = self
]]
local LEAVE = [[
    if hovered == self then
        hovered = nil
        owner:ClearBindings()
        owner:SetAttribute("state-world", 0)    -- the driver says anew what is under the pointer now
    end
]]
-- the unit under the pointer: 2 one the player can attack, 1 any other, 0 none. On a unit frame its own keys stay.
local WORLD = "[@mouseover,harm] 2; [@mouseover,exists] 1; 0"
local WORLD_CHANGED = [[
    if hovered then return end
    self:ClearBindings()
    if newstate == 1 or newstate == 2 then self:RunAttribute("bind-" .. newstate) end
]]

-- an attribute let go gets back what was there: other addons keep clicks of their own on these frames
local function paint(frame, set)
    local before = frames[frame]
    for name, value in pairs(before) do
        if set[name] == nil then
            frame:SetAttribute(name, value ~= NONE and value or nil)
            before[name] = nil
        end
    end
    for name, value in pairs(set) do
        if before[name] == nil then
            local had = frame:GetAttribute(name)
            before[name] = had == nil and NONE or had
        end
        frame:SetAttribute(name, value)
    end
end

-- wraps are kept while the feature is off: with nothing bound they do nothing
local function adopt(frame)
    if type(frame) ~= "table" or frames[frame] or not frame.IsProtected then return false end
    if frame.IsForbidden and frame:IsForbidden() then return false end
    if not (frame:IsProtected() and frame.RegisterForClicks) then return false end     -- nameplates are not
    if InCombatLockdown() then
        waiting[frame], pending = true, true
        return false
    end
    frames[frame] = {}
    SecureHandlerWrapScript(frame, "OnEnter", header, ENTER)
    SecureHandlerWrapScript(frame, "OnLeave", header, LEAVE)
    SecureHandlerWrapScript(frame, "OnHide", header, LEAVE)      -- a frame hidden under the pointer sends no usable OnLeave
    return true
end

-- adopt a frame that turned up while the feature runs
local function meet(frame)
    if header and Casting.IsEnabled() and adopt(frame) then
        paint(frame, painted)
    end
end

-- Any addon's unit frame, by what makes it one: a protected button that targets its unit on left click. So no addon needs
-- to be known by name, and one that adds its frames to the shared list below is found twice at most.
local function isUnitFrame(frame)
    if (frame.IsForbidden and frame:IsForbidden()) or not frame:IsObjectType("Button") or not frame:IsProtected() then return false end
    if frame:GetAttribute("*type1") ~= "target" and frame:GetAttribute("type1") ~= "target" then return false end
    local unit = frame:GetAttribute("unit")
    return not (type(unit) == "string" and unit:find("^nameplate"))
end

local function searchFrames()
    if not EnumerateFrames then return end
    local frame = EnumerateFrames()
    while frame do
        if not frames[frame] and isUnitFrame(frame) then adopt(frame) end
        frame = EnumerateFrames(frame)
    end
end

local SINGLE = { "PlayerFrame", "PetFrame", "TargetFrame", "TargetFrameToT", "FocusFrame", "FocusFrameToT" }
local function findFrames()
    for _, name in ipairs(SINGLE) do adopt(_G[name]) end
    for i = 1, 5 do
        adopt(_G["Boss" .. i .. "TargetFrame"])
        adopt(_G["CompactPartyFrameMember" .. i])
        adopt(_G["CompactPartyFramePet" .. i])
        local member = PartyFrame and PartyFrame["MemberFrame" .. i]
        if member then
            adopt(member)
            adopt(member.PetFrame)
        end
    end
    for group = 1, 8 do
        for i = 1, 5 do adopt(_G["CompactRaidGroup" .. group .. "Member" .. i]) end
    end
    for i = 1, 80 do adopt(_G["CompactRaidFrame" .. i]) end
    -- the list other unit frame addons put their frames in, for click casting addons to read
    for frame, on in pairs(ClickCastFrames or {}) do
        if on then adopt(frame) end
    end
end

local function watchFrames()
    if CompactUnitFrame_SetUnit then hooksecurefunc("CompactUnitFrame_SetUnit", meet) end
    ClickCastFrames = ClickCastFrames or {}
    -- another click casting addon may be listening to the list already; then only the frames in it by now are ours
    if not getmetatable(ClickCastFrames) then
        setmetatable(ClickCastFrames, { __newindex = function(list, frame, on)
            rawset(list, frame, on)
            if on then meet(frame) end
        end })
    end
end

-- Applying -------------------------------------------------------------------------------------------
local function build()
    header = CreateFrame("Frame", "OrganonEpiboleHeader", UIParent, "SecureHandlerStateTemplate")
    header:SetAttribute("bind", "return")
    header:SetAttribute("_onstate-world", WORLD_CHANGED)
    keyButton = CreateFrame("Button", BUTTON_NAME, UIParent, "SecureActionButtonTemplate")
    keyButton:RegisterForClicks("AnyDown", "AnyUp")     -- the template acts on the one the game's setting asks for
    keyButton:SetAttribute("unit", "mouseover")
    menuButton = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    menuButton:RegisterForClicks("AnyUp")
    menuButton:SetAttribute("useOnKeyDown", false)
    menuButton:SetAttribute("unit", "mouseover")
    menuButton:SetAttribute("type", "togglemenu")
    watchFrames()
end

local keyAttributes = {}
-- the sides an action is of use to in the world. A spell for friends leaves its key alone over an enemy, where that key may
-- be wanted for the target, and the other way around. Nobody can tell for a macro.
local function sides(action)
    if action.kind ~= "spell" or not (C_Spell.IsSpellHelpful and C_Spell.IsSpellHarmful) then return true, true end
    local helps, harms = C_Spell.IsSpellHelpful(action.value), C_Spell.IsSpellHarmful(action.value)
    if helps == harms then return true, true end
    return helps, harms
end

-- the hidden button's attributes, and the code that points the keys at it: on a unit frame, and in the world over a friend
-- and over an enemy. The plain left and right button stay the game's in the world: they turn the camera and select.
function Casting.KeySetup(plan)
    local keys, set = {}, {}
    local frame, friend, enemy = {}, {}, {}
    for key in pairs(plan) do
        if key ~= "BUTTON1" and key ~= "BUTTON2" then keys[#keys + 1] = key end
    end
    table.sort(keys)
    for i, key in ipairs(keys) do
        for name, value in pairs(attributes(plan[key], false)) do set["*" .. name .. "-hc" .. i] = value end
        local line = string.format("self:SetBindingClick(true, %q, %q, %q)", key, BUTTON_NAME, "hc" .. i)
        local helps, harms = sides(plan[key])
        if not Casting.SplitButton(key) then frame[#frame + 1] = line end
        if helps then friend[#friend + 1] = line end
        if harms then enemy[#enemy + 1] = line end
    end
    local function code(lines) return #lines > 0 and table.concat(lines, "\n") or "return" end
    return set, code(frame), code(friend), code(enemy)
end

-- The game looks at drivers five times a second. Told that the pointer met another unit, it looks at once, so that a key
-- pressed right away is not too early.
local listens = false
local function watchWorld(on)
    UnregisterStateDriver(header, "world")
    header:SetAttribute("state-world", 0)
    if on then RegisterStateDriver(header, "world", WORLD) end
    local manager = SecureStateDriverManager
    if not manager then return end
    if on and not manager:IsEventRegistered("UPDATE_MOUSEOVER_UNIT") then
        manager:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
        listens = true
    elseif not on and listens then
        manager:UnregisterEvent("UPDATE_MOUSEOVER_UNIT")
        listens = false
    end
end

-- search: also look through every frame of the interface, which is worth it only when new ones may be there
function Casting.Apply(search)
    if not (header or Casting.IsEnabled()) then return end
    if InCombatLockdown() then
        pending, searchLater = true, searchLater or search
        return
    end
    search = search or searchLater or not header
    pending, searchLater = false, false
    if not header then build() end
    local plan = Casting.IsEnabled() and Bindings.Plan() or nil
    if plan then
        for frame in pairs(waiting) do adopt(frame) end
        waiting = {}
        findFrames()
        if search then searchFrames() end
    end
    local set, code, friend, enemy = Casting.KeySetup(plan or {})
    for name in pairs(keyAttributes) do
        if set[name] == nil then keyButton:SetAttribute(name, nil) end
    end
    for name, value in pairs(set) do keyButton:SetAttribute(name, value) end
    keyAttributes = set
    header:SetAttribute("bind", code)
    header:SetAttribute("bind-1", friend)
    header:SetAttribute("bind-2", enemy)
    ClearOverrideBindings(header)       -- the pointer may be on a frame now; the next one it enters has the new keys
    watchWorld(plan ~= nil)
    painted = plan and Casting.FrameAttributes(plan) or {}
    for frame in pairs(frames) do paint(frame, painted) end
end

function Casting.IsWaiting() return pending end

function Casting.Start()
    Casting.Apply(true)
    local queued, search = false, false
    local function later(delay, lookForFrames)
        if not Casting.IsEnabled() then return end
        search = search or lookForFrames
        if queued then return end
        queued = true
        C_Timer.After(delay, function()
            local looking = search
            queued, search = false, false
            Casting.Apply(looking)
            ns.Page.Refresh()
        end)
    end
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", function() if pending then Casting.Apply() end end)
    ns:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED", function() later(0.2) end)
    ns:RegisterEvent("UPDATE_MACROS", function() later(0.2) end)
    ns:RegisterEvent("SPELLS_CHANGED", function() later(0.2) end)
    -- other addons make their frames as they start, and some more as a group grows
    ns:RegisterEvent("PLAYER_ENTERING_WORLD", function() later(2, true) end)
    local most = {}         -- the largest party and raid seen: new frames come with growth, not with every change
    ns:RegisterEvent("GROUP_ROSTER_UPDATE", function()
        local kind = IsInRaid and IsInRaid() and "raid" or "party"
        local size = GetNumGroupMembers and GetNumGroupMembers()
        local grew = not size or size > (most[kind] or 0)
        if size and grew then most[kind] = size end
        later(1, grew)
    end)
end
