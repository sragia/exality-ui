---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIDamageMetersModule
local meters = EXUI:GetModule('damage-meters')

local LSM = LibStub('LibSharedMedia-3.0', true)

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

local function styleDropdown(windowID, key, field)
    field.type = 'dropdown'
    field.name = key
    field.width = 50
    field.getOptions = function()
        return styles:GetDropdownOptions()
    end
    field.currentValue = function()
        return meters:GetValue(windowID, key) or styles.NONE
    end
    field.onChange = function(value)
        meters:UpdateValue(windowID, key, value)
        meters:UpdateById(windowID)
    end
    return field
end

---@class EXUIDamageMetersStyleOptions
local styleOptions = EXUI:GetModule('damage-meters-style-options')

local function windowEnabled(windowID)
    return function()
        return meters:GetModuleValue('enable') and meters:GetValue(windowID, 'enable')
    end
end

function styleOptions:GetOptions(windowID)
    local enabled = windowEnabled(windowID)

    return EXUI.utils.spreadTable({
        {
            type = 'title',
            label = 'Window',
            width = 100,
        },
        {
            type = 'toggle',
            label = 'Show View Title',
            name = 'showTitle',
            width = 50,
            depends = enabled,
            currentValue = function()
                return meters:GetValue(windowID, 'showTitle')
            end,
            onChange = function(value)
                meters:UpdateValue(windowID, 'showTitle', value)
                meters:UpdateById(windowID)
                C_Timer.After(0, function()
                    EXUI:GetModule('options-fields'):RefreshOptions()
                end)
            end,
        },
        {
            type = 'toggle',
            label = 'Use Window Name',
            name = 'titleUseWindowName',
            width = 50,
            tooltip = {
                text = 'Show this window\'s name in the header instead of the view category.',
            },
            depends = function()
                return enabled() and meters:GetValue(windowID, 'showTitle') ~= false
            end,
            currentValue = function()
                return meters:GetValue(windowID, 'titleUseWindowName')
            end,
            onChange = function(value)
                meters:UpdateValue(windowID, 'titleUseWindowName', value)
                meters:UpdateById(windowID)
            end,
        },
        {
            type = 'toggle',
            label = 'Show Combat Timer',
            name = 'showTimer',
            width = 50,
            depends = enabled,
            currentValue = function()
                return meters:GetValue(windowID, 'showTimer')
            end,
            onChange = function(value)
                meters:UpdateValue(windowID, 'showTimer', value)
                meters:UpdateById(windowID)
            end,
        },
        { type = 'spacer', width = 50 },
        styleDropdown(windowID, 'windowStyle', { label = 'Window Style', depends = enabled }),
        {
            type = 'color-picker',
            label = 'Border Color',
            name = 'borderColor',
            width = 25,
            depends = enabled,
            currentValue = function()
                return meters:GetValue(windowID, 'borderColor')
            end,
            onChange = function(value)
                meters:UpdateValue(windowID, 'borderColor', value)
                meters:UpdateById(windowID)
            end,
        },
        {
            type = 'color-picker',
            label = 'Backdrop Color',
            name = 'backdropColor',
            width = 25,
            depends = enabled,
            currentValue = function()
                return meters:GetValue(windowID, 'backdropColor')
            end,
            onChange = function(value)
                meters:UpdateValue(windowID, 'backdropColor', value)
                meters:UpdateById(windowID)
            end,
        },
        {
            type = 'title',
            label = 'Bars',
            width = 100,
        },
        styleDropdown(windowID, 'barStyle', { label = 'Bar Style', depends = enabled }),
        {
            type = 'dropdown',
            label = 'Bar Texture',
            name = 'barTexture',
            isTextureDropdown = true,
            width = 50,
            depends = enabled,
            getOptions = function()
                local textures = LSM and LSM:List('statusbar') or { 'ExalityUI Status Bar' }
                local options = {}
                for _, texture in ipairs(textures) do
                    options[texture] = texture
                end
                return options
            end,
            currentValue = function()
                return meters:GetValue(windowID, 'barTexture')
            end,
            onChange = function(value)
                meters:UpdateValue(windowID, 'barTexture', value)
                meters:UpdateById(windowID)
            end,
        },
        {
            type = 'range',
            label = 'Bar Height',
            name = 'barHeight',
            min = 10,
            max = 36,
            step = 1,
            width = 25,
            depends = enabled,
            currentValue = function()
                return meters:GetValue(windowID, 'barHeight')
            end,
            onChange = function(value)
                meters:UpdateValue(windowID, 'barHeight', value)
                meters:UpdateById(windowID)
            end,
        },
        {
            type = 'range',
            label = 'Bar Spacing',
            name = 'barSpacing',
            min = -3,
            max = 8,
            step = 1,
            width = 25,
            depends = enabled,
            currentValue = function()
                return meters:GetValue(windowID, 'barSpacing')
            end,
            onChange = function(value)
                meters:UpdateValue(windowID, 'barSpacing', value)
                meters:UpdateById(windowID)
            end,
        },
        { type = 'spacer', width = 50 },
        {
            type = 'toggle',
            label = 'Class Color',
            name = 'useClassColor',
            width = 50,
            depends = enabled,
            currentValue = function()
                return meters:GetValue(windowID, 'useClassColor')
            end,
            onChange = function(value)
                meters:UpdateValue(windowID, 'useClassColor', value)
                meters:UpdateById(windowID)
                EXUI:GetModule('options-fields'):RefreshOptions()
            end,
        },
        {
            type = 'color-picker',
            label = 'Custom Bar Color',
            name = 'customBarColor',
            width = 25,
            depends = function()
                return enabled() and not meters:GetValue(windowID, 'useClassColor')
            end,
            currentValue = function()
                return meters:GetValue(windowID, 'customBarColor')
            end,
            onChange = function(value)
                meters:UpdateValue(windowID, 'customBarColor', value)
                meters:UpdateById(windowID)
            end,
        },
    }, EXUI.barGradient:Fields('bar',
        function(key) return meters:GetValue(windowID, key) end,
        function(key, value) meters:UpdateValue(windowID, key, value) end,
        {
            label = 'Bar Fill',
            texture = function() return meters:GetValue(windowID, 'barTexture') end,
            previewColor = function()
                if meters:GetValue(windowID, 'useClassColor') then
                    return EXUI.barGradient:PlayerClassColor()
                end
                return meters:GetValue(windowID, 'customBarColor')
            end,
            depends = enabled,
            onChange = function() meters:UpdateById(windowID) end,
            refreshOptions = function() EXUI:GetModule('options-fields'):RefreshOptions() end,
        }))
end
