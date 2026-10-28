require "ISUI/ISPanelJoypad"
local Content = require "CamperVanUI/Content"
require "ISUI/ISButton"
require "neatui_framework/ui/ni_squarebutton"
local Definitions = require "CamperVanUI/Definitions"
local Snapshot = require "CamperVanUI/VehicleSnapshot"
local Equipment = require "CamperVanUI/Equipment"
local Service = require "CamperVanUI/Service"
local Actions = require "CamperVanUI/Actions"
local RoomPanel = require "CamperVanUI/Room/Panel"
local SleepView = require "CamperVanUI/Room/SleepView"

local Window = ISPanelJoypad:derive("CamperVanUIWindow")
Window.instances = {}

function Window:new(player, vehicle)
    local number = player:getPlayerNum()
    local width = math.min(1000, getPlayerScreenWidth(number) - 32)
    local height = math.min(700, getPlayerScreenHeight(number) - 32)
    local x = getPlayerScreenLeft(number) + (getPlayerScreenWidth(number) - width) / 2
    local y = getPlayerScreenTop(number) + (getPlayerScreenHeight(number) - height) / 2
    local o = ISPanelJoypad.new(self, x, y, width, height)
    o.player, o.vehicle, o.playerNum = player, vehicle, number
    o.section = 1
    o.backgroundColor = {r = 0.07, g = 0.08, b = 0.09, a = 0.97}
    o.borderColor = {r = 0.4, g = 0.43, b = 0.45, a = 1}
    o.moveWithMouse = true
    return o
end

function Window:createChildren()
    ISPanelJoypad.createChildren(self)
    self.tabs = {}
    for index, section in ipairs(Definitions.sections) do
        local icon = getTexture(section.icon) or getTexture("media/ui/vehicles/vehicle_repair.png")
        local button = NI_SquareButton:new(18 + (index - 1) * 66, 50, 42, icon, self, Window.onTab)
        button.section = index
        button.tooltip = section.name
        button:initialise()
        self:addChild(button)
        self.tabs[index] = button
    end
    self.closeButton = NI_SquareButton:new(self.width - 56, 14, 36,
        getTexture("media/ui/vehicles/vehicle_exit.png"), self, Window.close)
    self.closeButton.tooltip = "Close (Escape / B)"
    self.closeButton:initialise()
    self:addChild(self.closeButton)

    self.body = Content:new(18, 128, self.width - 36, self.height - 170)
    if self.width >= 850 then
        local detailsWidth = math.max(280, math.floor(self.width * .33))
        local roomWidth = self.width - detailsWidth - 54
        self.roomPanel = RoomPanel:new(18, 128, roomWidth, self.height - 170)
        self.roomPanel:initialise()
        self.roomPanel.onSelect = function(key) self:onRoom(key) end
        self:addChild(self.roomPanel)
        self.body:setX(roomWidth + 36)
        self.body:setWidth(detailsWidth)
    end
    self.body:initialise()
    self:addChild(self.body)
    self.body.onTile = function(index) self:onTile(index) end
    self.actionButtons = {}
    for index = 1, 15 do
        local button = ISButton:new(18, 0, 228, 28,
            "", self, Window.onAction)
        button:initialise()
        self:addChild(button)
        self.actionButtons[index] = button
    end
    self.selectedAction = 1
    self:refresh()
    self:setWantKeyEvents(true)
end

function Window:onTab(button)
    self.section = button.section
    self.focusedRoom = nil
    self.focusedTile = nil
    self.body:resetScroll()
    self:refresh()
end

function Window:refresh()
    local snapshot = Snapshot.read(self.player, self.vehicle)
    if not snapshot then self:close(); return end
    local section = Definitions.sections[self.section].name
    for index, button in ipairs(self.tabs) do button:setActive(index == self.section) end
    self.vehicleName = snapshot.name
    local remaining, totalCapacity, hasStorage = 0, 0, false
    for _, storage in ipairs(snapshot.storage or {{used=snapshot.used, capacity=snapshot.capacity}}) do
        if storage.capacity and storage.used then
            remaining = remaining + math.max(0, storage.capacity - storage.used)
            totalCapacity = totalCapacity + storage.capacity
            hasStorage = true
        end
    end
    self.storageText = hasStorage and string.format("Storage: %.1f free / %.0f total", remaining, totalCapacity) or "Storage unavailable"
    local rows = {}
    if section == "Overview" then
        local condition = snapshot.generalCondition
        rows[#rows + 1] = {title="Vehicle condition", compact=true,
            detail=condition and string.format("%.0f%% overall", condition) or "Unavailable",
            fraction=condition and condition / 100}
        local installed = {}
        for _, module in ipairs(Definitions.modules) do
            local state = snapshot.equipment[module.key]
            if state.installed then
                local value = state.conditionPercent
                installed[#installed + 1] = module.name .. "  /  " ..
                    (value and string.format("%.0f%%", value) or tostring(state.condition))
            end
        end
        rows[#rows + 1] = {title="Installed components", span=2, compact=true, discreet=true,
            detailLines=#installed > 0 and installed or {"None installed"}}
    end
    for _, module in ipairs(Definitions.modules) do
        local key, state = module.key, snapshot.equipment[module.key]
        if section == module.section then
            local status = state.unconfigured and "Needs setup" or not state.installed and "Not installed" or
                state.status or (state.condition <= 0 and "Damaged" or state.active and "Running" or "Ready")
            local detail, fraction = status, nil
            local missing = not state.installed and not state.unconfigured
            if missing then
                local reason
                if key == "bed" and snapshot.nativeBeds then reason = "Install original beds through vehicle mechanics."
                else reason = Service.reason(self.player, self.vehicle, key, "install", Actions.item(self.player, key, "install")) end
                detail = detail .. ". " .. module.detail .. " " ..
                    (key == "water" and "" or Equipment.modules[key].cost .. " cargo. ") .. (reason or "Select to install.")
            elseif state.unconfigured then
                detail = detail .. ". Remove and reinstall outside."
            else
                detail = detail .. ". Condition " .. state.condition .. ". "
                if key == "generator" then
                    detail = detail .. string.format("Vehicle fuel %.1f L. Reserve %.1f L. Vehicle fuel first.", snapshot.tankFuel, snapshot.reserveFuel)
                elseif state.charge then
                    fraction = state.charge
                    detail = detail .. string.format("Charge %.0f%%.", fraction * 100)
                elseif key == "water" and snapshot.water then
                    local water = snapshot.water
                    fraction = water.capacity > 0 and water.amount / water.capacity or 0
                    detail = detail .. string.format("%.1f / %.0f L. %s. Underbody tank.", water.amount, water.capacity,
                        water.amount <= 0 and "Empty" or water.clean and "Clean" or "Tainted")
                elseif key == "rain" then
                    detail = detail .. (state.reason or "Fixed roof collection kit.") .. " Rainwater contaminates clean tank water."
                elseif key == "microwave" then
                    detail = detail .. "Power: " .. (snapshot.source or "No power") .. ". "
                    if state.active then
                        fraction = 1 - state.remaining / 10
                        detail = detail .. string.format("%.1f minutes remaining. Switch off before moving food.", state.remaining)
                    else detail = detail .. "Load food through Food inventory." end
                elseif key == "bed" then
                    detail = detail .. (Actions.sleepReason(self.player, self.vehicle) or "Ready to sleep.")
                elseif state.reason then detail = detail .. state.reason end
            end
            rows[#rows + 1] = {key=key, title=module.name, detail=detail, fraction=fraction,
                missing=not state.installed, installable=missing and not (key == "bed" and snapshot.nativeBeds)}
        end
    end
    if #rows == 0 then rows[1] = {title="All components installed", detail="Manage equipment in the facility tabs."} end
    self.tileRows = rows
    if self.focusedTile and self.focusedTile > #rows then self.focusedTile = #rows end
    self:refreshActions(snapshot, section)
    if self.roomPanel then
        self.roomPanel:setHeight(self.body.height)
        self.roomPanel:setSnapshot(snapshot)
    end
    self.body:setRows(rows, self.roomPanel and 1 or ((section == "Power" or section == "Overview") and 3 or 2))
    self.body.selectedTile = self.focusedTile
    self.nextRefresh = getTimestampMs() + 1000
end

function Window:update()
    ISPanelJoypad.update(self)
    if not Snapshot.accessible(self.player, self.vehicle) then
        self:close()
    elseif not self.nextRefresh or getTimestampMs() >= self.nextRefresh then
        self:refresh()
    end
end

function Window:prerender()
    ISPanelJoypad.prerender(self)
    self:drawText(self.vehicleName or "CAMPER VAN UI", 18, 16, 0.95, 0.95, 0.95, 1, UIFont.Medium)
    for index, section in ipairs(Definitions.sections) do
        self:drawText(section.name, 18 + (index - 1) * 66, 97, 0.8, 0.8, 0.8, 1, UIFont.Small)
    end
    self:drawTextRight(self.storageText or "", self.width - 18, 97,
        0.65, 0.68, 0.7, 1, UIFont.Small)
    self:drawText(self.roomPanel and self.section == 1 and
        "Left/Right: tabs   Up/Down: room   Enter/A: inspect   Esc/B: close" or
        "Left/Right: tabs   Up/Down: tiles   Tab/X: actions   Enter/A: use   Esc/B: close",
        18, self.height - 30, 0.65, 0.68, 0.7, 1, UIFont.Small)
end

-- Inspecting a room slot is presentation-only. Installation and facility use
-- remain deliberate second actions through the existing validated controls.
function Window:onRoom(key)
    for _,module in ipairs(Definitions.modules) do
        if module.key == key then
            for index,section in ipairs(Definitions.sections) do
                if section.name == module.section then self.section = index; break end
            end
            self.focusedRoom = nil
            self.body:resetScroll()
            self:refresh()
            for index,row in ipairs(self.tileRows) do
                if row.key == key then
                    self.focusedTile = index
                    self.body:selectTile(index)
                    break
                end
            end
            if self.roomPanel then self.roomPanel.selectedKey = key end
            return
        end
    end
end

function Window:refreshActions(snapshot, section)
    local entries = {}
    local function add(key, operation, label)
        entries[#entries + 1] = {key = key, operation = operation, label = label}
    end
    for _, module in ipairs(Definitions.modules) do
        if module.section == section then
            local key = module.key
            if key == "bed" and snapshot.nativeBeds then
                if snapshot.inside then add(key, "sleep", "Sleep on current bed") end
            elseif not snapshot.inside then
                local state = snapshot.equipment[key]
                if state.installed or state.unconfigured then
                    add(key, "remove", "Remove " .. module.name)
                    if state.installed and state.condition < 100 then add(key, "repair", "Repair " .. module.name) end
                else add(key, "install", "Install " .. module.name) end
            elseif key == "bed" then add(key, "sleep", "Sleep")
            end
        end
    end
    if section == "Power" then
        if snapshot.inside then add("generator", snapshot.equipment.generator.active and "stop" or "start", snapshot.equipment.generator.active and "Stop generator" or "Start generator")
        else add("generator", "refuel", "Refuel generator") end
    elseif section == "Cooking" then
        add("microwave", snapshot.equipment.microwave.active and "stop" or "start", snapshot.equipment.microwave.active and "Stop microwave" or "Start 10-minute cycle")
        add("microwave", "inventory", "Food inventory")
    elseif section == "Water" and snapshot.inside then
        add("water", "fill", "Fill tank")
        add("water", "draw", "Fill empty bottle")
        add("water", "wash", "Wash yourself")
        add("rain", snapshot.rainEnabled and "disable" or "enable", snapshot.rainEnabled and "Disable rain collection" or "Enable rain collection")
    end
    local columns = self.width < 700 and 2 or 3
    local gap, buttonHeight = 8, 30
    local buttonWidth = math.floor((self.width - 36 - (columns - 1) * gap) / columns)
    local rows = math.ceil(#entries / columns)
    local dockTop = self.height - 42 - rows * (buttonHeight + gap)
    self.body:setHeight(dockTop - self.body.y - (rows > 0 and 10 or 0))
    self.actionCount = math.max(1, #entries)
    self.selectedAction = math.min(self.selectedAction or 1, self.actionCount)
    for index, button in ipairs(self.actionButtons) do
        local entry = entries[index]
        button:setVisible(entry ~= nil)
        button.operation = entry and entry.operation
        if entry then
            button:setX(18 + ((index - 1) % columns) * (buttonWidth + gap))
            button:setY(dockTop + math.floor((index - 1) / columns) * (buttonHeight + gap))
            button:setWidth(buttonWidth)
            button:setHeight(buttonHeight)
            button.key = entry.key
            local reason, item
            if entry.operation == "sleep" then reason = Actions.sleepReason(self.player, self.vehicle)
            elseif entry.operation == "inventory" then
                if not snapshot.equipment.microwave.installed then reason = "Install a microwave first."
                elseif not Service.microwaveAccessible(self.player, self.vehicle) then reason = "Park and access the camper door." end
            else
                item = Actions.item(self.player, entry.key, entry.operation)
                reason = Service.reason(self.player, self.vehicle, entry.key, entry.operation, item)
            end
            local label = entry.label
            if item and (entry.operation == "fill" or entry.operation == "draw" or entry.operation == "refuel") then
                label = label .. ": " .. item:getDisplayName()
            end
            local title = (index == self.selectedAction and "> " or "") .. entry.label
            while #title > 3 and getTextManager():MeasureStringX(UIFont.Small, title) > buttonWidth - 20 do
                title = title:sub(1, -5) .. "..."
            end
            button:setTitle(title)
            button:setEnable(reason == nil)
            button.tooltip = reason or (entry.key == "rain" and entry.operation == "enable"
                and "Enable fixed roof collection. Rainwater contaminates clean tank water." or label)
        end
    end
end

function Window:onAction(button)
    if not button or not button.operation or not button.enable then return end
    if button.operation == "sleep" then
        local section = self.section
        self:close()
        if Actions.sleep(self.player, self.vehicle) then
            SleepView.watch(self.player,self.vehicle,function()
                if not Window.instances[self.playerNum] and Snapshot.accessible(self.player,self.vehicle) then
                    Window.toggle(self.player,self.vehicle)
                    local restored = Window.instances[self.playerNum]
                    if restored then restored.section = section; restored:refresh() end
                end
            end)
        end
    elseif button.operation == "inventory" then
        self:close()
        Actions.inventory(self.player, self.vehicle)
    else
        Actions.run(self.player, self.vehicle, button.key, button.operation)
    end
end

function Window:onTile(index)
    local tile = self.tileRows and self.tileRows[index]
    if not tile or not tile.key then return end
    self.focusedTile = index
    self.body:selectTile(index)
    -- Run through the same timed action and authority checks as the dock.
    if tile.installable then
        Actions.run(self.player, self.vehicle, tile.key, "install")
    else
        for i, button in ipairs(self.actionButtons) do
            if button.operation and button.key == tile.key then
                self.selectedAction = i
                self.focusedTile = nil
                break
            end
        end
    end
    self:refresh()
end

function Window:cycleTile(delta)
    if self.section == 1 and self.roomPanel and self.roomPanel.scene then
        local nodes = self.roomPanel.scene.nodes
        self.focusedRoom = ((self.focusedRoom or (delta > 0 and 0 or #nodes+1)) - 1 + delta) % #nodes + 1
        self.focusedTile = nil
        self.roomPanel.selectedKey = nodes[self.focusedRoom].key
        return
    end
    self.focusedRoom = nil
    local count = #(self.tileRows or {})
    if count == 0 then return end
    local index = self.focusedTile or (delta > 0 and 0 or count + 1)
    for _ = 1, count do
        index = (index - 1 + delta) % count + 1
        if self.tileRows[index].key then
            self.focusedTile = index
            self.body:selectTile(index)
            if self.roomPanel then self.roomPanel.selectedKey = self.tileRows[index].key end
            return
        end
    end
end

function Window:activateSelection()
    if self.focusedRoom and self.roomPanel then
        local node = self.roomPanel.scene.nodes[self.focusedRoom]
        if node then self:onRoom(node.key) end
    elseif self.focusedTile then self:onTile(self.focusedTile)
    else self:onAction(self.actionButtons[self.selectedAction]) end
end

function Window:cycleAction()
    self.focusedRoom = nil
    self.focusedTile = nil
    self.selectedAction = self.selectedAction % (self.actionCount or 1) + 1
    self:refresh()
end

function Window:changeSection(delta)
    self.focusedRoom = nil
    self.focusedTile = nil
    self.section = ((self.section - 1 + delta) % #Definitions.sections) + 1
    self.body:resetScroll()
    self:refresh()
end

function Window:scroll(delta)
    self.body.smoothScrollY, self.body.smoothScrollTargetY = nil, nil
    local minimum = math.min(0, self.body.height - self.body:getScrollHeight())
    self.body:setYScroll(math.max(minimum, math.min(0, self.body:getYScroll() + delta)))
end

function Window:isKeyConsumed(key)
    return key == Keyboard.KEY_ESCAPE or key == Keyboard.KEY_LEFT
        or key == Keyboard.KEY_RIGHT or key == Keyboard.KEY_UP or key == Keyboard.KEY_DOWN
        or key == Keyboard.KEY_TAB or key == Keyboard.KEY_RETURN
end

function Window:onKeyRelease(key)
    if key == Keyboard.KEY_ESCAPE then self:close()
    elseif key == Keyboard.KEY_LEFT then self:changeSection(-1)
    elseif key == Keyboard.KEY_RIGHT then self:changeSection(1)
    elseif key == Keyboard.KEY_UP then self:cycleTile(-1)
    elseif key == Keyboard.KEY_DOWN then self:cycleTile(1) end
    if key == Keyboard.KEY_TAB then self:cycleAction()
    elseif key == Keyboard.KEY_RETURN then self:activateSelection() end
end

function Window:onJoypadDown(button)
    if button == Joypad.BButton then self:close()
    elseif button == Joypad.LBumper then self:changeSection(-1)
    elseif button == Joypad.RBumper then self:changeSection(1) end
    if button == Joypad.XButton then self:cycleAction()
    elseif button == Joypad.AButton then self:activateSelection() end
end

function Window:onJoypadDirLeft() self:changeSection(-1) end
function Window:onJoypadDirRight() self:changeSection(1) end
function Window:onJoypadDirUp() self:cycleTile(-1) end
function Window:onJoypadDirDown() self:cycleTile(1) end

function Window:close()
    self:setVisible(false)
    self:removeFromUIManager()
    if self.joyfocus then setJoypadFocus(self.playerNum, nil) end
    if Window.instances[self.playerNum] == self then Window.instances[self.playerNum] = nil end
end

function Window.toggle(player, targetVehicle)
    local number = player:getPlayerNum()
    if SleepView.instances[number] then return end
    if Window.instances[number] then Window.instances[number]:close(); return end
    local vehicle = targetVehicle or player:getVehicle()
    if not Snapshot.profile(vehicle) then return end
    local window = Window:new(player, vehicle)
    window:initialise()
    window:addToUIManager()
    Window.instances[number] = window
    if JoypadState.players[number + 1] then setJoypadFocus(number, window) end
end

return Window
