---@class ExalityUI
local EXUI = select(2, ...)

---@class ExalityFrames
local EXFrames = EXUI.EXFrames

local L = EXUI.L

local LSM = LibStub('LibSharedMedia-3.0')

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUIStylesTypography
local typography = EXUI:GetModule('styles-typography')

-- Fonts and Bar Textures pages in the Styles split view.
---@class EXUIStylesMediaOptions
local mediaOptions = EXUI:GetModule('styles-media-options')

local ALL = '__all'
local ICON_BG = { 0.12, 0.12, 0.12, 1 }
local BAR_COLOR = { 0.2, 0.55, 0.9, 1 }
local APPLY_COLOR = { 25 / 255, 120 / 255, 0, 1 }

local ITEMS = {
    { id = 'media-font', kind = typography.KIND_FONT },
    { id = 'media-statusbar', kind = typography.KIND_BAR_TEXTURE },
}

local KIND_BY_ID = {}
for _, item in ipairs(ITEMS) do
    KIND_BY_ID[item.id] = item.kind
end

local state = {}
local function getState(kind)
    state[kind] = state[kind] or { from = ALL, excluded = {} }
    return state[kind]
end

local function sortedUsage(counts)
    local list = {}
    for name, count in pairs(counts) do
        table.insert(list, { name = name, count = count })
    end
    table.sort(list, function(a, b)
        if a.count ~= b.count then
            return a.count > b.count
        end
        return a.name < b.name
    end)
    return list
end

local function mostUsed(kind)
    local _, counts = typography:Scan(kind)
    local top = sortedUsage(counts)[1]
    return top and top.name
end

local function label(kind)
    return kind == typography.KIND_FONT and L['Fonts'] or L['Bar Textures']
end

local function fontDecorator(fontName)
    return function(icon, holder)
        icon:SetVertexColor(unpack(ICON_BG))
        local text = holder.exuiMediaText or holder:CreateFontString(nil, 'OVERLAY')
        holder.exuiMediaText = text
        text:SetPoint('CENTER')
        text:SetFont(LSM:Fetch('font', fontName or 'DMSans'), 14, 'OUTLINE')
        text:SetTextColor(1, 1, 1, 1)
        text:SetText('Aa')
        text:Show()
        return function()
            icon:SetVertexColor(1, 1, 1, 1)
            text:Hide()
        end
    end
end

local function barDecorator()
    return function(icon)
        icon:SetVertexColor(unpack(BAR_COLOR))
        return function()
            icon:SetVertexColor(1, 1, 1, 1)
        end
    end
end

mediaOptions.IsItem = function(self, itemID)
    return KIND_BY_ID[itemID] ~= nil
end

mediaOptions.GetSplitViewItems = function(self)
    local items = {
        { type = 'category', ID = 'category-media', label = L['Fonts & Bar Textures'] },
    }
    for _, item in ipairs(ITEMS) do
        local current = mostUsed(item.kind)
        local isFont = item.kind == typography.KIND_FONT
        table.insert(items, {
            ID = item.id,
            label = label(item.kind),
            sublabel = current and string.format(L['Mostly %s'], current) or '',
            reserveSubtext = true,
            icon = isFont and EXFrames.assets.textures.solidWhite
                or LSM:Fetch('statusbar', current or 'ExalityUI Status Bar'),
            iconDecorator = isFont and fontDecorator(current) or barDecorator(),
        })
    end
    return items
end

local function checkedTargets(kind)
    local excluded = getState(kind).excluded
    local ids, all = {}, true
    for _, target in ipairs(typography:GetTargets()) do
        if excluded[target.id] then
            all = false
        else
            table.insert(ids, target.id)
        end
    end
    return ids, all
end

local function apply(kind)
    local current = getState(kind)
    if not current.pick then
        EXUI.utils.printOut(L['Pick a font or texture first.'])
        return
    end
    local ids, all = checkedTargets(kind)
    local fromName = current.from ~= ALL and current.from or nil
    local changed = typography:Apply(kind, current.pick, not all and ids or nil, fromName)
    current.from = ALL
    optionsFields:RefreshItemList()
    optionsFields:RefreshOptions()
    if changed > 0 then
        EXUI:GetModule('options-reload-dialog'):ShowDialog(
            string.format(L['%d settings changed. Reload UI to apply changes.'], changed))
    else
        EXUI.utils.printOut(L['Nothing to change.'])
    end
end

local function usageFields(kind)
    local total, counts = typography:Scan(kind)
    local fields = {
        { type = 'title', label = L['Current Usage'], width = 100, size = 14 },
    }
    if total == 0 then
        table.insert(fields, { type = 'description', label = L['No settings found.'], width = 100 })
        return fields
    end
    for index, entry in ipairs(sortedUsage(counts)) do
        table.insert(fields, {
            type = 'description',
            name = 'usage-' .. index,
            label = string.format(L['%s: %d settings'], entry.name, entry.count),
            width = 50,
        })
    end
    return fields
end

local function pickerFields(kind)
    local current = getState(kind)
    local isFont = kind == typography.KIND_FONT
    return {
        { type = 'title', label = L['Replace'], width = 100, size = 14 },
        {
            type = 'dropdown',
            label = L['From'],
            name = 'media-from',
            width = 50,
            getOptions = function()
                local _, counts = typography:Scan(kind)
                local options = {
                    [ALL] = { label = isFont and L['All Fonts'] or L['All Bar Textures'], order = 0 },
                }
                for index, entry in ipairs(sortedUsage(counts)) do
                    options[entry.name] = { label = string.format('%s (%d)', entry.name, entry.count), order = index }
                end
                return options
            end,
            currentValue = function()
                return current.from
            end,
            onChange = function(value)
                current.from = value
            end,
        },
        {
            type = 'dropdown',
            label = L['To'],
            name = 'media-to',
            width = 50,
            advanced = false,
            isFontDropdown = isFont,
            isTextureDropdown = not isFont,
            getOptions = function()
                local options = {}
                for _, name in ipairs(LSM:List(kind) or {}) do
                    options[name] = name
                end
                return options
            end,
            currentValue = function()
                return current.pick
            end,
            onChange = function(value)
                current.pick = value
            end,
        },
    }
end

local function targetFields(kind)
    local current = getState(kind)
    local fields = {
        { type = 'title', label = L['Modules'], width = 100, size = 14 },
        {
            type = 'button',
            label = L['Select All'],
            name = 'media-all',
            width = 25,
            onClick = function()
                wipe(current.excluded)
                optionsFields:RefreshOptions()
            end,
        },
        {
            type = 'button',
            label = L['Select None'],
            name = 'media-none',
            width = 25,
            onClick = function()
                for _, target in ipairs(typography:GetTargets()) do
                    current.excluded[target.id] = true
                end
                optionsFields:RefreshOptions()
            end,
        },
        { type = 'spacer', width = 50 },
    }
    for _, target in ipairs(typography:GetTargets()) do
        local count = typography:Scan(kind, { target.id })
        if count > 0 then
            table.insert(fields, {
                type = 'checkbox',
                label = string.format('%s (%d)', L[target.name], count),
                name = 'media-target-' .. target.id,
                width = 33,
                currentValue = function()
                    return not current.excluded[target.id]
                end,
                onChange = function(value)
                    current.excluded[target.id] = not value or nil
                end,
            })
        end
    end
    table.insert(fields, { type = 'spacer', width = 100 })
    table.insert(fields, {
        type = 'button',
        label = L['Apply'],
        name = 'media-apply',
        width = 25,
        color = APPLY_COLOR,
        onClick = function()
            apply(kind)
        end,
    })
    return fields
end

mediaOptions.GetOptions = function(self, itemID)
    local kind = KIND_BY_ID[itemID]
    if not kind then
        return {}
    end
    local isFont = kind == typography.KIND_FONT
    local fields = {
        { type = 'title', label = label(kind), width = 100, size = 18 },
        {
            type = 'disclaimer',
            width = 100,
            label = isFont
                and L['Sets the font of every text setting in the selected modules. Shared Media fonts from other addons show up here too. Needs a reload.']
                or L['Sets the fill texture of every bar in the selected modules. Shared Media textures from other addons show up here too. Needs a reload.'],
        },
    }
    for _, group in ipairs({ usageFields(kind), pickerFields(kind), targetFields(kind) }) do
        for _, field in ipairs(group) do
            table.insert(fields, field)
        end
    end
    return fields
end
