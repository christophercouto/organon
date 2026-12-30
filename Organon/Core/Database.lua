-- Organon: SavedVariables (OrganonDB). Only Organon's own settings live here.
-- Per-character data, when a feature needs it, is keyed by player GUID (Forever returns no realm name).
local _, ns = ...

local DB_VERSION = 1

local Database = {}
ns.Database = Database

local DEFAULTS = {
    dbVersion = DB_VERSION,
    language = "auto",     -- "auto" (the game's), "enUS", "ptBR", "ptPT" or "esMX"; read by Core/Language.lua
    convenience = {       -- Quality of Life > Convenience
        editModeNudge = false,  -- the positioning controls (X, Y, Undo, arrow keys) on Edit Mode frames; Organon's own frames always have them
        nudgeLayout = "frame",  -- where the controls sit: "frame" (on or beside the selected frame) or "window" (a movable window)
        nudgeDistance = false,  -- distance badges on the four edges of the selected frame while it moves
        nudgeLines = false,     -- lines where the frame is aligned with another one or the middle of the screen
        nudgeCenter = false,    -- Center H and Center V buttons
        nudgeSlide = false,     -- Left, Right, Up and Down buttons that slide the frame flush to the next frame or the screen edge
        nudgeMirror = false,    -- the Mirror button
    },
    tooltips = {          -- Tooltips: every option is off until the player turns it on
        waylaidCratesAll = false, -- Shift over a crate lists every item it takes
        markCrateItems = false, -- a line on the items crates take
        craftsmansWrits = false, -- hover a Craftsman's Writ: the Auction price of the item it asks for
        craftsmansWritItems = false, -- a line on the items writs ask for...
        writItemScope = "all",  -- ..."all" or "carried": only for the writs in the bags
        countItems = false,     -- "(12)", how many the player has, beside the items a crate or writ asks for
        priceAge = false,       -- how old Auctionator's price is, while Shift is held
        itemMarks = "always",   -- when the lines on crate and writ items show: "always" or "shift"
        writItems = {},         -- item name -> item ID, learnt the first time the game resolves it
        waylaidCrates = false,  -- hover a Waylaid Crate: the cheapest item to fill it, from Auctionator
    },
    junk = {              -- the Make Room Overlay and the lists: off until the player turns it on
        enabled = false,
        itemCount = 4,        -- stacks listed, 1..6 (Edit Mode: Stacks Shown)
        scale = 100,          -- Edit Mode > Size: the window's scale, percent
        iconSize = 80,        -- Edit Mode > Size: Icon Size, percent of an action bar button (42)
        spacing = 4,          -- Edit Mode > Size: Icon Padding, the gap between slots
        growth = "right",     -- Edit Mode > Size: "right", "left", "down" or "up"
        showPrices = true,    -- Edit Mode > Text: the price by each slot
        visibility = "low",   -- Edit Mode > Fading: "always", "low" (Bags Nearly Full), "ooc" (Out of Combat) or "mouseover"
        fadedOpacity = 0,     -- Edit Mode > Fading: percent opacity while it is not wanted
        showSpeed = 0.2,      -- seconds to fade in
        hideSpeed = 0.4,      -- seconds to fade out
        fadeDelay = 0,        -- seconds to wait before fading out
        threshold = 4,        -- free slots at or below which Bags Nearly Full shows the overlay
        includeWhite = false, -- list every white item, not only the ones the player marked
        useAuctionPrice = false, -- value stacks at Auctionator's price when it beats the vendor's (needs Auctionator)
        destroyForLoot = false, -- with the bags full, a loot click destroys the cheapest junk first (needs the overlay on)
        oneClickQuality = 0,  -- items up to this quality (0 grey, 1 white, 2 green) delete on one Ctrl + Left Click
        showFreeSlots = true,  -- Edit Mode > Text: a "Bag slots free/total" line above the overlay
        keys = { auto = "off", junk = "off", keep = "off" }, -- the click that adds to each list: "ctrl-alt", ... or "off"
        autoVendor = false,   -- sell the Marked for Vendor items whenever a vendor window opens
        marks = {},           -- [itemID] = "junk" | "keep", for every character
        incinerator = {
            list = {},          -- Marked for Destroy, [itemID] = true, for every character
        },
        layouts = {},         -- Edit Mode layout name -> { point, x, y }: where the overlay sits in each layout
    },
    collapsed = {},     -- "Page/Section" -> true: sections the player folded shut in the settings window
    window = nil,       -- { point, relPoint, x, y } of the settings window; nil means centred
}

-- Fills only what is missing, so a player's saved values are never overwritten.
local function copyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then target[key] = {} end
            copyDefaults(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

function Database:Initialize()
    OrganonDB = OrganonDB or {}
    copyDefaults(OrganonDB, DEFAULTS)
    -- settings from before each list had its own keys
    local junk = OrganonDB.junk
    if junk.markClick and junk.keys[junk.markList or "junk"] then
        junk.keys[junk.markList or "junk"] = junk.markKey or "ctrl-alt"
    end
    junk.markClick, junk.markList, junk.markKey = nil, nil, nil
    ns.db = OrganonDB
end
