---@class ExalityUI
local EXUI = select(2, ...)

-- Profile export string applied by the "Exality's Preset" option. Empty shows the option as coming soon.
---@class EXUIOnboardingPreset
local preset = EXUI:GetModule('onboarding-preset')

local PRESET_STRING = ''

preset.GetString = function(self)
    return PRESET_STRING
end

preset.IsAvailable = function(self)
    return PRESET_STRING ~= ''
end
