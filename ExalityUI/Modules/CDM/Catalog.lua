---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUICDMSources
local sources = EXUI:GetModule('cdm-sources')

---@class EXUICDMCatalog
local catalog = EXUI:GetModule('cdm-catalog')

local COOLDOWN_CATEGORIES = {
    { category = Enum.CooldownViewerCategory.Essential, label = 'Essential' },
    { category = Enum.CooldownViewerCategory.Utility, label = 'Utility' },
    { category = Enum.CooldownViewerCategory.SpecAgnosticEssential, label = 'General' },
    { category = Enum.CooldownViewerCategory.EquipSlotEssential, label = 'Equipment' },
}

-- Blizzard's Cooldown Manager list for the current spec, read when the picker opens.
-- Equipment entries are tracked by slot, like Blizzard does, so they survive item swaps.
local function buildEntry(info)
    if info.equipSlot then
        local itemID = GetInventoryItemID('player', info.equipSlot)
        return {
            source = { type = 'equipment', slot = info.equipSlot },
            name = itemID and C_Item.GetItemNameByID(itemID) or sources:GetSlotLabel(info.equipSlot),
            icon = GetInventoryItemTexture('player', info.equipSlot),
        }
    end
    if not info.spellID then
        return nil
    end
    local displayID = info.overrideSpellID or info.spellID
    return {
        source = { type = 'spell', spellID = info.spellID },
        name = C_Spell.GetSpellName(displayID) or tostring(info.spellID),
        icon = C_Spell.GetSpellTexture(displayID),
    }
end

local AURA_CATEGORIES = {
    { category = Enum.CooldownViewerCategory.TrackedBuff, label = 'Tracked Buffs' },
    { category = Enum.CooldownViewerCategory.TrackedBar, label = 'Tracked Bars' },
    { category = Enum.CooldownViewerCategory.Essential, label = 'Essential', auraOnly = true },
    { category = Enum.CooldownViewerCategory.Utility, label = 'Utility', auraOnly = true },
}

local function harmfulOnPlayer(spellIDs)
    local wanted = {}
    for _, spellID in ipairs(spellIDs) do
        wanted[spellID] = true
    end
    for _, auraInstanceID in ipairs(C_UnitAuras.GetUnitAuraInstanceIDs('player', 'HARMFUL|PLAYER')) do
        local aura = C_UnitAuras.GetAuraDataByAuraInstanceID('player', auraInstanceID)
        if aura and not issecretvalue(aura.spellId) and wanted[aura.spellId] then
            return true
        end
    end
    return false
end

-- selfAura entries put their aura on the caster; the rest on the spell's target (debuffs unless the spell is
-- helpful). Debuffs on the caster (e.g. Arcane Blast) look the same as buffs there, so they are only recognised
-- while one is up and readable.
local function auraTarget(info, spellIDs)
    if info.selfAura then
        return 'player', harmfulOnPlayer(spellIDs) and 'HARMFUL' or 'HELPFUL'
    end
    if C_Spell.IsSpellHelpful(info.overrideSpellID or info.spellID) then
        return 'player', 'HELPFUL'
    end
    return 'target', 'HARMFUL'
end

-- Same IDs Blizzard matches an aura against: linked spells, override and base spell.
local function buildAuraEntry(info)
    if not info.spellID then
        return nil
    end
    local spellIDs, seen = {}, {}
    local function add(spellID)
        if spellID and not seen[spellID] then
            seen[spellID] = true
            spellIDs[#spellIDs + 1] = spellID
        end
    end
    for _, linkedID in ipairs(info.linkedSpellIDs) do
        add(linkedID)
    end
    add(info.overrideSpellID)
    add(info.spellID)
    local displayID = info.overrideSpellID or info.spellID
    local unit, filter = auraTarget(info, spellIDs)
    return {
        spellIDs = spellIDs,
        unit = unit,
        filter = filter,
        name = C_Spell.GetSpellName(displayID) or tostring(info.spellID),
        icon = C_Spell.GetSpellTexture(displayID),
    }
end

local function collect(categories, build)
    local available, reason = C_CooldownViewer.IsCooldownViewerAvailable()
    if not available then
        return nil, reason
    end
    local sections = {}
    for _, category in ipairs(categories) do
        local entries = {}
        for _, cooldownID in ipairs(C_CooldownViewer.GetCooldownViewerCategorySet(category.category, false)) do
            local info = C_CooldownViewer.GetCooldownViewerCooldownInfo(cooldownID)
            local entry = info and (not category.auraOnly or info.hasAura) and build(info)
            if entry then
                entries[#entries + 1] = entry
            end
        end
        table.sort(entries, function(a, b) return a.name < b.name end)
        if #entries > 0 then
            sections[#sections + 1] = { label = category.label, entries = entries }
        end
    end
    return sections
end

------------------------------------------------------------
-- Viewer lists for groups pre-filled from the Cooldown Manager

local CATEGORY = Enum.CooldownViewerCategory
local ALL_CATEGORIES = {
    CATEGORY.Essential, CATEGORY.Utility, CATEGORY.TrackedBuff, CATEGORY.TrackedBar,
    CATEGORY.EquipSlotEssential, CATEGORY.EquipSlotTracked, CATEGORY.SpecAgnosticEssential, CATEGORY.SpecAgnosticTracked,
}

catalog.VIEWERS = {
    { key = 'essential', category = CATEGORY.Essential, frame = 'EssentialCooldownViewer', label = 'Essential', size = 50 },
    { key = 'utility', category = CATEGORY.Utility, frame = 'UtilityCooldownViewer', label = 'Utility', size = 30 },
    { key = 'buffs', category = CATEGORY.TrackedBuff, frame = 'BuffIconCooldownViewer', label = 'Tracked Buffs', size = 40, aura = true },
    { key = 'bars', category = CATEGORY.TrackedBar, frame = 'BuffBarCooldownViewer', label = 'Tracked Bars', size = 30, aura = true, bar = true },
}

-- The active Cooldown Manager layout when it belongs to this spec (nil on the default layout), false while it
-- is still loading. Only read: writing to its tables would taint Blizzard's viewers.
local function activeLayout()
    local settings = CooldownViewerSettings
    local manager = settings and settings:GetLayoutManager()
    if not manager or not manager:IsLoaded() then
        return false
    end
    local layout = manager:GetActiveLayout(Enum.CDMLayoutMode.AccessOnly)
    if layout and CooldownManagerLayout_GetClassAndSpecTag(layout) == CooldownViewerUtil.GetCurrentClassAndSpecTag() then
        return layout
    end
    return nil
end

-- Blizzard's own rebuild of what each viewer shows: defaults by category (minus hidden by default), then with
-- current the layout's moves and order on top. Returns lists[viewer.key] = { info, ... } in display order.
function catalog:GetViewerLists(current)
    local available, reason = C_CooldownViewer.IsCooldownViewerAvailable()
    if not available then
        return nil, reason
    end
    local infos, order = {}, {}
    for _, category in ipairs(ALL_CATEGORIES) do
        for _, cooldownID in ipairs(C_CooldownViewer.GetCooldownViewerCategorySet(category, true)) do
            local info = not infos[cooldownID] and C_CooldownViewer.GetCooldownViewerCooldownInfo(cooldownID)
            if info then
                local hidden = bit.band(info.flags, Enum.CooldownSetSpellFlags.HideByDefault) ~= 0
                info.category = not hidden and info.category or nil
                infos[cooldownID] = info
                order[#order + 1] = cooldownID
            end
        end
    end
    local layout
    if current then
        layout = activeLayout()
        if layout == false then
            return nil, 'Cooldown Manager is still loading, try again in a moment.'
        end
    end
    if layout then
        for cooldownID, block in pairs(CooldownManagerLayout_GetCooldownInfo(layout) or {}) do
            if infos[cooldownID] and block.category then
                infos[cooldownID].category = tonumber(block.category)
            end
        end
        local saved = CooldownManagerLayout_GetOrderedCooldownIDs(layout)
        if saved then
            local merged, seen = {}, {}
            for _, cooldownID in ipairs(saved) do
                if infos[cooldownID] and not seen[cooldownID] then
                    seen[cooldownID] = true
                    merged[#merged + 1] = cooldownID
                end
            end
            for _, cooldownID in ipairs(order) do
                if not seen[cooldownID] then
                    merged[#merged + 1] = cooldownID
                end
            end
            order = merged
        end
    end
    local lists = {}
    for _, viewer in ipairs(self.VIEWERS) do
        local list = {}
        for _, cooldownID in ipairs(order) do
            local info = infos[cooldownID]
            if info.category == viewer.category and info.isKnown then
                list[#list + 1] = info
            end
        end
        lists[viewer.key] = list
    end
    return lists
end

catalog.BuildCooldownEntry = buildEntry
catalog.BuildAuraEntry = buildAuraEntry

function catalog:GetCooldownSections()
    return collect(COOLDOWN_CATEGORIES, buildEntry)
end

function catalog:GetAuraSections()
    return collect(AURA_CATEGORIES, buildAuraEntry)
end

local function listMenu()
    return EXUI.EXFrames:GetFrame('list-menu-frame')
end

local function entryKey(entry)
    if entry.source then
        return entry.source.type .. ':' .. tostring(entry.source.spellID or entry.source.slot)
    end
    return table.concat(entry.spellIDs, ',')
end

-- One list across all categories, sorted by name.
local function flatten(sections)
    local entries, seen = {}, {}
    for _, section in ipairs(sections) do
        for _, entry in ipairs(section.entries) do
            local key = entryKey(entry)
            if not seen[key] then
                seen[key] = true
                entries[#entries + 1] = entry
            end
        end
    end
    table.sort(entries, function(a, b) return a.name < b.name end)
    return entries
end

-- onSelect receives the chosen entry (name, icon and source or spellIDs).
-- replace shows the picker in place of a list already open on the same anchor.
function catalog:ShowPicker(anchor, onSelect, auraPicker, replace)
    local sections, reason
    if auraPicker then
        sections, reason = self:GetAuraSections()
    else
        sections, reason = self:GetCooldownSections()
    end
    if not sections or #sections == 0 then
        local entries = {
            { text = reason and reason ~= '' and reason or 'No Cooldown Manager entries for this spec', isHeader = true },
        }
        if replace then
            listMenu():ShowAt(anchor, entries, 'drawer')
        else
            listMenu():ToggleAt(anchor, entries, 'drawer')
        end
        return
    end
    local items = {}
    for _, entry in ipairs(flatten(sections)) do
        items[#items + 1] = {
            text = entry.name,
            icon = entry.icon,
            onClick = function()
                onSelect(entry)
            end,
        }
    end
    if replace then
        listMenu():ShowSearchAt(anchor, items)
    else
        listMenu():ToggleSearchAt(anchor, items)
    end
end

-- Comma separated spell IDs or names; unresolved parts are skipped.
function catalog:ResolveSpellList(text)
    local spellIDs = {}
    for part in string.gmatch(text or '', '[^,;]+') do
        local spellID = self:ResolveSpellInput(part)
        if spellID and not tContains(spellIDs, spellID) then
            spellIDs[#spellIDs + 1] = spellID
        end
    end
    return spellIDs
end

-- Spell ID, or a spell name the client can resolve (spellbook / known spells).
function catalog:ResolveSpellInput(text)
    text = strtrim(text or '')
    local spellID = tonumber(text:match('^%d+$'))
    if spellID then
        return spellID
    end
    local info = text ~= '' and C_Spell.GetSpellInfo(text)
    return info and info.spellID
end
