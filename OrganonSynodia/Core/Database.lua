-- Synodia: SavedVariables (OrganonSynodiaDB). Every feature is off until the player turns it on.
local _, ns = ...

local DB_VERSION = 1

local Database = {}
ns.Database = Database

local DEFAULTS = {
    dbVersion = DB_VERSION,
    language = "auto",      -- without Organon: "auto" (the game's), "enUS", "ptBR", "ptPT", "esES" or "esMX"
    gearMenu = false,       -- filters in the Group Browser's gear menu...
    gearHidden = {},        -- ..."playstyle" or "noBosses" = true: left out of that menu
    inlineFilter = false,   -- the Filter button, normal window only
    filterToggles = false,  -- the toggles above the lists, Extended window only
    extendedWindow = false,    -- wider window, Groups left and Players right in the Group Browser
    groupsSide = "left",       -- Extended window: the half the Groups list is on, "left" or "right"
    scale = 100,               -- Extended window: size of the whole window, percent
    levelRange = 0,            -- only Players within this many levels of you; 0 = everyone
    resetOnLogin = false,      -- clear the filters at every login (not on /reload)
    appearance = "auto",       -- "auto" (match a loaded interface, see Synthesis/) or "blizzard"
    hideDelisted = false,      -- leave out listings that were taken down since the search
    menuTag = nil,    -- learned from Blizzard's gear menu the first time it opens
}

-- Fills only what is missing, so a player's saved values are never overwritten.
local function copyDefaults(target, source)
    for key, value in pairs(source) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then target[key] = {} end
            copyDefaults(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

function Database:Initialize()
    if type(OrganonSynodiaDB) ~= "table" then OrganonSynodiaDB = {} end
    copyDefaults(OrganonSynodiaDB, DEFAULTS)
    ns.db = OrganonSynodiaDB
end
