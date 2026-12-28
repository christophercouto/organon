-- Organon: Blizzard's own font objects. No other fonts.
local _, ns = ...

local Fonts = {
    title      = "GameFontNormalLarge",
    heading    = "GameFontNormal",            -- gold
    body       = "GameFontHighlight",         -- white
    small      = "GameFontHighlightSmall",
    navHeader  = "GameFontHighlightMedium",
    pageTitle  = "GameFontHighlightHuge",
    section    = "GameFontHighlightLarge",    -- section header, white like Blizzard's settings
}
ns.Fonts = Fonts

function Fonts.Get(role)
    local name = Fonts[role] or Fonts.body
    return _G[name] and name or "GameFontNormal"
end
