---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub:GetLibrary('LibSharedMedia-3.0', true)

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
local auraDisplays = EXUI:GetModule('uf-auras')

---@class EXUIUFAuraEditorGroupNav
local groupNav = EXUI:GetModule('uf-aura-editor-group-nav')

---@class EXUIUFAuraEditorVisualOptions
local visualOptions = EXUI:GetModule('uf-aura-editor-visual-options')

---@class EXUIAuraDisplaysDurationFormat
local durationFormat = EXUI:GetModule('aura-displays-duration-format')

---@class EXUIAuraDisplaysButtonStyle
local buttonStyle = EXUI:GetModule('aura-displays-button-style')

local append = EXUI.utils.append

local function isBarStyle(displayID, groupID)
    return auraDisplays:GetGroupVisual(displayID, groupID, 'displayStyle') == 'bar'
end

local function isGlowStyle(displayID, groupID)
    return auraDisplays:GetGroupVisual(displayID, groupID, 'displayStyle') == 'glow'
end

local function updateVisual(displayID, groupID, key, value, refreshOptions)
    auraDisplays:UpdateGroupVisual(displayID, groupID, key, value)
    auraDisplays:RefreshDisplay(displayID)
    if refreshOptions then
        refreshEditorOptions()
    end
end

function visualOptions:MakeTextFields(displayID, groupID, prefix, label, options)
    options = options or {}
    local fields = {}

    if not options.skipTitle then
        table.insert(fields, { type = 'title', label = label, width = 100 })
    end

    if prefix == 'duration' then
        table.insert(fields, {
            type = 'dropdown',
            label = 'Time Format',
            name = 'durationFormat',
            width = 50,
            getOptions = function()
                return durationFormat:GetFormatOptions()
            end,
            currentValue = function()
                return auraDisplays:GetGroupVisual(displayID, groupID, 'durationFormat') or
                    durationFormat.FORMAT_FALLBACK
            end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, 'durationFormat', v)
                auraDisplays:RefreshDisplay(displayID)
            end,
        })
        table.insert(fields, { type = 'spacer', width = 50 })
    end

    append(fields, {
        {
            type = 'dropdown',
            label = 'Font',
            name = prefix .. 'Font',
            width = 25,
            isFontDropdown = true,
            getOptions = function()
                local fonts = {}
                if LSM then for _, font in ipairs(LSM:List('font')) do fonts[font] = font end end
                return fonts
            end,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, prefix .. 'Font') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, prefix .. 'Font', v); auraDisplays:RefreshDisplay(
                    displayID)
            end,
        },
        {
            type = 'range',
            label = 'Font Size',
            name = prefix .. 'FontSize',
            min = 6,
            max = 32,
            step = 1,
            width = 25,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, prefix .. 'FontSize') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, prefix .. 'FontSize', v); auraDisplays:RefreshDisplay(
                    displayID)
            end,
        },
        {
            type = 'dropdown',
            label = 'Font Flag',
            name = prefix .. 'FontFlag',
            width = 25,
            getOptions = function() return EXUI.const.fontFlags end,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, prefix .. 'FontFlag') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, prefix .. 'FontFlag', v); auraDisplays:RefreshDisplay(
                    displayID)
            end,
        },
        {
            type = 'color-picker',
            label = 'Color',
            name = prefix .. 'Color',
            width = 25,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, prefix .. 'Color') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, prefix .. 'Color', v); auraDisplays:RefreshDisplay(
                    displayID)
            end,
        },
    })

    append(fields, EXUI.utils.fontShadowFields(
        prefix .. 'Font',
        function(key)
            return auraDisplays:GetGroupVisual(displayID, groupID, key)
        end,
        function(key, value)
            updateVisual(displayID, groupID, key, value)
        end,
        25,
        refreshEditorOptions
    ))

    append(fields, {
        {
            type = 'anchor-point',
            label = 'Anchor Point',
            name = prefix .. 'AnchorPoint',
            width = 25,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, prefix .. 'AnchorPoint') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, prefix .. 'AnchorPoint', v); auraDisplays
                    :RefreshDisplay(displayID)
            end,
        },
        {
            type = 'anchor-point',
            label = 'Relative Anchor Point',
            name = prefix .. 'RelativePoint',
            width = 25,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, prefix .. 'RelativePoint') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, prefix .. 'RelativePoint', v); auraDisplays
                    :RefreshDisplay(displayID)
            end,
        },
        {
            type = 'range',
            label = 'X Offset',
            name = prefix .. 'XOff',
            min = -200,
            max = 200,
            step = 1,
            width = 25,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, prefix .. 'XOff') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, prefix .. 'XOff', v); auraDisplays:RefreshDisplay(
                    displayID)
            end,
        },
        {
            type = 'range',
            label = 'Y Offset',
            name = prefix .. 'YOff',
            min = -200,
            max = 200,
            step = 1,
            width = 25,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, prefix .. 'YOff') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, prefix .. 'YOff', v); auraDisplays:RefreshDisplay(
                    displayID)
            end,
        },
    })
    return fields
end

function visualOptions:GetOptions(displayID, groupID)
    groupNav:EnsureGroupSelected(displayID)
    groupID = groupID or auraDisplays.currGroupID
    if not groupID then return {} end

    local fields = {}
    append(fields, groupNav:GetFields(displayID))

    append(fields, {
        { type = 'title', label = 'Display Style', width = 100 },
        {
            type = 'dropdown',
            label = 'Style',
            name = 'displayStyle',
            width = 50,
            getOptions = function()
                return { icon = 'Icon', bar = 'Bar', glow = 'Glow' }
            end,
            currentValue = function()
                return auraDisplays:GetGroupVisual(displayID, groupID, 'displayStyle') or 'icon'
            end,
            onChange = function(v)
                updateVisual(displayID, groupID, 'displayStyle', v, true)
            end,
        },
    })

    if isBarStyle(displayID, groupID) then
        append(fields, {
            { type = 'title', label = 'Bar', width = 100 },
            {
                type = 'range',
                label = 'Width',
                name = 'barWidth',
                min = 40,
                max = 400,
                step = 1,
                width = 25,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'barWidth') end,
                onChange = function(v) updateVisual(displayID, groupID, 'barWidth', v) end,
            },
            {
                type = 'range',
                label = 'Height',
                name = 'barHeight',
                min = 8,
                max = 64,
                step = 1,
                width = 25,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'barHeight') end,
                onChange = function(v) updateVisual(displayID, groupID, 'barHeight', v) end,
            },
            {
                type = 'color-picker',
                label = 'Fill Color',
                name = 'barColor',
                width = 25,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'barColor') end,
                onChange = function(v) updateVisual(displayID, groupID, 'barColor', v) end,
            },
            {
                type = 'color-picker',
                label = 'Track Color',
                name = 'barBackgroundColor',
                width = 25,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'barBackgroundColor') end,
                onChange = function(v) updateVisual(displayID, groupID, 'barBackgroundColor', v) end,
            },
            {
                type = 'dropdown',
                label = 'Texture',
                name = 'barTexture',
                width = 50,
                isTextureDropdown = true,
                getOptions = function()
                    local textures = {}
                    if LSM then
                        for _, texture in ipairs(LSM:List('statusbar')) do
                            textures[texture] = texture
                        end
                    end
                    return textures
                end,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'barTexture') end,
                onChange = function(v) updateVisual(displayID, groupID, 'barTexture', v) end,
            },
            {
                type = 'dropdown',
                label = 'Timer Direction',
                name = 'barTimerDirection',
                width = 50,
                getOptions = function()
                    return {
                        RemainingTime = 'Deplete (Remaining)',
                        ElapsedTime = 'Fill (Elapsed)',
                    }
                end,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'barTimerDirection') end,
                onChange = function(v) updateVisual(displayID, groupID, 'barTimerDirection', v) end,
            },
            { type = 'title', label = 'Border', size = 14, width = 100 },
            {
                type = 'color-picker',
                label = 'Color',
                name = 'barBorderColor',
                width = 25,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'barBorderColor') end,
                onChange = function(v) updateVisual(displayID, groupID, 'barBorderColor', v) end,
            },
            {
                type = 'range',
                label = 'Thickness',
                name = 'barBorderThickness',
                min = 1,
                max = 8,
                step = 1,
                width = 25,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'barBorderThickness') end,
                onChange = function(v) updateVisual(displayID, groupID, 'barBorderThickness', v) end,
            },
            { type = 'title', label = 'Icon', size = 14, width = 100 },
            {
                type = 'toggle',
                label = 'Show Icon',
                name = 'showBarIcon',
                width = 100,
                currentValue = function()
                    return auraDisplays:GetGroupVisual(displayID, groupID, 'showBarIcon') ~= false
                end,
                onChange = function(v) updateVisual(displayID, groupID, 'showBarIcon', v, true) end,
            },
        })

        if auraDisplays:GetGroupVisual(displayID, groupID, 'showBarIcon') ~= false then
            append(fields, {
                {
                    type = 'dropdown',
                    label = 'Position',
                    name = 'barIconPosition',
                    width = 25,
                    getOptions = function()
                        return { LEFT = 'Left', RIGHT = 'Right' }
                    end,
                    currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'barIconPosition') end,
                    onChange = function(v) updateVisual(displayID, groupID, 'barIconPosition', v) end,
                },
                {
                    type = 'range',
                    label = 'Gap',
                    name = 'barIconGap',
                    min = 0,
                    max = 20,
                    step = 1,
                    width = 25,
                    currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'barIconGap') end,
                    onChange = function(v) updateVisual(displayID, groupID, 'barIconGap', v) end,
                },
                {
                    type = 'range',
                    label = 'Zoom %',
                    name = 'iconZoom',
                    min = 0,
                    max = 40,
                    step = 1,
                    width = 25,
                    currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'iconZoom') end,
                    onChange = function(v) updateVisual(displayID, groupID, 'iconZoom', v) end,
                },
                {
                    type = 'toggle',
                    label = 'Show Border',
                    name = 'showIconBorder',
                    width = 50,
                    currentValue = function()
                        return auraDisplays:GetGroupVisual(displayID, groupID, 'showIconBorder') ~= false
                    end,
                    onChange = function(v) updateVisual(displayID, groupID, 'showIconBorder', v, true) end,
                },
            })

            if auraDisplays:GetGroupVisual(displayID, groupID, 'showIconBorder') ~= false then
                append(fields, {
                    {
                        type = 'color-picker',
                        label = 'Border Color',
                        name = 'iconBorderColor',
                        width = 25,
                        currentValue = function()
                            return auraDisplays:GetGroupVisual(displayID, groupID,
                                'iconBorderColor')
                        end,
                        onChange = function(v) updateVisual(displayID, groupID, 'iconBorderColor', v) end,
                    },
                    {
                        type = 'range',
                        label = 'Border Thickness',
                        name = 'iconBorderThickness',
                        min = 1,
                        max = 8,
                        step = 1,
                        width = 25,
                        currentValue = function()
                            return auraDisplays:GetGroupVisual(displayID, groupID,
                                'iconBorderThickness')
                        end,
                        onChange = function(v) updateVisual(displayID, groupID, 'iconBorderThickness', v) end,
                    },
                    {
                        type = 'toggle',
                        label = 'Color by Aura Type',
                        name = 'iconBorderColorByAuraType',
                        width = 100,
                        tooltip = {
                            text =
                            'Colors the icon border using Blizzard aura-type colors (Poison, Bleed, Magic, …). Auras without a type keep the normal border color. Disables Minimal dispel border while enabled.',
                        },
                        currentValue = function()
                            return auraDisplays:GetGroupVisual(displayID, groupID, 'iconBorderColorByAuraType')
                        end,
                        onChange = function(v)
                            if v then
                                local style = auraDisplays:GetGroupVisual(displayID, groupID, 'dispelBorderStyle')
                                if style == 'Minimal' or style == 'AuraType' then
                                    auraDisplays:UpdateGroupVisual(displayID, groupID, 'dispelBorderStyle', 'Default')
                                end
                            end
                            updateVisual(displayID, groupID, 'iconBorderColorByAuraType', v, true)
                        end,
                    },
                })
            end
        end
    elseif not isGlowStyle(displayID, groupID) then
        append(fields, {
            { type = 'title', label = 'Icon', width = 100 },
            {
                type = 'range',
                label = 'Width',
                name = 'iconWidth',
                min = 8,
                max = 100,
                step = 1,
                width = 25,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'iconWidth') end,
                onChange = function(v)
                    auraDisplays:UpdateGroupVisual(displayID, groupID, 'iconWidth', v); auraDisplays:RefreshDisplay(
                        displayID)
                end,
            },
            {
                type = 'range',
                label = 'Height',
                name = 'iconHeight',
                min = 8,
                max = 100,
                step = 1,
                width = 25,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'iconHeight') end,
                onChange = function(v)
                    auraDisplays:UpdateGroupVisual(displayID, groupID, 'iconHeight', v); auraDisplays:RefreshDisplay(
                        displayID)
                end,
            },
            {
                type = 'dropdown',
                label = 'Icon Style',
                name = 'iconStyle',
                width = 50,
                getOptions = function()
                    return EXUI:GetModule('styles'):GetDropdownOptions()
                end,
                currentValue = function()
                    return auraDisplays:GetGroupVisual(displayID, groupID, 'iconStyle') or 'default'
                end,
                onChange = function(v) updateVisual(displayID, groupID, 'iconStyle', v) end,
            },
            {
                type = 'range',
                label = 'Zoom %',
                name = 'iconZoom',
                min = 0,
                max = 40,
                step = 1,
                width = 25,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'iconZoom') end,
                onChange = function(v)
                    auraDisplays:UpdateGroupVisual(displayID, groupID, 'iconZoom', v); auraDisplays:RefreshDisplay(
                        displayID)
                end,
            },
            { type = 'title', label = 'Border', size = 14, width = 100 },
            {
                type = 'toggle',
                label = 'Show Border',
                name = 'showIconBorder',
                width = 50,
                currentValue = function()
                    return auraDisplays:GetGroupVisual(displayID, groupID, 'showIconBorder') ~= false
                end,
                onChange = function(v)
                    auraDisplays:UpdateGroupVisual(displayID, groupID, 'showIconBorder', v); auraDisplays:RefreshDisplay(
                        displayID); refreshEditorOptions()
                end,
            },
        })

        if auraDisplays:GetGroupVisual(displayID, groupID, 'showIconBorder') ~= false then
            append(fields, {
                {
                    type = 'color-picker',
                    label = 'Color',
                    name = 'iconBorderColor',
                    width = 25,
                    currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'iconBorderColor') end,
                    onChange = function(v)
                        auraDisplays:UpdateGroupVisual(displayID, groupID, 'iconBorderColor', v); auraDisplays
                            :RefreshDisplay(
                                displayID)
                    end,
                },
                {
                    type = 'range',
                    label = 'Thickness',
                    name = 'iconBorderThickness',
                    min = 1,
                    max = 8,
                    step = 1,
                    width = 25,
                    currentValue = function()
                        return auraDisplays:GetGroupVisual(displayID, groupID,
                            'iconBorderThickness')
                    end,
                    onChange = function(v)
                        auraDisplays:UpdateGroupVisual(displayID, groupID, 'iconBorderThickness', v); auraDisplays
                            :RefreshDisplay(
                                displayID)
                    end,
                },
                {
                    type = 'toggle',
                    label = 'Color by Aura Type',
                    name = 'iconBorderColorByAuraType',
                    width = 100,
                    tooltip = {
                        text =
                        'Colors the icon border using Blizzard aura-type colors (Poison, Bleed, Magic, …). Auras without a type keep the normal border color. Disables Minimal dispel border while enabled.',
                    },
                    currentValue = function()
                        return auraDisplays:GetGroupVisual(displayID, groupID, 'iconBorderColorByAuraType')
                    end,
                    onChange = function(v)
                        if v then
                            local style = auraDisplays:GetGroupVisual(displayID, groupID, 'dispelBorderStyle')
                            if style == 'Minimal' or style == 'AuraType' then
                                auraDisplays:UpdateGroupVisual(displayID, groupID, 'dispelBorderStyle', 'Default')
                            end
                        end
                        updateVisual(displayID, groupID, 'iconBorderColorByAuraType', v, true)
                    end,
                },
            })
        end
    end

    if isGlowStyle(displayID, groupID) then
        local function currentTrigger()
            return buttonStyle:GetGlowTrigger({
                glowTrigger = auraDisplays:GetGroupVisual(displayID, groupID, 'glowTrigger'),
                glowWhileShown = auraDisplays:GetGroupVisual(displayID, groupID, 'glowWhileShown'),
                glowOnAssign = auraDisplays:GetGroupVisual(displayID, groupID, 'glowOnAssign'),
            })
        end
        local function currentKind()
            return buttonStyle:GetGlowKind({
                glowKind = auraDisplays:GetGroupVisual(displayID, groupID, 'glowKind'),
                glowProc = auraDisplays:GetGroupVisual(displayID, groupID, 'glowProc'),
            })
        end
        local function usesBlizzardArt()
            local kind = currentKind()
            return kind == 'ants' or kind == 'pandemic'
        end

        append(fields, {
            { type = 'title', label = 'Glow', width = 100 },
            {
                type = 'dropdown',
                label = 'Glow Type',
                name = 'glowKind',
                width = 50,
                getOptions = function()
                    return {
                        border = { label = 'Border', order = 1 },
                        edge = { label = 'Border Glow', order = 2 },
                        bottom = { label = 'Bottom Glow', order = 3 },
                        proc = { label = 'Proc', order = 4 },
                        ants = { label = 'Marching Ants', order = 5 },
                        pandemic = { label = 'Pandemic', order = 6 },
                    }
                end,
                currentValue = function()
                    return currentKind()
                end,
                onChange = function(v)
                    if v ~= 'proc' then
                        auraDisplays:UpdateGroupVisual(displayID, groupID, 'glowProc', nil)
                    end
                    updateVisual(displayID, groupID, 'glowKind', v, true)
                end,
            },
            {
                type = 'dropdown',
                label = 'When',
                name = 'glowTrigger',
                width = 50,
                depends = function()
                    return not usesBlizzardArt()
                end,
                getOptions = function()
                    return {
                        shown = { label = 'While Shown', order = 1 },
                        assign = { label = 'On Assign', order = 2 },
                    }
                end,
                currentValue = function()
                    return currentTrigger()
                end,
                onChange = function(v)
                    updateVisual(displayID, groupID, 'glowTrigger', v, true)
                end,
            },
            {
                type = 'color-picker',
                label = 'Color',
                name = 'glowColor',
                width = 25,
                currentValue = function()
                    return auraDisplays:GetGroupVisual(displayID, groupID, 'glowColor')
                        or { r = 1, g = 0.82, b = 0, a = 1 }
                end,
                onChange = function(v) updateVisual(displayID, groupID, 'glowColor', v) end,
            },
            {
                type = 'dropdown',
                label = 'Blend',
                name = 'glowBlendMode',
                width = 25,
                advanced = true,
                tooltip = {
                    text = 'Additive brightens what is behind the texture. Alpha uses the texture transparency. Modulate darkens. Alpha Key cuts off faint pixels. Opaque ignores transparency.',
                },
                depends = function()
                    local kind = currentKind()
                    return kind == 'edge' or kind == 'bottom'
                end,
                getOptions = function()
                    return {
                        ADD = { label = 'Additive', order = 1 },
                        BLEND = { label = 'Alpha', order = 2 },
                        MOD = { label = 'Modulate', order = 3 },
                        ALPHAKEY = { label = 'Alpha Key', order = 4 },
                        DISABLE = { label = 'Opaque', order = 5 },
                    }
                end,
                currentValue = function()
                    return auraDisplays:GetGroupVisual(displayID, groupID, 'glowBlendMode') or 'ADD'
                end,
                onChange = function(v) updateVisual(displayID, groupID, 'glowBlendMode', v) end,
            },
            {
                type = 'range',
                label = 'Thickness',
                name = 'glowThickness',
                min = 1,
                max = 8,
                step = 1,
                width = 25,
                depends = function()
                    local kind = currentKind()
                    return kind == 'border'
                end,
                currentValue = function()
                    return auraDisplays:GetGroupVisual(displayID, groupID, 'glowThickness') or 2
                end,
                onChange = function(v) updateVisual(displayID, groupID, 'glowThickness', v) end,
            },
            {
                type = 'range',
                label = 'Size',
                name = 'glowEdgeSize',
                min = 8,
                max = 48,
                step = 1,
                width = 25,
                shareSlot = true,
                tooltip = {
                    text = 'Thickness of the edge and corner textures, in pixels.',
                },
                depends = function()
                    return currentKind() == 'edge'
                end,
                currentValue = function()
                    return auraDisplays:GetGroupVisual(displayID, groupID, 'glowEdgeSize') or 18
                end,
                onChange = function(v) updateVisual(displayID, groupID, 'glowEdgeSize', v) end,
            },
            {
                type = 'range',
                label = 'Show For',
                name = 'glowAssignDuration',
                min = 0.2,
                max = 5,
                step = 0.1,
                width = 25,
                tooltip = {
                    text = 'How long the glow stays up after an aura is assigned, in seconds.',
                },
                depends = function()
                    return currentTrigger() == 'assign' and not usesBlizzardArt()
                end,
                currentValue = function()
                    return auraDisplays:GetGroupVisual(displayID, groupID, 'glowAssignDuration') or 1
                end,
                onChange = function(v) updateVisual(displayID, groupID, 'glowAssignDuration', v) end,
            },
            {
                type = 'range',
                label = 'Min Alpha',
                name = 'glowMinAlpha',
                min = 0,
                max = 1,
                step = 0.05,
                width = 25,
                tooltip = {
                    text = 'Dim end of the border pulse.',
                },
                depends = function()
                    local kind = currentKind()
                    return currentTrigger() == 'shown' and (kind == 'border' or kind == 'edge' or kind == 'bottom')
                end,
                currentValue = function()
                    local value = auraDisplays:GetGroupVisual(displayID, groupID, 'glowMinAlpha')
                    if value == nil then
                        return 0.25
                    end
                    return value
                end,
                onChange = function(v) updateVisual(displayID, groupID, 'glowMinAlpha', v) end,
            },
            {
                type = 'range',
                label = 'Max Alpha',
                name = 'glowMaxAlpha',
                min = 0,
                max = 1,
                step = 0.05,
                width = 25,
                tooltip = {
                    text = 'Bright end of the border pulse.',
                },
                depends = function()
                    local kind = currentKind()
                    return kind == 'border' or kind == 'edge' or kind == 'bottom'
                end,
                currentValue = function()
                    return auraDisplays:GetGroupVisual(displayID, groupID, 'glowMaxAlpha') or 1
                end,
                onChange = function(v) updateVisual(displayID, groupID, 'glowMaxAlpha', v) end,
            },
            {
                type = 'range',
                label = 'Pulse Interval',
                name = 'glowPulseInterval',
                min = 0.1,
                max = 3,
                step = 0.1,
                width = 25,
                advanced = true,
                tooltip = {
                    text = 'Border, Border Glow, and Bottom Glow: seconds to fade from Max Alpha to Min Alpha. Proc: length of one flipbook cycle.',
                },
                depends = function()
                    return currentTrigger() == 'shown' and not usesBlizzardArt()
                end,
                currentValue = function()
                    return auraDisplays:GetGroupVisual(displayID, groupID, 'glowPulseInterval') or 0.5
                end,
                onChange = function(v) updateVisual(displayID, groupID, 'glowPulseInterval', v) end,
            },
        })
    end

    append(fields, {
        { type = 'title', label = 'Group Layout', width = 100 },
        {
            type = 'toggle',
            label = 'Group Starts on New Row',
            name = 'forceNewRow',
            width = 100,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'forceNewRow') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, 'forceNewRow', v); auraDisplays:RefreshDisplay(
                    displayID)
            end,
        },
        {
            type = 'range',
            label = 'Spacing X',
            name = 'elementSpacingX',
            min = 0,
            max = 50,
            step = 1,
            width = 25,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'elementSpacingX') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, 'elementSpacingX', v); auraDisplays:RefreshDisplay(
                    displayID)
            end,
        },
        {
            type = 'range',
            label = 'Spacing Y',
            name = 'elementSpacingY',
            min = 0,
            max = 50,
            step = 1,
            width = 25,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'elementSpacingY') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, 'elementSpacingY', v); auraDisplays:RefreshDisplay(
                    displayID)
            end,
        },
        {
            type = 'range',
            label = 'Gap X',
            name = 'gapX',
            min = 0,
            max = 50,
            step = 1,
            width = 25,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'gapX') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, 'gapX', v); auraDisplays:RefreshDisplay(displayID)
            end,
        },
        {
            type = 'range',
            label = 'Gap Y',
            name = 'gapY',
            min = 0,
            max = 50,
            step = 1,
            width = 25,
            currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'gapY') end,
            onChange = function(v)
                auraDisplays:UpdateGroupVisual(displayID, groupID, 'gapY', v); auraDisplays:RefreshDisplay(displayID)
            end,
        },
    })

    if not isGlowStyle(displayID, groupID) then
        append(fields, {
            { type = 'title', label = 'Stacks', width = 100 },
            {
                type = 'toggle',
                label = 'Show Stacks',
                name = 'showStacks',
                width = 100,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'showStacks') end,
                onChange = function(v)
                    auraDisplays:UpdateGroupVisual(displayID, groupID, 'showStacks', v); auraDisplays:RefreshDisplay(
                        displayID); refreshEditorOptions()
                end,
            },
        })

        if auraDisplays:GetGroupVisual(displayID, groupID, 'showStacks') then
            append(fields, self:MakeTextFields(displayID, groupID, 'stack', 'Stacks', { skipTitle = true }))
        end

        append(fields, {
            { type = 'title', label = 'Duration', width = 100 },
            {
                type = 'toggle',
                label = 'Show Duration Text',
                name = 'showDurationText',
                width = 50,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'showDurationText') end,
                onChange = function(v)
                    auraDisplays:UpdateGroupVisual(displayID, groupID, 'showDurationText', v); auraDisplays:RefreshDisplay(
                        displayID); refreshEditorOptions()
                end,
            },
            {
                type = 'toggle',
                label = 'Show Cooldown Sweep',
                name = 'showDurationCooldown',
                width = 50,
                depends = function() return not isBarStyle(displayID, groupID) end,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'showDurationCooldown') end,
                onChange = function(v)
                    auraDisplays:UpdateGroupVisual(displayID, groupID, 'showDurationCooldown', v); auraDisplays
                        :RefreshDisplay(displayID)
                end,
            },
        })

        if auraDisplays:GetGroupVisual(displayID, groupID, 'showDurationText') then
            append(fields, self:MakeTextFields(displayID, groupID, 'duration', 'Duration Text', { skipTitle = true }))
        end

        append(fields, {
            {
                type = 'title',
                label = 'Spell Name',
                width = 100,
                expanded = auraDisplays:GetGroupVisual(displayID, groupID, 'showSpellName') and true or false,
            },
            {
                type = 'toggle',
                label = 'Show Spell Name',
                name = 'showSpellName',
                width = 100,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'showSpellName') end,
                onChange = function(v) updateVisual(displayID, groupID, 'showSpellName', v, true) end,
            },
        })

        if auraDisplays:GetGroupVisual(displayID, groupID, 'showSpellName') then
            append(fields, self:MakeTextFields(displayID, groupID, 'spellName', 'Spell Name', { skipTitle = true }))
        end

        append(fields, {
            {
                type = 'title',
                label = 'Caster Name',
                width = 100,
                expanded = auraDisplays:GetGroupVisual(displayID, groupID, 'showCasterName') and true or false,
            },
            {
                type = 'toggle',
                label = 'Show Caster Name',
                name = 'showCasterName',
                width = 100,
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'showCasterName') end,
                onChange = function(v) updateVisual(displayID, groupID, 'showCasterName', v, true) end,
            },
        })

        if auraDisplays:GetGroupVisual(displayID, groupID, 'showCasterName') then
            append(fields, {
                {
                    type = 'toggle',
                    label = 'Class Colors',
                    name = 'casterNameClassColor',
                    width = 50,
                    currentValue = function()
                        return auraDisplays:GetGroupVisual(displayID, groupID, 'casterNameClassColor') ~= false
                    end,
                    onChange = function(v) updateVisual(displayID, groupID, 'casterNameClassColor', v) end,
                },
                {
                    type = 'toggle',
                    label = 'Show Realm',
                    name = 'casterNameShowRealm',
                    width = 50,
                    currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'casterNameShowRealm') end,
                    onChange = function(v) updateVisual(displayID, groupID, 'casterNameShowRealm', v) end,
                },
            })
            append(fields, self:MakeTextFields(displayID, groupID, 'casterName', 'Caster Name', { skipTitle = true }))
        end

        append(fields, {
            {
                type = 'title',
                label = 'Pandemic',
                width = 100,
                expanded = auraDisplays:GetGroupVisual(displayID, groupID, 'showPandemicGlow') and true or false,
            },
            {
                type = 'toggle',
                label = 'Show Pandemic Glow',
                name = 'showPandemicGlow',
                width = 100,
                tooltip = {
                    text = 'Highlights the aura while refreshing it keeps the remaining duration (pandemic window).',
                },
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'showPandemicGlow') end,
                onChange = function(v) updateVisual(displayID, groupID, 'showPandemicGlow', v, true) end,
            },
        })

        if auraDisplays:GetGroupVisual(displayID, groupID, 'showPandemicGlow') then
            local function usesBorder()
                local style = auraDisplays:GetGroupVisual(displayID, groupID, 'pandemicGlowStyle')
                return style ~= 'ants' and style ~= 'pandemic'
            end
            append(fields, {
                {
                    type = 'dropdown',
                    label = 'Style',
                    name = 'pandemicGlowStyle',
                    width = 25,
                    getOptions = function()
                        return {
                            border = { label = 'Border', order = 1 },
                            pandemic = { label = 'Pandemic', order = 2 },
                            ants = { label = 'Marching Ants', order = 3 },
                        }
                    end,
                    currentValue = function()
                        return auraDisplays:GetGroupVisual(displayID, groupID, 'pandemicGlowStyle') or 'border'
                    end,
                    onChange = function(v) updateVisual(displayID, groupID, 'pandemicGlowStyle', v, true) end,
                },
                {
                    type = 'color-picker',
                    label = 'Color',
                    name = 'pandemicGlowColor',
                    width = 25,
                    currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'pandemicGlowColor') end,
                    onChange = function(v) updateVisual(displayID, groupID, 'pandemicGlowColor', v) end,
                },
                {
                    type = 'toggle',
                    label = 'Pulse',
                    name = 'pandemicGlowPulse',
                    width = 25,
                    depends = usesBorder,
                    currentValue = function()
                        return auraDisplays:GetGroupVisual(displayID, groupID, 'pandemicGlowPulse') ~= false
                    end,
                    onChange = function(v) updateVisual(displayID, groupID, 'pandemicGlowPulse', v) end,
                },
                {
                    type = 'range',
                    label = 'Thickness',
                    name = 'pandemicGlowThickness',
                    min = 1,
                    max = 6,
                    step = 1,
                    width = 25,
                    depends = usesBorder,
                    currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'pandemicGlowThickness') end,
                    onChange = function(v) updateVisual(displayID, groupID, 'pandemicGlowThickness', v) end,
                },
            })
        end

        if not isBarStyle(displayID, groupID) then
            local function dispelVisualSnapshot()
                return {
                    displayStyle = auraDisplays:GetGroupVisual(displayID, groupID, 'displayStyle'),
                    showDispelBorder = auraDisplays:GetGroupVisual(displayID, groupID, 'showDispelBorder'),
                    showDispelIcon = auraDisplays:GetGroupVisual(displayID, groupID, 'showDispelIcon'),
                    dispelMode = auraDisplays:GetGroupVisual(displayID, groupID, 'dispelMode'),
                    dispelBorderStyle = auraDisplays:GetGroupVisual(displayID, groupID, 'dispelBorderStyle'),
                }
            end

            append(fields, {
                { type = 'title', label = 'Dispel', width = 100 },
                {
                    type = 'toggle',
                    label = 'Border',
                    name = 'showDispelBorder',
                    width = 50,
                    tooltip = {
                        text =
                        'Shows dispel-type border chrome around the aura. Use Border Style for Default (Blizzard atlas) or Minimal (tight colored frame).',
                    },
                    currentValue = function()
                        return buttonStyle:ShouldShowDispelBorder(dispelVisualSnapshot())
                    end,
                    onChange = function(v)
                        if auraDisplays:GetGroupVisual(displayID, groupID, 'showDispelIcon') == nil then
                            auraDisplays:UpdateGroupVisual(
                                displayID,
                                groupID,
                                'showDispelIcon',
                                auraDisplays:GetGroupVisual(displayID, groupID, 'dispelMode') == 'Icon'
                            )
                        end
                        auraDisplays:UpdateGroupVisual(displayID, groupID, 'showDispelBorder', v)
                        auraDisplays:RefreshDisplay(displayID)
                        refreshEditorOptions()
                    end,
                },
                {
                    type = 'toggle',
                    label = 'Icon',
                    name = 'showDispelIcon',
                    width = 50,
                    tooltip = {
                        text = 'Shows the Blizzard dispel-type icon. Can be combined with Border.',
                    },
                    currentValue = function()
                        return buttonStyle:ShouldShowDispelIcon(dispelVisualSnapshot())
                    end,
                    onChange = function(v)
                        if auraDisplays:GetGroupVisual(displayID, groupID, 'showDispelIcon') == nil then
                            local exclusiveIcon =
                                auraDisplays:GetGroupVisual(displayID, groupID, 'dispelMode') == 'Icon'
                            auraDisplays:UpdateGroupVisual(
                                displayID,
                                groupID,
                                'showDispelBorder',
                                (not exclusiveIcon)
                                    and auraDisplays:GetGroupVisual(displayID, groupID, 'showDispelBorder') ~= false
                            )
                        end
                        auraDisplays:UpdateGroupVisual(displayID, groupID, 'showDispelIcon', v)
                        auraDisplays:RefreshDisplay(displayID)
                        refreshEditorOptions()
                    end,
                },
            })

            if buttonStyle:ShouldShowDispelBorder(dispelVisualSnapshot()) then
                append(fields, {
                    {
                        type = 'dropdown',
                        label = 'Border Style',
                        name = 'dispelBorderStyle',
                        width = 50,
                        getOptions = function()
                            return { Default = 'Default', Minimal = 'Minimal' }
                        end,
                        currentValue = function()
                            return buttonStyle:GetDispelBorderKind(dispelVisualSnapshot())
                        end,
                        onChange = function(v)
                            auraDisplays:UpdateGroupVisual(displayID, groupID, 'dispelBorderStyle', v)
                            if v == 'Minimal' then
                                auraDisplays:UpdateGroupVisual(displayID, groupID, 'iconBorderColorByAuraType', false)
                            end
                            auraDisplays:RefreshDisplay(displayID)
                            refreshEditorOptions()
                        end,
                    },
                })

                if buttonStyle:GetDispelBorderKind(dispelVisualSnapshot()) == 'Default' then
                    append(fields, {
                        {
                            type = 'toggle',
                            label = 'Corner Icon On Border',
                            name = 'dispelBorderShowIcon',
                            width = 50,
                            currentValue = function()
                                return auraDisplays:GetGroupVisual(displayID, groupID, 'dispelBorderShowIcon')
                            end,
                            onChange = function(v)
                                updateVisual(displayID, groupID, 'dispelBorderShowIcon', v)
                            end,
                        },
                    })
                end
            end

            if buttonStyle:ShouldShowDispelIcon(dispelVisualSnapshot()) then
                append(fields, {
                    {
                        type = 'range',
                        label = 'Icon Size',
                        name = 'dispelIconSize',
                        min = 8,
                        max = 64,
                        step = 1,
                        width = 25,
                        currentValue = function()
                            return auraDisplays:GetGroupVisual(displayID, groupID, 'dispelIconSize') or 16
                        end,
                        onChange = function(v)
                            updateVisual(displayID, groupID, 'dispelIconSize', v)
                        end,
                    },
                    {
                        type = 'anchor-point',
                        label = 'Icon Anchor',
                        name = 'dispelIconAnchorPoint',
                        width = 25,
                        currentValue = function()
                            return auraDisplays:GetGroupVisual(displayID, groupID, 'dispelIconAnchorPoint') or 'TOPRIGHT'
                        end,
                        onChange = function(v)
                            updateVisual(displayID, groupID, 'dispelIconAnchorPoint', v)
                        end,
                    },
                    {
                        type = 'anchor-point',
                        label = 'Relative Anchor Point',
                        name = 'dispelIconRelativePoint',
                        width = 25,
                        currentValue = function()
                            return auraDisplays:GetGroupVisual(displayID, groupID, 'dispelIconRelativePoint') or 'TOPRIGHT'
                        end,
                        onChange = function(v)
                            updateVisual(displayID, groupID, 'dispelIconRelativePoint', v)
                        end,
                    },
                    { type = 'spacer', width = 25 },
                    {
                        type = 'range',
                        label = 'X Offset',
                        name = 'dispelIconXOff',
                        min = -50,
                        max = 50,
                        step = 1,
                        width = 25,
                        currentValue = function()
                            return auraDisplays:GetGroupVisual(displayID, groupID, 'dispelIconXOff') or 0
                        end,
                        onChange = function(v)
                            updateVisual(displayID, groupID, 'dispelIconXOff', v)
                        end,
                    },
                    {
                        type = 'range',
                        label = 'Y Offset',
                        name = 'dispelIconYOff',
                        min = -50,
                        max = 50,
                        step = 1,
                        width = 25,
                        currentValue = function()
                            return auraDisplays:GetGroupVisual(displayID, groupID, 'dispelIconYOff') or 0
                        end,
                        onChange = function(v)
                            updateVisual(displayID, groupID, 'dispelIconYOff', v)
                        end,
                    },
                })
            end
        end

        append(fields, {
            {
                type = 'title',
                label = 'Interaction',
                width = 100,
                expanded = auraDisplays:GetGroupVisual(displayID, groupID, 'enableMouse') and true or false,
            },
            {
                type = 'toggle',
                label = 'Enable Mouse',
                name = 'enableMouse',
                width = 100,
                tooltip = {
                    text =
                    'Allows hovering for aura tooltips and right-click to cancel (when possible). Blocks clicks from passing through to the unit frame.',
                },
                currentValue = function() return auraDisplays:GetGroupVisual(displayID, groupID, 'enableMouse') end,
                onChange = function(v) updateVisual(displayID, groupID, 'enableMouse', v, true) end,
            },
        })

        if auraDisplays:GetGroupVisual(displayID, groupID, 'enableMouse') then
            append(fields, {
                {
                    type = 'dropdown',
                    label = 'Tooltip Anchor',
                    name = 'tooltipAnchor',
                    width = 50,
                    tooltip = {
                        text = 'Where the aura tooltip appears relative to the icon (or follow the cursor).',
                    },
                    getOptions = function()
                        return {
                            ANCHOR_TOPLEFT = 'Top Left',
                            ANCHOR_TOP = 'Top',
                            ANCHOR_TOPRIGHT = 'Top Right',
                            ANCHOR_LEFT = 'Left',
                            ANCHOR_RIGHT = 'Right',
                            ANCHOR_BOTTOMLEFT = 'Bottom Left',
                            ANCHOR_BOTTOM = 'Bottom',
                            ANCHOR_BOTTOMRIGHT = 'Bottom Right',
                            ANCHOR_CURSOR = 'Cursor',
                            ANCHOR_CURSOR_RIGHT = 'Cursor Right',
                        }
                    end,
                    currentValue = function()
                        return auraDisplays:GetGroupVisual(displayID, groupID, 'tooltipAnchor') or 'ANCHOR_BOTTOMLEFT'
                    end,
                    onChange = function(v)
                        updateVisual(displayID, groupID, 'tooltipAnchor', v)
                    end,
                },
                {
                    type = 'toggle',
                    label = 'Hide Tooltip In Combat',
                    name = 'hideTooltipInCombat',
                    width = 50,
                    currentValue = function()
                        return auraDisplays:GetGroupVisual(displayID, groupID, 'hideTooltipInCombat')
                    end,
                    onChange = function(v)
                        updateVisual(displayID, groupID, 'hideTooltipInCombat', v)
                    end,
                },
            })
        end
    end

    return fields
end
