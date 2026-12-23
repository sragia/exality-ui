---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

---@class EXUIUnitFramesOptionsCore
local optionsCore = EXUI:GetModule('uf-options-core')

---@class EXUIOptionsReloadDialog
local optionsReloadDialog = EXUI:GetModule('options-reload-dialog')

local LSM = LibStub:GetLibrary("LibSharedMedia-3.0", true)

---@class EXUIUnitFramesOptionsGeneralFrame
local generalFrame = EXUI:GetModule('uf-options-general-frame')

local function unitTexture(unit)
    return function()
        local override = core:GetValueForUnit(unit, 'overrideStatusBarTexture')
        return override ~= '' and override or core:GetValueForUnit('general', 'statusBarTexture')
    end
end

-- Per unit Custom Color and Custom Backdrop Color, as gradients when the unit's health fill is one
local function withCustomHealthColor(unit, children)
    local function get(key) return core:GetValueForUnit(unit, key) end
    local function colorFields(key, label, toggleKey)
        return EXUI.barGradient:ColorFields({
            label = label,
            name = key,
            width = 25,
            depends = function() return get('overrideHealthColor') and get(toggleKey) end,
            isGradient = function()
                local fillUnit = get('overrideBarGradient') and unit or 'general'
                return core:GetValueForUnit(fillUnit, 'healthGradientMode') == 'gradient'
            end,
            texture = unitTexture(unit),
            getColor = function() return get(key) end,
            setColor = function(value)
                core:UpdateValueForUnit(unit, key, value)
                core:UpdateFrameForUnit(unit)
            end,
            getEnd = function() return get(key .. 'GradientEnd') end,
            setEnd = function(value) core:UpdateValueForUnit(unit, key .. 'GradientEnd', value) end,
        })
    end
    EXUI.utils.insertAfterField(children, 'useCustomHealthColor',
        colorFields('customHealthColor', 'Custom Color', 'useCustomHealthColor'))
    return EXUI.utils.insertAfterField(children, 'useCustomBackdropColor',
        colorFields('customBackdropColor', 'Custom Backdrop Color', 'useCustomBackdropColor'))
end

local function barFillGroup(unit)
    local function overridden()
        return core:GetValueForUnit(unit, 'overrideBarGradient')
    end
    local children = {
        {
            type = 'toggle',
            name = 'overrideBarGradient',
            label = 'Use Own Bar Fill',
            tooltip = { text = 'Use these Health and Power fills instead of the ones in General > Colors. Their gradient colors stay in General > Colors.' },
            currentValue = overridden,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'overrideBarGradient', value)
                core:UpdateFrameForUnit(unit)
                optionsCore:RefreshCurrentView()
            end,
            width = 100
        },
    }
    local function get(key) return core:GetValueForUnit(unit, key) end
    local function set(key, value) core:UpdateValueForUnit(unit, key, value) end
    for _, bar in ipairs({ { prefix = 'health', label = 'Health Fill' }, { prefix = 'power', label = 'Power Fill' } }) do
        EXUI.utils.spreadTable(children, EXUI.barGradient:FillFields(bar.prefix, get, set, {
            label = bar.label,
            width = 25,
            depends = overridden,
            onChange = function() core:UpdateFrameForUnit(unit) end,
            refreshOptions = function() optionsCore:RefreshCurrentView() end,
        }))
        table.insert(children, { type = 'spacer', width = 50, depends = overridden })
    end
    return {
        type = 'optionGroup',
        label = 'Bar Fill',
        accent = EXUI.const.colors.accentSecondary,
        titleSize = 14,
        collapsible = true,
        expanded = false,
        children = children,
    }
end

local function getTextureDisplayValue(globalKey)
    return function(value)
        if value ~= '' then
            return value
        end
        return core:GetValueForUnit('general', globalKey)
    end
end

local function getBackgroundDisplayValue(unit)
    return function(value)
        if value ~= '' then
            return value
        end
        local globalValue = core:GetValueForUnit('general', 'backgroundTexture')
        if globalValue ~= '' then
            return globalValue
        end
        local statusBarOverride = core:GetValueForUnit(unit, 'overrideStatusBarTexture')
        if statusBarOverride ~= '' then
            return statusBarOverride
        end
        return core:GetValueForUnit('general', 'statusBarTexture')
    end
end

generalFrame.GetOptions = function(self, unit)
    local options = {
        {
            type = 'toggle',
            label = 'Enable',
            name = 'enable',
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'enable', value)
                core:UpdateFrameForUnit(unit)
                optionsCore:RefreshCurrentView()

                if (value == true and core:GetValueForUnit(unit, 'showBlizzardFrame')) then
                    optionsReloadDialog:ShowDialog()
                end
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'enable')
            end,
            width = 100
        },
        {
            type = 'toggle',
            label = 'Show Blizzard (Default) Frame',
            name = 'showBlizzardFrame',
            currentValue = function()
                return core:GetValueForUnit(unit, 'showBlizzardFrame')
            end,
            depends = function()
                return not core:GetValueForUnit(unit, 'enable')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'showBlizzardFrame', value)
                optionsReloadDialog:ShowDialog()
            end,
            width = 100
        },
        {
            type = 'optionGroup',
            label = 'Overrides',
            flex = 1,
            collapsible = true,
            expanded = false,
            children = {
                {
                    type = 'optionGroup',
                    label = 'Style',
                    accent = EXUI.const.colors.accentSecondary,
                    titleSize = 14,
                    collapsible = true,
                    expanded = false,
                    children = {
        {
            type = 'dropdown',
            name = 'overrideFrameStyle',
            label = 'Frame Style',
            getOptions = function()
                return EXUI:GetModule('styles'):GetDropdownOptions(true)
            end,
            currentValue = function()
                return core:GetValueForUnit(unit, 'overrideFrameStyle')
            end,
            getDisplayValue = getTextureDisplayValue('frameStyle'),
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'overrideFrameStyle', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 50
        },
        {
            type = 'spacer',
            width = 50
        },
        {
            type = 'toggle',
            label = 'Use Custom Border Color',
            name = 'overrideFrameBorderColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'overrideFrameBorderColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'overrideFrameBorderColor', value)
                core:UpdateFrameForUnit(unit)
                optionsCore:RefreshCurrentView()
            end,
            width = 50
        },
        {
            type = 'color-picker',
            label = 'Border Color',
            name = 'frameBorderColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'frameBorderColor')
            end,
            depends = function()
                return core:GetValueForUnit(unit, 'overrideFrameBorderColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'frameBorderColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 25
        },
        {
            type = 'toggle',
            label = 'Use Class Colored Border',
            name = 'frameBorderClassColor',
            tooltip = {
                text = 'NPCs use Reaction Color. Border Color is used if neither is available.'
            },
            currentValue = function()
                return core:GetValueForUnit(unit, 'frameBorderClassColor')
            end,
            depends = function()
                return core:GetValueForUnit(unit, 'overrideFrameBorderColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'frameBorderClassColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 50
        },
                    },
                },
                {
                    type = 'optionGroup',
                    label = 'Textures',
                    accent = EXUI.const.colors.accentSecondary,
                    titleSize = 14,
                    collapsible = true,
                    expanded = false,
                    children = {
        {
            type = 'dropdown',
            name = 'overrideStatusBarTexture',
            label = 'Status Bar Texture',
            getOptions = function()
                local list = LSM:List('statusbar')
                local options = {
                    [''] = {
                        label = 'Use Default',
                        order = 0
                    }
                }
                local order = 1
                for _, texture in EXUI.utils.spairs(list, function(t, a, b) return t[a] < t[b] end) do
                    options[texture] = {
                        label = texture,
                        order = order
                    }
                    order = order + 1
                end
                return options
            end,
            isTextureDropdown = true,
            currentValue = function()
                return core:GetValueForUnit(unit, 'overrideStatusBarTexture')
            end,
            getDisplayValue = getTextureDisplayValue('statusBarTexture'),
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'overrideStatusBarTexture', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 50
        },
        {
            type = 'dropdown',
            name = 'overrideBackgroundTexture',
            label = 'Background Texture',
            getOptions = function()
                local list = LSM:List('statusbar')
                local options = {
                    [''] = {
                        label = 'Use Default',
                        order = 0
                    }
                }
                local order = 1
                for _, texture in EXUI.utils.spairs(list, function(t, a, b) return t[a] < t[b] end) do
                    options[texture] = {
                        label = texture,
                        order = order
                    }
                    order = order + 1
                end
                return options
            end,
            isTextureDropdown = true,
            currentValue = function()
                return core:GetValueForUnit(unit, 'overrideBackgroundTexture')
            end,
            getDisplayValue = getBackgroundDisplayValue(unit),
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'overrideBackgroundTexture', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 50
        },
        {
            type = 'dropdown',
            name = 'overrideDamageAbsorbTexture',
            label = 'Damage Absorb Texture',
            getOptions = function()
                local list = LSM:List('statusbar')
                local options = {
                    [''] = {
                        label = 'Use Default',
                        order = 0
                    }
                }
                local order = 1
                for _, texture in EXUI.utils.spairs(list, function(t, a, b) return t[a] < t[b] end) do
                    options[texture] = {
                        label = texture,
                        order = order
                    }
                    order = order + 1
                end
                return options
            end,
            isTextureDropdown = true,
            currentValue = function()
                return core:GetValueForUnit(unit, 'overrideDamageAbsorbTexture')
            end,
            getDisplayValue = getTextureDisplayValue('damageAbsorbTexture'),
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'overrideDamageAbsorbTexture', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 50
        },
        {
            type = 'dropdown',
            name = 'overrideHealAbsorbTexture',
            label = 'Heal Absorb Texture',
            getOptions = function()
                local list = LSM:List('statusbar')
                local options = {
                    [''] = {
                        label = 'Use Default',
                        order = 0
                    }
                }
                local order = 1
                for _, texture in EXUI.utils.spairs(list, function(t, a, b) return t[a] < t[b] end) do
                    order = order + 1
                    options[texture] = {
                        label = texture,
                        order = order
                    }
                end
                return options
            end,
            isTextureDropdown = true,
            currentValue = function()
                return core:GetValueForUnit(unit, 'overrideHealAbsorbTexture')
            end,
            getDisplayValue = getTextureDisplayValue('healAbsorbTexture'),
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'overrideHealAbsorbTexture', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 50
        },
                    },
                },
                {
                    type = 'optionGroup',
                    label = 'Health',
                    accent = EXUI.const.colors.accentSecondary,
                    titleSize = 14,
                    collapsible = true,
                    expanded = false,
                    children = withCustomHealthColor(unit, {
        {
            type = 'toggle',
            name = 'overrideHealthColor',
            label = 'Use Custom Health Colors',
            currentValue = function()
                return core:GetValueForUnit(unit, 'overrideHealthColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'overrideHealthColor', value)
                core:UpdateFrameForUnit(unit)
                optionsCore:RefreshCurrentView()
            end,
            width = 100
        },
        {
            type = 'toggle',
            label = 'Use Custom Color',
            name = 'useCustomHealthColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'useCustomHealthColor')
            end,
            depends = function()
                return core:GetValueForUnit(unit, 'overrideHealthColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'useCustomHealthColor', value)
                core:UpdateFrameForUnit(unit)
                optionsCore:RefreshCurrentView()
            end,
            width = 50
        },
        {
            type = 'toggle',
            label = 'Use Smooth Health Color',
            name = 'useSmoothHealthColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'useSmoothHealthColor')
            end,
            depends = function()
                return core:GetValueForUnit(unit, 'overrideHealthColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'useSmoothHealthColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 50
        },
        {
            type = 'spacer',
            width = 50,
            depends = function()
                return core:GetValueForUnit(unit, 'overrideHealthColor')
            end,
        },
        {
            type = 'toggle',
            label = 'Use Custom Backdrop Color',
            name = 'useCustomBackdropColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'useCustomBackdropColor')
            end,
            depends = function()
                return core:GetValueForUnit(unit, 'overrideHealthColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'useCustomBackdropColor', value)
                core:UpdateFrameForUnit(unit)
                optionsCore:RefreshCurrentView()
            end,
            width = 50
        },
        {
            type = 'toggle',
            label = 'Use Class Colored Backdrop',
            name = 'useClassColoredBackdrop',
            currentValue = function()
                return core:GetValueForUnit(unit, 'useClassColoredBackdrop')
            end,
            depends = function()
                return core:GetValueForUnit(unit, 'overrideHealthColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'useClassColoredBackdrop', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 50
        },
                    }),
                },
                barFillGroup(unit),
                {
                    type = 'optionGroup',
                    label = 'Health Absorbs',
                    accent = EXUI.const.colors.accentSecondary,
                    titleSize = 14,
                    collapsible = true,
                    expanded = false,
                    children = {
        {
            type = 'toggle',
            label = 'Use Custom Health Absorbs Color',
            name = 'useCustomHealthAbsorbsColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'useCustomHealthAbsorbsColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'useCustomHealthAbsorbsColor', value)
                core:UpdateFrameForUnit(unit)
                optionsCore:RefreshCurrentView()
            end,
            width = 50
        },
        {
            type = 'color-picker',
            label = 'Damage Absorb Color',
            name = 'damageAbsorbColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'damageAbsorbColor')
            end,
            depends = function()
                return core:GetValueForUnit(unit, 'useCustomHealthAbsorbsColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'damageAbsorbColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 25
        },
        {
            type = 'color-picker',
            label = 'Heal Absorb Color',
            name = 'healAbsorbColor',
            currentValue = function()
                return core:GetValueForUnit(unit, 'healAbsorbColor')
            end,
            depends = function()
                return core:GetValueForUnit(unit, 'useCustomHealthAbsorbsColor')
            end,
            onChange = function(value)
                core:UpdateValueForUnit(unit, 'healAbsorbColor', value)
                core:UpdateFrameForUnit(unit)
            end,
            width = 25
        },
                    },
                },
            },
        },
    }

    if unit == 'party' or unit == 'raid' then
        local overridesGroup = options[#options]
        table.insert(overridesGroup.children, {
            type = 'optionGroup',
            label = 'Targeting',
            accent = EXUI.const.colors.accentSecondary,
            titleSize = 14,
            collapsible = true,
            expanded = false,
            children = {
                {
                    type = 'toggle',
                    label = 'Highlight Target',
                    name = 'targetBorderEnable',
                    currentValue = function()
                        return core:GetValueForUnit(unit, 'targetBorderEnable')
                    end,
                    onChange = function(value)
                        core:UpdateValueForUnit(unit, 'targetBorderEnable', value)
                        core:UpdateFrameForUnit(unit)
                        optionsCore:RefreshCurrentView()
                    end,
                    width = 50
                },
                {
                    type = 'color-picker',
                    label = 'Target Border Color',
                    name = 'targetBorderColor',
                    currentValue = function()
                        return core:GetValueForUnit(unit, 'targetBorderColor')
                    end,
                    depends = function()
                        return core:GetValueForUnit(unit, 'targetBorderEnable')
                    end,
                    onChange = function(value)
                        core:UpdateValueForUnit(unit, 'targetBorderColor', value)
                        core:UpdateFrameForUnit(unit)
                    end,
                    width = 25
                },
                {
                    type = 'toggle',
                    label = 'Highlight Mouseover',
                    name = 'mouseoverBorderEnable',
                    currentValue = function()
                        return core:GetValueForUnit(unit, 'mouseoverBorderEnable')
                    end,
                    onChange = function(value)
                        core:UpdateValueForUnit(unit, 'mouseoverBorderEnable', value)
                        core:UpdateFrameForUnit(unit)
                        optionsCore:RefreshCurrentView()
                    end,
                    width = 50
                },
                {
                    type = 'color-picker',
                    label = 'Mouseover Border Color',
                    name = 'mouseoverBorderColor',
                    currentValue = function()
                        return core:GetValueForUnit(unit, 'mouseoverBorderColor')
                    end,
                    depends = function()
                        return core:GetValueForUnit(unit, 'mouseoverBorderEnable')
                    end,
                    onChange = function(value)
                        core:UpdateValueForUnit(unit, 'mouseoverBorderColor', value)
                        core:UpdateFrameForUnit(unit)
                    end,
                    width = 25
                },
            },
        })
    end

    if unit == 'target' or unit == 'focus' or unit == 'boss' or unit == 'arena' or unit == 'targettarget' then
        local overridesGroup = options[#options]
        local function executeOn()
            return core:GetValueForUnit(unit, 'executeEnable')
        end
        table.insert(overridesGroup.children, {
            type = 'optionGroup',
            label = 'Execute Highlight',
            accent = EXUI.const.colors.accentSecondary,
            titleSize = 14,
            collapsible = true,
            expanded = false,
            children = {
                {
                    type = 'toggle',
                    label = 'Enable',
                    name = 'executeEnable',
                    tooltip = { text = 'Highlights attackable units when their health drops below the threshold.' },
                    currentValue = executeOn,
                    onChange = function(value)
                        core:UpdateValueForUnit(unit, 'executeEnable', value)
                        core:UpdateFrameForUnit(unit)
                        optionsCore:RefreshCurrentView()
                    end,
                    width = 100
                },
                {
                    type = 'range',
                    label = 'Threshold %',
                    name = 'executeThreshold',
                    min = 5,
                    max = 50,
                    step = 1,
                    depends = executeOn,
                    currentValue = function()
                        return core:GetValueForUnit(unit, 'executeThreshold') or 20
                    end,
                    onChange = function(value)
                        core:UpdateValueForUnit(unit, 'executeThreshold', value)
                        core:UpdateFrameForUnit(unit)
                    end,
                    width = 33
                },
                {
                    type = 'dropdown',
                    label = 'Style',
                    name = 'executeStyle',
                    depends = executeOn,
                    getOptions = function()
                        return {
                            border = { label = 'Border', order = 1 },
                            glow = { label = 'Glow', order = 2 },
                        }
                    end,
                    currentValue = function()
                        return core:GetValueForUnit(unit, 'executeStyle') or 'border'
                    end,
                    onChange = function(value)
                        core:UpdateValueForUnit(unit, 'executeStyle', value)
                        core:UpdateFrameForUnit(unit)
                    end,
                    width = 33
                },
                {
                    type = 'color-picker',
                    label = 'Color',
                    name = 'executeColor',
                    hasOpacity = true,
                    depends = executeOn,
                    currentValue = function()
                        return core:GetValueForUnit(unit, 'executeColor') or { r = 1, g = 0.2, b = 0.2, a = 1 }
                    end,
                    onChange = function(value)
                        core:UpdateValueForUnit(unit, 'executeColor', value)
                        core:UpdateFrameForUnit(unit)
                    end,
                    width = 33
                },
            },
        })
    end

    return options
end
