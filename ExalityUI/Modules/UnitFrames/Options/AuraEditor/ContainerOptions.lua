---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

local function refreshEditorOptions()
    local editor = EXUI:GetModule('uf-aura-editor')
    if editor and editor.RefreshOptions then
        editor:RefreshOptions()
    end
end

local function refreshEditorList()
    local editor = EXUI:GetModule('uf-aura-editor')
    if editor and editor.RefreshItemList then
        editor:RefreshItemList()
    end
end

---@class EXUIUnitFramesAuras
local ufAuras = EXUI:GetModule('uf-auras')

---@class EXUIUnitFramesAurasDefaults
local defaults = EXUI:GetModule('uf-auras-defaults')

---@class EXUIUFAuraEditorContainerOptions
local containerOptions = EXUI:GetModule('uf-aura-editor-container-options')

local append = EXUI.utils.append

local function refreshDisplayAndList(displayID)
    -- Unit / enable / name changes can move displays between Active/Inactive and
    -- must update frames that lost the assignment.
    ufAuras:RefreshAll()
    ufAuras:RefreshEditorList()
end

function containerOptions:GetOptions(displayID)
    local fields = {}

    append(fields, {
        { type = 'title', label = 'Display', width = 100 },
        {
            type = 'toggle',
            label = 'Enable',
            name = 'enable',
            width = 100,
            currentValue = function()
                return ufAuras:GetDisplayValue(displayID, 'enable')
            end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'enable', v)
                refreshDisplayAndList(displayID)
            end,
        },
        {
            type = 'edit-box',
            label = 'Name',
            name = 'name',
            width = 50,
            currentValue = function()
                return ufAuras:GetDisplayValue(displayID, 'name')
            end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'name', v)
                refreshDisplayAndList(displayID)
            end,
        },
        {
            type = 'icon-input',
            label = 'Icon',
            name = 'icon',
            width = 50,
            currentValue = function()
                return ufAuras:GetDisplayValue(displayID, 'icon')
            end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'icon', v)
                refreshEditorList()
            end,
        },
        { type = 'title', label = 'Units', width = 100 },
    })

    for _, unitKey in ipairs(defaults.UNIT_ORDER) do
        local label = defaults.UNIT_OPTIONS[unitKey]
        table.insert(fields, {
            type = 'checkbox',
            label = label,
            name = 'unit_' .. unitKey,
            width = 33,
            currentValue = function()
                local units = ufAuras:GetDisplayValue(displayID, 'units') or {}
                return units[unitKey] == true
            end,
            onChange = function(value)
                local display = ufAuras:GetDisplay(displayID)
                if not display then return end
                display.units = display.units or {}
                display.units[unitKey] = value and true or nil
                ufAuras:UpdateDisplay(displayID, display)
                refreshDisplayAndList(displayID)
            end,
        })
    end

    append(fields, {
        {
            type = 'toggle',
            label = 'Hide When Unit Not Visible',
            name = 'hideWhenUnitNotVisible',
            width = 100,
            advanced = true,
            tooltip = {
                text = 'Hide this display while the unit is in a different instance or zone. Blizzard ignores most aura filters for such units and shows every buff/debuff.',
            },
            currentValue = function()
                return ufAuras:GetDisplayValue(displayID, 'hideWhenUnitNotVisible') ~= false
            end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'hideWhenUnitNotVisible', v and true or false)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        { type = 'title', label = 'Position on Unit Frame', width = 100 },
        {
            type = 'anchor-point',
            label = 'Aura Anchor',
            name = 'anchorPoint',
            width = 25,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'anchorPoint') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'anchorPoint', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'anchor-point',
            label = 'Unit Frame',
            name = 'relativePoint',
            width = 25,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'relativePoint') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'relativePoint', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'range',
            label = 'X Offset',
            name = 'XOff',
            advanced = false,
            min = -500,
            max = 500,
            step = 1,
            width = 25,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'XOff') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'XOff', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'range',
            label = 'Y Offset',
            name = 'YOff',
            advanced = false,
            min = -500,
            max = 500,
            step = 1,
            width = 25,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'YOff') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'YOff', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'dropdown',
            label = 'Frame Strata',
            name = 'frameStrata',
            width = 50,
            getOptions = function()
                return EXUI.const.frameStrata
            end,
            currentValue = function()
                return ufAuras:GetDisplayValue(displayID, 'frameStrata') or 'MEDIUM'
            end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'frameStrata', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'range',
            label = 'Frame Level',
            name = 'frameLevel',
            min = 0,
            max = 200,
            step = 1,
            width = 50,
            tooltip = { text = 'Offset above the unit frame overlay (border). Default 10 keeps auras above the border.' },
            currentValue = function()
                local value = ufAuras:GetDisplayValue(displayID, 'frameLevel')
                if value == nil then
                    return 10
                end
                return value
            end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'frameLevel', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        { type = 'title', label = 'Layout', width = 100 },
        {
            type = 'anchor-point',
            label = 'Layout Anchor',
            name = 'containerAnchorPoint',
            width = 25,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'containerAnchorPoint') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'containerAnchorPoint', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'dropdown',
            label = 'Layout Axis',
            name = 'flowLayoutAxis',
            width = 25,
            getOptions = function() return { Rows = 'Rows', Columns = 'Columns' } end,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'flowLayoutAxis') or 'Rows' end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'flowLayoutAxis', v)
                ufAuras:RefreshDisplay(displayID)
                refreshEditorOptions()
            end,
        },
        {
            type = 'dropdown',
            label = 'Grow Horizontal',
            name = 'horizontalGrowth',
            width = 25,
            getOptions = function() return { LEFT = 'Left', RIGHT = 'Right' } end,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'horizontalGrowth') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'horizontalGrowth', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'dropdown',
            label = 'Grow Vertical',
            name = 'verticalGrowth',
            width = 25,
            getOptions = function() return { UP = 'Up', DOWN = 'Down' } end,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'verticalGrowth') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'verticalGrowth', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'toggle',
            label = 'Match Unit Frame Width',
            name = 'matchUnitFrameWidth',
            width = 50,
            currentValue = function()
                local value = ufAuras:GetDisplayValue(displayID, 'matchUnitFrameWidth')
                return value ~= false
            end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'matchUnitFrameWidth', v and true or false)
                ufAuras:RefreshDisplay(displayID)
                refreshEditorOptions()
            end,
        },
        {
            type = 'range',
            label = 'Max Line Size',
            name = 'rowWidth',
            min = 1,
            max = 1000,
            step = 1,
            width = 50,
            tooltip = {
                text = 'Maximum size along the primary layout axis before wrapping (row width for Rows, column height for Columns).',
            },
            depends = function()
                return ufAuras:GetDisplayValue(displayID, 'matchUnitFrameWidth') == false
            end,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'rowWidth') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'rowWidth', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'range',
            label = 'Padding Left',
            name = 'paddingLeft',
            min = 0,
            max = 100,
            step = 1,
            width = 25,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'paddingLeft') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'paddingLeft', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'range',
            label = 'Padding Right',
            name = 'paddingRight',
            min = 0,
            max = 100,
            step = 1,
            width = 25,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'paddingRight') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'paddingRight', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'range',
            label = 'Padding Top',
            name = 'paddingTop',
            min = 0,
            max = 100,
            step = 1,
            width = 25,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'paddingTop') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'paddingTop', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'range',
            label = 'Padding Bottom',
            name = 'paddingBottom',
            min = 0,
            max = 100,
            step = 1,
            width = 25,
            currentValue = function() return ufAuras:GetDisplayValue(displayID, 'paddingBottom') end,
            onChange = function(v)
                ufAuras:UpdateDisplayValue(displayID, 'paddingBottom', v)
                ufAuras:RefreshDisplay(displayID)
            end,
        },
        { type = 'title', label = 'Item Enchants', width = 100 },
        {
            type = 'toggle',
            label = 'Enable',
            name = 'itemEnchantEnable',
            width = 50,
            currentValue = function() return ufAuras:GetContainerValue(displayID, 'itemEnchantEnable') end,
            onChange = function(v)
                ufAuras:UpdateContainerValue(displayID, 'itemEnchantEnable', v)
                ufAuras:RefreshDisplay(displayID)
                local editor = EXUI:GetModule('uf-aura-editor')
                if editor and editor.RefreshOptions then
                    editor:RefreshOptions()
                end
            end,
        },
    })

    if ufAuras:GetContainerValue(displayID, 'itemEnchantEnable') then
        append(fields, {
            {
                type = 'toggle',
                label = 'Hide Permanent',
                name = 'itemEnchantHidePermanent',
                width = 50,
                currentValue = function() return ufAuras:GetContainerValue(displayID, 'itemEnchantHidePermanent') end,
                onChange = function(v)
                    ufAuras:UpdateContainerValue(displayID, 'itemEnchantHidePermanent', v)
                    ufAuras:RefreshDisplay(displayID)
                end,
            },
            {
                type = 'toggle',
                label = 'Main Hand',
                name = 'itemEnchantMainHand',
                width = 33,
                currentValue = function() return ufAuras:GetContainerValue(displayID, 'itemEnchantMainHand') end,
                onChange = function(v)
                    ufAuras:UpdateContainerValue(displayID, 'itemEnchantMainHand', v)
                    ufAuras:RefreshDisplay(displayID)
                end,
            },
            {
                type = 'toggle',
                label = 'Off Hand',
                name = 'itemEnchantOffHand',
                width = 33,
                currentValue = function() return ufAuras:GetContainerValue(displayID, 'itemEnchantOffHand') end,
                onChange = function(v)
                    ufAuras:UpdateContainerValue(displayID, 'itemEnchantOffHand', v)
                    ufAuras:RefreshDisplay(displayID)
                end,
            },
            {
                type = 'toggle',
                label = 'Ranged',
                name = 'itemEnchantRanged',
                width = 33,
                currentValue = function() return ufAuras:GetContainerValue(displayID, 'itemEnchantRanged') end,
                onChange = function(v)
                    ufAuras:UpdateContainerValue(displayID, 'itemEnchantRanged', v)
                    ufAuras:RefreshDisplay(displayID)
                end,
            },
            {
                type = 'dropdown',
                label = 'Placement',
                name = 'itemEnchantPlacement',
                width = 50,
                getOptions = function()
                    return { BeforeAuraGroups = 'Before Groups', AfterAuraGroups = 'After Groups' }
                end,
                currentValue = function() return ufAuras:GetContainerValue(displayID, 'itemEnchantPlacement') end,
                onChange = function(v)
                    ufAuras:UpdateContainerValue(displayID, 'itemEnchantPlacement', v)
                    ufAuras:RefreshDisplay(displayID)
                end,
            },
        })
    end

    return fields
end
