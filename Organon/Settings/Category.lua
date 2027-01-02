-- Organon: the settings registry. Features add pages to Organon's own movable window
-- (Settings/Window.lua) with ns.SettingsUI.AddPage; Blizzard's Settings window cannot be moved, so it
-- only gets one small launcher page with a button that opens ours.
--
--   ns.SettingsUI.AddPage(L["Page"], build)                    under the "Organon" header
--   ns.SettingsUI.AddPage(L["Page"], build, L["Header"])       under a header of its own
--   ns.SettingsUI.Describe(name, L["About it."])               what a header or a page is for: the line under the header's
--                                                              name, or the Info Panel's text for the page
--
-- All pages of a header are one list. build(content) runs once, the first time that list opens, and puts the page's
-- options in content with a ns.Widgets.Stack.
local _, ns = ...
local L = ns.L

local SettingsUI = {}
ns.SettingsUI = SettingsUI

local pages = {}    -- in registration order: { name, build, section }
local descriptions = {}

-- pages under this header sit at the bottom left of the list, apart from the features
SettingsUI.FOOTER = L["About & Locale"]

function SettingsUI.AddPage(name, build, section)
    table.insert(pages, { name = name, build = build, section = section })
end

function SettingsUI.Describe(name, text) descriptions[name] = text end
function SettingsUI.GetDescription(name) return descriptions[name] end

SettingsUI.Describe(L["Organon"], L["A quiet set of corrections to the interface."])
SettingsUI.Describe(SettingsUI.FOOTER, L["Version, license, privacy and language."])

function SettingsUI.GetPages()
    return pages
end

-- Launcher page inside Blizzard's Settings: a title and one button.
local function buildLauncher(frame)
    local title = ns.Skin.CreateLabel(frame, "title", L["Organon"])
    title:SetPoint("TOPLEFT", 16, -16)
    local text = ns.Skin.CreateLabel(frame, "body", L["Organon settings open in their own window, which you can move."])
    text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -14)
    local button = ns.Skin.CreateButton(frame, L["Open Organon settings"], 200, 28)
    button:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -18)
    button:SetScript("OnClick", function() ns.SettingsWindow.Show() end)
end

function SettingsUI.RegisterLauncher()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local canvas = CreateFrame("Frame")
    canvas.name = L["Organon"]
    canvas:Hide()
    local built = false
    canvas:SetScript("OnShow", function(self)
        if not built then
            built = true
            buildLauncher(self)
        end
    end)
    canvas.OnCommit, canvas.OnDefault, canvas.OnRefresh = function() end, function() end, function() end
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(canvas, L["Organon"]))
end
