---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

---@class EXUIUnitFramesOptionsCore
local optionsCore = EXUI:GetModule('uf-options-core')

local LSM = LibStub('LibSharedMedia-3.0')

---@class EXUIUnitFramesOptionsCastBar
local castBar = EXUI:GetModule('uf-options-cast-bar')

castBar.GetOptions = function(self, unit)
    local function overridden()
        return core:GetValueForUnit(unit, 'castbarOverrideColor')
    end
    local fields = {
        {
            type = 'title',
            width = 100,
            label = 'Size & Position',
            size = 18
        },
        {
            type = 'toggle',
            name = 'castbarMatchFrameWidth',
            label = 'Match Frame Width',
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarMatchFrameWidth')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarMatchFrameWidth', value)
                core:UpdateFrameForUnit(unit)
                optionsCore:RefreshCurrentView()
            end,
            width = 100,
        },
        {
            type = 'range',
            label = 'Width',
            name = 'castbarWidth',
            min = 1,
            max = 1000,
            step = 1,
            width = 40,
            depends = function()
                return not core:GetValueForUnit(unit, 'castbarMatchFrameWidth')
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarWidth')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarWidth', value)
                core:UpdateFrameForUnit(unit)
            end
        },
        {
            type = 'range',
            label = 'Height',
            name = 'castbarHeight',
            min = 1,
            max = 100,
            step = 1,
            width = 40,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarHeight')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarHeight', value)
                core:UpdateFrameForUnit(unit)
            end
        },
        {
            type = 'toggle',
            name = 'castbarAnchorToFrame',
            label = 'Anchor to Frame',
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarAnchorToFrame')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarAnchorToFrame', value)
                core:UpdateFrameForUnit(unit)
                optionsCore:RefreshCurrentView()
            end,
            width = 100,
        },
        -- Anchored to Frame
        {
            type = 'anchor-point',
            label = 'Anchor Point',
            name = 'castbarAnchorPoint',
            depends = function()
                return core:GetValueForUnit(unit, 'castbarAnchorToFrame')
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarAnchorPoint')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarAnchorPoint', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },
        {
            type = 'anchor-point',
            label = 'Relative Anchor Point',
            name = 'castbarRelativeAnchorPoint',
            depends = function()
                return core:GetValueForUnit(unit, 'castbarAnchorToFrame')
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarRelativeAnchorPoint')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarRelativeAnchorPoint', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },
        {
            type = 'spacer',
            width = 54
        },
        {
            type = 'range',
            label = 'X Offset',
            name = 'castbarXOff',
            min = -1000,
            max = 1000,
            step = 1,
            depends = function()
                return core:GetValueForUnit(unit, 'castbarAnchorToFrame')
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarXOff')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarXOff', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },
        {
            type = 'range',
            label = 'Y Offset',
            name = 'castbarYOff',
            min = -1000,
            max = 1000,
            step = 1,
            depends = function()
                return core:GetValueForUnit(unit, 'castbarAnchorToFrame')
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarYOff')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarYOff', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },

        -- Anchored to UIParent
        {
            type = 'anchor-point',
            label = 'Anchor Point',
            name = 'castbarAnchorPointUIParent',
            depends = function()
                return not core:GetValueForUnit(unit, 'castbarAnchorToFrame')
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarAnchorPointUIParent')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarAnchorPointUIParent', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },
        {
            type = 'anchor-point',
            label = 'Relative Anchor Point',
            name = 'castbarRelativeAnchorPointUIParent',
            depends = function()
                return not core:GetValueForUnit(unit, 'castbarAnchorToFrame')
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarRelativeAnchorPointUIParent')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarRelativeAnchorPointUIParent', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },
        {
            type = 'spacer',
            width = 54
        },
        {
            type = 'range',
            label = 'X Offset',
            name = 'castbarXOffUIParent',
            advanced = true,
            min = -1000,
            max = 1000,
            step = 1,
            depends = function()
                return not core:GetValueForUnit(unit, 'castbarAnchorToFrame')
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarXOffUIParent')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarXOffUIParent', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },
        {
            type = 'range',
            label = 'Y Offset',
            name = 'castbarYOffUIParent',
            advanced = true,
            min = -1000,
            max = 1000,
            step = 1,
            depends = function()
                return not core:GetValueForUnit(unit, 'castbarAnchorToFrame')
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarYOffUIParent')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarYOffUIParent', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },



        {
            type = 'title',
            width = 100,
            label = 'Font Style',
            size = 18
        },
        {
            type = 'dropdown',
            label = 'Font',
            name = 'castbarFont',
            getOptions = function()
                local fonts = LSM:List('font')
                local options = {}
                for _, font in ipairs(fonts) do
                    options[font] = font
                end
                return options
            end,
            isFontDropdown = true,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarFont')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarFont', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },

        {
            type = 'dropdown',
            label = 'Font Flag',
            name = 'castbarFontFlag',
            getOptions = function()
                return EXUI.const.fontFlags
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarFontFlag')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarFontFlag', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 23
        },
        {
            type = 'range',
            label = 'Size',
            name = 'castbarFontSize',
            min = 1,
            max = 40,
            step = 1,
            width = 20,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarFontSize')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarFontSize', value)
                core:UpdateFrameForUnit(unit)
            end
        },
        {
            type = 'color-picker',
            label = 'Color',
            name = 'castbarFontColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarFontColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarFontColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 20
        },
    }

    for _, field in ipairs(EXUI.utils.fontShadowFields(
        'castbarFont',
        function(key)
            return core:GetValueForUnit(unit, key)
        end,
        function(key, value)
            core:UpdateValueForUnit(unit, key, value)
            core:UpdateFrameForUnit(unit)
        end,
        20,
        function()
            optionsCore:RefreshCurrentView()
        end
    )) do
        table.insert(fields, field)
    end

    for _, field in ipairs({
        {
            type = 'title',
            width = 100,
            label = 'Bar Style',
            size = 18
        },
        {
            type = 'dropdown',
            name = 'castbarStyle',
            label = 'Cast Bar Style',
            getOptions = function()
                return EXUI:GetModule('styles'):GetDropdownOptions(true)
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarStyle')
            end,
            getDisplayValue = function(value)
                if value ~= '' then
                    return value
                end
                return core:GetValueForUnit('general', 'castbarStyle')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarStyle', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 50
        },
        {
            type = 'spacer',
            width = 50
        },
        {
            type = 'color-picker',
            label = 'Background Color',
            name = 'castbarBackgroundColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarBackgroundColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarBackgroundColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 33
        },
        {
            type = 'color-picker',
            label = 'Border Color',
            name = 'castbarBackgroundBorderColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarBackgroundBorderColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarBackgroundBorderColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 33
        },
        {
            type = 'spacer',
            width = 34
        },
        {
            type = 'toggle',
            label = 'Override Bar Colors',
            name = 'castbarOverrideColor',
            tooltip = { text = 'Use these instead of the Cast Bar colors in General > Colors.' },
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarOverrideColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarOverrideColor', value)
                core:UpdateFrameForUnit(unit)
                optionsCore:RefreshCurrentView()
            end,
            width = 100
        },
        {
            type = 'color-picker',
            label = 'Bar Color',
            name = 'castbarForegroundColor',
            depends = overridden,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarForegroundColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarForegroundColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 33
        },
        {
            type = 'range',
            label = 'Empowered Stage Width',
            name = 'castbarEmpoweredStageWidth',
            advanced = true,
            min = 1,
            max = 20,
            step = 1,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarEmpoweredStageWidth')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarEmpoweredStageWidth', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 40
        },
        {
            type = 'color-picker',
            label = 'Empowered Stage Color',
            name = 'castbarEmpoweredStageColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarEmpoweredStageColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarEmpoweredStageColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 40
        },
        {
            type = 'spacer',
            width = 20
        },
        {
            type = 'range',
            label = 'Spark Width',
            name = 'castbarSparkWidth',
            advanced = true,
            min = 1,
            max = 20,
            step = 1,
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarSparkWidth')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarSparkWidth', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 40
        },
        {
            type = 'color-picker',
            label = 'Spark Color',
            name = 'castbarSparkColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'castbarSparkColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'castbarSparkColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 40
        },
        {
            type = 'spacer',
            width = 20
        },
    }) do
        table.insert(fields, field)
    end

    local gradientFields = { { type = 'spacer', width = 67, depends = overridden } }
    EXUI.utils.spreadTable(gradientFields, EXUI.barGradient:Fields('castbar',
        function(key) return core:GetValueForUnit(unit, key) end,
        function(key, value) core:UpdateValueForUnit(unit, key, value) end,
        {
            depends = overridden,
            texture = function()
                local override = core:GetValueForUnit(unit, 'overrideStatusBarTexture')
                return override ~= '' and override or core:GetValueForUnit('general', 'statusBarTexture')
            end,
            previewColor = function() return core:GetValueForUnit(unit, 'castbarForegroundColor') end,
            onChange = function() core:UpdateFrameForUnit(unit) end,
            refreshOptions = function() optionsCore:RefreshCurrentView() end,
        }))
    return EXUI.utils.insertAfterField(fields, 'castbarForegroundColor', gradientFields)
end
