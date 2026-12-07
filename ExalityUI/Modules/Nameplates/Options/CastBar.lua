---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUINameplatesOptionsHelpers
local helpers = EXUI:GetModule('np-options-helpers')

---@class EXUINameplatesOptionsCastBar
local castBar = EXUI:GetModule('np-options-cast-bar')

local function refreshOptions()
    EXUI:GetModule('np-options'):RefreshCurrentView()
end

local function isGradient()
    return helpers.Get('castbarGradientMode') == 'gradient'
end

-- Color that turns into a gradient input while the cast bar uses a gradient fill
local function barColor(label, key, width)
    return EXUI.barGradient:ColorFields({
        label = label,
        name = key,
        width = width,
        isGradient = isGradient,
        getColor = function() return helpers.Get(key) end,
        setColor = function(value) helpers.Set(key, value) end,
        getEnd = function() return helpers.Get(key .. 'GradientEnd') end,
        setEnd = function(value) EXUI:GetModule('np-core'):SetValue(key .. 'GradientEnd', value) end,
        texture = function() return helpers.Get('statusBarTexture') end,
    })
end

function castBar:GetMenu()
    return {
        {
            id = 'general',
            name = 'General',
            options = function()
                return {
                    helpers.ElementToggle('castbarEnable'),
                    helpers.Dropdown('Cast Bar Style', 'castbarStyle', function()
                        return EXUI:GetModule('styles'):GetDropdownOptions()
                    end, 50),
                    helpers.Range('Height', 'castbarHeight', 4, 40, 1, 50),
                    helpers.Range('Y Offset', 'castbarYOff', -40, 40, 1, 50),
                }
            end,
        },
        {
            id = 'icon',
            name = 'Icon',
            options = function()
                return {
                    helpers.Toggle('Show Icon', 'castbarShowIcon'),
                    helpers.Range('Width', 'castbarIconWidth', 4, 80, 1, 50),
                }
            end,
        },
        {
            id = 'name',
            name = 'Spell Name',
            options = function()
                return {
                    helpers.Toggle('Show Spell Name', 'castbarShowName'),
                    helpers.Range('Size', 'castbarNameFontSize', 1, 40, 1, 50),
                    { type = 'title', label = 'Position', width = 100, size = 18 },
                    helpers.Anchor('Anchor Point', 'castbarNameAnchorPoint', 25),
                    helpers.Anchor('Relative Anchor Point', 'castbarNameRelativeAnchorPoint', 25),
                    helpers.Range('X Offset', 'castbarNameXOffset', -200, 200, 1, 25),
                    helpers.Range('Y Offset', 'castbarNameYOffset', -200, 200, 1, 25),
                }
            end,
        },
        {
            id = 'timer',
            name = 'Timer',
            options = function()
                return {
                    helpers.Toggle('Show Timer', 'castbarShowTime'),
                    helpers.Range('Size', 'castbarTimeFontSize', 1, 40, 1, 50),
                    { type = 'title', label = 'Position', width = 100, size = 18 },
                    helpers.Anchor('Anchor Point', 'castbarTimeAnchorPoint', 25),
                    helpers.Anchor('Relative Anchor Point', 'castbarTimeRelativeAnchorPoint', 25),
                    helpers.Range('X Offset', 'castbarTimeXOffset', -200, 200, 1, 25),
                    helpers.Range('Y Offset', 'castbarTimeYOffset', -200, 200, 1, 25),
                }
            end,
        },
        {
            id = 'target',
            name = 'Target',
            options = function()
                return {
                    helpers.Toggle('Show Target', 'castbarShowTarget'),
                    helpers.Range('Size', 'castbarTargetFontSize', 1, 40, 1, 50),
                    { type = 'title', label = 'Position', width = 100, size = 18 },
                    helpers.Anchor('Anchor Point', 'castbarTargetAnchorPoint', 25),
                    helpers.Anchor('Relative Anchor Point', 'castbarTargetRelativeAnchorPoint', 25),
                    helpers.Range('X Offset', 'castbarTargetXOffset', -200, 200, 1, 25),
                    helpers.Range('Y Offset', 'castbarTargetYOffset', -200, 200, 1, 25),
                }
            end,
        },
        {
            id = 'interrupted',
            name = 'Interrupted',
            options = function()
                local fields = {
                    helpers.Toggle('Show Interrupted', 'castbarShowInterrupt'),
                    helpers.Range('Hold Duration', 'castbarInterruptHold', 0.2, 3, 0.1, 50),
                }
                EXUI.utils.append(fields, barColor('Bar Color', 'castbarInterruptBarColor', 50))
                EXUI.utils.append(fields, {
                    helpers.FontDropdown('Font', 'castbarInterruptFont', 33),
                    helpers.Dropdown('Font Flag', 'castbarInterruptFontFlag', function()
                        return EXUI.const.fontFlags
                    end, 33),
                    helpers.Range('Size', 'castbarInterruptFontSize', 1, 40, 1, 33),
                })
                EXUI.utils.append(fields, helpers.ShadowFields('castbarInterruptFont', 25, true))
                EXUI.utils.append(fields, {
                    helpers.Color('Fallback Color', 'castbarInterruptColor', 50),
                    { type = 'title', label = 'Position', width = 100, size = 18 },
                    helpers.Anchor('Anchor Point', 'castbarInterruptAnchorPoint', 25),
                    helpers.Anchor('Relative Anchor Point', 'castbarInterruptRelativeAnchorPoint', 25),
                    helpers.Range('X Offset', 'castbarInterruptXOffset', -200, 200, 1, 25),
                    helpers.Range('Y Offset', 'castbarInterruptYOffset', -200, 200, 1, 25),
                })
                return fields
            end,
        },
        {
            id = 'font',
            name = 'Font',
            options = function()
                local fields = {
                    helpers.FontDropdown('Font', 'castbarFont', 33),
                    helpers.Dropdown('Font Flag', 'castbarFontFlag', function()
                        return EXUI.const.fontFlags
                    end, 33),
                    helpers.Color('Color', 'castbarFontColor', 33),
                }
                return EXUI.utils.append(fields, helpers.ShadowFields('castbarFont', 25))
            end,
        },
        {
            id = 'colors',
            name = 'Colors',
            options = function()
                local sparkWidth = helpers.Range('Spark Width', 'castbarSparkWidth', 1, 8, 1, 25)
                sparkWidth.advanced = true
                local fields = EXUI.barGradient:FillFields('castbar', helpers.Get, helpers.Set, {
                    label = 'Cast Bar Fill',
                    width = 50,
                    refreshOptions = refreshOptions,
                })
                EXUI.utils.append(fields, barColor('Interruptible', 'castbarForegroundColor', 33))
                EXUI.utils.append(fields, barColor('Interrupted', 'castbarInterruptBarColor', 33))
                return EXUI.utils.append(fields, {
                    helpers.Color('Uninterruptible', 'castbarUninterruptibleColor', 33),
                    helpers.Color('Background', 'castbarBackgroundColor', 33),
                    helpers.Color('Spark', 'castbarSparkColor', 33),
                    sparkWidth,
                })
            end,
        },
    }
end
