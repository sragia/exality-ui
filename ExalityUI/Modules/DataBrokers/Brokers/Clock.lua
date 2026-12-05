---@class ExalityUI
local EXUI = select(2, ...)

local LDB = LibStub:GetLibrary('LibDataBroker-1.1')

local data = {
    type = 'data source',
    text = date('%H:%M'),
}

local function updateTime()
    local time = date('%H:%M')
    data.text = time
end
local timer
EXUI:GetModule('data-broker-usage'):Track('EXUI: Clock', function()
    updateTime()
    timer = C_Timer.NewTimer(60 - tonumber(date('%S')), function()
        updateTime()
        timer = C_Timer.NewTicker(60, updateTime)
    end)
end, function()
    timer:Cancel()
    timer = nil
end)

LDB:NewDataObject('EXUI: Clock', data)
