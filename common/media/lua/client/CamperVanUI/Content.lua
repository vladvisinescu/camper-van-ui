require "ISUI/ISPanel"
require "neatui_framework/scrollview/niscrollbar"
require "neatui_framework/scrollview/niscrollview"

-- The NeatUI viewport scrolls tiles independently of the action dock.
local Content = NIScrollView:derive("CamperVanUIContent")
local Canvas = ISPanel:derive("CamperVanUIContentCanvas")
local function wrap(text, width)
    local lines, line = {}, ""
    for word in tostring(text):gmatch("%S+") do
        local nextLine = line == "" and word or line .. " " .. word
        if line ~= "" and getTextManager():MeasureStringX(UIFont.Small, nextLine) > width then
            lines[#lines + 1], line = line, word
        else line = nextLine end
    end
    if line ~= "" then lines[#lines + 1] = line end
    return lines
end

function Canvas:tileAt(x, y)
    for index, tile in ipairs(self.rows or {}) do
        if x >= tile.x and x < tile.x + tile.width and y >= tile.y and y < tile.y + tile.height then
            return index
        end
    end
end

function Canvas:onMouseDown(x, y)
    self.pressedTile = self:tileAt(x, y)
    return self.pressedTile ~= nil
end

function Canvas:onMouseUp(x, y)
    local index = self:tileAt(x, y)
    local pressed = self.pressedTile
    self.pressedTile = nil
    if index and index == pressed and self.owner.onTile then self.owner.onTile(index) end
    return index ~= nil
end

function Canvas:onMouseDownOutside() self.pressedTile = nil end
function Canvas:onMouseUpOutside() self.pressedTile = nil end
function Canvas:onMouseMove() self.hoveredTile = self:tileAt(self:getMouseX(), self:getMouseY()) end
function Canvas:onMouseMoveOutside() self.hoveredTile = nil end

function Canvas:prerender()
    local lineHeight = getTextManager():getFontHeight(UIFont.Small) + 4
    for index, tile in ipairs(self.rows or {}) do
        local x, y, w, h = tile.x, tile.y, tile.width, tile.height
        local focused = self.owner.selectedTile == index or self.hoveredTile == index
        local missing = tile.missing
        local shade = missing and 0.09 or 0.13
        if not tile.discreet then
        self:drawRect(x, y, w, h, 0.96, shade, shade + 0.01, shade + 0.02)
        self:drawRectBorder(x, y, w, h, 1, focused and 0.85 or 0.28, focused and 0.62 or 0.30, focused and 0.34 or 0.32)
        self:drawRect(x, y, w, 3, 1, missing and 0.32 or 0.78, missing and 0.34 or 0.53, missing and 0.36 or 0.28)
        end
        local textY = y + 14
        for _, line in ipairs(tile.titleLines) do
            local brightness = missing and 0.68 or 0.95
            self:drawText(line, x + 12, textY, brightness, brightness, brightness, 1, UIFont.Small)
            textY = textY + lineHeight
        end
        textY = textY + 6
        for _, line in ipairs(tile.lines) do
            self:drawText(line, x + 12, textY, 0.67, 0.72, 0.76, 1, UIFont.Small)
            textY = textY + lineHeight
        end
        if tile.fraction then
            self:drawRect(x + 12, y + h - 16, w - 24, 5, 1, 0.22, 0.25, 0.28)
            self:drawRect(x + 12, y + h - 16, (w - 24) * math.max(0, math.min(1, tile.fraction)), 5, 1, 0.78, 0.53, 0.28)
        end
    end
end

function Content:createChildren()
    NIScrollView.createChildren(self)
    self.canvas = Canvas:new(0, 0, self.width - 14, 1)
    self.canvas:initialise()
    self.canvas.background = false
    self.canvas.owner = self
    self:addScrollChild(self.canvas)
end

function Content:setRows(rows, columns)
    columns = columns or 3
    local gap, y = 10, 0
    local width = math.floor((self.canvas.width - (columns - 1) * gap) / columns)
    local lineHeight = getTextManager():getFontHeight(UIFont.Small) + 4
    local first = 1
    while first <= #rows do
        local index, occupied, height = first, 0, 0
        while index <= #rows do
            local tile = rows[index]
            local span = math.min(columns, tile.span or 1)
            if occupied + span > columns then break end
            local tileWidth = width * span + gap * (span - 1)
            tile.titleLines = wrap(tile.title, tileWidth - 24)
            tile.lines = {}
            for _, text in ipairs(tile.detailLines or {tile.detail or ""}) do
                for _, line in ipairs(wrap(text, tileWidth - 24)) do tile.lines[#tile.lines + 1] = line end
            end
            height = math.max(height, tile.compact and 90 or 160,
                42 + lineHeight * (#tile.titleLines + #tile.lines) + (tile.fraction and 12 or 0))
            tile.x, tile.y, tile.width = occupied * (width + gap), y, tileWidth
            occupied, index = occupied + span, index + 1
        end
        for n = first, index - 1 do rows[n].height = height end
        y, first = y + height + gap, index
    end
    self.canvas.rows = rows
    self.canvas:setHeight(math.max(0, y - gap))
    self:setScrollHeight(self.canvas.height)
    self:updateScroll()
end

function Content:selectTile(index)
    self.selectedTile = index
    local tile = index and self.canvas.rows[index]
    if not tile then return end
    self.smoothScrollY, self.smoothScrollTargetY = nil, nil
    local scroll = self:getYScroll()
    if tile.y + scroll < 0 then scroll = -tile.y
    elseif tile.y + tile.height + scroll > self.height then scroll = self.height - tile.y - tile.height end
    self:setYScroll(math.min(0, math.max(self.height - self:getScrollHeight(), scroll)))
    self:updateScroll()
end

return Content
