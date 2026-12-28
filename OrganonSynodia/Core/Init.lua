-- Synodia: namespace, the link to Organon and the game event bus.
-- Synodia runs on its own. With Organon installed (it loads first, see OptionalDeps) its settings page appears in
-- Organon's window; without it, in Blizzard's own Options.
local ADDON_NAME, ns = ...

ns.name = ADDON_NAME

local organon = _G.Organon
if type(organon) ~= "table" then organon = nil end

-- Organon, when it offers the pieces the settings page is built from; otherwise nil.
if organon and organon.SettingsUI and organon.SettingsWindow and organon.Widgets and organon.Preview then
    ns.organon = organon
end

function ns:Print(...)
    print("|cff4fb3ffSynodia|r:", ...)
end

-- Game events ----------------------------------------------------------------
-- A handler that errors is reported to the game's error handler and the others still run.
local frame = CreateFrame("Frame")
local handlers = {}

function ns:RegisterEvent(event, handler)
    handlers[event] = handlers[event] or {}
    table.insert(handlers[event], handler)
    frame:RegisterEvent(event)
end

frame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do
        local ok, err = pcall(list[i], event, ...)
        if not ok then geterrorhandler()(err) end
    end
end)

-- Slash commands: features add theirs here, ns.commands.name = function(rest) end (Core/Slash.lua runs them).
ns.commands = {}
