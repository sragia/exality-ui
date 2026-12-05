---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUICDMData
local data = EXUI:GetModule('cdm-data')

---@class EXUICDMDefaults
local defaults = EXUI:GetModule('cdm-defaults')

---@class EXUICDMCatalog
local catalog = EXUI:GetModule('cdm-catalog')

---@class EXUICDMPrefill
local prefill = EXUI:GetModule('cdm-prefill')

-- Edit Mode defaults per viewer, used until Edit Mode has applied its settings.
local FALLBACK = {
    essential = { IconLimit = 12, IconPadding = 2 },
    utility = { IconLimit = 7, IconPadding = 2 },
    buffs = { IconPadding = 5, HideWhenInactive = 1 },
    bars = { IconPadding = 5, Orientation = 1, IconDirection = 0, HideWhenInactive = 1 },
}

local function settingsOf(viewer)
    local frame = _G[viewer.frame]
    local ready = frame and frame.GetSettingValue and rawget(frame, 'settingMap') ~= nil
    local fallback = FALLBACK[viewer.key]
    return function(key, default)
        local enum = Enum.EditModeCooldownViewerSetting[key]
        if ready and enum then
            return frame:GetSettingValue(enum)
        end
        return fallback[key] or default
    end
end

local GROUP_GAP = 10

local function lineLength(count, size, spacing)
    return count * size + math.max(0, count - 1) * spacing
end

-- Height of the group with every item shown.
local function heightOf(group, viewer, count)
    local layout = group.layout
    if viewer.bar then
        return lineLength(count, group.barAppearance.height, layout.spacingY)
    end
    local size = group.iconAppearance.height
    local perLine = math.max(1, layout.mode == 'grid' and layout.perLine or count)
    if layout.direction == 'vertical' then
        return lineLength(math.min(count, perLine), size, layout.spacingY)
    end
    return lineLength(math.ceil(count / perLine), size, layout.spacingY)
end

-- Stacks the groups top to bottom around the centre of the screen.
local function centreGroups(created)
    local total = -GROUP_GAP
    for _, entry in ipairs(created) do
        total = total + entry.height + GROUP_GAP
    end
    local top = total / 2
    for _, entry in ipairs(created) do
        entry.group.position = {
            anchorPoint = 'CENTER',
            relativePoint = 'CENTER',
            XOff = 0,
            YOff = math.floor(top - entry.height / 2 + 0.5),
        }
        top = top - entry.height - GROUP_GAP
    end
end

local function currentSpecName()
    local getSpec, getSpecInfo = GetSpecialization, GetSpecializationInfo
    if not getSpec and C_SpecializationInfo then
        getSpec, getSpecInfo = C_SpecializationInfo.GetSpecialization, C_SpecializationInfo.GetSpecializationInfo
    end
    local index = getSpec and getSpec()
    if not index or not getSpecInfo then
        return nil
    end
    local _, name = getSpecInfo(index)
    return name
end

local function applyGroupLook(node, viewer, setting)
    local scale = setting('IconSize', 100) / 100
    local padding = setting('IconPadding', 2)
    local hideInactive = setting('HideWhenInactive', 0) == 1
    local layout = node.layout
    layout.spacingX, layout.spacingY = padding, padding
    -- Blizzard's viewers only read the direction as left / right and always add rows downwards.
    layout.growX = setting('IconDirection', 1) == Enum.CooldownViewerIconDirection.Left and 'LEFT' or 'RIGHT'
    layout.growY = 'DOWN'
    if viewer.bar then
        layout.mode = 'row'
        layout.direction = 'vertical'
        layout.collapse = hideInactive
        node.barAppearance.width = math.floor(220 * setting('BarWidthScale', 100) / 100 * scale + 0.5)
        node.barAppearance.height = math.floor(viewer.size * scale + 0.5)
        node.texts = {
            { kind = 'name', anchorPoint = 'LEFT', relativePoint = 'LEFT', XOff = node.barAppearance.height + 4, justify = 'LEFT' },
            { kind = 'cooldown', anchorPoint = 'RIGHT', relativePoint = 'RIGHT', XOff = -4, justify = 'RIGHT' },
        }
        for _, text in ipairs(node.texts) do
            defaults:BuildText(text)
        end
        return
    end
    local size = math.floor(viewer.size * scale + 0.5)
    node.iconAppearance.width, node.iconAppearance.height = size, size
    layout.direction = setting('Orientation', 0) == Enum.CooldownViewerOrientation.Vertical and 'vertical'
        or 'horizontal'
    if viewer.aura then
        layout.mode = 'row'
        layout.collapse = hideInactive
    else
        layout.mode = 'grid'
        layout.perLine = setting('IconLimit', 8)
    end
end

local function auraSource(source, entry)
    local ids = {}
    for _, spellID in ipairs(entry.spellIDs) do
        ids[#ids + 1] = tostring(spellID)
    end
    source.spellIDs = CopyTable(entry.spellIDs)
    source.input = table.concat(ids, ', ')
    source.unit = entry.unit
    source.filter = entry.filter
end

-- Cooldowns with an aura show it over the cooldown while it is up, like Blizzard's viewers do.
local function addLinkedAura(node, info)
    local entry = catalog.BuildAuraEntry(info)
    if not entry then
        return
    end
    local linked = { takeover = true, icon = 'aura', swipe = true }
    auraSource(linked, entry)
    defaults:BuildLinkedAura(linked)
    node.linkedAuras[#node.linkedAuras + 1] = linked
end

local function addItem(groupID, viewer, info, hideInactive)
    if viewer.aura then
        local entry = catalog.BuildAuraEntry(info)
        if not entry then
            return
        end
        local _, node = data:Create('item', groupID)
        node.name = entry.name
        node.display = viewer.bar and 'bar' or 'icon'
        node.source.type = 'aura'
        auraSource(node.source, entry)
        node.visibility.auraState = hideInactive and 'active' or 'always'
        return true
    end
    local entry = catalog.BuildCooldownEntry(info)
    if not entry then
        return
    end
    local _, node = data:Create('item', groupID)
    node.name = entry.name
    for key, value in pairs(entry.source) do
        node.source[key] = value
    end
    local auraHidden = bit.band(info.flags, Enum.CooldownSetSpellFlags.HideAura) ~= 0
    if info.hasAura and not auraHidden and not info.equipSlot then
        addLinkedAura(node, info)
    end
    return true
end

-- One group per Blizzard viewer that has entries, laid out like it and stacked in the centre of the screen.
-- current: the active Cooldown Manager layout, otherwise Blizzard's defaults. Returns the first group's id.
function prefill:CreateGroups(current)
    local lists, reason = catalog:GetViewerLists(current)
    if not lists then
        EXUI.utils.printOut(reason and reason ~= '' and reason or 'Cooldown Manager is not available.')
        return nil
    end
    local specName = currentSpecName()
    local firstID
    local created = {}
    for _, viewer in ipairs(catalog.VIEWERS) do
        local list = lists[viewer.key]
        if #list > 0 then
            local groupID, group = data:Create('group')
            group.name = viewer.label
            local setting = settingsOf(viewer)
            applyGroupLook(group, viewer, setting)
            if specName then
                group.load.hasLoadConditions = true
                group.load.loadSpecs = { specName }
            end
            local hideInactive = setting('HideWhenInactive', 0) == 1
            local count = 0
            for _, info in ipairs(list) do
                if addItem(groupID, viewer, info, hideInactive) then
                    count = count + 1
                end
            end
            created[#created + 1] = { group = group, height = heightOf(group, viewer, count) }
            firstID = firstID or groupID
        end
    end
    centreGroups(created)
    if not firstID then
        EXUI.utils.printOut('Cooldown Manager has nothing to show for this spec.')
    end
    return firstID
end
