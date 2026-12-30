-- Synthesis: English strings. Every player-facing string goes through ns.L; a missing translation
-- shows the English key, so other languages only add the keys they translate.
local _, ns = ...

ns.L = setmetatable({}, { __index = function(_, key) return key end })
local L = ns.L

L["Synthesis"] = "Synthesis"
L["Flavour"] = "Flavour"
L["Make Room Overlay Flavour"] = "Make Room Overlay Flavour"
L["How the Make Room Overlay looks. What it does stays the same:\n* Blizzard: action bar slots, as Organon comes\n* FlareUI: round slots with a bronze rim\n* EllesmereUI: its own item slots, in your theme and font\nThe overlay itself is turned on under Bags & Looting."] = "How the Make Room Overlay looks. What it does stays the same:\n* Blizzard: action bar slots, as Organon comes\n* FlareUI: round slots with a bronze rim\n* EllesmereUI: its own item slots, in your theme and font\nThe overlay itself is turned on under Bags & Looting."
L["FlareUI and EllesmereUI apply only while that addon is loaded. Otherwise the overlay keeps Blizzard's look."] = "FlareUI and EllesmereUI apply only while that addon is loaded. Otherwise the overlay keeps Blizzard's look."
L["Match Organon to the interface you use."] = "Match Organon to the interface you use."
L["Looking For Group Flavour"] = "Looking For Group Flavour"
L["How the parts Synodia adds to the Looking For Group window look:\n* Blizzard: as Synodia comes\n* EllesmereUI: the filters, the Players list and the categories match its Looking For Group skin"] = "How the parts Synodia adds to the Looking For Group window look:\n* Blizzard: as Synodia comes\n* EllesmereUI: the filters, the Players list and the categories match its Looking For Group skin"
L["Needs Synodia and EllesmereUI, with EllesmereUI's own Looking For Group skin on."] = "Needs Synodia and EllesmereUI, with EllesmereUI's own Looking For Group skin on."
