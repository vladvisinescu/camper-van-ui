-- Private fixture only. Identical script on server/A/B for native checksums.
-- Each client's cachedir/Lua/CVUI-mp-login.txt supplies two private lines.
require 'ISUI/ISPanel'
Events.OnMainMenuEnter.Add(function()
    local panel=ISPanel:new(0,0,1,1)
    function panel:update()
        if self.done then return end
        if not self.at then self.at=getTimestampMs()+2000;return end
        if getTimestampMs()<self.at or not ConnectToServer or not ConnectToServer.instance or not MainScreen.instance then return end
        self.done=true
        local r=getFileReader('CVUI-mp-login.txt',false)
        if not r then return end
        local username,password=r:readLine(),r:readLine();r:close()
        if username~='closeoutA' and username~='closeoutB' then return end
        ConnectToServer.instance:connect(MainScreen.instance.bottomPanel,'CVUI loopback fixture',username,password,'127.0.0.1','','17461','',false,true,1)
    end
    panel:initialise();panel:addToUIManager();panel.javaObject:setConsumeMouseEvents(false);panel.javaObject:setIgnoreLossControl(true)
end)
