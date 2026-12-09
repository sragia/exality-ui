---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIObjectiveTrackerModule
local objectiveTracker = EXUI:GetModule('objective-tracker')

---@class EXUIObjectiveTrackerStyleOptions
local styleOptions = EXUI:GetModule('objective-tracker-style-options')

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUIObjectiveTrackerDefaults
local defaults = EXUI:GetModule('objective-tracker-defaults')

local LSM = LibStub('LibSharedMedia-3.0', true)

local function enabled()
    return objectiveTracker.Data:GetValue('enable')
end

local function customHeaderStyleEnabled()
    return objectiveTracker.Data:GetValue('enable')
        and objectiveTracker.Data:GetValue('customHeaderStyle')
end

local COLOR_KEYS = {
    { key = 'CategoryHeader', label = 'Category Title' },
    { key = 'BlockHeader', label = 'Quest Title' },
    { key = 'QuestGroupHeader', label = 'Quest Category Title' },
    { key = 'Normal', label = 'Normal Text' },
    { key = 'Complete', label = 'Complete' },
    { key = 'Failed', label = 'Failed' },
    { key = 'TimeLeft', label = 'Time Left' },
}

local function fontFields(prefix, title)
    title.type = 'title'
    title.size = 14
    title.width = 100
    title.depends = enabled
    local fields = {
        title,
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
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue(prefix .. 'Font')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue(prefix .. 'Font', value)
                objectiveTracker:Configure()
            end,
            width = 50,
        },
        {
            type = 'range',
            label = 'Font Size',
            name = prefix .. 'FontSize',
            min = 8,
            max = 24,
            step = 1,
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue(prefix .. 'FontSize')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue(prefix .. 'FontSize', value)
                objectiveTracker:Configure()
            end,
            width = 25,
        },
        {
            type = 'dropdown',
            label = 'Font Flag',
            name = prefix .. 'FontFlag',
            getOptions = function()
                return EXUI.const.fontFlags
            end,
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue(prefix .. 'FontFlag')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue(prefix .. 'FontFlag', value)
                objectiveTracker:Configure()
            end,
            width = 25,
        },
    }
    return EXUI.utils.append(fields, EXUI.utils.fontShadowFields(
        prefix .. 'Font',
        function(key)
            return objectiveTracker.Data:GetValue(key)
        end,
        function(key, value)
            objectiveTracker.Data:SetValue(key, value)
            objectiveTracker:Configure()
        end,
        25,
        function()
            optionsFields:RefreshOptions()
        end,
        {
            depends = enabled,
            fillRow = true,
        }
    ))
end

function styleOptions:GetOptions()
    local function questGroupsEnabled()
        return enabled() and objectiveTracker.Data:GetValue('groupQuestsByHeader')
    end

    local options = {
        {
            type = 'title',
            label = 'Text',
            width = 100,
            depends = enabled,
        },
        {
            type = 'dropdown',
            label = 'Text Alignment',
            name = 'textAlign',
            getOptions = function()
                return {
                    LEFT = 'Left',
                    RIGHT = 'Right',
                }
            end,
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('textAlign')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('textAlign', value)
                objectiveTracker:Configure()
            end,
            width = 50,
        },
    }

    EXUI.utils.append(options, fontFields('container', { label = 'Container Title' }))
    EXUI.utils.append(options, fontFields('moduleHeader', { label = 'Category Header' }))
    EXUI.utils.append(options, fontFields('blockHeader', { label = 'Block Title' }))
    EXUI.utils.append(options, fontFields('line', { label = 'Objective Line' }))

    table.insert(options, {
        type = 'title',
        label = 'Colors',
        width = 100,
        depends = enabled,
    })

    for _, colorDef in ipairs(COLOR_KEYS) do
        table.insert(options, {
            type = 'color-picker',
            label = colorDef.label,
            name = 'color_' .. colorDef.key,
            depends = enabled,
            currentValue = function()
                local colors = objectiveTracker.Data:GetValue('colors')
                return colors[colorDef.key] or defaults.DEFAULT_COLORS[colorDef.key]
            end,
            onChange = function(value)
                local colors = objectiveTracker.Data:GetValue('colors')
                colors[colorDef.key] = value
                objectiveTracker.Data:SetValue('colors', colors)
                objectiveTracker:Configure()
            end,
            width = 25,
        })
    end

    EXUI.utils.append(options, {
        {
            type = 'color-picker',
            label = 'Super-Track Highlight',
            name = 'superTrackColor',
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('superTrackColor')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('superTrackColor', value)
                objectiveTracker:Configure()
            end,
            width = 25,
        },
        {
            type = 'toggle',
            label = 'Color Quests by Difficulty',
            name = 'questDifficultyColor',
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('questDifficultyColor')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('questDifficultyColor', value)
                objectiveTracker:Configure()
            end,
            width = 50,
        },
        {
            type = 'toggle',
            label = 'Show Quest Level',
            name = 'showQuestLevel',
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('showQuestLevel')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('showQuestLevel', value)
                objectiveTracker:Configure()
            end,
            width = 50,
        },
        {
            type = 'title',
            label = 'Progress Bar',
            width = 100,
            depends = enabled,
        },
        {
            type = 'range',
            label = 'Bar Height',
            name = 'progressBarHeight',
            min = 6,
            max = 24,
            step = 1,
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('progressBarHeight')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('progressBarHeight', value)
                objectiveTracker:Configure()
            end,
            width = 50,
        },
        {
            type = 'range',
            label = 'Border Thickness',
            name = 'progressBarBorderThickness',
            min = 0,
            max = 3,
            step = 1,
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('progressBarBorderThickness')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('progressBarBorderThickness', value)
                objectiveTracker:Configure()
            end,
            width = 50,
        },
        {
            type = 'color-picker',
            label = 'Fill Color',
            name = 'progressBarFillColor',
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('progressBarFillColor')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('progressBarFillColor', value)
                objectiveTracker:Configure()
            end,
            width = 33,
        },
        {
            type = 'color-picker',
            label = 'Background Color',
            name = 'progressBarBackgroundColor',
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('progressBarBackgroundColor')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('progressBarBackgroundColor', value)
                objectiveTracker:Configure()
            end,
            width = 33,
        },
        {
            type = 'color-picker',
            label = 'Border Color',
            name = 'progressBarBorderColor',
            depends = enabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('progressBarBorderColor')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('progressBarBorderColor', value)
                objectiveTracker:Configure()
            end,
            width = 33,
        },
        {
            type = 'title',
            label = 'Headers',
            width = 100,
            depends = enabled,
        },
        {
            type = 'title',
            label = 'Category Header',
            size = 14,
            width = 100,
            depends = enabled,
        },
        {
            type = 'toggle',
            label = 'Custom Header Style',
            name = 'customHeaderStyle',
            depends = enabled,
            onChange = function(value)
                objectiveTracker.Data:SetValue('customHeaderStyle', value)
                objectiveTracker:Configure()
                optionsFields:RefreshOptionsDelayed()
            end,
            currentValue = function()
                return objectiveTracker.Data:GetValue('customHeaderStyle')
            end,
            width = 50,
        },
        {
            type = 'color-picker',
            label = 'Background Color',
            name = 'headerBackgroundColor',
            depends = customHeaderStyleEnabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('headerBackgroundColor')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('headerBackgroundColor', value)
                objectiveTracker:Configure()
            end,
            width = 25,
        },
        {
            type = 'color-picker',
            label = 'Border Color',
            name = 'headerBorderColor',
            depends = customHeaderStyleEnabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('headerBorderColor')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('headerBorderColor', value)
                objectiveTracker:Configure()
            end,
            width = 25,
        },
        {
            type = 'range',
            label = 'Border Thickness',
            name = 'headerBorderThickness',
            min = 0,
            max = 3,
            step = 1,
            depends = customHeaderStyleEnabled,
            currentValue = function()
                return objectiveTracker.Data:GetValue('headerBorderThickness')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('headerBorderThickness', value)
                objectiveTracker:Configure()
            end,
            width = 50,
        },
        { type = 'spacer', width = 50, depends = customHeaderStyleEnabled },
        {
            type = 'toggle',
            label = 'Show Underline',
            name = 'showCategoryHeaderLine',
            depends = enabled,
            onChange = function(value)
                objectiveTracker.Data:SetValue('showCategoryHeaderLine', value)
                objectiveTracker:Configure()
                optionsFields:RefreshOptionsDelayed()
            end,
            currentValue = function()
                return objectiveTracker.Data:GetValue('showCategoryHeaderLine')
            end,
            width = 50,
        },
        {
            type = 'color-picker',
            label = 'Underline Color',
            name = 'categoryHeaderLineColor',
            depends = function()
                return objectiveTracker.Data:GetValue('enable')
                    and objectiveTracker.Data:GetValue('showCategoryHeaderLine')
            end,
            currentValue = function()
                return objectiveTracker.Data:GetValue('categoryHeaderLineColor')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('categoryHeaderLineColor', value)
                objectiveTracker:Configure()
            end,
            width = 25,
        },
        {
            type = 'range',
            label = 'Underline Thickness',
            name = 'categoryHeaderLineThickness',
            min = 1,
            max = 4,
            step = 1,
            depends = function()
                return objectiveTracker.Data:GetValue('enable')
                    and objectiveTracker.Data:GetValue('showCategoryHeaderLine')
            end,
            currentValue = function()
                return objectiveTracker.Data:GetValue('categoryHeaderLineThickness')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('categoryHeaderLineThickness', value)
                objectiveTracker:Configure()
            end,
            width = 25,
        },
        {
            type = 'title',
            label = 'Quest Category',
            size = 14,
            width = 100,
            depends = questGroupsEnabled,
        },
        {
            type = 'toggle',
            label = 'Show Underline',
            name = 'showQuestGroupLine',
            depends = questGroupsEnabled,
            onChange = function(value)
                objectiveTracker.Data:SetValue('showQuestGroupLine', value)
                objectiveTracker:Configure()
                optionsFields:RefreshOptionsDelayed()
            end,
            currentValue = function()
                return objectiveTracker.Data:GetValue('showQuestGroupLine')
            end,
            width = 50,
        },
        {
            type = 'color-picker',
            label = 'Underline Color',
            name = 'questGroupLineColor',
            depends = function()
                return questGroupsEnabled() and objectiveTracker.Data:GetValue('showQuestGroupLine')
            end,
            currentValue = function()
                return objectiveTracker.Data:GetValue('questGroupLineColor')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('questGroupLineColor', value)
                objectiveTracker:Configure()
            end,
            width = 25,
        },
        {
            type = 'range',
            label = 'Underline Thickness',
            name = 'questGroupLineThickness',
            min = 1,
            max = 4,
            step = 1,
            depends = function()
                return questGroupsEnabled() and objectiveTracker.Data:GetValue('showQuestGroupLine')
            end,
            currentValue = function()
                return objectiveTracker.Data:GetValue('questGroupLineThickness')
            end,
            onChange = function(value)
                objectiveTracker.Data:SetValue('questGroupLineThickness', value)
                objectiveTracker:Configure()
            end,
            width = 25,
        },
    })

    return options
end
