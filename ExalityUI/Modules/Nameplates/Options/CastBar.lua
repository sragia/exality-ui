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

local function textPage(showLabel, showKey, prefix)
    return function()
        local fields = {
            helpers.ElementToggle(showKey, showLabel),
            helpers.Range('Font Size', prefix .. 'FontSize', 1, 40, 1, 50),
        }
        return EXUI.utils.append(fields, helpers.PositionFields(prefix))
    end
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
                    helpers.ElementToggle('castbarShowIcon', 'Show Icon'),
                    helpers.Range('Width', 'castbarIconWidth', 4, 80, 1, 50),
                }
            end,
        },
        {
            id = 'name',
            name = 'Spell Name',
            options = textPage('Show Spell Name', 'castbarShowName', 'castbarName'),
        },
        {
            id = 'timer',
            name = 'Timer',
            options = textPage('Show Timer', 'castbarShowTime', 'castbarTime'),
        },
        {
            id = 'target',
            name = 'Target',
            options = textPage('Show Target', 'castbarShowTarget', 'castbarTarget'),
        },
        {
            id = 'interrupted',
            name = 'Interrupted',
            options = function()
                local fields = {
                    helpers.ElementToggle('castbarShowInterrupt', 'Show Interrupted'),
                    { type = 'title', label = 'Bar', width = 100, size = 18 },
                }
                EXUI.utils.append(fields, barColor('Color', 'castbarInterruptBarColor', 25))
                table.insert(fields, helpers.Range('Hold Duration', 'castbarInterruptHold', 0.2, 3, 0.1, 25))
                table.insert(fields, { type = 'title', label = 'Font Style', width = 100, size = 18 })
                local fontFields = helpers.FontFields('castbarInterrupt', 'castbarInterruptColor')
                fontFields[2].tooltip = { text = 'Used when the class of the interrupter is unknown.' }
                EXUI.utils.append(fields, fontFields)
                return EXUI.utils.append(fields, helpers.PositionFields('castbarInterrupt'))
            end,
        },
        {
            id = 'font',
            name = 'Font',
            options = function()
                local fields = {
                    helpers.Color('Color', 'castbarFontColor', 25),
                    helpers.FontDropdown('Font', 'castbarFont', 25),
                    helpers.FontFlagDropdown('castbarFontFlag', 25),
                    { type = 'spacer', width = 25 },
                }
                return EXUI.utils.append(fields, helpers.ShadowFields('castbarFont'))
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
                EXUI.utils.append(fields, barColor('Interruptible', 'castbarForegroundColor', 25))
                table.insert(fields, helpers.Color('Uninterruptible', 'castbarUninterruptibleColor', 25))
                EXUI.utils.append(fields, barColor('Interrupted', 'castbarInterruptBarColor', 25))
                return EXUI.utils.append(fields, {
                    helpers.Color('Background', 'castbarBackgroundColor', 25),
                    helpers.Color('Spark', 'castbarSparkColor', 25),
                    sparkWidth,
                })
            end,
        },
    }
end
