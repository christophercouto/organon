-- The settings lists: a name in the menu jumps to its bar, the menu follows the scrolling, bars fold, search finds and
-- jumps to options, and the Defaults button puts back every option of the open list.
local Helpers = dofile("tools/tests/helpers.lua")
local env, ns = Helpers.load("Organon")
Helpers.fire(env, "ADDON_LOADED", "Organon")
local Window = ns.SettingsWindow

-- remember what the lists are made of
local bars, scrolls, stacks = {}, {}, {}
local makeBar, makeScroll, makeStack = ns.Theme.SectionBar, ns.Widgets.Scroll, ns.Widgets.Stack
ns.Theme.SectionBar = function(parent, name)
    local bar = makeBar(parent, name)
    bar.SetOpen = function(_, open) bar.open = open end
    bars[name] = bar
    return bar
end
ns.Widgets.Scroll = function(parent)
    local scroll, child = makeScroll(parent)
    scroll.SetVerticalScroll = function(_, y) scroll.at = y; scroll:RunScript("OnVerticalScroll", y) end
    child.Fit = function(_, height) scroll.height = height end
    scrolls[#scrolls + 1] = scroll
    return scroll, child
end
ns.Widgets.Stack = function(...)
    local stack = makeStack(...)
    stacks[Window.Selected()] = stack
    return stack
end

-- names jump, and the menu marks where the list is
Window.Show("Edit Mode")
local list = scrolls[2]       -- the first is the Info Panel's
local editMode = list.at
assert(#scrolls == 2 and stacks["Make Room Overlay"] and stacks.Tooltips, "Organon's pages are one list")
assert(editMode > 0 and Window.Selected() == "Edit Mode", "Edit Mode jumps down the list")
Window.Select("Action Bars")
assert(list.at > 0 and list.at < editMode, "Action Bars is above it")
list:SetVerticalScroll(0)
assert(Window.Selected() == "Make Room Overlay", "scrolled to the top")
list:SetVerticalScroll(editMode + 10)
assert(Window.Selected() == "Edit Mode", "scrolled to Edit Mode")
list:SetVerticalScroll(list.height - 100)
assert(Window.Selected() == "Tooltips", "scrolled to the end")
Window.Show()
assert(list.at == list.height - 100, "opening the window again keeps the place")

-- bars fold and unfold, and the list gets shorter and longer
local height = list.height
bars["Edit Mode"].scripts.OnClick()
assert(bars["Edit Mode"].open == false and list.height < height and ns.db.collapsed["Edit Mode"], "folded")
Window.Select("Edit Mode")
assert(bars["Edit Mode"].open and list.height == height and not ns.db.collapsed["Edit Mode"], "a jump unfolds it")

-- search
Window.Search("nudge")
local entry
for _, option in ipairs(ns.Widgets.index) do if option.title == "Mark Crate Items" then entry = option end end
assert(entry and entry.page == "Tooltips" and entry.at > 0, "search knows every option and where it is")
Window.Search("")
Window.Select("Tooltips")
local top = list.at
Window.Select("Tooltips", 20)
assert(list.at > top, "a result jumps to the option itself")

-- Defaults: every option of the list, sliders and folded bars included, and nothing of another list
local rows = {}
env.StaticPopup_Show = function(_, name, _, data) assert(name == "Organon"); rows = data end
local function click(root)
    for _, kid in ipairs(rawget(root, "kids") or {}) do
        if kid.text == "Defaults" and kid.scripts.OnClick then kid.scripts.OnClick(kid) end
        click(kid)
    end
end
ns.db.collapsed["Make Room Overlay"] = true
ns.db.junk.freeSlots, ns.db.junk.includeWhite, ns.db.convenience.editModeNudge, ns.db.language = 9, true, true, "ptBR"
click(Window.GetFrame())
assert(#rows > 20, "the whole list, got " .. #rows)
ns.Widgets.ResetRows(rows)
assert(ns.db.junk.freeSlots == 3 and ns.db.junk.includeWhite == false and ns.db.convenience.editModeNudge == false, "put back")
assert(ns.db.language == "ptBR", "the language is in another list")
print("PASS: settings lists, search and defaults")
