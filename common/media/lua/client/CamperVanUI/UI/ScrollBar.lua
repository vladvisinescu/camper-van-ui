require "ISUI/ISPanel"
local Theme = require "CamperVanUI/UI/Theme"
local ScrollBar = ISPanel:derive("CamperVanUIScrollBar")

-- One geometry for painting, hit testing and dragging; no framework textures.
function ScrollBar:thumb()
    local extent, viewport = self.parent:getScrollHeight(), self.parent.height
    local track = math.max(0, self.height - 4)
    if extent <= viewport or track <= 0 then return nil end
    local height = math.min(track, math.max(20, track * viewport / extent))
    local travel = track - height
    return 2 + travel * (-self.parent:getYScroll() / (extent - viewport)), height, travel
end

function ScrollBar:seek(top)
    local _, _, travel = self:thumb()
    if not travel or travel <= 0 then return end
    local fraction = math.max(0, math.min(1, (top - 2) / travel))
    self.parent:setYScroll(-fraction * (self.parent:getScrollHeight() - self.parent.height))
end

function ScrollBar:onMouseDown(x, y)
    local top, height, travel = self:thumb()
    if not top or travel <= 0 or x < 0 or x >= self.width or y < 0 or y >= self.height then return false end
    self.grabY = y >= top and y < top + height and y - top or height / 2
    self:setCapture(true)
    self:seek(y - self.grabY)
    return true
end

function ScrollBar:onMouseMove()
    if self.grabY then self:seek(self:getMouseY() - self.grabY) end
end
function ScrollBar:onMouseMoveOutside() self:onMouseMove() end
function ScrollBar:onMouseUp()
    local captured = self.grabY ~= nil
    self.grabY = nil
    self:setCapture(false)
    return captured
end
function ScrollBar:onMouseUpOutside() return self:onMouseUp() end
function ScrollBar:onMouseWheel(delta) return self.parent:onMouseWheel(delta) end

function ScrollBar:prerender()
    local top, height = self:thumb()
    if not top then return end
    local c = self.grabY and Theme.amber or Theme.dim
    self:drawRect(3, 2, self.width - 6, self.height - 4, 1, .06, .12, .07)
    self:drawRect(4, top, self.width - 8, height, 1, c[1], c[2], c[3])
end

return ScrollBar
