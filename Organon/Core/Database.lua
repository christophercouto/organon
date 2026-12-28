-- Organon: SavedVariables (OrganonDB). Only Organon's own settings live here.
-- Per-character data, when a feature needs it, is keyed by player GUID (Forever returns no realm name).
local _, ns = ...

local DB_VERSION = 1

local Database = {}
ns.Database = Database

local DEFAULTS = {
    dbVersion = DB_VERSION,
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
        writLocation = "off",   -- where a writ is handed in: "off", "shift" or "always"
        writCustomer = false,   -- ...with the customer's name
        craftsmansWritItems = false, -- a line on the items writs ask for...
        writItemScope = "all",  -- ..."all" or "carried": only for the writs in the bags
        countItems = false,     -- "(you have 12)" beside the items a crate or writ asks for
        priceAge = false,       -- how old Auctionator's price is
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
        oneClickQuality = 0,  -- items up to this quality (0 grey, 1 white) delete on one Ctrl + Left Click
        showFreeSlots = true,  -- Edit Mode > Text: a "Bag slots free/total" line above the overlay
        markClick = false,    -- a modifier click puts an item on the list named in markList
        markKey = "ctrl-alt", -- which one: "ctrl-alt", "ctrl-shift", "alt-shift" or "ctrl-alt-shift"
        autoVendor = false,   -- sell the Marked for Vendor items whenever a vendor window opens
        markList = "junk",    -- the list the key click adds to: "junk", "keep" or "auto"
        marks = {},           -- [itemID] = "junk" | "keep", for every character
        incinerator = {
            makeRoom = false,   -- on with the overlay: with the bags full, a loot click destroys the cheapest junk first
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
    -- Turn-In Location came with Craftsman's Writs, on Shift, before it had an option of its own
    local tips = OrganonDB.tooltips
    if type(tips) == "table" and tips.craftsmansWrits == true and tips.writLocation == nil then tips.writLocation = "shift" end
    copyDefaults(OrganonDB, DEFAULTS)
    ns.db = OrganonDB
end
