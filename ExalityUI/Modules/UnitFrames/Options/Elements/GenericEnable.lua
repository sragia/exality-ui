---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

---@class EXUIUnitFramesOptionsGenericEnable
local genericEnable = EXUI:GetModule('uf-options-generic-enable')

genericEnable.GetOptions = function(self, unit, prefix)
    return {
        {
            type = 'toggle',
            label = 'Enable',
            name = prefix .. 'Enable',
            isElementToggle = true,
            onChange = function(value)
                core:UpdateValueForUnit(unit, prefix .. 'Enable', value)
                core:UpdateFrameForUnit(unit)
                EXUI:GetModule('options-fields'):RefreshOptions()
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, prefix .. 'Enable')
            end,
            width = 100
        },
    }
end
