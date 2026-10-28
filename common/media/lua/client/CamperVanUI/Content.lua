require "ISUI/ISPanel"
local ScrollBar = require "CamperVanUI/UI/ScrollBar"
local Theme = require "CamperVanUI/UI/Theme"
local FONT = Theme.font
local TITLE_FONT = Theme.inspectorTitleFont
local INK = Theme.inspector
local PAD, GAP = 8, 6

-- Native child scrolling moves the canvas once; the action dock is a sibling.
local Content = ISPanel:derive("CamperVanUIContent")
local Canvas = ISPanel:derive("CamperVanUIContentCanvas")
function Content:new(x, y, width, height)
    local o = ISPanel.new(self, x, y, width, height)
    o.keepOnScreen = false
    return o
end

local function wrap(text, width, font)
    local lines, line = {}, ""
    for word in tostring(text):gmatch("%S+") do
        local nextLine = line == "" and word or line .. " " .. word
        if line ~= "" and getTextManager():MeasureStringX(font, nextLine) > width then
            lines[#lines + 1], line = line, word
        else line = nextLine end
    end
    if line ~= "" then lines[#lines + 1] = line end
    return lines
end

function Canvas:tileAt(x, y)
    local visibleY = y + self.owner:getYScroll()
    if x < 0 or x >= self.width or visibleY < 0 or visibleY >= self.owner.height then return nil end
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
function Canvas:onMouseWheel(delta) return self.owner:onMouseWheel(delta) end

function Canvas:prerender()
    local lineHeight = getTextManager():getFontHeight(FONT) + 1
    local titleHeight = getTextManager():getFontHeight(TITLE_FONT) + 1
    for index, tile in ipairs(self.rows or {}) do
        local x, y, w, h = tile.x, tile.y, tile.width, tile.height
        local focused = self.owner.selectedTile == index or self.hoveredTile == index
        if not tile.discreet then
        self:drawRect(x, y, w, h, 1, .025, .055, .035)
        if focused then self:drawRectBorder(x,y,w,h,1,.85,.55,.24)
        else
            for offset=0,w-1,9 do self:drawRect(x+offset,y+h-1,math.min(3,w-offset),1,1,INK.rule[1],INK.rule[2],INK.rule[3]) end
        end
        end
        local textY = y + PAD
        local titleColor = INK[tile.tone] or INK.title
        for _, line in ipairs(tile.titleLines) do
            self:drawText(line, x + PAD, textY, titleColor[1], titleColor[2], titleColor[3], 1, TITLE_FONT)
            textY = textY + titleHeight
        end
        if tile.inlineStatus then
            local c = INK[tile.statusTone] or INK.text
            self:drawTextRight(tile.lines[1], x + w - PAD, y + PAD, c[1], c[2], c[3], 1, FONT)
        else
            textY = textY + 3
            for n, line in ipairs(tile.lines) do
                local c = INK[tile.lineTones[n]] or INK.text
                self:drawText(line, x + PAD, textY, c[1], c[2], c[3], 1, FONT)
                textY = textY + lineHeight
            end
        end
        if tile.fraction then
            self:drawRect(x + PAD, y + h - 10, w - PAD*2, 3, 1, .08, .14, .09)
            self:drawRect(x + PAD, y + h - 10, (w - PAD*2) * math.max(0, math.min(1, tile.fraction)), 3, 1, .48, .82, .47)
        end
    end
end

function Content:createChildren()
    ISPanel.createChildren(self)
    self.background = false
    -- createChildren runs after native instantiation; these setters need Java.
    self:setScrollChildren(true)
    self.canvas = Canvas:new(0, 0, self.width - 14, 1)
    self.canvas:initialise()
    self.canvas.background = false
    self.canvas.owner = self
    self:addChild(self.canvas)
    self.canvas:setScrollWithParent(true)
    self.scrollbar = ScrollBar:new(self.width - 14, 0, 14, self.height)
    self.scrollbar:initialise()
    self:addChild(self.scrollbar)
    self.scrollbar:setScrollWithParent(false)
    self.scrollbar:setVisible(false)
end

function Content:updateScroll()
    self:setYScroll(self:getYScroll()) -- Native setter clamps after extent/height changes.
    self.scrollbar:setX(self.width - 14)
    self.scrollbar:setHeight(self.height)
    local overflow = self:getScrollHeight() > self.height
    if not overflow then self.scrollbar:onMouseUpOutside() end
    self.scrollbar:setVisible(overflow)
end

function Content:setHeight(height)
    ISPanel.setHeight(self, height)
    if self.canvas then self:updateScroll() end
end

function Content:setWidth(width)
    ISPanel.setWidth(self, width)
    if self.canvas then self:setRows(self.canvas.rows or {}, self.columns) end
end

function Content:onResize()
    ISPanel.onResize(self)
    if self.canvas then self:setRows(self.canvas.rows or {}, self.columns) end
end

function Content:cancelPointer()
    self.canvas.pressedTile, self.canvas.hoveredTile = nil, nil
    self.scrollbar:onMouseUpOutside()
end

function Content:resetScroll()
    self:cancelPointer()
    self:setYScroll(0)
end

function Content:onMouseWheel(delta)
    self:setYScroll(self:getYScroll() - delta * 32)
    return true
end

function Content:prerender()
    self:updateScroll()
    self:setStencilRect(0, 0, self.width, self.height)
end

function Content:render()
    self:clearStencilRect()
end

function Content:setRows(rows, columns)
    columns = columns or 3
    self.columns = columns
    self.canvas:setWidth(self.width - 14)
    local gap, y = GAP, 0
    local width = math.floor((self.canvas.width - (columns - 1) * gap) / columns)
    local lineHeight = getTextManager():getFontHeight(FONT) + 1
    local titleHeight = getTextManager():getFontHeight(TITLE_FONT) + 1
    local first = 1
    while first <= #rows do
        local index, occupied, height = first, 0, 0
        while index <= #rows do
            local tile = rows[index]
            local span = math.min(columns, tile.span or 1)
            if occupied + span > columns then break end
            local tileWidth = width * span + gap * (span - 1)
            tile.titleLines = wrap(tile.title, tileWidth - PAD*2, TITLE_FONT)
            tile.lines, tile.lineTones = {}, {}
            for n, text in ipairs(tile.detailLines or {tile.detail or ""}) do
                for _, line in ipairs(wrap(text, tileWidth - PAD*2, FONT)) do
                    tile.lines[#tile.lines + 1] = line
                    tile.lineTones[#tile.lines] = n == 1 and tile.statusTone or "text"
                end
            end
            tile.inlineStatus = tile.inline and #tile.titleLines == 1 and #tile.lines == 1
                and getTextManager():MeasureStringX(TITLE_FONT, tile.titleLines[1])
                    + getTextManager():MeasureStringX(FONT, tile.lines[1]) + 12 <= tileWidth - PAD*2
            local textHeight = tile.inlineStatus and math.max(titleHeight, lineHeight)
                or titleHeight * #tile.titleLines + (#tile.lines > 0 and 3 or 0) + lineHeight * #tile.lines
            height = math.max(height, tile.compact and 40 or 96,
                PAD*2 + textHeight + (tile.fraction and 10 or 0))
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

function Content:selectTile(index, fromBottom)
    self.selectedTile = index
    local tile = index and self.canvas.rows[index]
    if not tile then return end
    local scroll = self:getYScroll()
    if tile.height > self.height then
        scroll = fromBottom and self.height - tile.y - tile.height or -tile.y
    elseif tile.y + scroll < 0 then scroll = -tile.y
    elseif tile.y + tile.height + scroll > self.height then scroll = self.height - tile.y - tile.height end
    self:setYScroll(math.min(0, math.max(self.height - self:getScrollHeight(), scroll)))
    self:updateScroll()
end

-- Read an oversized row in bounded steps before navigation leaves it.
function Content:scrollTile(delta)
    local tile = self.selectedTile and self.canvas.rows[self.selectedTile]
    if not tile or tile.height <= self.height then return false end
    local scroll = self:getYScroll()
    local top, bottom = -tile.y, self.height - tile.y - tile.height
    if (delta > 0 and scroll <= bottom) or (delta < 0 and scroll >= top) then return false end
    self:setYScroll(math.max(bottom, math.min(top, scroll - delta * math.min(48, self.height))))
    self:updateScroll()
    return true
end

return Content
