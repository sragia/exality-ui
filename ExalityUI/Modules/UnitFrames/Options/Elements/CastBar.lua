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
    local function get(key)
        return core:GetValueForUnit(unit, key)
    end
    local function set(key, value)
        core:UpdateValueForUnit(unit, key, value)
        core:UpdateFrameForUnit(unit)
    end
    local function overridden()
        return get('castbarOverrideColor')
    end
    local function anchoredToFrame()
        return get('castbarAnchorToFrame')
    end
    local function anchoredToScreen()
        return not get('castbarAnchorToFrame')
    end
    local function anchor(name, label, depends, shareSlot)
        return {
            type = 'anchor-point',
            label = label,
            name = name,
            depends = depends,
            shareSlot = shareSlot,
            currentValue = function()
                return get(name)
            end,
            onChange = function(value)
                set(name, value)
            end,
            width = 25
        }
    end
    local function offset(name, label, depends, shareSlot)
        return {
            type = 'range',
            label = label,
            name = name,
            advanced = true,
            min = -1000,
            max = 1000,
            step = 1,
            depends = depends,
            shareSlot = shareSlot,
            currentValue = function()
                return get(name)
            end,
            onChange = function(value)
                set(name, value)
            end,
            width = 25
        }
    end
    local function color(field)
        local name = field.name
        return {
            type = 'color-picker',
            label = field.label,
            name = name,
            depends = field.depends,
            currentValue = function()
                return get(name)
            end,
            onChange = function(value)
                set(name, value)
            end,
            width = 25
        }
    end
    local function stageWidth(field)
        local name = field.name
        return {
            type = 'range',
            label = field.label,
            name = name,
            advanced = true,
            min = 1,
            max = 20,
            step = 1,
            currentValue = function()
                return get(name)
            end,
            onChange = function(value)
                set(name, value)
            end,
            width = 25
        }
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
                return get('castbarMatchFrameWidth')
            end,
            onChange = function(value)
                set('castbarMatchFrameWidth', value)
                optionsCore:RefreshCurrentView()
            end,
            width = 50,
        },
        {
            type = 'range',
            label = 'Width',
            name = 'castbarWidth',
            min = 1,
            max = 1000,
            step = 1,
            width = 25,
            depends = function()
                return not get('castbarMatchFrameWidth')
            end,
            currentValue = function()
                return get('castbarWidth')
            end,
            onChange = function(value)
                set('castbarWidth', value)
            end
        },
        {
            type = 'range',
            label = 'Height',
            name = 'castbarHeight',
            min = 1,
            max = 100,
            step = 1,
            width = 25,
            currentValue = function()
                return get('castbarHeight')
            end,
            onChange = function(value)
                set('castbarHeight', value)
            end
        },
        {
            type = 'toggle',
            name = 'castbarAnchorToFrame',
            label = 'Anchor to Frame',
            currentValue = function()
                return get('castbarAnchorToFrame')
            end,
            onChange = function(value)
                set('castbarAnchorToFrame', value)
                optionsCore:RefreshCurrentView()
            end,
            width = 50,
        },
        {
            type = 'spacer',
            width = 50
        },
        anchor('castbarAnchorPoint', 'Anchor Point', anchoredToFrame),
        anchor('castbarAnchorPointUIParent', 'Anchor Point', anchoredToScreen, true),
        anchor('castbarRelativeAnchorPoint', 'Relative Anchor Point', anchoredToFrame),
        anchor('castbarRelativeAnchorPointUIParent', 'Relative Anchor Point', anchoredToScreen, true),
        offset('castbarXOff', 'X Offset', anchoredToFrame),
        offset('castbarXOffUIParent', 'X Offset', anchoredToScreen, true),
        offset('castbarYOff', 'Y Offset', anchoredToFrame),
        offset('castbarYOffUIParent', 'Y Offset', anchoredToScreen, true),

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
                return get('castbarStyle')
            end,
            getDisplayValue = function(value)
                if value ~= '' then
                    return value
                end
                return core:GetValueForUnit('general', 'castbarStyle')
            end,
            onChange = function(value)
                set('castbarStyle', value)
            end,
            width = 50
        },
        color({ name = 'castbarBackgroundColor', label = 'Background Color' }),
        color({ name = 'castbarBackgroundBorderColor', label = 'Border Color' }),
        {
            type = 'toggle',
            label = 'Override Bar Colors',
            name = 'castbarOverrideColor',
            tooltip = { text = 'Use these instead of the Cast Bar colors in General > Colors.' },
            currentValue = function()
                return get('castbarOverrideColor')
            end,
            onChange = function(value)
                set('castbarOverrideColor', value)
                optionsCore:RefreshCurrentView()
            end,
            width = 50
        },
        color({ name = 'castbarForegroundColor', label = 'Bar Color', depends = overridden }),
        {
            type = 'spacer',
            width = 25
        },
    }

    EXUI.utils.append(fields, EXUI.barGradient:Fields('castbar', get,
        function(key, value) core:UpdateValueForUnit(unit, key, value) end,
        {
            depends = overridden,
            texture = function()
                local override = get('overrideStatusBarTexture')
                return override ~= '' and override or core:GetValueForUnit('general', 'statusBarTexture')
            end,
            previewColor = function() return get('castbarForegroundColor') end,
            onChange = function() core:UpdateFrameForUnit(unit) end,
            refreshOptions = function() optionsCore:RefreshCurrentView() end,
        }))

    EXUI.utils.append(fields, {
        {
            type = 'title',
            width = 100,
            label = 'Spark & Empower Stages',
            size = 14,
            expanded = false
        },
        color({ name = 'castbarSparkColor', label = 'Spark Color' }),
        color({ name = 'castbarEmpoweredStageColor', label = 'Empowered Stage Color' }),
        {
            type = 'spacer',
            width = 50
        },
        stageWidth({ name = 'castbarSparkWidth', label = 'Spark Width' }),
        stageWidth({ name = 'castbarEmpoweredStageWidth', label = 'Empowered Stage Width' }),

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
                return get('castbarFont')
            end,
            onChange = function(value)
                set('castbarFont', value)
            end,
            width = 25
        },
        {
            type = 'dropdown',
            label = 'Font Flag',
            name = 'castbarFontFlag',
            getOptions = function()
                return EXUI.const.fontFlags
            end,
            currentValue = function()
                return get('castbarFontFlag')
            end,
            onChange = function(value)
                set('castbarFontFlag', value)
            end,
            width = 25
        },
        {
            type = 'range',
            label = 'Font Size',
            name = 'castbarFontSize',
            min = 1,
            max = 40,
            step = 1,
            width = 25,
            currentValue = function()
                return get('castbarFontSize')
            end,
            onChange = function(value)
                set('castbarFontSize', value)
            end
        },
        color({ name = 'castbarFontColor', label = 'Color' }),
    })

    return EXUI.utils.append(fields, EXUI.utils.fontShadowFields('castbarFont', get, set, 25, function()
        optionsCore:RefreshCurrentView()
    end))
end
