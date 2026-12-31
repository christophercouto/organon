-- Another interface's looks live only in a module's Synthesis folder. Code elsewhere may name one only to work beside it
-- (listed here). Comments and locale files are not checked.
local ALLOWED = { ["Organon/Modules/Junk/Incinerator.lua"] = true }     -- switches off EllesmereUI's rival junk window
local p = io.popen('find Organon OrganonSynodia OrganonEpibole -name "*.lua" -not -path "*/Libs/*" -not -path "*/Synthesis/*" -not -path "*/Locales/*"')
for path in p:lines() do
    local number = 0
    for line in io.lines(path) do
        number = number + 1
        local code = line:gsub("%-%-.*$", "")
        for _, name in ipairs({ "FlareUI", "EllesmereUI" }) do
            -- English option text may say which window a feature switches off
            if code:find(name, 1, true) and not ALLOWED[path] and not code:find('L["', 1, true) then
                error(path .. ":" .. number .. " names " .. name .. " outside Synthesis")
            end
        end
    end
end
p:close()
print("PASS: other interfaces are named only in Synthesis")
