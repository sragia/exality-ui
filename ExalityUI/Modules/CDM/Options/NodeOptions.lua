---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub:GetLibrary('LibSharedMedia-3.0', true)

local L = EXUI.L

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

---@class EXUIAuraDisplaysDurationFormat
local durationFormat = EXUI:GetModule('aura-displays-duration-format')

---@class EXUICDMData
local data = EXUI:GetModule('cdm-data')

---@class EXUICDMDefaults
local defaults = EXUI:GetModule('cdm-defaults')

---@class EXUICDMSources
local sources = EXUI:GetModule('cdm-sources')

---@class EXUICDMLayout
local layout = EXUI:GetModule('cdm-layout')

---@class EXUICDMCatalog
local catalog = EXUI:GetModule('cdm-catalog')

---@class EXUICDMAuras
local auras = EXUI:GetModule('cdm-auras')

---@class EXUICDMOptionsBuilder
local B = EXUI:GetModule('cdm-options-builder')

---@class EXUICDMNodeOptions
local nodeOptions = EXUI:GetModule('cdm-node-options')

---@class EXUICDMConditions
local conditions = EXUI:GetModule('cdm-conditions')

---@class EXUICDMResourceDisplay
local resourceDisplay = EXUI:GetModule('cdm-resource-display')

local append = EXUI.utils.append

local JUSTIFY = {
    LEFT = { label = 'Left', order = 1 },
    CENTER = { label = 'Center', order = 2 },
    RIGHT = { label = 'Right', order = 3 },
}

local COMBAT = {
    any = { label = 'Always', order = 1 },
    ['in'] = { label = 'In Combat', order = 2 },
    out = { label = 'Out of Combat', order = 3 },
}

local AURA_STATE = {
    always = { label = 'Always', order = 1 },
    active = { label = 'Only When Active', order = 2 },
}

local STATE = {
    any = { label = 'Always', order = 1 },
    cooldown = { label = 'On Cooldown', order = 2 },
    ready = { label = 'Ready', order = 3 },
    usable = { label = 'Usable', order = 4 },
    effect = { label = 'Effect Active', order = 5 },
}

local ITEM_STATE = {}
for key, entry in pairs(STATE) do
    if key ~= 'effect' then
        ITEM_STATE[key] = entry
    end
end

local DISPLAYS = {
    icon = { label = 'Icon', order = 1 },
    bar = { label = 'Bar', order = 2 },
}

local SOURCE_TYPES = {
    spell = { label = 'Spell', order = 1 },
    item = { label = 'Item', order = 2 },
    equipment = { label = 'Equipment Slot', order = 3 },
    aura = { label = 'Buff / Debuff', order = 4 },
    resourceDisplay = { label = 'Resource Display', order = 5 },
}

local ORIENTATIONS = {
    horizontal = { label = 'Horizontal', order = 1 },
    vertical = { label = 'Vertical', order = 2 },
}

local ICON_POSITIONS = {
    start = { label = 'Left / Top', order = 1 },
    ['end'] = { label = 'Right / Bottom', order = 2 },
    none = { label = 'No Icon', order = 3 },
}

local LINKED_ICON = {
    none = { label = 'Keep Icon', order = 1 },
    aura = { label = 'Aura Icon', order = 2 },
    spell = { label = 'Full Color Icon', order = 3 },
}

local function cdm()
    return EXUI:GetModule('cdm')
end

local function refreshAll()
    cdm():Refresh()
    optionsFields:RefreshItemList()
    optionsFields:RefreshOptions()
end

local function isRoot(id)
    return data:GetParentID(data:GetNode(id)) == nil
end

------------------------------------------------------------
-- Building blocks

-- Pads a row to 100 so the next field starts a new row.
local function row(fields)
    local used = 0
    for _, field in ipairs(fields) do
        used = used + (field.width or 25)
    end
    if used < 100 then
        fields[#fields + 1] = B:Spacer(100 - used)
    end
    return fields
end

local function section(label, extra)
    return B:Title(label, extra)
end

local function subSection(label, extra)
    local options = { size = 12 }
    for key, value in pairs(extra or {}) do
        options[key] = value
    end
    return B:Title(label, options)
end

-- Field spec factory for one data path. Every builder below names its fields prefix .. key.
local function specs(path, prefix)
    return function(key, label, width, extra)
        local result = { path = path .. '.' .. key, name = prefix .. key, label = label, width = width }
        for k, v in pairs(extra or {}) do
            result[k] = v
        end
        return result
    end
end

local function styleField(id, spec)
    return B:Dropdown(id, spec('style', 'Style', 50), function() return styles:GetDropdownOptions() end)
end

local function manageStylesButton(name)
    return {
        type = 'button',
        label = 'Manage Styles',
        name = name,
        width = 25,
        onClick = function() EXUI:GetModule('styles-options'):Open() end,
    }
end

------------------------------------------------------------
-- General

function nodeOptions:GetScopeFields(id)
    if not isRoot(id) or not data:IsOwnedHere(id) then
        return {}
    end
    local scope = data:GetScope(id)
    local mode = scope and scope.mode or 'all'
    local fields = {
        {
            type = 'dropdown',
            label = 'Scope',
            name = 'scopeMode',
            width = 50,
            tooltip = { text = 'Who loads this. Everything inside follows its top-level group.' },
            getOptions = function() return defaults.SCOPE_MODES end,
            currentValue = function()
                local current = data:GetScope(id)
                return current and current.mode or 'all'
            end,
            onChange = function(value)
                data:SetScopeMode(id, value)
                refreshAll()
            end,
        },
    }
    if mode ~= 'all' and data:SupportsSpecScope() then
        fields[#fields + 1] = {
            type = 'dropdown',
            label = 'Specialization',
            name = 'scopeSpec',
            width = 50,
            tooltip = { text = 'Load only in this specialization. Everything inside follows its top-level group.' },
            getOptions = function() return data:GetScopeSpecOptions() end,
            currentValue = function()
                local current = data:GetScope(id)
                return current and current.specID and tostring(current.specID) or 'all'
            end,
            onChange = function(value)
                data:SetScopeSpec(id, value == 'all' and nil or tonumber(value))
                refreshAll()
            end,
        }
    end
    return row(fields)
end

function nodeOptions:GetOwnershipFields(id)
    local scope = data:GetScope(id)
    if data:IsOwnedHere(id) then
        if data:ScopeLoadsHere(id) then
            return {}
        end
        local specName = data:GetScopeSpecLabel(scope)
        local notice = specName
            and L['Only loaded in %s specialization (inactive right now).']:format(specName)
            or L['Not loaded in your current specialization.']
        return { B:Disclaimer('specInactiveNotice', notice) }
    end
    local label = data:GetScopeLabel(scope)
    local specName = data:GetScopeSpecLabel(scope)
    if specName then
        label = string.format('%s (%s)', label, specName)
    end
    local notice = scope and scope.mode == 'class'
        and L['Visible to %s only, not loaded on this character.']
        or L['Owned by %s, not loaded on this character.']
    return {
        B:Disclaimer('ownershipNotice', notice:format(label)),
        B:Button('copyToCharacter', 'Copy to This Character', function() cdm():CopyToCharacter(id) end, 33),
        B:Button('assignToCharacter', 'Move Here', function() cdm():AssignToCharacter(id) end, 33),
        B:Button('makeShared', 'Make Shared', function() cdm():MakeShared(id) end, 33),
    }
end

function nodeOptions:GetGroupGeneral(id)
    local fields = {}
    append(fields, optionsFields:GetGroupFields({
        get = function(key) return data:GetValue(id, key) end,
        set = function(key, value) data:SetValue(id, key, value) end,
        onChange = function(key)
            cdm():Refresh()
            optionsFields:RefreshItemList()
            if key == 'enable' then
                optionsFields:RefreshOptions()
            end
        end,
    }))
    append(fields, self:GetScopeFields(id))
    return fields
end

local function setAuraList(id, path, spellIDs, input)
    data:SetValue(id, path .. '.input', input)
    data:SetValue(id, path .. '.spellIDs', spellIDs)
end

-- path: 'source' or 'linkedAuras.N'. Shared by aura items and linked auras.
function nodeOptions:GetAuraWatchFields(id, path, keyPrefix)
    local spec = specs(path, keyPrefix)
    local fields = row({
        {
            type = 'edit-box',
            label = 'Spell IDs or Names (comma separated)',
            name = keyPrefix .. 'input',
            width = 50,
            currentValue = function() return data:GetValue(id, path .. '.input') end,
            onChange = function(value)
                setAuraList(id, path, catalog:ResolveSpellList(value), value)
                cdm():Refresh()
                optionsFields:RefreshItemList()
            end,
        },
        {
            type = 'button',
            label = 'Pick from Cooldown Manager',
            name = keyPrefix .. 'pick',
            width = 33,
            onClick = function(button)
                catalog:ShowPicker(button, function(entry)
                    local ids = {}
                    for _, spellID in ipairs(entry.spellIDs) do
                        ids[#ids + 1] = tostring(spellID)
                    end
                    setAuraList(id, path, CopyTable(entry.spellIDs), table.concat(ids, ', '))
                    data:SetValue(id, path .. '.unit', entry.unit)
                    data:SetValue(id, path .. '.filter', entry.filter)
                    local node = data:GetNode(id)
                    if path == 'source' and node.name == defaults.ITEM.name then
                        node.name = entry.name
                    end
                    refreshAll()
                end, true)
            end,
        },
    })
    local unitField = B:Dropdown(id, spec('unit', 'Unit', 25, { refresh = true, list = true }), auras.UNITS)
    local auraRow, issue
    if path == 'source' then
        auraRow, issue = cdm():GetAuraRowIssue(id)
    end
    if auraRow then
        unitField.disabled = true
        unitField.currentValue = function()
            return auraRow.layout.flowUnit
        end
    end
    append(fields, row({
        unitField,
        B:Dropdown(id, spec('filter', 'Type', 25, { refresh = true, list = true }), auras.FILTERS),
        B:Toggle(id, spec('onlyMine', 'Only Mine', 50, { tooltip = { text = 'Only auras you applied.' } })),
    }))
    if auraRow then
        local text = string.format('In an Aura Row, Source and Unit come from the row. This item looks for the aura on %s, set by %s.',
            auras.UNITS[auraRow.layout.flowUnit].label, auraRow.name)
        if issue == 'unit' then
            text = text .. string.format(' It was set up for %s and goes back to that if moved out of the row.',
                auras.UNITS[data:GetValue(id, 'source.unit')].label)
        end
        append(fields, { B:Disclaimer('sourceAuraRow', text) })
    end
    local function gated()
        return auras:IsGated({
            unit = auraRow and auraRow.layout.flowUnit or data:GetValue(id, path .. '.unit'),
            filter = data:GetValue(id, path .. '.filter'),
            spellIDs = data:GetValue(id, path .. '.spellIDs'),
        })
    end
    append(fields, {
        B:Info(keyPrefix .. 'restricted',
            'In restricted content spell IDs only match buffs on friendly units and debuffs on enemy units, unless the spell is never secret.'),
        B:Info(keyPrefix .. 'selfDebuff',
            "Debuffs on yourself can't be matched by spell ID. This shows the debuff you cast on yourself while Blizzard's Cooldown Manager has the spell active (Tracked Buffs or Tracked Bars, visibility Always in Edit Mode). Missing spells are added automatically when possible and take effect after a reload. If you have several self-cast debuffs up, another one can show.",
            gated),
    })
    append(fields, B:BridgeNotices(keyPrefix .. 'selfDebuff', function()
        if not gated() then
            return nil
        end
        return B:BridgeStatus({ data:GetValue(id, path .. '.spellIDs') or {} }, 'buff')
    end, "This spell is not in Blizzard's Cooldown Manager Tracked Buffs or Tracked Bars right now, so it won't show."))
    return fields
end

local function resourceDisplayFields(id, node)
    local displayID = node.source.displayID
    local options = resourceDisplay:GetDisplayOptions()
    local first = {
        {
            type = 'dropdown',
            label = 'Resource Display',
            name = 'source.displayID',
            width = 50,
            getOptions = function() return (resourceDisplay:GetDisplayOptions()) end,
            currentValue = function() return data:GetValue(id, 'source.displayID') end,
            onChange = function(value)
                local current = data:GetNode(id)
                local previousName = resourceDisplay:GetDisplayName(current.source.displayID)
                if current.name == defaults.ITEM.name or current.name == previousName then
                    current.name = resourceDisplay:GetDisplayName(value) or current.name
                end
                current.source.displayID = value
                refreshAll()
            end,
        },
    }
    local exists = resourceDisplay:GetDisplay(displayID) ~= nil
    if exists then
        first[#first + 1] = B:Button('openResourceDisplay', 'Open Resource Display', function()
            resourceDisplay:OpenDisplay(displayID)
        end, 33)
    end
    local fields = row(first)
    append(fields, {
        B:Info('resourceDisplayInfo',
            'The Resource Display is moved into this spot and keeps its own look, load and visibility settings. Its size comes from the display. While it is hidden, groups with Close Gaps give up its spot. Totem and Stagger displays with Hide When Inactive or Hide When No Stagger only fade out, so they keep their spot. When this item is not loaded, the display goes back to its own position.'),
    })
    if not next(options) then
        append(fields, { B:Disclaimer('resourceDisplayNone', 'There are no Resource Displays yet. Create one under Resource Displays first.') })
    elseif not displayID then
        append(fields, { B:Disclaimer('resourceDisplayPick', 'Pick the Resource Display to place here.') })
    elseif not exists then
        append(fields, { B:Disclaimer('resourceDisplayMissing', 'The Resource Display this item placed was deleted. Pick another one.') })
    else
        local owner = cdm().displayOwners[displayID]
        if owner and owner ~= id then
            append(fields, { B:Disclaimer('resourceDisplayTaken', string.format(
                L['%s already places this Resource Display, so this spot stays empty.'], data:GetValue(owner, 'name') or '')) })
        end
    end
    return fields
end

local function sourceFields(id, node)
    local kind = node.source.type
    local fields = { section('Source') }
    local sourceType = B:Dropdown(id, { path = 'source.type', label = 'Source', width = 50, list = true },
        SOURCE_TYPES)
    local setSourceType = sourceType.onChange
    sourceType.onChange = function(value)
        setSourceType(value)
        conditions:DropOrphans(data:GetNode(id))
        -- Buff / Debuff items have no Linked Auras tab.
        optionsFields:AddInnerTabs(cdm())
    end
    local auraRow, issue = cdm():GetAuraRowIssue(id)
    sourceType.disabled = auraRow ~= nil and issue ~= 'source'
    local first = { sourceType }
    if kind == 'spell' then
        first[#first + 1] = B:Toggle(id, {
            path = 'source.ignoreGCD',
            label = 'Ignore Global Cooldown',
            width = 50,
            tooltip = { text = 'Show only the spell\'s own cooldown, not the global cooldown after every cast.' },
        })
    end
    append(fields, row(first))
    local afterSource = #fields + 1

    if kind == 'spell' then
        append(fields, row({
            {
                type = 'edit-box',
                label = 'Spell ID or Name',
                name = 'source.spellID',
                width = 50,
                currentValue = function()
                    local spellID = data:GetValue(id, 'source.spellID')
                    return spellID and tostring(spellID) or ''
                end,
                onChange = function(value)
                    local spellID = catalog:ResolveSpellInput(value)
                    if spellID or strtrim(value or '') == '' then
                        data:SetValue(id, 'source.spellID', spellID)
                        cdm():Refresh()
                        optionsFields:RefreshItemList()
                    end
                end,
            },
            {
                type = 'button',
                label = 'Pick from Cooldown Manager',
                name = 'pickSpell',
                width = 33,
                onClick = function(button)
                    catalog:ShowPicker(button, function(entry)
                        local current = data:GetNode(id)
                        for key, value in pairs(entry.source) do
                            current.source[key] = value
                        end
                        if current.name == defaults.ITEM.name then
                            current.name = entry.name
                        end
                        refreshAll()
                    end)
                end,
            },
        }))
    elseif kind == 'item' then
        append(fields, row({
            {
                type = 'cdm-item-id-input',
                label = 'Item',
                name = 'source.itemID',
                width = 50,
                currentValue = function() return data:GetValue(id, 'source.itemID') end,
                onChange = function(value)
                    data:SetValue(id, 'source.itemID', value)
                    refreshAll()
                end,
            },
        }))
    elseif kind == 'equipment' then
        append(fields, row({
            B:Dropdown(id, { path = 'source.slot', label = 'Equipment Slot', width = 50, list = true },
                function() return sources:GetSlotOptions() end),
        }))
    elseif kind == 'aura' then
        append(fields, nodeOptions:GetAuraWatchFields(id, 'source', 'source'))
    elseif kind == resourceDisplay.SOURCE then
        append(fields, resourceDisplayFields(id, node))
    end
    if issue == 'source' then
        table.insert(fields, afterSource, B:Disclaimer('sourceAuraRow', string.format(
            "%s is an Aura Row, which only shows Buff / Debuff items, so this item won't show. Change Source to Buff / Debuff or move it out of the row.",
            auraRow.name)))
    end
    return fields
end

function nodeOptions:GetItemGeneral(id)
    local node = data:GetNode(id)
    local fields = {
        B:Toggle(id, { path = 'enable', label = 'Enable', width = 100, list = true }),
    }
    local nameRow = { B:Edit(id, { path = 'name', label = 'Name', width = 50, list = true }) }
    if not resourceDisplay:IsLinked(node) then
        nameRow[#nameRow + 1] = B:Dropdown(id, { path = 'display', label = 'Display', width = 25, refresh = true }, DISPLAYS)
    end
    append(fields, row(nameRow))
    append(fields, self:GetScopeFields(id))
    append(fields, sourceFields(id, node))
    return fields
end

------------------------------------------------------------
-- Position / Layout

function nodeOptions:GetPositionFields(id)
    if cdm():IsPositionedByParent(data:GetNode(id)) then
        return {
            section('Position'),
            B:Disclaimer('positionByGroup', 'Position, strata and level come from the parent group.'),
        }
    end
    local node = data:GetNode(id)
    if node.kind == 'group' and layout:IsFree(node) then
        return {
            section('Position'),
            B:Disclaimer('positionFree', 'Items in a Free group are positioned one by one, under their General tab.'),
        }
    end
    local fields = { section('Position') }
    append(fields, row({
        B:Anchor(id, { path = 'position.anchorPoint', label = 'Anchor Point', width = 25 }),
        B:Anchor(id, { path = 'position.relativePoint', label = 'Relative Anchor Point', width = 25 }),
        B:Range(id, { path = 'position.XOff', label = 'X Offset', width = 25 }, -2000, 2000, 1),
        B:Range(id, { path = 'position.YOff', label = 'Y Offset', width = 25 }, -2000, 2000, 1),
    }))
    append(fields, row({
        B:Dropdown(id, { path = 'frameStrata', label = 'Frame Strata', width = 50 }, EXUI.const.frameStrata),
        B:Range(id, { path = 'frameLevel', label = 'Frame Level', width = 50 }, 0, 100, 1),
    }))
    return fields
end

local MODE_INFO = {
    row = 'All items on one line.',
    grid = 'Items wrap onto a new line after Items Per Line.',
    custom = 'Drag items in the preview above to arrange them. Drop above or below every line to start a new one.',
    auraRow = 'Shows only Buff / Debuff items on the Aura Unit, and only while they are active. Missing ones close their gap even in combat. Align moves the whole block, and the items\' own visibility settings do not apply. To combine with other items, put this group in a parent group, e.g. Custom Lines with this group on its own line.',
    free = 'Every item is positioned on its own, under its General tab.',
}

function nodeOptions:GetLayoutFields(id)
    local mode = data:GetValue(id, 'layout.mode')
    local fields = {}
    if mode ~= 'free' then
        append(fields, {
            { type = 'cdm-designer', name = 'designer', groupID = id, width = 100 },
        })
    end
    append(fields, { section('Layout') })
    local first = { B:Dropdown(id, { path = 'layout.mode', label = 'Mode', width = 50, refresh = true }, layout.MODES) }
    if mode == 'auraRow' then
        first[#first + 1] = B:Dropdown(id, { path = 'layout.flowUnit', label = 'Aura Unit', width = 50, list = true }, auras.UNITS)
    elseif mode ~= 'free' then
        first[#first + 1] = B:Toggle(id, {
            path = 'layout.collapse',
            label = 'Close Gaps',
            width = 50,
            tooltip = { text = 'Hidden items give up their spot. Items faded with Alpha When Hidden keep it.' },
        })
    end
    append(fields, row(first))
    append(fields, { B:Info('modeInfo', MODE_INFO[mode] or '') })

    if mode ~= 'free' then
        append(fields, { subSection('Direction') })
        append(fields, row({
            B:Dropdown(id, {
                path = 'layout.direction',
                label = 'Line Direction',
                width = 25,
                tooltip = { text = 'Which way items run along a line. New lines start beside it.' },
            }, layout.DIRECTIONS),
            B:Dropdown(id, {
                path = 'layout.align',
                label = 'Align',
                width = 25,
                tooltip = { text = 'Where lines shorter than the longest one sit.' },
            }, layout.ALIGN),
            B:Dropdown(id, {
                path = 'layout.growX',
                label = 'Grow Horizontally',
                width = 25,
                tooltip = { text = 'Which way items and new lines are added.' },
            }, layout.GROW_X),
            B:Dropdown(id, {
                path = 'layout.growY',
                label = 'Grow Vertically',
                width = 25,
                tooltip = { text = 'Which way items and new lines are added.' },
            }, layout.GROW_Y),
        }))
        append(fields, { subSection('Spacing') })
        local spacing = {}
        if mode == 'grid' or mode == 'auraRow' then
            spacing[#spacing + 1] = B:Range(id, { path = 'layout.perLine', label = 'Items Per Line', width = 33 }, 1, 40, 1)
        end
        local width = #spacing > 0 and 33 or 50
        spacing[#spacing + 1] = B:Range(id, { path = 'layout.spacingX', label = 'Horizontal Spacing', width = width },
            -10, 100, 1)
        spacing[#spacing + 1] = B:Range(id, { path = 'layout.spacingY', label = 'Vertical Spacing', width = width },
            -10, 100, 1)
        append(fields, row(spacing))
    end
    append(fields, self:GetPositionFields(id))
    return fields
end

------------------------------------------------------------
-- Appearance

local function copyParentKeys(id, appearance, keys)
    local parent = data:GetParent(data:GetNode(id))
    if not parent then
        return
    end
    for _, key in ipairs(keys) do
        local value = parent[appearance][key]
        data:SetValue(id, appearance .. '.' .. key, type(value) == 'table' and EXUI.utils.deepCloneTable(value) or value)
    end
end

local LOOK_KEYS = {}
for key in pairs(defaults.ICON) do
    if key ~= 'width' and key ~= 'height' then
        LOOK_KEYS[#LOOK_KEYS + 1] = key
    end
end

local BAR_KEYS = {}
for key in pairs(defaults.BAR) do
    BAR_KEYS[#BAR_KEYS + 1] = key
end

local function overrideToggle(id, part, label, width, copy)
    return {
        type = 'toggle',
        label = label,
        name = 'override.' .. part,
        width = width,
        currentValue = function() return data:GetValue(id, 'override.' .. part) end,
        onChange = function(value)
            if value then
                copy()
            end
            data:SetValue(id, 'override.' .. part, value)
            refreshAll()
        end,
    }
end

-- Retail only: aura items (or groups holding them) can color the border by the aura's dispel type.
local function dispelBorderField(id, node, spec)
    if not EXUI.IsRetail() or (node.kind == 'item' and node.source.type ~= 'aura') then
        return nil
    end
    return B:Toggle(id, spec('dispelBorder', 'Dispel Type Color', 25, {
        tooltip = { text = "Color the border by the aura's dispel type (Magic, Curse, Disease, Poison, Bleed). Only affects auras." },
    }))
end

local function iconAppearanceFields(id, node, inherits)
    local spec = specs('iconAppearance', 'icon')
    local look = node.iconAppearance
    local ownSize = not inherits or node.override.size
    local ownLook = not inherits or node.override.icon
    local fields = { section('Icon') }
    if inherits then
        append(fields, row({
            overrideToggle(id, 'size', 'Own Size', 25, function() copyParentKeys(id, 'iconAppearance', { 'width', 'height' }) end),
            overrideToggle(id, 'icon', 'Own Look', 25, function() copyParentKeys(id, 'iconAppearance', LOOK_KEYS) end),
        }))
        if not ownSize and not ownLook then
            append(fields, { B:Info('iconInherited', 'Size and look come from the group. Turn on what this item should set itself.') })
        end
    end
    if ownSize then
        append(fields, { subSection('Size') })
        append(fields, row({
            B:Range(id, spec('width', 'Width', 50), 4, 400, 1),
            B:Range(id, spec('height', 'Height', 50), 4, 400, 1),
        }))
    end
    if not ownLook then
        return fields
    end
    append(fields, { subSection('Look') })
    append(fields, row({
        styleField(id, spec),
        manageStylesButton('iconManageStyles'),
        B:Color(id, spec('backgroundColor', 'Background', 25)),
    }))
    append(fields, row({
        B:Range(id, spec('zoom', 'Zoom', 50), 0, 100, 1),
        B:Color(id, spec('iconColor', 'Icon Color', 25)),
    }))
    append(fields, { subSection('Border') })
    append(fields, row({
        B:Range(id, spec('borderSize', 'Size', 50, {
            tooltip = { text = 'With a Style the border follows its shape.' },
        }), 0, 10, 1),
        B:Color(id, spec('borderColor', 'Color', 25)),
        dispelBorderField(id, node, spec),
    }))
    local isAura = node.kind == 'item' and node.source.type == 'aura'
    append(fields, { subSection(isAura and 'Duration Swipe' or 'Cooldown') })
    local swipe = { B:Toggle(id, spec('showSwipe', 'Swipe', 25, { refresh = true })) }
    if look.showSwipe then
        swipe[#swipe + 1] = B:Color(id, spec('swipeColor', 'Swipe Color', 25))
        swipe[#swipe + 1] = B:Toggle(id, spec('reverseSwipe', 'Reverse Swipe', 25))
    end
    append(fields, row(swipe))
    if not isAura then
        append(fields, row({
            B:Toggle(id, spec('showEdge', 'Edge', 25, {
                tooltip = { text = 'A bright line along the edge of the cooldown swipe.' },
            })),
            B:Toggle(id, spec('showBling', 'Bling When Ready', 25, {
                tooltip = { text = 'A short flash when the cooldown finishes.' },
            })),
        }))
    end
    return fields
end

local function barAppearanceFields(id, node, inherits, expanded)
    local spec = specs('barAppearance', 'bar')
    local look = node.barAppearance
    local fields = { section('Bar', { expanded = expanded }) }
    if inherits then
        append(fields, row({
            overrideToggle(id, 'bar', 'Own Look', 25, function() copyParentKeys(id, 'barAppearance', BAR_KEYS) end),
        }))
        if not node.override.bar then
            append(fields, { B:Info('barInherited', 'Size and look come from the group. Turn on Own Look to set them here.') })
            return fields
        end
    end
    append(fields, { subSection('Size') })
    append(fields, row({
        B:Range(id, spec('width', 'Width', 50), 4, 800, 1),
        B:Range(id, spec('height', 'Height', 50), 4, 400, 1),
    }))
    append(fields, { subSection('Look') })
    append(fields, row({ styleField(id, spec), manageStylesButton('barManageStyles') }))
    append(fields, row({
        B:Dropdown(id, spec('texture', 'Texture', 50, { isTextureDropdown = true }), function()
            local textures = {}
            for _, texture in ipairs(LSM:List('statusbar')) do
                textures[texture] = texture
            end
            return textures
        end),
        B:Dropdown(id, spec('orientation', 'Orientation', 50), ORIENTATIONS),
    }))
    append(fields, row({
        B:Color(id, spec('color', 'Bar Color', 25)),
        B:Color(id, spec('backgroundColor', 'Background', 25)),
        B:Toggle(id, spec('fillWhenReady', 'Full When Ready', 25, {
            tooltip = { text = 'Show a full bar while the cooldown is ready instead of an empty one.' },
        })),
        B:Toggle(id, spec('reverseFill', 'Reverse Fill', 25)),
    }))
    append(fields, EXUI.barGradient:Fields('bar',
        function(key) return data:GetValue(id, 'barAppearance.' .. key) end,
        function(key, value) data:SetValue(id, 'barAppearance.' .. key, value) end,
        {
            texture = function() return data:GetValue(id, 'barAppearance.texture') end,
            previewColor = function() return data:GetValue(id, 'barAppearance.color') end,
            onChange = function() EXUI:GetModule('cdm'):Refresh() end,
            refreshOptions = function() optionsFields:RefreshOptions() end,
        }))
    append(fields, { subSection('Border') })
    append(fields, row({
        B:Range(id, spec('borderSize', 'Size', 50, {
            tooltip = { text = 'With a Style the border follows its shape.' },
        }), 0, 10, 1),
        B:Color(id, spec('borderColor', 'Color', 25)),
        dispelBorderField(id, node, spec),
    }))
    append(fields, { subSection('Bar Icon') })
    append(fields, row({ B:Dropdown(id, spec('iconPosition', 'Position', 50, { refresh = true }), ICON_POSITIONS) }))
    if look.iconPosition ~= 'none' then
        append(fields, row({
            B:Range(id, spec('gap', 'Gap', 50), 0, 20, 1),
            B:Range(id, spec('zoom', 'Zoom', 50), 0, 100, 1),
        }))
        local swipe = {
            B:Color(id, spec('iconColor', 'Icon Color', 25)),
            B:Toggle(id, spec('showSwipe', 'Swipe', 25, { refresh = true })),
        }
        if look.showSwipe then
            swipe[#swipe + 1] = B:Color(id, spec('swipeColor', 'Swipe Color', 25))
        end
        append(fields, row(swipe))
    end
    return fields
end

local FADE_KEYS = { 'enable', 'fadeIn', 'fadeOut' }

local function fadeFields(id, node, inherits)
    local spec = specs('fade', 'fade')
    local fields = { section('Fade') }
    if inherits then
        append(fields, row({
            overrideToggle(id, 'fade', 'Own Fade', 25, function() copyParentKeys(id, 'fade', FADE_KEYS) end),
        }))
        if not node.override.fade then
            append(fields, { B:Info('fadeInherited', 'Fade comes from the group. Turn on Own Fade to set it here.') })
            return fields
        end
    end
    append(fields, row({ B:Toggle(id, spec('enable', 'Fade In / Out', 25, { refresh = true })) }))
    if node.fade.enable then
        append(fields, row({
            B:Range(id, spec('fadeIn', 'Fade In (sec)', 50), 0, 2, 0.05),
            B:Range(id, spec('fadeOut', 'Fade Out (sec)', 50), 0, 2, 0.05),
        }))
    end
    return fields
end

local function usesBars(id)
    for _, child in ipairs(data:GetChildren(id)) do
        if (child.kind == 'item' and child.display == 'bar') or (child.kind == 'group' and usesBars(child.id)) then
            return true
        end
    end
    return false
end

function nodeOptions:GetAppearanceFields(id)
    local node = data:GetNode(id)
    local inherits = node.kind == 'item' and not isRoot(id)
    local fields = {}
    if node.kind == 'group' then
        append(fields, { B:Info('groupDefaults', 'Items inside use these settings unless they set their own.') })
        append(fields, iconAppearanceFields(id, node, false))
        append(fields, barAppearanceFields(id, node, false, usesBars(id)))
        append(fields, fadeFields(id, node, false))
        return fields
    end
    append(fields, { B:Info('conditionsHint', 'Glows, color changes and fading on cooldown, range, procs or auras are set under Conditions.') })
    if node.display == 'bar' then
        append(fields, barAppearanceFields(id, node, inherits))
    else
        append(fields, iconAppearanceFields(id, node, inherits))
    end
    if not cdm():IsInAuraRow(id) then
        append(fields, fadeFields(id, node, inherits))
    end
    return fields
end

------------------------------------------------------------
-- Texts

-- listPath: 'texts' or 'linkedAuras.N.texts'. nested renders the text as a subsection.
local function textFields(id, listPath, index, text, nested)
    local base = listPath .. '.' .. index
    local spec = specs(base, text.id)
    local label = (defaults.TEXT_KINDS[text.kind] or defaults.TEXT_KINDS.custom).label
    local title = L['Text %d: %s']:format(index, L[label])
    local fields = { nested and subSection(title, { expanded = false }) or section(title, { expanded = false }) }

    local first = {
        B:Toggle(id, spec('enable', 'Show', 25, {
            tooltip = { text = 'While off the text stays hidden unless a Show / Hide Text rule under Conditions shows it.' },
        })),
        B:Dropdown(id, spec('kind', 'Shows', 25, { refresh = true }), defaults.TEXT_KINDS),
    }
    if text.kind == 'custom' then
        first[#first + 1] = B:Edit(id, spec('text', 'Text', 50))
    end
    append(fields, row(first))
    append(fields, row({
        B:Range(id, spec('fontSize', 'Font Size', 25), 6, 64, 1),
        B:Color(id, spec('color', 'Color', 25)),
        B:Dropdown(id, spec('justify', 'Justify', 25), JUSTIFY),
    }))
    append(fields, row({
        B:Font(id, spec('font', 'Font', 25)),
        B:Dropdown(id, spec('fontFlag', 'Font Flag', 25), EXUI.const.fontFlags),
    }))
    local shadow = EXUI.utils.fontShadowFields(text.id .. 'text', function(key)
        return data:GetValue(id, base .. '.' .. key:sub(#text.id + 1))
    end, function(key, value)
        data:SetValue(id, base .. '.' .. key:sub(#text.id + 1), value)
        cdm():Refresh()
    end, 25, function()
        optionsFields:RefreshOptions()
    end)
    append(fields, row(text.textShadow and shadow or { shadow[1] }))
    append(fields, row({
        B:Anchor(id, spec('anchorPoint', 'Anchor Point', 25)),
        B:Anchor(id, spec('relativePoint', 'Relative Anchor Point', 25)),
        B:Range(id, spec('XOff', 'X Offset', 25), -200, 200, 1),
        B:Range(id, spec('YOff', 'Y Offset', 25), -200, 200, 1),
    }))
    if text.kind == 'cooldown' then
        append(fields, row({
            B:Dropdown(id, spec('format', 'Time Format', 50), function() return durationFormat:GetFormatOptions() end),
            B:Range(id, spec('updateInterval', 'Update Every (sec)', 50, {
                advanced = true,
                tooltip = { text = 'Seconds between updates of the remaining time. Lower values update more smoothly but cost more performance.' },
            }), 0.05, 1, 0.05),
        }))
    end
    append(fields, {
        B:Spacer(75),
        {
            type = 'button',
            label = 'Remove Text',
            name = text.id .. 'remove',
            width = 25,
            color = EXUI.EXFrames.Theme.danger,
            onClick = function()
                table.remove(data:GetValue(id, listPath), index)
                refreshAll()
            end,
        },
    })
    return fields
end

local function addTextButton(id, name, listPath, kind)
    return B:Button(name, 'Add Text', function()
        local text = { kind = kind }
        defaults:BuildText(text)
        table.insert(data:GetValue(id, listPath), text)
        refreshAll()
    end, 100)
end

function nodeOptions:GetTextFields(id)
    local node = data:GetNode(id)
    local fields = {}
    if node.kind == 'item' and not isRoot(id) then
        append(fields, row({
            overrideToggle(id, 'texts', 'Own Texts', 25, function()
                node.texts = EXUI.utils.deepCloneTable(data:GetParent(node).texts)
            end),
        }))
        if not node.override.texts then
            append(fields, { B:Info('inheritTexts', 'Texts come from the group. Turn on Own Texts to set them here.') })
            return fields
        end
    end
    append(fields, { addTextButton(id, 'addText', 'texts', 'custom') })
    for index, text in ipairs(node.texts) do
        append(fields, textFields(id, 'texts', index, text))
    end
    return fields
end

------------------------------------------------------------
-- Linked auras

local function linkedAuraFields(id, index, linked)
    local path = 'linkedAuras.' .. index
    local prefix = linked.id
    local spec = specs(path, prefix)
    local name = linked.spellIDs[1] and C_Spell.GetSpellName(linked.spellIDs[1]) or 'No aura set'
    local fields = {
        section(string.format('%d. %s', index, name)),
        B:Spacer(50),
        B:Button(prefix .. 'addText', 'Add Text', function()
            local text = { kind = 'cooldown' }
            defaults:BuildText(text)
            table.insert(data:GetValue(id, path .. '.texts'), text)
            refreshAll()
        end, 25),
        {
            type = 'button',
            label = 'Remove',
            name = prefix .. 'remove',
            width = 25,
            color = EXUI.EXFrames.Theme.danger,
            onClick = function()
                local node = data:GetNode(id)
                conditions:DropAura(node, linked.id)
                table.remove(node.linkedAuras, index)
                refreshAll()
            end,
        },
        subSection('Aura'),
    }
    append(fields, nodeOptions:GetAuraWatchFields(id, path, prefix))

    append(fields, { subSection('Icon and Swipe') })
    local swipe = { B:Toggle(id, spec('swipe', 'Aura Swipe', 25, { refresh = true })) }
    if linked.swipe then
        swipe[#swipe + 1] = B:Color(id, spec('swipeColor', 'Swipe Color', 25))
        swipe[#swipe + 1] = B:Toggle(id, spec('reverseSwipe', 'Reverse Swipe', 25))
    end
    local iconOptions = LINKED_ICON
    if linked.takeover then
        iconOptions = { aura = LINKED_ICON.aura, spell = LINKED_ICON.spell }
    end
    append(fields, row({
        B:Toggle(id, spec('takeover', 'Take Over While Active', 50, {
            refresh = true,
            tooltip = { text = "While the aura is up it replaces the cooldown: its icon in full color, its swipe and texts, and on bars its duration bar. When the aura ends the cooldown shows again." },
        })),
        {
            type = 'dropdown',
            name = prefix .. 'icon',
            label = 'Icon',
            width = 50,
            getOptions = function() return iconOptions end,
            currentValue = function()
                local icon = data:GetValue(id, path .. '.icon')
                return linked.takeover and icon == 'none' and 'aura' or icon
            end,
            onChange = function(value)
                data:SetValue(id, path .. '.icon', value)
                cdm():Refresh()
            end,
        },
    }))
    append(fields, row(swipe))
    if linked.takeover then
        append(fields, {
            B:Info(prefix .. 'takeoverInfo',
                "The aura is drawn over the cooldown. For auras on the player that are in Blizzard's Cooldown Manager under Tracked Buffs (visibility Always in Edit Mode) the cooldown's own texts and bar are also hidden while it is up; otherwise texts outside the icon and the bar can show past it."),
        })
        append(fields, B:BridgeNotices(prefix .. 'takeover', function()
            return B:BridgeStatus({ data:GetValue(id, path .. '.spellIDs') or {} }, 'buff')
        end, nil, true))
    end
    append(fields, {
        B:Info(prefix .. 'conditionsHint', 'Glow, border and what happens while it is missing are set under Conditions.'),
    })

    for textIndex, text in ipairs(linked.texts) do
        append(fields, textFields(id, path .. '.texts', textIndex, text, true))
    end
    return fields
end

function nodeOptions:GetLinkedAuraFields(id)
    local node = data:GetNode(id)
    if node.source.type == 'aura' then
        return { B:Disclaimer('linkedAuraSource', 'This item already tracks an aura. Linked auras are for cooldowns.') }
    end
    local fields = {
        B:Disclaimer('linkedAuraInfo', 'Show a buff or debuff on this cooldown. Its icon, swipe and texts appear only while it is up; Remaining Time and Charges / Stacks texts read from the aura.'),
        B:Button('addLinkedAura', 'Add Linked Aura', function()
            local linked = {}
            defaults:BuildLinkedAura(linked)
            table.insert(node.linkedAuras, linked)
            refreshAll()
        end, 100),
    }
    for index, linked in ipairs(node.linkedAuras) do
        append(fields, linkedAuraFields(id, index, linked))
    end
    return fields
end

------------------------------------------------------------
-- Visibility / Load

local function hiddenAlphaField(id, width)
    return B:Range(id, {
        path = 'visibility.hiddenAlpha',
        label = 'Alpha When Hidden',
        width = width,
        tooltip = { text = 'Above 0 fades instead of hiding, and the item keeps its spot in the group.' },
    }, 0, 1, 0.05)
end

local function cooldownVisibilityFields(id, node)
    local state = node.visibility.cooldownState
    local isSpell = node.source.type == 'spell'
    if state == 'effect' and not isSpell then
        state = 'any'
    end
    local fields = row({
        B:Dropdown(id, { path = 'visibility.combat', label = 'Combat', width = 50 }, COMBAT),
        B:Dropdown(id, { path = 'visibility.cooldownState', label = 'State', width = 50, refresh = true },
            isSpell and STATE or ITEM_STATE),
    })
    append(fields, row({ hiddenAlphaField(id, 50) }))
    if state == 'effect' then
        local spellID = tonumber(node.source.spellID)
        append(fields, {
            B:Info('effectNotice',
                "Shows only while the spell's buff or totem is up, read from Blizzard's Cooldown Manager (Essential or Utility, visibility Always in Edit Mode). Missing spells are added automatically when possible and take effect after a reload."),
        })
        append(fields, B:BridgeNotices('effectVis', function()
            if not spellID then
                return nil
            end
            return B:BridgeStatus({ { spellID, C_Spell.GetOverrideSpell(spellID) } }, 'cooldown')
        end, "This spell is not in Blizzard's Cooldown Manager right now, so Effect Active has no effect."))
    end
    return fields
end

local function auraVisibilityFields(id, node)
    local active = node.visibility.auraState == 'active'
    local fields = row({
        B:Dropdown(id, { path = 'visibility.combat', label = 'Combat', width = 50 }, COMBAT),
        B:Dropdown(id, { path = 'visibility.auraState', label = 'State', width = 50, refresh = true, list = true },
            AURA_STATE),
    })
    local second = { hiddenAlphaField(id, 50) }
    if not active then
        second[#second + 1] = B:Range(id, {
            path = 'source.missingAlpha',
            label = 'Icon Alpha When Missing',
            width = 50,
            advanced = true,
            tooltip = { text = 'The desaturated icon shown while the aura is not up.' },
        }, 0, 1, 0.05)
    end
    append(fields, row(second))
    if active then
        append(fields, {
            B:Info('auraStateNotice',
                "Whether an aura is up is hidden from addons in combat. With the buff in Blizzard's Cooldown Manager under Tracked Buffs the item also gives up its spot in groups; otherwise it keeps it."),
        })
        append(fields, B:BridgeNotices('auraState', function()
            return B:BridgeStatus({ data:GetValue(id, 'source.spellIDs') or {} }, 'buff')
        end, nil, true))
    end
    return fields
end

function nodeOptions:GetVisibilityFields(id)
    local node = data:GetNode(id)
    if resourceDisplay:IsLinked(node) then
        return {
            section('Visibility'),
            B:Description("Shown and hidden by the Resource Display's own Visibility and Load settings, and with its group. In groups with Close Gaps its spot closes while it is hidden."),
        }
    end
    local fields = { section('Visibility') }
    append(fields, { B:Info('visibilityInfo', 'Items hidden here give up their spot in groups with Close Gaps. Set Alpha rules under Conditions only fade them.') })
    if node.kind == 'group' then
        append(fields, row({
            B:Dropdown(id, { path = 'visibility.combat', label = 'Combat', width = 50 }, COMBAT),
            hiddenAlphaField(id, 50),
        }))
    elseif node.source.type == 'aura' then
        append(fields, auraVisibilityFields(id, node))
    else
        append(fields, cooldownVisibilityFields(id, node))
    end
    return fields
end

function nodeOptions:GetLoadFields(id)
    return EXUI:GetModule('cdm-load-options'):GetOptions(id)
end
