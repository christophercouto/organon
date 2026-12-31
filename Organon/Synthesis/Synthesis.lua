-- Organon: Synthesis, the framework for skins that make Organon's own frames match another interface. Everything that looks like something other
-- than Blizzard lives in this folder; the rest of Organon knows nothing about it. With Appearance on Automatic a
-- skin applies while its addon is loaded.
local _, ns = ...

local Synthesis = { list = {} }     -- in order of preference, filled by the files beside this one
ns.Synthesis = Synthesis

local function loaded(addon)
    return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(addon) and true or false
end

-- skin = { addon = the folder it matches, Apply = function(), Sample = function(slot, size) for the settings preview }
function Synthesis.Add(skin) Synthesis.list[#Synthesis.list + 1] = skin end

-- the skin for an interface that is loaded, whatever the player picked
function Synthesis.Available()
    for _, skin in ipairs(Synthesis.list) do
        if loaded(skin.addon) then return skin end
    end
end

-- the addons it can match, for the settings
function Synthesis.Names()
    local names = {}
    for i, skin in ipairs(Synthesis.list) do names[i] = skin.addon end
    return table.concat(names, ", ")
end

-- the skin that should be on: none when the player picked Blizzard
function Synthesis.Active()
    if ns.db.junk.appearance == "blizzard" then return end
    return Synthesis.Available()
end

-- Fixed at login: changing the choice takes a /reload, so frames never end up half one look and half another.
function Synthesis.Start()
    local skin = Synthesis.Active()
    if skin then skin.Apply() end
end

-- Calls dress(window) now and after every refresh of the Make Room Overlay, which is when it makes its slots.
function Synthesis.OnOverlay(dress)
    local window = ns.JunkWindow
    hooksecurefunc(window, "Refresh", function() dress(window) end)
    dress(window)
end
