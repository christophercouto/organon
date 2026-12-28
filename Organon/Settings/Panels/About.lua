-- Organon: the Home page, the first in the list and the one the window opens on: what Organon is, its version,
-- license and privacy.
local _, ns = ...
local L = ns.L

local About = {}
ns.About = About

local function content(page)
    local stack = ns.Widgets.Stack(page, { x = 8, y = -8 })

    stack:Section(L["Organon"])
    stack:Paragraph(L["Organon is a quiet set of corrections to the interface. Each begins with one small irritation, worked over until the fix looks like something the game always had. If it still looks added, it is not finished."])
    stack:Paragraph(L["It is built from Blizzard's own atlas and nothing else, so it asks for no attention. An instrument of intuition."])
    stack:Row(L["Version"], ns.version, { desc = L["The version of Organon you are running."] })
    stack:Row(L["Author"], ns.author)

    stack:Section(L["License"])
    stack:Paragraph(L["Organon is free, open source software under the MIT License. You may use, share and change it, as long as the license notice stays with it. It comes with no warranty."])
    stack:Paragraph(L["The full license text is the LICENSE file in Organon's folder."])
    stack:Paragraph(L["Organon uses Blizzard's own interface art, icons, fonts and sounds from the game client. The only artwork it bundles is its own logo (Media/logo.tga). It bundles no fonts. Its one bundled library is LibEditMode (Libs/LibEditMode, with its own license file)."])

    stack:Section(L["Privacy"])
    stack:Paragraph(L["Organon collects nothing. It has no analytics or tracking, sends no data anywhere and does not talk to other players' addons."])
    stack:Paragraph(L["Its settings are saved only in your own SavedVariables file on this computer (OrganonDB)."])
    stack:EndSection()
end

ns.SettingsUI.AddPage(L["Home"], content, nil, L["Version, license and privacy information."])

function About.Show() ns.SettingsWindow.Show(L["Home"]) end
