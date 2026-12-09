---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub:GetLibrary('LibSharedMedia-3.0', true)

---@class EXUIResourceDisplaysCore
local RDCore = EXUI:GetModule('resource-displays-core')

---@class EXUIResourceDisplaysHelpers
local helpers = EXUI:GetModule('resource-displays-helpers')

local textElement = EXUI:GetModule('resource-displays-elements-text')

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

local FORMAT_OPTIONS = {
    current = { label = 'Current', order = 1 },
    ['current/max'] = { label = 'Current / Max', order = 2 },
}

local POWER_FORMAT_OPTIONS = {
    current = { label = 'Current', order = 1 },
    ['current/max'] = { label = 'Current / Max', order = 2 },
    percent = { label = 'Percent', order = 3 },
    ['current-percent'] = { label = 'Current (Percent)', order = 4 },
}

textElement.JUSTIFY_MAP = {
    LEFT = 'LEFT',
    CENTER = 'CENTER',
    RIGHT = 'RIGHT',
}

textElement.Create = function(self, frame)
    local text = frame.ElementFrame:CreateFontString(nil, 'OVERLAY')
    text:SetFont(EXUI.const.fonts.DEFAULT, 12, 'OUTLINE')
    return text
end

textElement.Update = function(self, frame)
    local db = frame.db
    local text = frame.Text
    if not text then
        return
    end

    if not db.showText then
        text:Hide()
        return
    end

    text:Show()

    if db.font then
        local font = LSM:Fetch('font', db.font)
        text:SetFont(font, db.fontSize, db.fontFlag)
    end
    EXUI.utils.applyFontShadowFrom(text, db, 'font')

    if db.textColor then
        text:SetVertexColor(db.textColor.r, db.textColor.g, db.textColor.b, db.textColor.a)
    end

    local justify = db.textJustify or 'CENTER'
    text:SetJustifyH(justify)

    text:ClearAllPoints()
    text:SetPoint(db.textAnchorPoint, frame.ElementFrame, db.textRelativeAnchorPoint, db.textXOff, db.textYOff)
end

---@param percent number? 0-100, for displays that offer the percent formats
textElement.SetPowerText = function(self, frame, current, max, percent, style)
    local db = frame.db
    local text = frame.Text
    if not text or not db.showText then
        return
    end
    text:SetText(helpers:FormatPowerText(db.textFormat, current, max, style or db.numberStyle, percent))
    text:Show()
end

---@param withPercent boolean? offer the Percent formats
textElement.GetOptions = function(self, displayID, withPercent)
    local function showText()
        return RDCore:GetValueForDisplay(displayID, 'showText')
    end
    local function set(key, value)
        RDCore:UpdateValueForDisplay(displayID, key, value)
        RDCore:RefreshDisplayByID(displayID)
    end
    local fields = {
        {
            type = 'title',
            label = 'Text',
            width = 100,
        },
        {
            type = 'toggle',
            label = 'Show',
            name = 'showText',
            currentValue = showText,
            onChange = function(value)
                set('showText', value)
                optionsFields:RefreshOptionsDelayed()
            end,
            width = 100,
        },
        {
            type = 'dropdown',
            label = 'Format',
            name = 'textFormat',
            getOptions = function() return withPercent and POWER_FORMAT_OPTIONS or FORMAT_OPTIONS end,
            depends = showText,
            currentValue = function()
                local format = RDCore:GetValueForDisplay(displayID, 'textFormat') or 'current'
                if format == 'current/max' or (withPercent and helpers:IsPercentFormat(format)) then
                    return format
                end
                return 'current'
            end,
            onChange = function(value)
                set('textFormat', value)
            end,
            width = 33,
        },
        {
            type = 'dropdown',
            label = 'Number Style',
            name = 'numberStyle',
            tooltip = {
                text = 'Abbreviated shortens large values (1.2M). Full writes the whole value with separators (1,234,567), Full (Plain) without them.',
            },
            getOptions = function()
                return {
                    abbreviated = { label = 'Abbreviated', order = 1 },
                    full = { label = 'Full', order = 2 },
                    plain = { label = 'Full (Plain)', order = 3 },
                }
            end,
            depends = function()
                return showText() and not (withPercent and RDCore:GetValueForDisplay(displayID, 'textFormat') == 'percent')
            end,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'numberStyle') or 'abbreviated'
            end,
            onChange = function(value)
                set('numberStyle', value)
            end,
            width = 33,
        },
        {
            type = 'dropdown',
            label = 'Alignment',
            name = 'textJustify',
            getOptions = function()
                return {
                    LEFT = { label = 'Left', order = 1 },
                    CENTER = { label = 'Center', order = 2 },
                    RIGHT = { label = 'Right', order = 3 },
                }
            end,
            depends = showText,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'textJustify') or 'CENTER'
            end,
            onChange = function(value)
                set('textJustify', value)
            end,
            width = 33,
        },
        {
            type = 'dropdown',
            label = 'Font',
            name = 'font',
            getOptions = function()
                local options = {}
                for _, font in pairs(LSM:List('font')) do
                    options[font] = font
                end
                return options
            end,
            isFontDropdown = true,
            depends = showText,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'font')
            end,
            onChange = function(value)
                set('font', value)
            end,
            width = 25,
        },
        {
            type = 'range',
            label = 'Font Size',
            name = 'fontSize',
            min = 1,
            max = 40,
            step = 1,
            width = 25,
            depends = showText,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'fontSize')
            end,
            onChange = function(value)
                set('fontSize', value)
            end,
        },
        {
            type = 'dropdown',
            label = 'Font Flag',
            name = 'fontFlag',
            getOptions = function()
                return EXUI.const.fontFlags
            end,
            depends = showText,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'fontFlag')
            end,
            onChange = function(value)
                set('fontFlag', value)
            end,
            width = 25,
        },
        {
            type = 'color-picker',
            label = 'Color',
            name = 'textColor',
            depends = showText,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'textColor')
            end,
            onChange = function(value)
                set('textColor', value)
            end,
            width = 25,
        },
    }
    EXUI.utils.append(fields, helpers:FontShadowFields(displayID, 'font', showText))
    EXUI.utils.append(fields, {
        {
            type = 'anchor-point',
            label = 'Anchor Point',
            name = 'textAnchorPoint',
            depends = showText,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'textAnchorPoint')
            end,
            onChange = function(value)
                set('textAnchorPoint', value)
            end,
            width = 25,
        },
        {
            type = 'anchor-point',
            label = 'Relative Anchor Point',
            name = 'textRelativeAnchorPoint',
            depends = showText,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'textRelativeAnchorPoint')
            end,
            onChange = function(value)
                set('textRelativeAnchorPoint', value)
            end,
            width = 25,
        },
        {
            type = 'range',
            label = 'X Offset',
            name = 'textXOff',
            min = -1000,
            max = 1000,
            step = 1,
            depends = showText,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'textXOff')
            end,
            onChange = function(value)
                set('textXOff', value)
            end,
            width = 25,
        },
        {
            type = 'range',
            label = 'Y Offset',
            name = 'textYOff',
            min = -1000,
            max = 1000,
            step = 1,
            depends = showText,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'textYOff')
            end,
            onChange = function(value)
                set('textYOff', value)
            end,
            width = 25,
        },
    })
    return fields
end
