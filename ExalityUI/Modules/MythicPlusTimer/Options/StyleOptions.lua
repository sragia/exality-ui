---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIMythicPlusTimerModule
local mythicPlusTimer = EXUI:GetModule('mythic-plus-timer')

---@class EXUIMythicPlusTimerStyleOptions
local styleOptions = EXUI:GetModule('mythic-plus-timer-style-options')

local LSM = LibStub('LibSharedMedia-3.0', true)

local TEXT_ELEMENTS = {
    { prefix = 'keyLevel', label = 'Key Level' },
    { prefix = 'elapsed', label = 'Elapsed Timer' },
    {
        prefix = 'maxTimer',
        label = 'Max Timer',
        showKey = 'showMaxTimer',
        colors = { { name = 'maxTimerColor', label = 'Color' } },
    },
    { prefix = 'death', label = 'Death Counter', showKey = 'showDeathCounter' },
    { prefix = 'deathPenalty', label = 'Death Penalty' },
    { prefix = 'milestone', label = 'Milestone Timer' },
    { prefix = 'forcesPercent', label = 'Forces Percent' },
    { prefix = 'forcesRaw', label = 'Forces Count' },
    {
        prefix = 'boss',
        label = 'Boss Names',
        showKey = 'showBossNames',
        colors = {
            { name = 'bossKilledColor', label = 'Killed Color' },
            { name = 'bossPendingColor', label = 'Pending Color' },
        },
    },
}

local function enabled()
    return mythicPlusTimer.Data:GetValue('enable')
end

local function splitsShown()
    return enabled() and mythicPlusTimer.Data:GetValue('showSplitComparison') ~= false
end

local function colorField(field)
    local key = field.name
    field.type = 'color-picker'
    field.currentValue = function()
        return mythicPlusTimer.Data:GetValue(key)
    end
    field.onChange = function(value)
        mythicPlusTimer.Data:SetValue(key, value)
        mythicPlusTimer:Configure()
    end
    return field
end

local function gradientFields(prefix)
    return EXUI.barGradient:Fields(prefix,
        function(key) return mythicPlusTimer.Data:GetValue(key) end,
        function(key, value) mythicPlusTimer.Data:SetValue(key, value) end,
        {
            texture = function() return mythicPlusTimer.Data:GetValue('barTexture') end,
            previewColor = function()
                local bar = mythicPlusTimer.Data:GetValue(prefix)
                return bar and bar.fill
            end,
            depends = enabled,
            onChange = function() mythicPlusTimer:Configure() end,
            refreshOptions = function() EXUI:GetModule('options-fields'):RefreshOptions() end,
        })
end

local function textElementFields(element)
    local prefix = element.prefix
    local depends = enabled
    if element.showKey then
        depends = function()
            return enabled() and mythicPlusTimer.Data:GetValue(element.showKey)
        end
    end

    local fields = {
        {
            type = 'title',
            label = element.label,
            size = 14,
            width = 100,
            expanded = false,
            depends = depends,
        },
        {
            type = 'range',
            label = 'Font Size',
            name = prefix .. 'FontSize',
            min = 8,
            max = 32,
            step = 1,
            depends = depends,
            currentValue = function()
                return mythicPlusTimer.Data:GetValue(prefix .. 'FontSize')
            end,
            onChange = function(value)
                mythicPlusTimer.Data:SetValue(prefix .. 'FontSize', value)
                mythicPlusTimer:Configure()
            end,
            width = 50,
        },
    }

    if element.colors then
        for _, color in ipairs(element.colors) do
            fields[#fields + 1] = colorField({ name = color.name, label = color.label, depends = depends, width = 25 })
        end
    else
        fields[#fields + 1] = { type = 'spacer', width = 50, depends = depends }
    end

    EXUI.utils.append(fields, {
        {
            type = 'dropdown',
            label = 'Font',
            name = prefix .. 'Font',
            getOptions = function()
                local fonts = LSM and LSM:List('font') or { 'DMSans' }
                local options = {}
                for _, font in ipairs(fonts) do
                    options[font] = font
                end
                return options
            end,
            isFontDropdown = true,
            depends = depends,
            currentValue = function()
                return mythicPlusTimer.Data:GetValue(prefix .. 'Font')
            end,
            onChange = function(value)
                mythicPlusTimer.Data:SetValue(prefix .. 'Font', value)
                mythicPlusTimer:Configure()
            end,
            width = 50,
        },
        {
            type = 'dropdown',
            label = 'Font Flag',
            name = prefix .. 'FontFlag',
            getOptions = function()
                return EXUI.const.fontFlags
            end,
            depends = depends,
            currentValue = function()
                return mythicPlusTimer.Data:GetValue(prefix .. 'FontFlag')
            end,
            onChange = function(value)
                mythicPlusTimer.Data:SetValue(prefix .. 'FontFlag', value)
                mythicPlusTimer:Configure()
            end,
            width = 50,
        },
    })

    return EXUI.utils.append(fields, EXUI.utils.fontShadowFields(
        prefix .. 'Font',
        function(key)
            return mythicPlusTimer.Data:GetValue(key)
        end,
        function(key, value)
            mythicPlusTimer.Data:SetValue(key, value)
            mythicPlusTimer:Configure()
        end,
        25,
        function()
            EXUI:GetModule('options-fields'):RefreshOptions()
        end,
        { depends = depends, fillRow = true }
    ))
end

local function barColorField(prefix, part, field)
    field.type = 'color-picker'
    field.depends = enabled
    field.width = 33
    field.currentValue = function()
        local bar = mythicPlusTimer.Data:GetValue(prefix)
        return bar and bar[part]
    end
    field.onChange = function(value)
        local bar = mythicPlusTimer.Data:GetValue(prefix) or {}
        bar[part] = value
        mythicPlusTimer.Data:SetValue(prefix, bar)
        mythicPlusTimer:Configure()
    end
    return field
end

local function barFields(prefix, heightKey, title)
    title.type = 'title'
    title.size = 14
    title.width = 100
    title.depends = enabled
    local fields = {
        title,
        {
            type = 'range',
            label = 'Height',
            name = heightKey,
            min = 6,
            max = 32,
            step = 1,
            depends = enabled,
            currentValue = function()
                return mythicPlusTimer.Data:GetValue(heightKey)
            end,
            onChange = function(value)
                mythicPlusTimer.Data:SetValue(heightKey, value)
                mythicPlusTimer:Configure()
            end,
            width = 50,
        },
        { type = 'spacer', width = 50, depends = enabled },
        barColorField(prefix, 'fill', { label = 'Fill Color', name = prefix .. 'Fill' }),
        barColorField(prefix, 'border', { label = 'Border Color', name = prefix .. 'Border' }),
        barColorField(prefix, 'background', { label = 'Background Color', name = prefix .. 'Background' }),
    }
    return EXUI.utils.append(fields, gradientFields(prefix))
end

function styleOptions:GetOptions()
    local options = {
        {
            type = 'title',
            label = 'Bars',
            width = 100,
            depends = enabled,
        },
        {
            type = 'range',
            label = 'Bar Width',
            name = 'barWidth',
            min = 140,
            max = 400,
            step = 1,
            depends = enabled,
            currentValue = function()
                return mythicPlusTimer.Data:GetValue('barWidth')
            end,
            onChange = function(value)
                mythicPlusTimer.Data:SetValue('barWidth', value)
                mythicPlusTimer:Configure()
            end,
            width = 50,
        },
        {
            type = 'dropdown',
            label = 'Bar Texture',
            name = 'barTexture',
            getOptions = function()
                local textures = LSM and LSM:List('statusbar') or { 'ExalityUI Noisy' }
                local optionsMap = {}
                for _, texture in ipairs(textures) do
                    optionsMap[texture] = texture
                end
                return optionsMap
            end,
            isTextureDropdown = true,
            depends = enabled,
            currentValue = function()
                return mythicPlusTimer.Data:GetValue('barTexture')
            end,
            onChange = function(value)
                mythicPlusTimer.Data:SetValue('barTexture', value)
                mythicPlusTimer:Configure()
            end,
            width = 50,
        },
        {
            type = 'range',
            label = 'Bar Border Thickness',
            name = 'barBorderThickness',
            min = 0,
            max = 4,
            step = 1,
            depends = enabled,
            currentValue = function()
                return mythicPlusTimer.Data:GetValue('barBorderThickness')
            end,
            onChange = function(value)
                mythicPlusTimer.Data:SetValue('barBorderThickness', value)
                mythicPlusTimer:Configure()
            end,
            width = 50,
        },
    }

    EXUI.utils.append(options, barFields('timerBar', 'timerBarHeight', { label = 'Timer Bar' }))
    EXUI.utils.append(options, barFields('forcesBar', 'forcesBarHeight', { label = 'Forces Bar' }))

    EXUI.utils.append(options, {
        {
            type = 'title',
            label = 'Text',
            width = 100,
            depends = enabled,
        },
        colorField({
            name = 'elapsedColor',
            label = 'Text Color',
            depends = enabled,
            width = 33,
            tooltip = { text = 'Color of the elapsed timer, key level, milestone and forces texts.' },
        }),
        colorField({ name = 'splitAheadColor', label = 'Split Ahead Color', depends = splitsShown, width = 33 }),
        colorField({ name = 'splitBehindColor', label = 'Split Behind Color', depends = splitsShown, width = 33 }),
    })

    for _, element in ipairs(TEXT_ELEMENTS) do
        EXUI.utils.append(options, textElementFields(element))
    end

    return options
end
