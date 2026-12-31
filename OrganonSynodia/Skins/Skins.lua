-- Synodia: skins that make what Synodia adds match another interface. Everything that looks like something other than
-- Blizzard lives in this folder; the rest of Synodia knows nothing about it. With Appearance on Automatic a skin
-- applies while its interface is there to match.
local _, ns = ...

local Skins = { list = {} }     -- in order of preference, filled by the files beside this one
ns.Skins = Skins

-- skin = { addon = the folder it matches, Ready = function() whether there is something to match,
--          Apply = function(), Sample = function(toggle, index) for the settings preview }
function Skins.Add(skin) Skins.list[#Skins.list + 1] = skin end

-- the skin for an interface that is loaded, whatever the player picked
function Skins.Available()
    for _, skin in ipairs(Skins.list) do
        if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(skin.addon) and skin.Ready() then return skin end
    end
end

-- the skin that should be on: none when the player picked Blizzard
function Skins.Active()
    if ns.db.appearance == "blizzard" then return end
    return Skins.Available()
end

-- Fixed at login: a change takes a /reload.
function Skins.Start()
    local skin = Skins.Active()
    if skin then skin.Apply() end
end
