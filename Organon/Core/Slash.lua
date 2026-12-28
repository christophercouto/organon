-- Organon: /organon
local _, ns = ...
local L = ns.L

SLASH_ORGANON1 = "/organon"

local commands = {}
ns.commands = commands   -- features add subcommands here: ns.commands.name = function(rest) end

function commands.config() ns.SettingsWindow.Toggle() end
function commands.about() ns.About.Show() end
commands.settings = commands.config   -- the same window, by the name people type
function commands.version() ns:Print(L["Version"], ns.version) end
function commands.junk(rest)
    if string.lower(rest or "") == "reset" then
        ns.JunkWindow.ResetPosition()
        ns:Print(L["Make Room Overlay position reset."])
    else
        ns:Print(L["Commands: /organon junk reset"])
    end
end
function commands.help() ns:Print(L["Commands: /organon [config | about | version | junk]"]) end

SlashCmdList["ORGANON"] = function(input)
    local command, rest = string.match(input or "", "^(%S*)%s*(.-)%s*$")
    command = string.lower(command or "")
    if command == "" then command = "config" end
    local handler = commands[command]
    if handler then
        handler(rest)
    else
        ns:Print(L["Unknown command. Try /organon help."])
    end
end
