-- Synthesis: flavours that dress Organon to match another interface. A flavour applies only while its
-- interface is loaded; otherwise Organon keeps Blizzard's look. Organon itself knows nothing about them.
local ADDON_NAME, ns = ...

ns.name = ADDON_NAME
ns.organon = _G.Organon

-- id "blizzard" is Organon as it comes. The other ids name the addon a flavour needs.
ns.FLAVOURS = {
    { id = "blizzard", label = "Blizzard" },
    { id = "FlareUI", label = "FlareUI" },
    { id = "EllesmereUI", label = "EllesmereUI" },
}
ns.flavours = {}     -- id -> { Apply = function() }, filled by Flavours/

function ns.IsLoaded(addon)
    return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(addon) and true or false
end

function ns.GetFlavour()
    local saved = ns.db and ns.db.flavour
    for _, flavour in ipairs(ns.FLAVOURS) do
        if flavour.id == saved then return saved end
    end
    return "blizzard"
end

function ns.SetFlavour(id) ns.db.flavour = id end

-- Fixed at login: changing the choice takes a /reload, so frames never end up half one look and half another.
function ns.Start()
    local id = ns.GetFlavour()
    local flavour = ns.flavours[id]
    if not (flavour and ns.IsLoaded(id)) then return end
    ns.active = id
    flavour.Apply()
end

-- Calls dress(window) now and after every refresh of the Make Room Overlay, which is when it makes its slots.
function ns.OnOverlay(dress)
    local window = ns.organon and ns.organon.JunkWindow
    if not (window and window.Cells) then return end    -- an Organon from before the hook
    hooksecurefunc(window, "Refresh", function() dress(window) end)
    dress(window)
end
