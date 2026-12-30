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

-- Looking For Group (Synodia's additions to Blizzard's window) has its own choice.
ns.LFG_FLAVOURS = {
    { id = "blizzard", label = "Blizzard" },
    { id = "EllesmereUI", label = "EllesmereUI" },
}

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

function ns.GetLFGFlavour()
    return ns.db and ns.db.lfgFlavour == "EllesmereUI" and "EllesmereUI" or "blizzard"
end

function ns.SetLFGFlavour(id) ns.db.lfgFlavour = id end

-- With Organon the player picks it on the Synthesis page. Without Organon there is no page, so installing Synthesis
-- is the choice, and EllesmereUI's own third-party switch turns it off.
function ns.StartLFG()
    if not (ns.lfg and ns.IsLoaded("OrganonSynodia") and ns.IsLoaded("EllesmereUI")) then return end
    if ns.organon and ns.GetLFGFlavour() ~= "EllesmereUI" then return end
    ns.lfg.Apply()
end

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
