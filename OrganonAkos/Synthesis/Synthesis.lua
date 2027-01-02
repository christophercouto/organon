-- Akos: Synthesis, the skins that make the squares match another interface. Everything that looks like something other
-- than Blizzard lives in this folder; the rest of Akos knows nothing about it. With Appearance on Automatic a skin
-- applies while its addon is loaded. Type borders, type marks and glows stay as they are: they say what to do.
local _, ns = ...

local Synthesis = { list = {} }     -- in order of preference, filled by the files beside this one
ns.Synthesis = Synthesis

local squares, icons = {}, {}       -- everything built so far, for a skin that is ready late
local skin                          -- the one that is on, once it can paint

-- skin = { addon = the folder it matches, Apply = function(ready), Paint = function(square) }
function Synthesis.Add(entry) Synthesis.list[#Synthesis.list + 1] = entry end

-- the skin for an interface that is loaded, whatever the player picked
function Synthesis.Available()
    for _, entry in ipairs(Synthesis.list) do
        if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(entry.addon) then return entry end
    end
end

-- the addons it can match, for the settings
function Synthesis.Names()
    local names = {}
    for i, entry in ipairs(Synthesis.list) do names[i] = entry.addon end
    return table.concat(names, ", ")
end

-- the skin that should be on: none when the player picked Blizzard
function Synthesis.Active()
    if ns.db.appearance == "blizzard" then return end
    return Synthesis.Available()
end

local function crop(icon) pcall(icon.SetTexCoord, icon, 0.08, 0.92, 0.08, 0.92) end

-- a square, and a debuff icon on one, handed over as they are made
function Synthesis.Square(square)
    squares[#squares + 1] = square
    if skin then skin.Paint(square) end
end

function Synthesis.Icon(icon)
    icons[#icons + 1] = icon
    if skin then crop(icon) end
end

-- Fixed at login: a change takes a /reload.
function Synthesis.Start()
    local entry = Synthesis.Active()
    if not entry then return end
    entry.Apply(function()
        skin = entry
        for _, square in ipairs(squares) do entry.Paint(square) end
        for _, icon in ipairs(icons) do crop(icon) end
    end)
end

-- a one pixel black border, drawn over the bar
function Synthesis.Edge(square)
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
        { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local line = square:CreateTexture(nil, "ARTWORK", nil, 1)
        line:SetColorTexture(0, 0, 0, 1)
        line:SetPoint(side[1])
        line:SetPoint(side[2])
        if side[1]:sub(1, 3) == side[2]:sub(1, 3) then line:SetHeight(1) else line:SetWidth(1) end
    end
end
