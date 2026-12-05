---@class ExalityUI
local EXUI = select(2, ...)

local LDB = LibStub:GetLibrary('LibDataBroker-1.1')

---@class EXUIDataBrokers
local dataBrokers = EXUI:GetModule('data-brokers')

-- Our brokers only update while a display (ours or another addon's) shows them.
---@class EXUIDataBrokerUsage
local usage = EXUI:GetModule('data-broker-usage')

local PREFIX = 'LibDataBroker_AttributeChanged'

usage.brokers = {}
usage.pending = false

local function hasOtherListeners(eventName)
    local listeners = rawget(LDB.callbacks.events, eventName)
    if not listeners then
        return false
    end
    for owner in pairs(listeners) do
        if owner ~= dataBrokers.Displays then
            return true
        end
    end
    return false
end

local function isUsed(name)
    for _, frame in pairs(dataBrokers.Displays.frames) do
        if frame.broker == name then
            return true
        end
    end
    return hasOtherListeners(PREFIX)
        or hasOtherListeners(PREFIX .. '__text')
        or hasOtherListeners(PREFIX .. '_' .. name)
        or hasOtherListeners(PREFIX .. '_' .. name .. '_text')
end

function usage:Refresh()
    self.pending = false
    for name, broker in pairs(self.brokers) do
        local used = isUsed(name)
        if used ~= broker.running then
            if used then
                broker.start()
            else
                broker.stop()
            end
            broker.running = used
        end
    end
end

function usage:RequestRefresh()
    if self.pending then
        return
    end
    self.pending = true
    C_Timer.After(0, function()
        usage:Refresh()
    end)
end

function usage:Track(name, start, stop)
    self.brokers[name] = { start = start, stop = stop, running = false }
    self:RequestRefresh()
end

for _, method in ipairs({ 'RegisterCallback', 'UnregisterCallback', 'UnregisterAllCallbacks' }) do
    hooksecurefunc(LDB, method, function()
        usage:RequestRefresh()
    end)
end
