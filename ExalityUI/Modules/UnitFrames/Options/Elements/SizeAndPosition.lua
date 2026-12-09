---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

---@class EXUIUnitFramesOptionsSizeAndPosition
local sizeAndPosition = EXUI:GetModule('uf-options-size-and-position')

sizeAndPosition.GetOptions = function(self, unit, layoutFields)
    local strataFields = EXUI.utils.frameStrataFields(function(key)
        return core:GetValueForUnit(unit, key)
    end, function(key, value)
        core:UpdateValueForUnit(unit, key, value)
        core:UpdateFrameForUnit(unit)
    end, { width = 25 })
    local options = {
        {
            type = 'title',
            width = 100,
            label = 'Size',
            size = 18
        },
        {
            type = 'range',
            label = 'Width',
            name = 'sizeWidth',
            min = 1,
            max = 1000,
            step = 1,
            width = 25,
            currentValue = function()
                return core:GetValueForUnit(unit, 'sizeWidth')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'sizeWidth', value)
                core:UpdateFrameForUnit(unit)
            end
        },
        {
            type = 'range',
            label = 'Height',
            name = 'sizeHeight',
            min = 1,
            max = 100,
            step = 1,
            width = 25,
            currentValue = function()
                return core:GetValueForUnit(unit, 'sizeHeight')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'sizeHeight', value)
                core:UpdateFrameForUnit(unit)
            end
        },
        {
            type = 'title',
            width = 100,
            label = 'Position',
            size = 18
        },
        {
            type = 'anchor-point',
            label = 'Anchor Point',
            name = 'positionAnchorPoint',
            currentValue = function()
                return core:GetValueForUnit(unit, 'positionAnchorPoint')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'positionAnchorPoint', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 25
        },
        {
            type = 'anchor-point',
            label = 'Relative Anchor Point',
            name = 'positionRelativePoint',
            currentValue = function()
                return core:GetValueForUnit(unit, 'positionRelativePoint')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'positionRelativePoint', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 25
        },
        {
            type = 'range',
            label = 'X Offset',
            name = 'positionXOff',
            min = -1000,
            max = 1000,
            step = 1,
            currentValue = function()
                return core:GetValueForUnit(unit, 'positionXOff')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'positionXOff', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 25
        },
        {
            type = 'range',
            label = 'Y Offset',
            name = 'positionYOff',
            min = -1000,
            max = 1000,
            step = 1,
            currentValue = function()
                return core:GetValueForUnit(unit, 'positionYOff')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'positionYOff', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 25
        },
        strataFields[1],
        strataFields[2],
        {
            type = 'title',
            width = 100,
            label = 'Health Bar',
            size = 18
        },
    }
    if layoutFields then
        EXUI.utils.insertAfterField(options, 'sizeHeight', EXUI.utils.append({
            {
                type = 'title',
                width = 100,
                label = 'Layout',
                size = 18
            },
        }, layoutFields))
    end
    local orientationOptions = EXUI:GetModule('uf-options-bar-orientation'):GetOptions(unit, 'barOrientation',
        'barReverseFill')
    for _, option in ipairs(orientationOptions) do
        table.insert(options, option)
    end
    return options
end
