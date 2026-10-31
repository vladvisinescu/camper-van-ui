local API = require 'CamperVanUI_API'
Events.OnGameBoot.Add(function()
    for _,entry in ipairs({{'battery','battery','CVUICloseout.Battery'},
        {'battery2','battery2','CVUICloseout.Battery'},{'tank','water','CVUICloseout.Tank'}}) do
        local ok,reason=API.registerCompatibleItem('CVUICloseout.'..entry[1],entry[2],entry[3])
        assert(ok,tostring(reason))
    end
    assert(not API.registerCompatibleItem('CVUICloseout.missing','water','Missing.Tank'))
end)
