-- Akos ("a remedy"): namespace and the game event bus. Runs on its own; it needs no other addon.
local ADDON_NAME, ns = ...

ns.name = ADDON_NAME

function ns:Print(...)
    print("|cff4fb3ffAkos|r:", ...)
end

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
