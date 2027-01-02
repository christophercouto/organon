-- Akos: SavedVariables (OrganonAkosDB). Off until the player turns it on.
local _, ns = ...

local DEFAULTS = {
    dbVersion = 1,
    enabled = false,
    solo = false,       -- show your own square outside a group
    language = "auto",  -- without Organon: "auto" (the game's), "enUS", "ptBR", "ptPT", "esES" or "esMX"
    appearance = "auto",  -- "auto" (match a loaded interface, see Synthesis/) or "blizzard"
    layouts = {},       -- [Edit Mode layout] = { point, x, y }
    target = false,     -- the square for your enemy target
    targetLayouts = {}, -- where it sits, per Edit Mode layout
    targetClicks = {},  -- as clicks, for the target square
    clicks = {},        -- [class][click] = the cast picked for it, or "none"; a click not listed is automatic
}

local Database = {}
ns.Database = Database

function Database:Initialize()
    if type(OrganonAkosDB) ~= "table" then OrganonAkosDB = {} end
    for key, value in pairs(DEFAULTS) do
        if OrganonAkosDB[key] == nil then
            OrganonAkosDB[key] = type(value) == "table" and {} or value
        end
    end
    ns.db = OrganonAkosDB
end
