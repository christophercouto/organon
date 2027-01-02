-- Organon: the two pages at the bottom left of the list: About (what Organon is, its version, license and privacy)
-- and Locale (the language).
local _, ns = ...
local L = ns.L

local About = {}
ns.About = About

-- each language is named in its own words, so those names are not translated
local LANGUAGES = {
    { id = "auto", label = L["Automatic"] }, { id = "enUS", label = "English" },
    { id = "ptBR", label = "Português (Brasil)" }, { id = "ptPT", label = "Português (Portugal)" },
    { id = "esES", label = "Español (España)" }, { id = "esMX", label = "Español (Latinoamérica)" },
}
-- the same button in each, for the preview
local SAMPLES = {
    enUS = "Open Organon settings", ptBR = "Abrir as configurações do Organon",
    ptPT = "Abrir as definições do Organon", esES = "Abrir los ajustes de Organon", esMX = "Abrir los ajustes de Organon",
}

local preview = ns.Preview.New(function(canvas)
    local id = ns.db.language
    if id == "auto" then id = GetLocale() end
    return ns.Preview.Menu(canvas, "language", 4, { width = 240, rows = {
        { text = SAMPLES[id] or SAMPLES.enUS, kind = "button" },
    } }) + 4
end)

local function content(page)
    local stack = ns.Widgets.Stack(page, { x = 8, y = -8 })

    stack:Section(L["Organon"])
    stack:Paragraph(L["Organon is a quiet set of corrections to the interface. Each begins with one small irritation, worked over until the fix looks like something the game always had. If it still looks added, it is not finished."])
    stack:Paragraph(L["It is built from Blizzard's own atlas and nothing else, so it asks for no attention. Instruments of intuition."])
    stack:Row(L["Version"], ns.version, { desc = L["The version of Organon you are running."] })
    stack:Row(L["Author"], ns.author)

    stack:Section(L["License"])
    stack:Paragraph(L["Organon is free, open source software under the MIT License. You may use, share and change it, as long as the license notice stays with it. It comes with no warranty."])
    stack:Paragraph(L["The full license text is the LICENSE file in Organon's folder."])
    stack:Paragraph(L["Organon uses Blizzard's own interface art, icons, fonts and sounds from the game client. The only artwork it bundles is its own logo (Media/logo.tga). It bundles no fonts. Its one bundled library is LibEditMode (Libs/LibEditMode, with its own license file)."])

    stack:Section(L["Privacy"])
    stack:Paragraph(L["Organon collects nothing. It has no analytics or tracking, sends no data anywhere and does not talk to other players' addons."])
    stack:Paragraph(L["Its settings are saved only in your own SavedVariables file on this computer (OrganonDB)."])
end

local function locale(page)
    local stack = ns.Widgets.Stack(page, { x = 8, y = -8 })
    stack:Dropdown(L["Language"], LANGUAGES,
        function() return ns.db.language end,
        function(value) ns.db.language = value end, true, {
            desc = L["The language Organon and its add-ons are written in. Automatic follows your game. Words the game supplies, such as class and item names, stay in your game's language. A change takes effect after a reload."],
            default = L["Automatic"], defaultValue = "auto", reload = true, preview = preview,
        })
end

ns.SettingsUI.Describe(L["About"], L["Version, license and privacy information."])
ns.SettingsUI.AddPage(L["About"], content, ns.SettingsUI.FOOTER)
ns.SettingsUI.Describe(L["Locale"], L["Choose the language Organon is written in."])
ns.SettingsUI.AddPage(L["Locale"], locale, ns.SettingsUI.FOOTER)

function About.Show() ns.SettingsWindow.Show(L["About"]) end
