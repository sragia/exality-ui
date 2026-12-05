---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIData
local data = EXUI:GetModule('data')

---@class EXUIOptionsController
local optionsController = EXUI:GetModule('options-controller')

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

local LSM = LibStub('LibSharedMedia-3.0')

-- Finds font and bar texture settings across module profile data, so one choice can be applied everywhere.
---@class EXUIStylesTypography
local typography = EXUI:GetModule('styles-typography')

typography.KIND_FONT = 'font'
typography.KIND_BAR_TEXTURE = 'statusbar'

local KINDS = {
    font = { keyPart = 'font', storeKey = 'globalFont' },
    statusbar = {
        keyPart = 'texture',
        storeKey = 'globalBarTexture',
        -- Absorb bars keep their own look; the rest are not bar fills.
        exclude = { 'background', 'bg', 'border', 'mask', 'icon', 'absorb' },
    },
}

local function matches(kind, key, value)
    if type(key) ~= 'string' or type(value) ~= 'string' or value == '' then
        return false
    end
    local spec = KINDS[kind]
    local lower = key:lower()
    if not lower:find(spec.keyPart, 1, true) then
        return false
    end
    for _, part in ipairs(spec.exclude or {}) do
        if lower:find(part, 1, true) then
            return false
        end
    end
    return LSM:IsValid(kind, value)
end

local function walk(tbl, kind, visit, seen)
    if seen[tbl] then
        return
    end
    seen[tbl] = true
    for key, value in pairs(tbl) do
        if type(value) == 'table' then
            walk(value, kind, visit, seen)
        elseif matches(kind, key, value) then
            visit(tbl, key, value)
        end
    end
end

local function eachValue(kind, targetIDs, visit)
    local profile = data:GetData()
    local wanted
    if targetIDs then
        wanted = {}
        for _, id in ipairs(targetIDs) do
            wanted[id] = true
        end
    end
    local seen = {}
    for _, target in ipairs(typography:GetTargets()) do
        if not wanted or wanted[target.id] then
            for _, key in ipairs(target.keys) do
                local value = profile[key]
                if type(value) == 'table' then
                    walk(value, kind, visit, seen)
                elseif matches(kind, key, value) then
                    visit(profile, key, value)
                end
            end
        end
    end
end

-- Profile export modules other than Styles: { id, name, keys }
typography.GetTargets = function(self)
    local list = {}
    for _, mod in ipairs(optionsController:GetProfileExportModules()) do
        if mod.id ~= 'styles' then
            table.insert(list, { id = mod.id, name = mod.name, keys = mod.keys })
        end
    end
    return list
end

typography.GetTargetIDs = function(self)
    local ids = {}
    for _, target in ipairs(self:GetTargets()) do
        table.insert(ids, target.id)
    end
    return ids
end

-- kind: 'font' or 'statusbar'. targetIDs: nil for all. Returns the total and a count per media name.
typography.Scan = function(self, kind, targetIDs)
    local total, counts = 0, {}
    if not KINDS[kind] then
        return total, counts
    end
    eachValue(kind, targetIDs, function(_, _, value)
        total = total + 1
        counts[value] = (counts[value] or 0) + 1
    end)
    return total, counts
end

-- Returns how many settings changed. Modules read these on load, so a reload is needed afterwards.
-- fromName: only replace settings currently using that media. The global choice is stored only for full applies.
typography.Apply = function(self, kind, mediaName, targetIDs, fromName)
    local spec = KINDS[kind]
    if not spec or type(mediaName) ~= 'string' or mediaName == '' or not LSM:IsValid(kind, mediaName) then
        return 0
    end
    local changed = 0
    eachValue(kind, targetIDs, function(tbl, key, value)
        if value ~= mediaName and (not fromName or value == fromName) then
            tbl[key] = mediaName
            changed = changed + 1
        end
    end)
    if not targetIDs and not fromName then
        styles.Data:SetValue(spec.storeKey, mediaName)
    end
    return changed
end

typography.GetGlobal = function(self, kind)
    local spec = KINDS[kind]
    return spec and styles.Data:GetValue(spec.storeKey)
end

local STYLE_KEYS = { style = true, iconStyle = true, windowStyle = true, barStyle = true }

local function applyDefaultStyle(tbl, styleID, seen)
    if seen[tbl] then
        return
    end
    seen[tbl] = true
    for key, value in pairs(tbl) do
        if type(value) == 'table' then
            applyDefaultStyle(value, styleID, seen)
        elseif STYLE_KEYS[key] and value == styles.NONE then
            tbl[key] = styleID
        end
    end
end

-- For newly created objects only: sets their font, bar texture and shape style settings to the stored global choice.
typography.ApplyGlobalTo = function(self, tbl)
    if type(tbl) ~= 'table' then
        return tbl
    end
    local styleID = styles:GetDefaultForNew()
    if styleID then
        applyDefaultStyle(tbl, styleID, {})
    end
    for kind, spec in pairs(KINDS) do
        local global = styles.Data:GetValue(spec.storeKey)
        if type(global) == 'string' and LSM:IsValid(kind, global) then
            walk(tbl, kind, function(target, key)
                target[key] = global
            end, {})
        end
    end
    return tbl
end
