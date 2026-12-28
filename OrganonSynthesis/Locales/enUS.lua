-- Synthesis: English strings. Every player-facing string goes through ns.L; a missing translation
-- shows the English key, so other languages only add the keys they translate.
local _, ns = ...

ns.L = setmetatable({}, { __index = function(_, key) return key end })
