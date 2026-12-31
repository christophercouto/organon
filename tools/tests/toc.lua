-- Every file a .toc lists exists, and every addon file is listed (nothing loads by accident or sits unused).
for _, addon in ipairs({ "Organon", "OrganonSynodia", "OrganonEpibole", "OrganonAkos" }) do
    local toc = addon .. "/" .. addon .. ".toc"
    local listed, interface = {}, false
    for line in io.lines(toc) do
        if line:match("%.lua%s*$") then
            local path = line:gsub("\\", "/"):gsub("%s+$", "")
            assert(io.open(addon .. "/" .. path), "listed but missing: " .. path)
            assert(not listed[path], "listed twice: " .. path)
            listed[path] = true
        end
        if line:match("^## Interface:") then
            assert(line:match("16001"), "Interface must be 16001")
            interface = true
        end
    end
    assert(interface, toc .. " names its Interface")
    local files = assert(io.popen('cd ' .. addon .. ' && find . -name "*.lua" | sed "s|^./||"'))
    for path in files:lines() do
        assert(listed[path], "not in the .toc: " .. path)
    end
    files:close()
end
print("PASS: each .toc lists every file once and targets Interface 16001")
