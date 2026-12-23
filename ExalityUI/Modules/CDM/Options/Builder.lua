---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub:GetLibrary('LibSharedMedia-3.0', true)

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUICDMData
local data = EXUI:GetModule('cdm-data')

---@class EXUICDMOptionsBuilder
local builder = EXUI:GetModule('cdm-options-builder')

-- spec: path, label, width, refresh (re-mount options), list (refresh split list), depends, name, tooltip, advanced
local function bind(id, spec, field)
    field.name = spec.name or spec.path
    field.label = spec.label
    field.width = spec.width or 25
    field.depends = spec.depends
    field.tooltip = spec.tooltip
    field.advanced = spec.advanced
    field.isTextureDropdown = spec.isTextureDropdown
    field.isFontDropdown = spec.isFontDropdown
    field.currentValue = function()
        return data:GetValue(id, spec.path)
    end
    field.onChange = function(value)
        data:SetValue(id, spec.path, value)
        EXUI:GetModule('cdm'):Refresh()
        if spec.list then
            optionsFields:RefreshItemList()
        end
        if spec.refresh then
            optionsFields:RefreshOptions()
        end
    end
    return field
end

function builder:Toggle(id, spec)
    return bind(id, spec, { type = 'toggle' })
end

function builder:Range(id, spec, min, max, step)
    return bind(id, spec, { type = 'range', min = min, max = max, step = step or 1 })
end

function builder:Dropdown(id, spec, options)
    local field = bind(id, spec, { type = 'dropdown' })
    field.getOptions = type(options) == 'function' and options or function() return options end
    return field
end

function builder:Color(id, spec)
    return bind(id, spec, { type = 'color-picker', hasOpacity = true })
end

function builder:Edit(id, spec)
    return bind(id, spec, { type = 'edit-box' })
end

function builder:Anchor(id, spec)
    return bind(id, spec, { type = 'anchor-point' })
end

function builder:Font(id, spec)
    spec.isFontDropdown = true
    return self:Dropdown(id, spec, function()
        local fonts = {}
        for _, font in ipairs(LSM:List('font')) do
            fonts[font] = font
        end
        return fonts
    end)
end

function builder:Title(label, extra)
    local field = { type = 'title', label = label, width = 100 }
    for key, value in pairs(extra or {}) do
        field[key] = value
    end
    return field
end

function builder:Description(label)
    return { type = 'description', label = label, width = 100 }
end

function builder:Disclaimer(name, label, depends)
    return { type = 'disclaimer', name = name, label = label, width = 100, depends = depends }
end

-- Shown as hover text on the section's info icon instead of in the body.
function builder:Info(name, label, depends)
    return { type = 'info', name = name, label = label, depends = depends }
end

function builder:Button(name, label, onClick, width, depends)
    return { type = 'button', name = name, label = label, onClick = onClick, width = width or 25, depends = depends }
end

function builder:Spacer(width)
    return { type = 'spacer', width = width }
end

local STATUS_PRIORITY = {
    pending_reload = 1,
    max_layouts = 2,
    deferred = 3,
    not_in_catalog = 4,
    untracked = 5,
}

function builder:BridgeStatus(spellLists, kind)
    local bridge = EXUI:GetModule('cdm-bridge')
    local best, bestRank
    for _, spellIDs in ipairs(spellLists) do
        local status = bridge:GetTrackStatus(spellIDs, kind)
        local rank = STATUS_PRIORITY[status]
        if rank and (not bestRank or rank < bestRank) then
            best, bestRank = status, rank
        end
    end
    return best
end

function builder:BridgeNotices(prefix, getStatus, fallbackText, onlyPendingReload)
    local function is(wanted)
        return function()
            return getStatus() == wanted
        end
    end
    local fields = {
        self:Disclaimer(prefix .. 'ReloadNotice',
            "Added to Blizzard's Cooldown Manager. Reload UI for this to take effect.",
            is('pending_reload')),
        self:Button(prefix .. 'ReloadBtn', 'Reload UI', function()
            ReloadUI()
        end, 25, is('pending_reload')),
    }
    if not onlyPendingReload then
        fields[#fields + 1] = self:Disclaimer(prefix .. 'MaxLayouts',
            "Could not add to Blizzard's Cooldown Manager automatically because it already has the maximum 5 layouts. Switch to or remove a layout there, or add it manually.",
            is('max_layouts'))
        fields[#fields + 1] = self:Disclaimer(prefix .. 'Deferred',
            "Will be added to Blizzard's Cooldown Manager automatically once ready (reload required).",
            is('deferred'))
        fields[#fields + 1] = self:Disclaimer(prefix .. 'NotInCatalog',
            "Not in Blizzard's Cooldown Manager catalog, so this cannot be tracked in combat.",
            is('not_in_catalog'))
        fields[#fields + 1] = self:Disclaimer(prefix .. 'Untracked', fallbackText, is('untracked'))
    end
    return fields
end
