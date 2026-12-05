---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

---@class EXUIUnitFramesOptionsBarOrientation
local barOrientation = EXUI:GetModule('uf-options-bar-orientation')

barOrientation.GetOptions = function(self, unit, orientationKey, reverseFillKey)
    return {
        {
            type = 'dropdown',
            label = 'Orientation',
            name = orientationKey,
            getOptions = function()
                return {
                    HORIZONTAL = 'Horizontal',
                    VERTICAL = 'Vertical',
                }
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, orientationKey) or 'HORIZONTAL'
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, orientationKey, value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },
        {
            type = 'toggle',
            label = 'Reverse Fill',
            name = reverseFillKey,
            currentValue = function()
                return core:GetValueForUnit(unit, reverseFillKey)
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, reverseFillKey, value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },
    }
end
