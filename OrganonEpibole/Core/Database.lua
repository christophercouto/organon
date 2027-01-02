-- Epibole: SavedVariables (OrganonEpiboleDB). Off until the player turns it on.
-- Per-character bindings are keyed by player GUID (Forever returns no realm name).
local _, ns = ...

local DB_VERSION = 1

local Database = {}
ns.Database = Database

local DEFAULTS = {
    dbVersion = DB_VERSION,
    language = "auto",      -- without Organon: "auto" (the game's), "enUS", "ptBR", "ptPT", "esES" or "esMX"
    enabled = false,
    global = {              -- shared by every character: id -> key, or false for none; these two are the game's own
        target = "BUTTON1", menu = "BUTTON2", dispel = false, resurrect = false, trinket1 = false, trinket2 = false,
    },
    second = {},            -- the second keys of the same: id -> key
    characters = {},        -- [player GUID].list = { { spell or macro, rank, key, key2, group }, ... }
    folded = {},            -- [section of the list] = true: folded shut
    window = nil,           -- { point, relPoint, x, y } of the window it has without Organon; nil means centered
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

-- Epibole began as a page of Organon, first as hoverCast: its switch and bindings move over once, unless there are some
-- here already. Organon loads first, so its settings are there by now; while it is off they wait for it.
local function import(db)
    local old = type(OrganonDB) == "table" and (OrganonDB.epibole or OrganonDB.hoverCast)
    if type(old) ~= "table" or db.enabled or (db.characters and next(db.characters)) then return end
    for key, value in pairs(old) do db[key] = value end
    OrganonDB.epibole, OrganonDB.hoverCast = nil, nil
end

function Database:Initialize()
    if type(OrganonEpiboleDB) ~= "table" then OrganonEpiboleDB = {} end
    import(OrganonEpiboleDB)
    copyDefaults(OrganonEpiboleDB, DEFAULTS)
    ns.db = OrganonEpiboleDB
end
