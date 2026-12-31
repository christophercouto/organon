-- Epibole: the small pieces its page is made of, all Blizzard's own. ns.Host is the window the page is in: Organon's
-- (OrganonPage.lua) or Epibole's own (Window.lua), with IsShown(), SetInfo(info, owner) and ClearInfo().
local _, ns = ...

local Kit = {}
ns.Kit = Kit

local FONTS = {
    title = "GameFontNormalLarge",
    heading = "GameFontNormal",             -- gold
    body = "GameFontHighlight",             -- white
    small = "GameFontHighlightSmall",
}

function Kit.Label(parent, role, text)
    local label = parent:CreateFontString(nil, "ARTWORK", FONTS[role])
    label:SetText(text or "")
    label:SetJustifyH("LEFT")
    return label
end

function Kit.Button(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, height)
    button:SetText(text)
    return button
end

function Kit.Click()
    if SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION) end
end

function Kit.HasAtlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end
