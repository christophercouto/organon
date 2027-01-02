-- Organon: live previews for the Info Panel, each
-- a transparent canvas with no box of its own, as tall as what it draws, redrawn each time it is shown so it
-- follows the option's current value. A preview draws a sample of the real thing (a menu, a header, a window)
-- from Blizzard's art and plain colour only.
--
--   local preview = ns.Preview.New(function(canvas)
--       local y = ns.Preview.Menu(canvas, "menu", 0, { title = L["Name"], rows = { ... } })
--       return y                       -- the height drawn
--   end)
--   stack:Checkbox(L["Name"], get, set, enabled, { desc = ..., preview = preview })
--
-- Every preview has to look different for each value of its option, so that changing the option shows what it does
-- (tools/tests/preview-values.lua checks this). Where an option's Off means that nothing appears, draw Preview.Hidden.
--
-- Objects are kept by id and reused, so redrawing never leaks frames.
local _, ns = ...
local L = ns.L

local Preview = {}
ns.Preview = Preview

local function atlas(texture, name)
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) then
        texture:SetAtlas(name)
        return true
    end
    return false
end

-- Canvas -------------------------------------------------------------------------------------
local Canvas = {}
Canvas.__index = Canvas

-- how each kind of piece is made; any other kind is a child frame of that type
local MAKE = {
    Texture = function(frame, _, layer) return frame:CreateTexture(nil, layer or "ARTWORK") end,
    FontString = function(frame) return frame:CreateFontString(nil, "OVERLAY") end,
}
local function makeFrame(frame, kind) return CreateFrame(kind or "Frame", nil, frame) end

-- the piece called `id`, made on first use and handed back reset: shown, opaque and unplaced
function Canvas:Object(id, kind, layer)
    local pieces = self.objects
    pieces[id] = pieces[id] or (MAKE[kind] or makeFrame)(self.frame, kind, layer)
    local piece = pieces[id]
    piece:Show()
    piece:SetAlpha(1)
    piece:ClearAllPoints()
    return piece
end

-- a rectangle of plain colour; x, y from the canvas's top left
function Canvas:Fill(id, x, y, w, h, r, g, b, a, layer)
    local t = self:Object(id, "Texture", layer or "BACKGROUND")
    t:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -y)
    t:SetSize(w, h)
    t:SetColorTexture(r, g, b, a or 1)
    return t
end

-- a 1px outline round a rectangle
function Canvas:Outline(id, x, y, w, h, r, g, b, a)
    self:Fill(id .. ".t", x, y, w, 1, r, g, b, a, "BORDER")
    self:Fill(id .. ".b", x, y + h - 1, w, 1, r, g, b, a, "BORDER")
    self:Fill(id .. ".l", x, y, 1, h, r, g, b, a, "BORDER")
    self:Fill(id .. ".r", x + w - 1, y, 1, h, r, g, b, a, "BORDER")
end

-- text in one of Organon's font roles; justify LEFT (default), RIGHT (x is then the right edge) or CENTER
function Canvas:Text(id, text, x, y, role, color, justify)
    local t = self:Object(id, "FontString")
    t:SetFontObject(_G[ns.Fonts.Get(role or "small")])
    t:SetText(text or "")
    t:SetJustifyH(justify or "LEFT")
    if justify == "RIGHT" then t:SetPoint("TOPRIGHT", self.frame, "TOPLEFT", x, -y)
    elseif justify == "CENTER" then t:SetPoint("TOP", self.frame, "TOPLEFT", x, -y)
    else t:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -y) end
    if color then t:SetTextColor(color[1], color[2], color[3], color[4] or 1) end
    return t
end

function Canvas:Atlas(id, name, x, y, w, h, layer)
    local t = self:Object(id, "Texture", layer or "ARTWORK")
    t:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, -y)
    t:SetSize(w, h)
    t:SetVertexColor(1, 1, 1, 1)
    if not atlas(t, name) then t:Hide() return nil end
    return t
end

function Canvas:Reset()
    for _, object in pairs(self.objects) do object:Hide() end
end

-- New(draw) -> a preview for an option's info. draw(canvas) draws and returns the height it used.
function Preview.New(draw)
    local preview = { draw = draw }
    -- Window.lua calls Render(host) each time the option is pointed at; returns the frame and its height
    function preview:Render(host)
        if not self.canvas then
            local frame = CreateFrame("Frame", nil, host)
            frame:SetPoint("TOP", host, "TOP", 0, 0)
            frame:EnableMouse(false)
            self.canvas = setmetatable({ frame = frame, objects = {} }, Canvas)
        end
        local canvas = self.canvas
        canvas.width = host:GetWidth() or 250
        if canvas.width < 50 then canvas.width = 250 end
        canvas.frame:SetWidth(canvas.width)
        canvas:Reset()
        local ok, height = pcall(self.draw, canvas)
        if not ok then
            canvas:Reset()
            if geterrorhandler then geterrorhandler()(height) end
            height = 0
        end
        height = math.max(1, math.ceil(tonumber(height) or 0))
        canvas.frame:SetHeight(height)
        canvas.frame:Show()
        return canvas.frame, height
    end
    return preview
end

-- Samples ------------------------------------------------------------------------------------
local MENU_BG = { 0.03, 0.03, 0.03, 0.95 }
local MENU_EDGE = { 0.32, 0.30, 0.27, 1 }
local GOLD = { 1, 0.82, 0 }
local WHITE = { 1, 1, 1 }
local GREY = { 0.55, 0.55, 0.55 }
local MENU_ROW = 20

-- the place of something that is not shown with the option as it is now
function Preview.Hidden(canvas, id, x, y, w, h)
    canvas:Outline(id .. ".edge", x, y, w, h, 0.5, 0.5, 0.5, 0.3)
    canvas:Text(id .. ".text", L["Hidden"], x + w / 2, y + h / 2 - 6, "small", GREY, "CENTER")
    return y + h
end

-- One of Blizzard's dropdown menus (the gear menu, a filter menu) as the game draws it: a dark box with a thin
-- grey edge, an optional gold title, rows with square checkboxes or round radios, submenu arrows and dividers.
-- spec = { title, width, rows = { { text, kind = "check" | "radio" | "submenu" | "button" | "divider",
--          checked, value (grey text at the right of a submenu), hot (lit as if pointed at) } } }
-- Draws it centred on the canvas at y; returns the y under it.
function Preview.Menu(canvas, id, y, spec)
    local w = math.min(spec.width or 210, canvas.width)
    local x = math.floor((canvas.width - w) / 2)
    local top = y
    local cy = 8
    if spec.title then
        canvas:Text(id .. ".title", spec.title, x + 12, y + cy, "heading", GOLD)
        cy = cy + MENU_ROW
    end
    for i, row in ipairs(spec.rows) do
        local rid = id .. ".row" .. i
        if row.kind == "divider" then
            canvas:Fill(rid, x + 10, y + cy + 4, w - 20, 1, MENU_EDGE[1], MENU_EDGE[2], MENU_EDGE[3], 1, "ARTWORK")
            cy = cy + 9
        else
            if row.hot then canvas:Fill(rid .. ".hot", x + 4, y + cy - 1, w - 8, MENU_ROW, 1, 1, 1, 0.10, "BORDER") end
            local tx = x + 12
            if row.kind == "check" or row.kind == "radio" then
                local box = canvas:Atlas(rid .. ".box", row.kind == "radio" and "common-dropdown-tickradial" or "checkbox-minimal",
                    x + 10, y + cy + 1, 14, 14)
                if not box then canvas:Outline(rid .. ".boxline", x + 10, y + cy + 1, 14, 14, 0.5, 0.5, 0.5, 1) end
                if row.checked then
                    local mark = canvas:Atlas(rid .. ".mark", "checkmark-minimal", x + 10, y + cy + 1, 14, 14, "OVERLAY")
                    if not mark then canvas:Fill(rid .. ".markfill", x + 14, y + cy + 5, 6, 6, GOLD[1], GOLD[2], GOLD[3], 1, "OVERLAY") end
                end
                tx = x + 30
            end
            canvas:Text(rid .. ".text", row.text, tx, y + cy + 3, "small", row.disabled and GREY or WHITE)
            if row.kind == "submenu" then
                if row.value then canvas:Text(rid .. ".value", row.value, x + w - 24, y + cy + 3, "small", GREY, "RIGHT") end
                canvas:Text(rid .. ".arrow", ">", x + w - 12, y + cy + 3, "small", WHITE, "RIGHT")
            end
            cy = cy + MENU_ROW
        end
    end
    local h = cy + 6
    canvas:Fill(id .. ".bg", x, top, w, h, MENU_BG[1], MENU_BG[2], MENU_BG[3], MENU_BG[4])
    canvas:Outline(id .. ".edge", x, top, w, h, MENU_EDGE[1], MENU_EDGE[2], MENU_EDGE[3], 1)
    return top + h
end
