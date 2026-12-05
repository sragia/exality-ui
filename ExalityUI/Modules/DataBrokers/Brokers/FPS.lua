---@class ExalityUI
local EXUI = select(2, ...)

local LDB = LibStub:GetLibrary('LibDataBroker-1.1')

local getFPS = function()
    return string.format('%dfps', GetFramerate())
end

local data = {
    type = 'data source',
    text = getFPS(),
}

local function updateFPS()
    data.text = getFPS()
end

local ticker
EXUI:GetModule('data-broker-usage'):Track('EXUI: FPS', function()
    updateFPS()
    ticker = C_Timer.NewTicker(1, updateFPS)
end, function()
    ticker:Cancel()
    ticker = nil
end)

LDB:NewDataObject('EXUI: FPS', data)
