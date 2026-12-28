-- Synodia: /synodia opens the settings.
local _, ns = ...
local L = ns.L

SLASH_ORGANONSYNODIA1 = "/synodia"

function ns.commands.help() ns:Print(L["Commands: /synodia opens the settings, /synodia filters shows what the filters are doing."]) end

SlashCmdList["ORGANONSYNODIA"] = function(input)
    local command, rest = string.match(input or "", "^(%S*)%s*(.-)%s*$")
    command = string.lower(command or "")
    if command == "" then ns.OpenSettings() return end
    (ns.commands[command] or ns.commands.help)(rest)
end
