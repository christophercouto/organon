-- Synodia: the Extended window. The Looking for Group window gets wider on every tab, and the Group Browser
-- splits in two: Groups stay in Blizzard's own list on the left, Players move to a second list on the right.
-- (Settings > Groups List puts the two the other way round.)
--   * Blizzard's list, rows, scroll bar, selection, tooltip, right-click menu and buttons are all reused as they are.
--   * The second list is built from Blizzard's own scroll-box and row templates (no art of ours). It shares Blizzard's
--     one selection, so Send Message and Group Invite work for a row on either side.
--   * A player's tooltip also names their zone, which the game sends with the listing but Blizzard doesn't show.
--   * Players are taken out of the left list by the same secure post-hook the filters use (GearMenu.FilterResults),
--     so every result appears exactly once and the Inline Filter applies to both sides.
-- No Blizzard function or field is replaced. Off by default (OrganonSynodiaDB.extendedWindow); needs a /reload to undo.
local _, ns = ...
local L = ns.L

local Ext = {}
ns.ExtendedWindow = Ext

local STOCK_WIDTH = 458
local EXTRA = 300                -- how much wider the window becomes
local PANE_GAP = 22              -- the left list's scroll bar and a little air
local BOTTOM_INSET = 10          -- stock 40 leaves room for the two buttons, which move up to the toolbar
Ext.STOCK_WIDTH = STOCK_WIDTH
Ext.WIDTH = STOCK_WIDTH + EXTRA

function Ext.IsOn() return ns.db and ns.db.extendedWindow == true end

-- where the left list ends, measured from the Group Browser's left edge
function Ext.LeftPaneRight() return Ext.WIDTH / 2 - 14 end

-- Settings > Groups List: Blizzard's own list, which holds the Groups, can be the right half instead
function Ext.GroupsOnRight() return ns.db.groupsSide == "right" end

local LIST_LEFT, LIST_TOP, LIST_RIGHT = 7, -112, -22       -- the window's edges as Blizzard's list keeps them

-- places a list in one half of the Group Browser
local function placeHalf(list, browse, right)
    local left = right and Ext.LeftPaneRight() + PANE_GAP or LIST_LEFT
    local edge = right and LIST_RIGHT or -(Ext.WIDTH - Ext.LeftPaneRight())
    list:SetPoint("TOPLEFT", browse, "TOPLEFT", left, LIST_TOP)
    list:SetPoint("BOTTOMRIGHT", browse, "BOTTOMRIGHT", edge, BOTTOM_INSET)
end

local started, box, bar
local busy = false

local function browseFrame() return _G.LFGBrowseFrame end

-- Blizzard re-applies the list's own anchors whenever its scroll bar appears or goes away; every time it does,
-- our edge is put back on top.
local function pinGroups(browse)
    local scroll = browse.ScrollBox
    local right = Ext.GroupsOnRight()
    local function pin() placeHalf(scroll, browse, right) end
    hooksecurefunc(scroll, "SetPoint", function()
        if not busy then
            busy = true
            pin()
            busy = false
        end
    end)
    busy = true
    pin()
    busy = false
end

-- Send Message and Group Invite move up beside the refresh button, and the line above their old place goes, so the
-- lists run down to the bottom of the window. They are Blizzard's own buttons, only placed elsewhere.
-- With Inline Filter on, its toggles have a row of their own and the two buttons fill the whole right half.
Ext.Actions = { right = Ext.WIDTH - 63, middle = -55, width = 106, wide = 146, height = 24, gap = 8 }

local function moveActions(browse)
    local send, invite, at = browse.SendMessageButton, browse.GroupInviteButton, Ext.Actions
    if not (send and invite) then return end
    local width = ns.InlineFilter and ns.InlineFilter.IsOn() and at.wide or at.width
    invite:ClearAllPoints()
    invite:SetPoint("RIGHT", browse, "TOPLEFT", at.right, at.middle)
    invite:SetSize(width, at.height)
    send:ClearAllPoints()
    send:SetPoint("RIGHT", invite, "LEFT", -at.gap, 0)
    send:SetSize(width, at.height)
    if browse.BarMiddle then browse.BarMiddle:SetAlpha(0) end
end

local function showSelection()
    if not box then return end
    local browse = browseFrame()
    local selection = browse and browse.selectionBehavior
    if not (selection and box.ForEachFrame) then return end
    box:ForEachFrame(function(frame)
        local data = frame.GetElementData and frame:GetElementData()
        local ok, selected = pcall(selection.IsSelected, selection, data)
        if _G.LFGBrowseSearchEntry_SetSelection then
            pcall(_G.LFGBrowseSearchEntry_SetSelection, frame, ok and selected == true)
        end
    end)
end

local function build(browse)
    box = CreateFrame("Frame", "OrganonSynodiaPlayersScrollBox", browse, "WowScrollBoxList")
    bar = CreateFrame("EventFrame", "OrganonSynodiaPlayersScrollBar", browse, "MinimalScrollBar")
    placeHalf(box, browse, not Ext.GroupsOnRight())
    bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 2, -4)
    bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 0, 2)

    local view = CreateScrollBoxListTreeListView(0, 0, 0, 0, 0, 0)
    view:SetElementFactory(function(factory, node)
        local data = node.data
        if data.dividerType then
            factory("LFGBrowseSearchEntryGroupingTemplate", function(frame, elementNode)
                frame.CategoryLabel:SetText(_G.LFG_LIST_CATEGORY_SOLO_PLAYERS)
                frame:SetScript("OnClick", function(button)
                    elementNode:ToggleCollapsed(nil, TreeDataProviderConstants.DoInvalidation)
                    button.ExpandIcon:SetShown(elementNode.collapsed)
                    button.CollapseIcon:SetShown(not elementNode.collapsed)
                end)
            end)
        else
            factory("LFGBrowseNestedSearchEntryTemplate", function(frame, elementNode)
                _G.LFGBrowseSearchEntry_Init(frame, elementNode.data, browse)
            end)
        end
    end)
    ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
end

-- The zone goes under everything Blizzard wrote in the row's tooltip, in the tooltip's own style. Blizzard sizes the
-- tooltip again every time it fills it, so the extra height never adds up.
local TIP_MARGIN, TIP_BOTTOM, TIP_GAP = 11, 14, 8        -- the spacing Blizzard uses in this tooltip
local zoneLine
local function showZone(tooltip, id)
    if zoneLine then zoneLine:Hide() end
    if ns.Lockdown.IsActive() or not tContains(ns.GearMenu.playerIds, id) then return end
    local leader = C_LFGList.GetSearchResultLeaderInfo(id)
    local zone = leader and leader.areaName
    if not zone or zone == "" then return end
    if not zoneLine then
        zoneLine = tooltip:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        zoneLine:SetPoint("BOTTOMLEFT", tooltip, "BOTTOMLEFT", TIP_MARGIN, TIP_BOTTOM)
    end
    zoneLine:SetText(_G.ZONE_COLON .. " |cffffffff" .. zone .. "|r")
    zoneLine:Show()
    tooltip:SetWidth(math.max(tooltip:GetWidth(), zoneLine:GetWidth() + 2 * TIP_MARGIN))
    tooltip:SetHeight(tooltip:GetHeight() + zoneLine:GetHeight() + TIP_GAP)
end

-- Create Listing, laid out like retail's Dungeon Finder: the category buttons (Dungeons, Quests & Zones, ...) get a
-- column of their own on the left, and Blizzard's tab sits beside it at its original size, moved right by the extra width.
-- Nothing on the right is resized, so whatever Blizzard changes there keeps fitting.
-- Blizzard hides its category view once a category is chosen. Showing it again from here would run Blizzard's own code
-- in our name, so the buttons are moved to a plain holder frame that stays visible; Blizzard still fills them itself.
local COLUMN = { left = 4, right = 302, top = -26, bottom = 3 }
local FIRST_BUTTON_TOP = -58         -- just below the portrait
local BUTTON_WIDTH = 284             -- stock is about 410; the height stays stock
local ROLES_CENTER = -20             -- stock leaves room for the portrait; without it the icons sit in the middle
Ext.Listing = { column = COLUMN, buttonWidth = BUTTON_WIDTH, rolesCenter = ROLES_CENTER }

local holder
local fitted = setmetatable({}, { __mode = "k" })

local function atlasInfo(texture)
    local name = texture and texture.GetAtlas and texture:GetAtlas()
    return name and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) or nil
end

-- On a texture that shows an atlas, SetTexCoord counts from 0 to 1 across the atlas picture, not across the sheet
-- file it sits in (Blizzard mirrors atlases with 1,0,0,1). So every crop below is a fraction of the picture itself.
-- a border texture made narrower: its ends keep their shape, only the middle gives way
local function narrow(texture, cut)
    local info = atlasInfo(texture)
    if not info then return end
    if texture.SetTextureSliceMargins then texture:SetTextureSliceMargins(20, 20, 20, 20) end
    texture:ClearAllPoints()
    texture:SetPoint("CENTER")
    texture:SetSize(info.width - cut, info.height)
end

local function fitButton(button)
    local cover = atlasInfo(button.Cover)
    if not cover or cover.width <= BUTTON_WIDTH then return end
    local cut = cover.width - BUTTON_WIDTH
    if not fitted[button] then
        fitted[button] = true
        narrow(button.Cover, cut)
        narrow(button:GetPushedTexture(), cut)
        narrow(button.HighlightTexture, cut)
        -- Blizzard measures the button again whenever it appears
        if button.Layout then
            hooksecurefunc(button, "Layout", function(self) self:SetSize(BUTTON_WIDTH, cover.height) end)
        end
    end
    button:SetSize(BUTTON_WIDTH, cover.height)
    -- the picture is cropped, not squeezed (Blizzard sets it again on every update, so this starts from the full one)
    if atlasInfo(button.Icon) then
        button.Icon:SetTexCoord(0, (BUTTON_WIDTH - 10) / (cover.width - 10), 0, 1)
    end
end

local function placeCategories(listing)
    local buttons = listing.CategoryView.CategoryButtons
    if type(buttons) ~= "table" then return end
    -- a live listing belongs to one category, and only the leader may choose; Blizzard offers no choice then either
    local listed = C_LFGList.HasActiveEntryInfo and C_LFGList.HasActiveEntryInfo()
    local locked = listing.LockedView and listing.LockedView:IsShown()
    local free = not (listed or locked)
    for _, button in ipairs(buttons) do
        if button:GetParent() ~= holder then button:SetParent(holder) end
        fitButton(button)
        local chosen = listing.categorySelection ~= nil and button.categoryID == listing.categorySelection
        button:SetEnabled(free)
        button:SetAlpha((free or chosen) and 1 or 0.5)
        if chosen then button:LockHighlight() else button:UnlockHighlight() end
    end
    -- the categories are always in view, so there is nothing to go back to; the same button is Unlist for a live listing
    if listing.BackButton then listing.BackButton:SetShown(listed and true or false) end
end

-- Until a category is clicked the right side is empty, so it says what to do. Never pick one from here: that makes the
-- game treat Create Listing as touched by an addon, and it then refuses Blizzard's own search once you are listed,
-- which left the Group Browser on "Searching...".
local listingHint
local function showHint(listing)
    if not listingHint then return end
    local locked = listing.LockedView and listing.LockedView:IsShown()
    listingHint:SetShown(listing.categorySelection == nil and not locked)
end

local function moveTo(frame, point, listing, relativePoint, x, y)
    if not frame then return end
    frame:ClearAllPoints()
    frame:SetPoint(point, listing, relativePoint, x, y)
end

local function layoutListing(listing)
    -- the right side: Blizzard's own offsets, plus the extra width
    moveTo(listing.RolesSection, "TOPLEFT", listing, "TOPLEFT", 2 + EXTRA, -25)
    if listing.RolesSection then listing.RolesSection:SetPoint("BOTTOMRIGHT", listing, "TOPRIGHT", -2, -127) end
    moveTo(listing.Inset, "TOPLEFT", listing, "TOPLEFT", 4 + EXTRA, -118)
    if listing.Inset then listing.Inset:SetPoint("BOTTOMRIGHT", listing, "BOTTOMRIGHT", -4, 3) end
    moveTo(listing.ActivityView, "TOPLEFT", listing, "TOPLEFT", 7 + EXTRA, -125)
    listing.ActivityView:SetPoint("BOTTOMRIGHT", listing, "BOTTOMRIGHT", -7, 40)
    moveTo(listing.LockedView, "TOPLEFT", listing, "TOPLEFT", 22 + EXTRA, -128)
    moveTo(listing.BackButton, "BOTTOMLEFT", listing, "BOTTOMLEFT", 21 + EXTRA, 16)
    moveTo(listing.SoloRoleButtons, "TOPLEFT", listing, "TOPLEFT", 70 + EXTRA + ROLES_CENTER, -41)
    moveTo(listing.GroupRoleButtons, "TOPLEFT", listing, "TOPLEFT", 105 + EXTRA + ROLES_CENTER, -41)
    -- the buttons hang from the category view, which is where Blizzard anchors them
    moveTo(listing.CategoryView, "TOPLEFT", listing, "TOPLEFT", COLUMN.left, FIRST_BUTTON_TOP)
    listing.CategoryView:SetPoint("BOTTOMRIGHT", listing, "BOTTOMLEFT", COLUMN.right, 40)
end

local function splitListing()
    local listing = _G.LFGListingFrame
    if not (listing and listing.CategoryView and listing.ActivityView and listing.UpdateFrameView) then return end
    -- the column's frame is the template Blizzard uses for the panel beside it
    local column = CreateFrame("Frame", "OrganonSynodiaCategories", listing, "LFGListingInsetTemplate")
    column:ClearAllPoints()
    column:SetPoint("TOPLEFT", listing, "TOPLEFT", COLUMN.left, COLUMN.top)
    column:SetPoint("BOTTOMRIGHT", listing, "BOTTOMLEFT", COLUMN.right, COLUMN.bottom)
    -- only the plain left end of the watermark, so its figures are not repeated in a second panel
    if atlasInfo(column.CustomBG) then column.CustomBG:SetTexCoord(0, 0.35, 0, 1) end
    holder = CreateFrame("Frame", nil, listing)
    holder:SetAllPoints(column)
    holder:SetFrameLevel(column:GetFrameLevel() + 2)
    layoutListing(listing)
    listingHint = holder:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    listingHint:SetPoint("CENTER", listing, "TOPLEFT", 7 + EXTRA + 222, -270)
    listingHint:SetWidth(300)
    listingHint:SetText(L["Pick a category to start a listing"])
    local function refresh()
        placeCategories(listing)
        showHint(listing)
    end
    hooksecurefunc(listing, "UpdateFrameView", refresh)
    hooksecurefunc(listing, "SetDirty", refresh)                                 -- listed or unlisted
    hooksecurefunc("LFGListingCategorySelection_UpdateCategoryButtons", refresh) -- buttons made or renamed
    refresh()
end

-- before the first search Blizzard says "No groups found", though nothing was looked for yet
local searched = false
local function openingHint(browse)
    local text = browse.NoResultsFound
    if browse.searching then
        searched = true
        if text then text:Hide() end    -- Blizzard leaves it up under the spinner; UpdateResults shows it again
    end
    if searched or browse.searchFailed or (browse.totalResults or 0) > 0 or not text then return end
    local category = browse.CategoryDropdown and browse.CategoryDropdown:GetValue()
    if category == nil or category == 0 then text:SetText(L["Pick a category to see groups and players"]) end
end

function Ext.Clear()
    if box then box:RemoveDataProvider() end
end

-- (re)fills the Players list from the ids the filter pass set aside; empty while a search runs or finds nothing
function Ext.Fill()
    if not (Ext.IsOn() and box) then return end
    local browse = browseFrame()
    if browse then openingHint(browse) end
    local ids = ns.GearMenu and ns.GearMenu.playerIds or {}
    if not browse or browse.searching or browse.searchFailed or (browse.totalResults or 0) == 0 or #ids == 0 then
        box:RemoveDataProvider()
        return
    end
    local provider = CreateTreeDataProvider()
    local header = provider:Insert({ dividerType = 1 })
    for index, id in ipairs(ids) do
        header:Insert({ index = index, resultID = id, category = 1 })
    end
    box:SetDataProvider(provider, ScrollBoxConstants.RetainScrollPosition)
end

-- The watermark (Blizzard's "groupfinder-background") is stretched to the frame, which blurs it at the wider width.
-- Instead it is drawn once at its stock size on the right, and its plain left end, mirrored so the two meet without a
-- seam, fills the rest. The darkened edge of the picture is left out where they meet.
local STOCK_BACK = 444               -- its width in the stock window
local EDGE, PLAIN = 0.06, 0.30       -- the plain part of the picture, as fractions of its width
local function extendBackground(frame)
    local inset = frame.Inset
    local bg = inset and inset.CustomBG
    if not atlasInfo(bg) then return end
    local seam = -3 - STOCK_BACK * (1 - EDGE)
    bg:ClearAllPoints()
    bg:SetPoint("TOPLEFT", inset, "TOPRIGHT", seam, -3)
    bg:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -3, 3)
    bg:SetTexCoord(EDGE, 1, 0, 1)
    local rest = inset:CreateTexture(nil, "BACKGROUND")
    rest:SetAtlas(bg:GetAtlas())
    rest:SetPoint("TOPLEFT", inset, "TOPLEFT", 3, -3)
    rest:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", seam, 3)
    rest:SetTexCoord(PLAIN, EDGE, 0, 1)
end

-- Settings > Window Scale, for every tab of the window
function Ext.ApplyScale()
    if started then _G.LFGParentFrame:SetScale((ns.db.scale or 100) / 100) end
end

function Ext.Start(attempt)
    if started or not Ext.IsOn() then return end
    attempt = attempt or 1
    local parent, browse = _G.LFGParentFrame, browseFrame()
    local ready = parent and browse and browse.ScrollBox and _G.LFGBrowseSearchEntry_Init
        and ns.GearMenu and ns.GearMenu.HookResults
    if not ready then
        if attempt < 10 then C_Timer.After(2, function() Ext.Start(attempt + 1) end) end
        return
    end
    started = true
    ns.GearMenu.Start()               -- the filter hooks do the split
    parent:SetWidth(Ext.WIDTH)
    Ext.ApplyScale()
    pinGroups(browse)
    build(browse)
    moveActions(browse)
    hooksecurefunc(browse, "UpdateButtonState", showSelection)
    if _G.LFGBrowseSearchEntryTooltip_UpdateAndShow then
        hooksecurefunc("LFGBrowseSearchEntryTooltip_UpdateAndShow", showZone)
    end
    splitListing()
    extendBackground(browse)
    if browse.NoResultsFound then browse.NoResultsFound:SetWidth(480) end    -- stock 240 wraps for the narrow window
    ns.Lockdown.Touch()
    if ns.Lockdown.IsActive() then
        ns.Lockdown.Clear()
    elseif browse.UpdateResultList then
        pcall(browse.UpdateResultList, browse)
    end
    if ns.InlineFilter and ns.InlineFilter.IsOn() then ns.InlineFilter.Update() end
end
