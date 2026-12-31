-- Synodia: Synthesis, the framework for skins that make what Synodia adds match another interface. Everything that looks like something other than
-- Blizzard lives in this folder; the rest of Synodia knows nothing about it. With Appearance on Automatic a skin
-- applies while its interface is there to match.
local _, ns = ...

local Synthesis = { list = {} }     -- in order of preference, filled by the files beside this one
ns.Synthesis = Synthesis

-- skin = { addon = the folder it matches, Ready = function() whether there is something to match,
--          Apply = function(), Sample = function(toggle, index) for the settings preview }
function Synthesis.Add(skin) Synthesis.list[#Synthesis.list + 1] = skin end

-- the skin for an interface that is loaded, whatever the player picked
function Synthesis.Available()
    for _, skin in ipairs(Synthesis.list) do
        if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(skin.addon) and skin.Ready() then return skin end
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
    if ns.db.appearance == "blizzard" then return end
    return Synthesis.Available()
end

-- Fixed at login: a change takes a /reload.
function Synthesis.Start()
    local skin = Synthesis.Active()
    if skin then skin.Apply() end
end
