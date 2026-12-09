---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local ufCore = EXUI:GetModule('uf-core')

local LSM = LibStub:GetLibrary("LibSharedMedia-3.0", true)

---@class EXUIUnitFramesOptionsCore
local core = EXUI:GetModule('uf-options-core')

local function generalGet(key)
    return ufCore:GetValueForUnit('general', key)
end

local function generalSet(key, value)
    ufCore:UpdateValueForUnit('general', key, value)
end

local function updateFrames()
    ufCore:UpdateAllFrames()
    ufCore:UpdateFrameForUnit('arena')
end

local function statusBarTexture()
    return generalGet('statusBarTexture')
end

local function isGradient(prefix)
    return function() return generalGet(prefix .. 'GradientMode') == 'gradient' end
end

local function fillFields(prefix)
    local fields = EXUI.barGradient:FillFields(prefix, generalGet, generalSet, {
        onChange = updateFrames,
        refreshOptions = function() core:RefreshCurrentView() end,
    })
    table.insert(fields, { type = 'spacer', width = 34 })
    return fields
end

-- Color with its own gradient end, stored as <key> and <key>GradientEnd
local function colorFields(prefix, key, label, applyColors, width, depends)
    return EXUI.barGradient:ColorFields({
        label = label,
        name = key,
        width = width,
        depends = depends,
        isGradient = isGradient(prefix),
        texture = statusBarTexture,
        getColor = function() return generalGet(key) end,
        setColor = function(value)
            generalSet(key, value)
            applyColors()
            updateFrames()
        end,
        getEnd = function() return generalGet(key .. 'GradientEnd') end,
        setEnd = function(value) generalSet(key .. 'GradientEnd', value) end,
    })
end

local function usesSmoothHealthColor()
    return generalGet('useSmoothHealthColor')
end

local function healthCurveFields()
    local fields = {}
    for _, point in ipairs({ 0, 0.25, 0.5, 0.75, 1 }) do
        local function getPoint(key)
            local curve = generalGet(key)
            return curve and curve[point]
        end
        local function setPoint(key, value)
            local curve = generalGet(key) or {}
            curve[point] = value
            generalSet(key, curve)
        end
        EXUI.utils.spreadTable(fields, EXUI.barGradient:ColorFields({
            label = (point * 100) .. '%',
            name = 'healthCurve' .. tostring(point):gsub('%.', ''),
            depends = usesSmoothHealthColor,
            isGradient = isGradient('health'),
            texture = statusBarTexture,
            getColor = function() return getPoint('healthCurve') or { r = 1, g = 1, b = 1, a = 1 } end,
            setColor = function(value)
                setPoint('healthCurve', value)
                ufCore:UpdateHealthColor()
                updateFrames()
            end,
            getEnd = function() return getPoint('healthCurveGradientEnd') end,
            setEnd = function(value) setPoint('healthCurveGradientEnd', value) end,
        }))
    end
    return fields
end

local function healthColorGroup(group, label)
    local children = {}
    for _, slot in ipairs(ufCore.HEALTH_COLORS) do
        if slot.group == group then
            EXUI.utils.spreadTable(children, colorFields('health', slot.key, slot.label,
                function() ufCore:UpdateHealthColor() end, 25))
        end
    end
    return {
        type = 'optionGroup',
        label = label,
        accent = EXUI.const.colors.accentSecondary,
        titleSize = 14,
        collapsible = true,
        expanded = false,
        children = children,
    }
end

local function powerColorFields()
    local fields = {}
    for _, powerType in ipairs(ufCore.POWER_COLORS) do
        EXUI.utils.spreadTable(fields, colorFields('power', 'powerColor' .. powerType, ufCore.POWER_LABELS[powerType],
            function() ufCore:UpdatePowerColors() end, 25))
    end
    return fields
end

local generalOption = {
    name = 'General',
    id = 'general',
    prefix = 'general',
    defaultMenu = 'general',
    menu = {
        {
            name = 'Textures',
            id = 'textures',
            options = {
                {
                    type = 'title',
                    label = 'Bar Textures',
                    width = 100,
                },
                {
                    type = 'dropdown',
                    name = 'statusBarTexture',
                    label = 'Status Bar Texture',
                    getOptions = function()
                        local list = LSM:List('statusbar')
                        local options = {}
                        for _, texture in pairs(list) do
                            options[texture] = texture
                        end
                        return options
                    end,
                    isTextureDropdown = true,
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'statusBarTexture')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'statusBarTexture', value)
                        ufCore:UpdateAllFrames()
                    end,
                    width = 50,
                },
                {
                    type = 'dropdown',
                    name = 'backgroundTexture',
                    label = 'Background Texture',
                    getOptions = function()
                        local list = LSM:List('statusbar')
                        local options = {
                            [''] = {
                                label = 'Same as Status Bar',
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
                        return ufCore:GetValueForUnit('general', 'backgroundTexture')
                    end,
                    getDisplayValue = function(value)
                        if value ~= '' then
                            return value
                        end
                        return ufCore:GetValueForUnit('general', 'statusBarTexture')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'backgroundTexture', value)
                        ufCore:UpdateAllFrames()
                        ufCore:UpdateFrameForUnit('arena')
                    end,
                    width = 50,
                },
                {
                    type = 'dropdown',
                    name = 'damageAbsorbTexture',
                    label = 'Damage Absorb Texture',
                    getOptions = function()
                        local list = LSM:List('statusbar')
                        local options = {}
                        for _, texture in pairs(list) do
                            options[texture] = texture
                        end
                        return options
                    end,
                    isTextureDropdown = true,
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'damageAbsorbTexture')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'damageAbsorbTexture', value)
                        ufCore:UpdateAllFrames()
                    end,
                    width = 50,
                },
                {
                    type = 'dropdown',
                    name = 'healAbsorbTexture',
                    label = 'Heal Absorb Texture',
                    getOptions = function()
                        local list = LSM:List('statusbar')
                        local options = {}
                        for _, texture in pairs(list) do
                            options[texture] = texture
                        end
                        return options
                    end,
                    isTextureDropdown = true,
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'healAbsorbTexture')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'healAbsorbTexture', value)
                        ufCore:UpdateAllFrames()
                    end,
                    width = 50,
                },
            }
        },
        {
            name = 'Colors',
            id = 'colors',
            options = {
                {
                    type = 'title',
                    label = 'Health',
                    name = 'healthTitle',
                    width = 100
                },
                {
                    type = 'toggle',
                    label = 'Use Custom Color',
                    name = 'useCustomHealthColor',
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'useCustomHealthColor')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'useCustomHealthColor', value)
                        ufCore:UpdateAllFrames()
                        core:RefreshCurrentView()
                    end,
                    width = 50
                },
                {
                    type = 'toggle',
                    label = 'Use Smooth Health Color',
                    name = 'useSmoothHealthColor',
                    tooltip = {
                        text = 'This overrides Custom Color.'
                    },
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'useSmoothHealthColor')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'useSmoothHealthColor', value)
                        ufCore:UpdateAllFrames()
                        core:RefreshCurrentView()
                    end,
                    width = 50
                },
                {
                    type = 'spacer',
                    width = 50
                },
                {
                    type = 'toggle',
                    label = 'Use Class Colored Backdrop',
                    name = 'useClassColoredBackdrop',
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'useClassColoredBackdrop')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'useClassColoredBackdrop', value)
                        ufCore:UpdateAllFrames()
                    end,
                    width = 50
                },
                {
                    type = 'toggle',
                    label = 'Use Custom Backdrop Color',
                    name = 'useCustomBackdropColor',
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'useCustomBackdropColor')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'useCustomBackdropColor', value)
                        ufCore:UpdateAllFrames()
                        core:RefreshCurrentView()
                    end,
                    width = 50
                },
                {
                    type = 'description',
                    label = 'Health Colors (for Smooth Health Color)',
                    name = 'healthCurveDescription',
                    depends = usesSmoothHealthColor,
                    width = 100
                },
                {
                    type = 'title',
                    label = 'Health Absorbs',
                    width = 100
                },
                {
                    type = 'color-picker',
                    label = 'Damage Absorb Color',
                    name = 'damageAbsorbColor',
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'damageAbsorbColor')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'damageAbsorbColor', value)
                        ufCore:UpdateAllFrames()
                    end,
                    width = 25
                },
                {
                    type = 'color-picker',
                    label = 'Heal Absorb Color',
                    name = 'healAbsorbColor',
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'healAbsorbColor')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'healAbsorbColor', value)
                        ufCore:UpdateAllFrames()
                    end,
                    width = 25
                },
                {
                    type = 'title',
                    label = 'Power',
                    name = 'powerTitle',
                    width = 100
                },
            }
        },
        {
            name = 'Style',
            id = 'style',
            options = {
                {
                    type = 'title',
                    label = 'Frame',
                    width = 100,
                    size = 18
                },
                {
                    type = 'dropdown',
                    name = 'frameStyle',
                    label = 'Frame Style',
                    getOptions = function()
                        return EXUI:GetModule('styles'):GetDropdownOptions()
                    end,
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'frameStyle')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'frameStyle', value)
                        ufCore:UpdateAllFrames()
                        ufCore:UpdateFrameForUnit('arena')
                    end,
                    width = 50,
                },
                {
                    type = 'button',
                    label = 'Manage Styles',
                    name = 'manageStyles',
                    width = 25,
                    onClick = function()
                        EXUI:GetModule('styles-options'):Open()
                    end,
                },
                {
                    type = 'spacer',
                    width = 25,
                },
                {
                    type = 'toggle',
                    label = 'Use Class Colored Border',
                    name = 'frameBorderClassColor',
                    tooltip = {
                        text = 'NPCs use Reaction Color. Border Color is used if neither is available.'
                    },
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'frameBorderClassColor')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'frameBorderClassColor', value)
                        ufCore:UpdateAllFrames()
                        ufCore:UpdateFrameForUnit('arena')
                    end,
                    width = 50
                },
                {
                    type = 'color-picker',
                    label = 'Border Color',
                    name = 'frameBorderColor',
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'frameBorderColor')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'frameBorderColor', value)
                        ufCore:UpdateAllFrames()
                        ufCore:UpdateFrameForUnit('arena')
                    end,
                    width = 25
                },
                {
                    type = 'title',
                    label = 'Cast Bar',
                    width = 100,
                    size = 18
                },
                {
                    type = 'dropdown',
                    name = 'castbarStyle',
                    label = 'Cast Bar Style',
                    getOptions = function()
                        return EXUI:GetModule('styles'):GetDropdownOptions()
                    end,
                    currentValue = function()
                        return ufCore:GetValueForUnit('general', 'castbarStyle')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('general', 'castbarStyle', value)
                        ufCore:UpdateAllFrames()
                        ufCore:UpdateFrameForUnit('arena')
                    end,
                    width = 50,
                },
                {
                    type = 'spacer',
                    width = 50,
                },
            }
        }
    }
}

for _, menu in ipairs(generalOption.menu) do
    if menu.id == 'colors' then
        local options = menu.options
        EXUI.utils.insertAfterField(options, 'healthTitle', fillFields('health'))
        EXUI.utils.insertAfterField(options, 'useCustomHealthColor',
            colorFields('health', 'customHealthColor', 'Custom Color', function() end, 25,
                function() return generalGet('useCustomHealthColor') end))
        EXUI.utils.insertAfterField(options, 'useCustomBackdropColor',
            colorFields('health', 'customBackdropColor', 'Custom Backdrop Color', function() end, 25,
                function() return generalGet('useCustomBackdropColor') end))
        local healthColors = healthCurveFields()
        table.insert(healthColors, healthColorGroup('class', 'Class Colors'))
        table.insert(healthColors, healthColorGroup('reaction', 'Reaction Colors'))
        table.insert(healthColors, healthColorGroup('other', 'Other Colors'))
        EXUI.utils.insertAfterField(options, 'healthCurveDescription', healthColors)
        EXUI.utils.insertAfterField(options, 'powerTitle', fillFields('power'))
        EXUI.utils.spreadTable(options, powerColorFields())
        table.insert(options, { type = 'title', label = 'Cast Bar', width = 100 })
        EXUI.utils.spreadTable(options, EXUI.barGradient:Fields('castbar', generalGet, generalSet, {
            texture = statusBarTexture,
            previewColor = function() return generalGet('castbarForegroundColor') end,
            onChange = updateFrames,
            refreshOptions = function() core:RefreshCurrentView() end,
        }))
        table.insert(options, {
            type = 'color-picker',
            label = 'Bar Color',
            name = 'castbarForegroundColor',
            currentValue = function() return generalGet('castbarForegroundColor') end,
            onChange = function(value)
                generalSet('castbarForegroundColor', value)
                updateFrames()
            end,
            width = 25,
        })
    end
end

core:AddOption(generalOption)
