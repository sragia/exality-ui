---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIOptionsController
local optionsController = EXUI:GetModule('options-controller')

---@class EXUIOptionsEditor
local editor = EXUI:GetModule('editor')

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

---@class EXUICDMData
local data = EXUI:GetModule('cdm-data')

---@class EXUICDMMigration
local migration = EXUI:GetModule('cdm-migration')

---@class EXUICDMSources
local sources = EXUI:GetModule('cdm-sources')

---@class EXUICDMElement
local element = EXUI:GetModule('cdm-element')

---@class EXUICDMLayout
local layout = EXUI:GetModule('cdm-layout')

---@class EXUICDMAuras
local auras = EXUI:GetModule('cdm-auras')

---@class EXUICDMPreview
local preview = EXUI:GetModule('cdm-preview')

---@class EXUICDMBridge
local bridge = EXUI:GetModule('cdm-bridge')

---@class EXUICDMConditions
local conditions = EXUI:GetModule('cdm-conditions')

---@class EXUIAuraDisplaysLoadConditions
local loadConditions = EXUI:GetModule('aura-displays-load-conditions')

---@class EXUICDMResourceDisplay
local resourceDisplay = EXUI:GetModule('cdm-resource-display')

---@class EXUICDMModule
local cdm = EXUI:GetModule('cdm')

cdm.frames = {}
cdm.freeItems = {}
cdm.freeGroups = {}
cdm.freeSlots = {}
cdm.displayOwners = {}

-- Only registered while a node could load here; PLAYER_ENTERING_WORLD always is, for the first Rebuild.
local MODULE_EVENTS = {
    'PLAYER_REGEN_DISABLED',
    'PLAYER_REGEN_ENABLED',
    'ZONE_CHANGED_NEW_AREA',
    'CHALLENGE_MODE_START',
    'CHALLENGE_MODE_COMPLETED',
    'GROUP_ROSTER_UPDATE',
    'PLAYER_ROLES_ASSIGNED',
    'PLAYER_SPECIALIZATION_CHANGED',
    'PLAYER_TARGET_CHANGED',
    'PLAYER_FOCUS_CHANGED',
    'UNIT_PET',
}

if EXUI.IsForever() then
    MODULE_EVENTS[#MODULE_EVENTS + 1] = 'ACTIVE_TALENT_GROUP_CHANGED'
end

local UNIT_EVENTS = {
    PLAYER_TARGET_CHANGED = 'target',
    PLAYER_FOCUS_CHANGED = 'focus',
    UNIT_PET = 'pet',
}

function cdm:Init()
    data:GetDB()
    migration:Run()
    optionsController:RegisterModule(self)

    styles:RegisterCallback(function()
        if self.enabled then
            self:Rebuild()
        end
    end)
    styles:RegisterTarget('cdm', {
        label = 'Cooldown Manager',
        order = 30,
        get = function()
            local shared
            for _, node in pairs(data:GetNodes()) do
                for _, style in ipairs({ node.iconAppearance.style, node.barAppearance.style }) do
                    if shared and shared ~= style then
                        return nil
                    end
                    shared = style
                end
            end
            return shared
        end,
        set = function(styleID)
            for _, node in pairs(data:GetNodes()) do
                node.iconAppearance.style = styleID
                node.barAppearance.style = styleID
            end
            self:Refresh()
        end,
    })

    self:Enable()
end

function cdm:GetName()
    return 'Cooldown Manager'
end

function cdm:GetOrder()
    return 50
end

function cdm:GetProfileExportSpec()
    return { id = 'cdm', keys = { 'cdm' } }
end

local function onModuleEvent(event, ...)
    cdm:OnModuleEvent(event, ...)
end

function cdm:Enable()
    if not self.enabled then
        self.enabled = true
        EXUI:RegisterEventHandler('PLAYER_ENTERING_WORLD', 'cdm', onModuleEvent)
    end
    if IsLoggedIn() then
        self:Rebuild()
    end
end

function cdm:SetEventsActive(active)
    if (self.eventsActive or false) == active then
        return
    end
    self.eventsActive = active
    if active then
        EXUI:RegisterEventHandler(MODULE_EVENTS, 'cdm', onModuleEvent)
    else
        EXUI:UnregisterEventHandler(MODULE_EVENTS, 'cdm')
    end
end

-- Load conditions, combat and unit changes only matter while some node is enabled and owned by this character.
function cdm:HasLoadableNodes()
    for id in pairs(data:GetNodes()) do
        if data:IsEnabled(id) and data:IsOwnedHere(id) then
            return true
        end
    end
    return false
end

function cdm:OnModuleEvent(event, eventUnit)
    if event == 'PLAYER_REGEN_DISABLED' or event == 'PLAYER_REGEN_ENABLED' then
        self.inCombat = event == 'PLAYER_REGEN_DISABLED'
        self:RefreshItems()
        return
    end
    if event == 'PLAYER_TARGET_CHANGED' then
        self:RefreshRanges()
    end
    local changedUnit = UNIT_EVENTS[event]
    if event == 'UNIT_PET' and eventUnit ~= 'player' then
        return
    end
    if changedUnit then
        auras:OnUnitChanged(self.frames, changedUnit)
        return
    end
    if event == 'PLAYER_ENTERING_WORLD' or self:LoadStateChanged() then
        self:Rebuild()
    end
end

-- Options fire on every slider step; aura slots cannot be reused, so rebuilds wait for the edit to settle.
function cdm:Refresh()
    if not self.enabled then
        return
    end
    self.childIndex = nil
    if self.refreshPending then
        return
    end
    self.refreshPending = true
    C_Timer.After(0.2, function()
        self.refreshPending = false
        self:Rebuild()
    end)
end

------------------------------------------------------------
-- Frames

local function acquire(list, create)
    local frame = table.remove(list)
    return frame or create()
end

function cdm:CreateItemFrame()
    local frame = element:Create(UIParent)
    frame.Cooldown:HookScript('OnCooldownDone', function()
        if frame.nodeID and not frame.previewing then
            cdm:RefreshItem(frame)
        end
    end)
    return frame
end

function cdm:CreateGroupFrame()
    local frame = CreateFrame('Frame', nil, UIParent)
    EXUI:RegisterSnapFrame(frame)
    frame:SetSize(1, 1)
    return frame
end

function cdm:CreateSlotFrame()
    local frame = CreateFrame('Frame', nil, UIParent)
    frame:SetSize(1, 1)
    return frame
end

local function frameKind(node)
    if node.kind == 'group' then
        return 'group'
    end
    return resourceDisplay:IsLinked(node) and 'slot' or 'item'
end

function cdm:ReleaseFrame(id)
    local frame = self.frames[id]
    if not frame then
        return
    end
    self.frames[id] = nil
    if editor:IsFrameRegistered(frame) then
        editor:UnregisterFrameForEditor(frame)
    end
    self:StopFade(frame)
    frame.nodeID = nil
    frame.present = nil
    frame.lastVisible = nil
    frame.fadeAlpha = nil
    if frame.isGroup then
        auras:Clear(frame)
        frame:Hide()
        frame:ClearAllPoints()
        frame:SetParent(UIParent)
        table.insert(self.freeGroups, frame)
    elseif frame.isSlot then
        resourceDisplay:Detach(frame)
        resourceDisplay:UpdatePlaceholder(frame, nil, false)
        frame:Hide()
        frame:ClearAllPoints()
        frame:SetParent(UIParent)
        table.insert(self.freeSlots, frame)
    else
        element:Reset(frame)
        frame:SetParent(UIParent)
        table.insert(self.freeItems, frame)
    end
end

function cdm:GetFrame(id)
    return self.frames[id]
end

------------------------------------------------------------
-- Loading

function cdm:PassesLoad(node)
    local load = node.load
    return not load.hasLoadConditions or loadConditions:MatchesStatic(load)
end

local function inAuraRow(id, ignorePreviewed)
    local seen = {}
    local parentID = data:GetParentID(data:GetNode(id))
    while parentID and not seen[parentID] do
        seen[parentID] = true
        local parent = data:GetNode(parentID)
        if layout:IsAuraRow(parent) and not (ignorePreviewed and preview:IsShownForPreview(parentID)) then
            return true
        end
        parentID = data:GetParentID(parent)
    end
    return false
end

-- Everything inside an Aura Row lives in its Blizzard container; frames exist only while the row is previewed.
function cdm:IsFlowChild(id)
    return inAuraRow(id, true)
end

function cdm:IsInAuraRow(id)
    return inAuraRow(id, false)
end

-- Aura Row items always watch the row's Aura Unit; their own unit is kept for when they move out.
function cdm:IsFlowEligible(node)
    return node.kind == 'item' and node.source.type == 'aura' and #node.source.spellIDs > 0
end

-- Returns the Aura Row an item sits in directly, and why the item does not fit it: 'source' (won't show)
-- or 'unit' (set up for another unit than the row watches).
function cdm:GetAuraRowIssue(id)
    local node = data:GetNode(id)
    if not node or node.kind ~= 'item' then
        return
    end
    local row = data:GetNode(data:GetParentID(node))
    if not layout:IsAuraRow(row) then
        return
    end
    if node.source.type ~= 'aura' then
        return row, 'source'
    end
    if node.source.unit ~= row.layout.flowUnit then
        return row, 'unit'
    end
    return row
end

function cdm:ShouldLoad(id)
    if not data:IsEnabled(id) or not data:ScopeLoadsHere(id) or self:IsFlowChild(id) then
        return false
    end
    local seen = {}
    local node = data:GetNode(id)
    while node and not seen[node] do
        seen[node] = true
        if not self:PassesLoad(node) then
            return false
        end
        node = data:GetParent(node)
    end
    return true
end

function cdm:IsPositionedByParent(node)
    local parent = data:GetParent(node)
    return parent ~= nil and not layout:IsFree(parent)
end

local function depthOf(id)
    local depth = 0
    local node = data:GetNode(id)
    local seen = {}
    while node and not seen[node] do
        seen[node] = true
        node = data:GetParent(node)
        depth = depth + 1
    end
    return depth
end

function cdm:GetWanted()
    local wanted = {}
    for id in pairs(data:GetNodes()) do
        if self:ShouldLoad(id) then
            wanted[id] = true
        end
    end
    return wanted
end

-- Aura Row children have no frames, so their load state is tracked separately.
function cdm:GetFlowLoadKey()
    local loaded = {}
    for id, node in pairs(data:GetNodes()) do
        if node.kind == 'item' and self:IsFlowChild(id) and self:PassesLoad(node) then
            loaded[#loaded + 1] = id
        end
    end
    table.sort(loaded)
    return table.concat(loaded, ',')
end

local function staticLoadStateKey()
    return loadConditions:GetStaticStateKey() .. '|' .. tostring(data:GetActiveSpecID())
end

-- Load conditions read only spec, role and instance type (name and class never change), so the full scan
-- runs only when one of those differs from the last check.
function cdm:LoadStateChanged()
    local staticKey = staticLoadStateKey()
    if staticKey == self.staticLoadKey then
        return false
    end
    self.staticLoadKey = staticKey
    if self:GetFlowLoadKey() ~= self.flowLoadKey then
        return true
    end
    local wanted = self:GetWanted()
    for id in pairs(wanted) do
        if not self.frames[id] then
            return true
        end
    end
    for id in pairs(self.frames) do
        if not wanted[id] then
            return true
        end
    end
    return false
end

local function byDepth(ids, deepestFirst)
    local depths = {}
    for _, id in ipairs(ids) do
        depths[id] = depthOf(id)
    end
    table.sort(ids, function(a, b)
        if deepestFirst then
            return depths[a] > depths[b]
        end
        return depths[a] < depths[b]
    end)
    return ids
end

function cdm:Rebuild()
    if not self.enabled then
        return
    end
    self.inCombat = UnitAffectingCombat('player')
    self:SetEventsActive(self:HasLoadableNodes())
    self.childIndex = data:GetChildIndex()

    self.staticLoadKey = staticLoadStateKey()
    local wanted = self:GetWanted()
    self.flowLoadKey = self:GetFlowLoadKey()
    local requirements = self:CollectBridgeRequirements(wanted)
    bridge:SetEnabled(#requirements > 0, function()
        cdm:OnBridgeChanged()
    end)
    if #requirements > 0 then
        bridge:EnsureTracked(requirements)
    end
    self.displayOwners = resourceDisplay:ClaimOwners(wanted)
    for id in pairs(self.frames) do
        local frame = self.frames[id]
        local node = data:GetNode(id)
        if not wanted[id] or not node or frame.kind ~= frameKind(node) then
            self:ReleaseFrame(id)
        end
    end

    for id in pairs(wanted) do
        if not self.frames[id] then
            local kind = frameKind(data:GetNode(id))
            local frame
            if kind == 'group' then
                frame = acquire(self.freeGroups, function() return self:CreateGroupFrame() end)
            elseif kind == 'slot' then
                frame = acquire(self.freeSlots, function() return self:CreateSlotFrame() end)
            else
                frame = acquire(self.freeItems, function() return self:CreateItemFrame() end)
            end
            frame.kind = kind
            frame.isGroup = kind == 'group'
            frame.isSlot = kind == 'slot'
            frame.nodeID = id
            self.frames[id] = frame
        end
    end

    local ids, groups = {}, {}
    for id, frame in pairs(self.frames) do
        ids[#ids + 1] = id
        if frame.isGroup then
            groups[#groups + 1] = id
        end
    end
    self.layoutOrder = byDepth(groups, true)
    self.rebuilding = true
    for _, id in ipairs(byDepth(ids)) do
        local frame = self.frames[id]
        local node = data:GetNode(id)
        local parentFrame = self.frames[data:GetParentID(node)]
        frame:SetParent(parentFrame or UIParent)
        if frame.isGroup then
            self:ApplyGroup(frame, node)
        elseif frame.isSlot then
            self:ApplySlot(frame, node)
        else
            self:ApplyItem(frame, node)
        end
    end
    self.rebuilding = false

    self:RefreshVisibility()
    EXUI:GetModule('cdm-designer'):RefreshShown()
end

-- Group frames only change in Rebuild, which also rebuilds the child index and this order.
function cdm:LayoutAll()
    for _, id in ipairs(self.layoutOrder or {}) do
        self:LayoutGroup(id, true)
    end
end

local NO_CHILDREN = {}

function cdm:GetChildren(id)
    if not self.childIndex then
        return data:GetChildren(id)
    end
    return self.childIndex[id] or NO_CHILDREN
end

function cdm:ApplyPosition(frame, node)
    local strata, level = node.frameStrata, node.frameLevel
    local parent = data:GetParent(node)
    if self:IsPositionedByParent(node) then
        local parentFrame = self.frames[data:GetParentID(node)]
        frame:SetFrameStrata(parentFrame:GetFrameStrata())
        frame:SetFrameLevel(parentFrame:GetFrameLevel() + 1)
        self:SetEditable(frame, node, false)
        return
    end
    frame:SetFrameStrata(strata)
    frame:SetFrameLevel(level)
    if node.kind == 'group' and layout:IsFree(node) then
        frame:ClearAllPoints()
        frame:SetPoint('CENTER', parent and self.frames[data:GetParentID(node)] or UIParent, 'CENTER')
        self:SetEditable(frame, node, false)
        return
    end
    local pos = node.position
    frame:ClearAllPoints()
    frame:SetPoint(pos.anchorPoint, UIParent, pos.relativePoint, pos.XOff, pos.YOff)
    EXUI:SnapFrameToPixels(frame)
    self:SetEditable(frame, node, true)
end

function cdm:SetEditable(frame, node, editable)
    local registered = editor:IsFrameRegistered(frame)
    local label = 'CDM: ' .. (node.name or '')
    if not editable then
        if registered then
            editor:UnregisterFrameForEditor(frame)
        end
        return
    end
    if registered then
        editor:UpdateFrameLabel(frame, label)
        return
    end
    editor:RegisterFrameForEditor(frame, label, function(refFrame)
        local id = refFrame.nodeID
        if not id then
            return
        end
        local point, _, relativePoint, x, y = refFrame:GetPoint(1)
        data:SetValue(id, 'position', { anchorPoint = point, relativePoint = relativePoint, XOff = x, YOff = y })
    end, function()
        cdm:SetPreviewAll(true)
    end, function()
        cdm:SetPreviewAll(false)
    end)
end

function cdm:SetPreviewAll(enabled)
    if self.previewAll == enabled then
        return
    end
    self.previewAll = enabled
    -- Rules skip fading and the bridge while previewing, so items re-resolve.
    self:RefreshItems()
end

function cdm:ApplyGroup(frame, node)
    self:ApplyPosition(frame, node)
    frame.flow = layout:IsAuraRow(node) and self:BuildAuraRow(frame, node) or nil
    frame.previewing = preview:IsShownForPreview(frame.nodeID)
    frame:Show()
end

-- Aura Rows switch between Blizzard's flow and normal frames, so preview changes rebuild.
function cdm:ApplyPreview()
    self:Rebuild()
end

function cdm:RestartPreviews()
    for _, frame in pairs(self.frames) do
        if frame.previewing and frame.kind == 'item' then
            element:RestartPreview(frame)
        end
    end
end

function cdm:ApplyItem(frame, node)
    self:ApplyPosition(frame, node)
    local look
    if node.display == 'bar' then
        look = data:ResolveBar(node, true)
        element:ApplyBar(frame, look)
    else
        look = data:ResolveIcon(node, true)
        element:ApplyIcon(frame, look)
    end
    local texts = data:ResolveTexts(node)
    local plan = conditions:Compile(node)
    element:ApplyTexts(frame, texts, node.source.type == 'aura' and node.visibility.auraState or nil, plan)
    element:SetSource(frame, node.source)
    element:ApplyRules(frame, plan, look)
    sources:WatchSpell(frame.state, node.source)
    element:ApplyAuras(frame, node, look, texts)
    element:SetPreview(frame, preview:IsPreviewed(frame.nodeID))
    frame.usesBridge = self:ItemUsesBridge(node)

    frame:UnregisterAllEvents()
    for _, event in ipairs(sources.EVENTS[node.source.type] or {}) do
        frame:RegisterEvent(event)
    end
    frame:SetScript('OnEvent', function(selfFrame, event, ...)
        cdm:OnItemEvent(selfFrame, event, ...)
    end)
    self:RefreshItem(frame, true)
end

-- The slot takes the display's size; the display shows and hides itself, and the slot follows for Close Gaps.
function cdm:ApplySlot(frame, node)
    self:ApplyPosition(frame, node)
    frame.previewing = preview:IsPreviewed(frame.nodeID)
    local displayID = node.source.displayID
    local owned = displayID ~= nil and self.displayOwners[displayID] == frame.nodeID
    if frame.displayID and (not owned or frame.displayID ~= displayID) then
        resourceDisplay:Detach(frame)
    end
    if owned then
        resourceDisplay:Attach(frame, displayID)
    end
    self:SyncSlot(frame, true)
end

function cdm:SyncSlot(frame, skipLayout)
    local id = frame.nodeID
    local node = data:GetNode(id)
    if not node or self.frames[id] ~= frame then
        return
    end
    local width, height = resourceDisplay:GetSize(node.source.displayID)
    local oldWidth, oldHeight = frame:GetSize()
    local resized = math.abs(oldWidth - width) > 0.01 or math.abs(oldHeight - height) > 0.01
    if resized then
        frame:SetSize(width, height)
    end
    local present = frame.present
    self:UpdateFrameVisibility(frame, true)
    if not skipLayout and not self.rebuilding and (resized or present ~= frame.present) then
        local parentID = data:GetParentID(node)
        if parentID then
            self:LayoutGroup(parentID)
        end
    end
end

function cdm:OnItemEvent(frame, event, ...)
    if event == 'SPELL_RANGE_CHECK_UPDATE' then
        local spellID, isInRange, checksRange = ...
        if not sources:MatchesSpell(frame.source, spellID) then
            return
        end
        frame.state.inRange = not checksRange or isInRange
    elseif event == 'SPELL_ACTIVATION_OVERLAY_GLOW_SHOW' or event == 'SPELL_ACTIVATION_OVERLAY_GLOW_HIDE' then
        local spellID = ...
        if not sources:MatchesSpell(frame.source, spellID) then
            return
        end
        frame.state.procActive = event == 'SPELL_ACTIVATION_OVERLAY_GLOW_SHOW'
    elseif event == 'SPELLS_CHANGED' or event == 'PLAYER_EQUIPMENT_CHANGED' then
        element:InvalidateTexture(frame)
    elseif event == 'ITEM_DATA_LOAD_RESULT' then
        local itemID = ...
        if itemID ~= sources:GetSourceID(frame.source) then
            return
        end
        element:InvalidateTexture(frame)
    end
    self:RefreshItem(frame, nil, event == 'SPELL_UPDATE_COOLDOWN')
end

function cdm:RefreshRanges()
    local presenceChanged = false
    for _, frame in pairs(self.frames) do
        if not frame.isGroup and frame.source and frame.source.type == 'spell'
            and sources:WatchRange(frame.state, frame.source) then
            presenceChanged = self:RefreshItemDeferred(frame) or presenceChanged
        end
    end
    if presenceChanged then
        self:LayoutAll()
    end
end

function cdm:RefreshItem(frame, skipLayout, trustGCD)
    element:Refresh(frame, trustGCD)
    self:UpdateFrameVisibility(frame, skipLayout)
end

-- Refreshes without laying out the parent; returns whether the item appeared or went, for one LayoutAll after.
function cdm:RefreshItemDeferred(frame)
    local present = frame.present
    self:RefreshItem(frame, true)
    return frame.present ~= present
end

------------------------------------------------------------
-- Blizzard Cooldown Manager bridge (aura / effect state that is secret elsewhere)

local NO_SPELLS = {}
local sourceSpells = {}

-- Reused list, only valid until the next call.
local function spellIDsOf(source)
    local spellID = tonumber(source.spellID)
    if not spellID then
        return NO_SPELLS
    end
    sourceSpells[1] = spellID
    sourceSpells[2] = C_Spell.GetOverrideSpell(spellID)
    return sourceSpells
end

-- Whether a loaded item reads Blizzard's Cooldown Manager (visibility, rules, take over or gated slots).
function cdm:ItemUsesBridge(node)
    if resourceDisplay:IsLinked(node) then
        return false
    end
    if node.source.type == 'aura' and (node.visibility.auraState == 'active' or auras:IsGated(node.source)) then
        return true
    end
    if node.visibility.cooldownState == 'effect' and node.source.type == 'spell' then
        return true
    end
    if conditions:UsesBridge(node) then
        return true
    end
    for _, linked in ipairs(node.source.type ~= 'aura' and node.linkedAuras or {}) do
        if linked.takeover and linked.unit == 'player' and #linked.spellIDs > 0 then
            return true
        end
        if auras:IsGated(linked) then
            return true
        end
    end
    return false
end

-- Collects every spell/aura list that loaded items need Blizzard's Cooldown Manager to track.
function cdm:CollectBridgeRequirements(wanted)
    local reqs = {}
    local function add(spellIDs, kind)
        if spellIDs and #spellIDs > 0 then
            reqs[#reqs + 1] = { spellIDs = spellIDs, kind = kind }
        end
    end
    local function addCooldown(source)
        local spellID = tonumber(source.spellID)
        if spellID then
            add({ spellID, C_Spell.GetOverrideSpell(spellID) }, 'cooldown')
        end
    end
    for id in pairs(wanted) do
        local node = data:GetNode(id)
        if node.kind == 'group' and node.layout.mode == 'auraRow' then
            for _, child in ipairs(self:GetChildren(id)) do
                local childNode = child.node
                local source = childNode.source
                local watch = { unit = node.layout.flowUnit, filter = source.filter, spellIDs = source.spellIDs }
                if self:IsFlowEligible(childNode) and data:IsEnabled(child.id) and self:PassesLoad(childNode)
                    and auras:IsGated(watch) then
                    add(source.spellIDs, 'buff')
                end
            end
        elseif node.kind == 'item' and not inAuraRow(id, false) and not resourceDisplay:IsLinked(node) then
            if node.source.type == 'aura' and (node.visibility.auraState == 'active' or auras:IsGated(node.source)) then
                add(node.source.spellIDs, 'buff')
            end
            if node.visibility.cooldownState == 'effect' and node.source.type == 'spell' then
                addCooldown(node.source)
            end
            if node.source.type ~= 'aura' then
                for _, linked in ipairs(node.linkedAuras or {}) do
                    if (linked.takeover and linked.unit == 'player' and #linked.spellIDs > 0) or auras:IsGated(linked) then
                        add(linked.spellIDs, 'buff')
                    end
                end
            end
            for _, rule in ipairs(node.conditions or {}) do
                if rule.enable and conditions:RuleValid(node, rule) then
                    local live = conditions:Live(rule)
                    local usesBridge = false
                    for _, effect in ipairs(rule.effects) do
                        if conditions:Support(node, rule, effect.type) == 'bridge' then
                            usesBridge = true
                            break
                        end
                    end
                    if usesBridge and live and live.key == 'aura' then
                        local watch = conditions:GetAuraWatch(node, live.aura)
                        if watch then
                            add(watch.spellIDs, 'buff')
                        end
                    end
                    if #rule.effects > 0 then
                        local bridgeChecks = conditions:BridgeChecks(rule)
                        for _, check in ipairs(bridgeChecks.buff or {}) do
                            local watch = conditions:GetAuraWatch(node, check.aura)
                            if watch then
                                add(watch.spellIDs, 'buff')
                            end
                        end
                        if bridgeChecks.cooldown then
                            addCooldown(node.source)
                        end
                    end
                end
            end
        end
    end
    return reqs
end

-- Only switched on while a loaded item relies on it.
function cdm:NeedsBridge(wanted)
    return #self:CollectBridgeRequirements(wanted) > 0
end

-- Only items reading the bridge can change, and groups re-lay out only when one of them appeared or went.
function cdm:OnBridgeChanged()
    local presenceChanged = false
    for _, frame in pairs(self.frames) do
        auras:UpdateGates(frame)
        if frame.usesBridge and frame.source then
            presenceChanged = self:RefreshItemDeferred(frame) or presenceChanged
        end
    end
    if presenceChanged then
        self:LayoutAll()
    end
end

-- Rules read combat and bridge state, so items re-resolve before visibility.
function cdm:RefreshItems()
    for _, frame in pairs(self.frames) do
        if not frame.isGroup and frame.source then
            element:Refresh(frame)
        end
    end
    self:RefreshVisibility()
end

------------------------------------------------------------
-- Visibility

function cdm:EvaluateVisibility(node, state)
    if self.previewAll then
        return true
    end
    local visibility = node.visibility
    if visibility.combat == 'in' and not self.inCombat then
        return false
    end
    if visibility.combat == 'out' and self.inCombat then
        return false
    end
    if node.kind == 'item' then
        if node.source.type == 'aura' and visibility.auraState == 'active'
            and bridge:IsActive(node.source.spellIDs) == false then
            return false
        end
        if visibility.cooldownState == 'effect' and node.source.type == 'spell'
            and bridge:IsActive(spellIDsOf(node.source)) == false then
            return false
        end
    end
    if node.kind == 'item' and state and node.source.type ~= 'aura' then
        if visibility.cooldownState == 'cooldown' and not state.onCooldown then
            return false
        end
        if visibility.cooldownState == 'ready' and state.onCooldown then
            return false
        end
        if visibility.cooldownState == 'usable' and not state.usable then
            return false
        end
    end
    return true
end

------------------------------------------------------------
-- Fading between visibility states. One driver runs only while a fade is in progress.

local fading = {}
local fader = CreateFrame('Frame')
fader:Hide()

local function setFrameAlpha(frame, alpha)
    frame.fadeAlpha = alpha
    frame:SetAlpha(alpha)
end

fader:SetScript('OnUpdate', function(self, elapsed)
    for frame, fade in pairs(fading) do
        fade.progress = math.min(fade.progress + elapsed / fade.duration, 1)
        setFrameAlpha(frame, fade.from + (fade.to - fade.from) * fade.progress)
        if fade.progress >= 1 then
            fading[frame] = nil
            if fade.hide then
                frame:Hide()
                cdm:SetPresent(frame, false)
            end
        end
    end
    if not next(fading) then
        self:Hide()
    end
end)

function cdm:StopFade(frame)
    fading[frame] = nil
end

function cdm:SetPresent(frame, present, skipLayout)
    if frame.present == present then
        return
    end
    frame.present = present
    local node = data:GetNode(frame.nodeID)
    local parentID = node and data:GetParentID(node)
    local parent = parentID and data:GetNode(parentID)
    if not skipLayout and parent and parent.layout.collapse then
        self:LayoutGroup(parentID)
    end
end

function cdm:UpdateFrameVisibility(frame, skipLayout)
    local id = frame.nodeID
    local node = data:GetNode(id)
    if not node then
        return
    end
    if frame.isSlot then
        local displayShown = resourceDisplay:IsShown(frame.displayID)
        local present = frame.previewing or self.previewAll or displayShown
        frame:SetShown(present)
        resourceDisplay:UpdatePlaceholder(frame, node, present and frame.displayID ~= nil and not displayShown)
        self:SetPresent(frame, present, skipLayout)
        return
    end
    local visible = frame.previewing or self:EvaluateVisibility(node, not frame.isGroup and frame.state or nil)
    local hiddenAlpha = node.visibility.hiddenAlpha
    local present = visible or hiddenAlpha > 0
    -- Alpha rules on the time left drive the frame only while visibility passes and nothing is previewed.
    local curveDriven = visible and frame.alphaCurve and not frame.previewing and not self.previewAll or false
    if not frame.isGroup then
        element:SetAlphaLive(frame, curveDriven)
    end
    local changed = frame.lastVisible ~= nil and frame.lastVisible ~= visible
    frame.lastVisible = visible
    if curveDriven then
        self:StopFade(frame)
        frame.fadeAlpha = nil
    else
        local target = visible and (frame.ruleAlpha or 1) or hiddenAlpha
        local fade = data:ResolveFade(node)
        local duration = visible and fade.fadeIn or fade.fadeOut
        local shown = frame:IsShown()
        -- After a time-left alpha curve the current alpha is unknown (secret), so there is nothing to fade from.
        local known = not shown or frame.fadeAlpha ~= nil
        if changed and known and fade.enable and duration > 0 and not frame.previewing
            and not self.previewAll then
            local from = shown and frame.fadeAlpha or 0
            -- A full change takes the set time; a fade reversed partway takes its share of it.
            local full = math.abs((frame.ruleAlpha or 1) - hiddenAlpha)
            local scaled = full > 0 and duration * math.abs(target - from) / full or 0
            fading[frame] = { from = from, to = target, duration = math.max(math.min(scaled, duration), 0.01), progress = 0 }
            setFrameAlpha(frame, from)
            fader:Show()
        elseif fading[frame] then
            fading[frame].to = target
        else
            setFrameAlpha(frame, target)
        end
    end
    -- A fading-out frame stays shown and laid out until the fade ends.
    local fade = fading[frame]
    if present or not fade then
        if fade then
            fade.hide = false
        end
        frame:SetShown(present)
        self:SetPresent(frame, present, skipLayout)
    else
        fade.hide = true
    end
end

function cdm:RefreshVisibility()
    for _, frame in pairs(self.frames) do
        self:UpdateFrameVisibility(frame, true)
    end
    self:LayoutAll()
end

------------------------------------------------------------
-- Layout

-- Same wrap rule as Blizzard's flow layout: a line breaks when the next element would pass lineSize.
local function measureFlow(entries, horizontal, lineSize, gapMain, gapCross)
    local longest, crossTotal, lines = 0, 0, 0
    local lineMain, lineCross = 0, 0
    for index, entry in ipairs(entries) do
        local main = horizontal and entry.content.width or entry.content.height
        local cross = horizontal and entry.content.height or entry.content.width
        if index > 1 and lineMain + gapMain + main > lineSize then
            longest = math.max(longest, lineMain)
            crossTotal = crossTotal + lineCross
            lines = lines + 1
            lineMain, lineCross = 0, 0
        end
        lineMain = lineMain + (lineMain > 0 and gapMain or 0) + main
        lineCross = math.max(lineCross, cross)
    end
    longest = math.max(longest, lineMain)
    crossTotal = crossTotal + lineCross + gapCross * lines
    return longest, crossTotal
end

-- Built on Rebuild and cached: the row keeps the size it has with every aura up (so parent layouts stay put),
-- and Blizzard collapses and aligns the auras that are actually up inside it.
function cdm:BuildAuraRow(frame, node)
    local settings = node.layout
    local horizontal = settings.direction == 'horizontal'
    local gapMain = math.max(0, horizontal and settings.spacingX or settings.spacingY)
    local gapCross = math.max(0, horizontal and settings.spacingY or settings.spacingX)
    local entries = {}
    local maxMain = 1
    for _, child in ipairs(self:GetChildren(frame.nodeID)) do
        local childNode = child.node
        if self:IsFlowEligible(childNode) and data:IsEnabled(child.id) and self:PassesLoad(childNode) then
            local content = element:BuildFlowContent(childNode, frame)
            maxMain = math.max(maxMain, horizontal and content.width or content.height)
            entries[#entries + 1] = {
                key = child.id,
                filter = childNode.source.filter,
                onlyMine = childNode.source.onlyMine,
                spellIDs = childNode.source.spellIDs,
                content = content,
            }
        end
    end
    local lineSize = math.max(1, settings.perLine) * (maxMain + gapMain) - gapMain
    local main, cross = measureFlow(entries, horizontal, lineSize, gapMain, gapCross)
    local flow = {
        width = math.max(1, horizontal and main or cross),
        height = math.max(1, horizontal and cross or main),
        unit = settings.flowUnit,
        settings = settings,
        lineSize = lineSize,
        gapMain = gapMain,
        gapCross = gapCross,
        entries = entries,
    }
    flow.signature = auras:FlowSignature(flow)
    return flow
end

function cdm:LayoutAuraRow(frame)
    local flow = frame.flow
    frame:SetSize(flow.width, flow.height)
    auras:SyncFlow(frame, flow)
end

function cdm:LayoutGroup(id, skipParents)
    local frame = self.frames[id]
    local node = data:GetNode(id)
    if not frame or not node then
        return
    end
    local flowActive = frame.flow and not preview:IsShownForPreview(id)
    if not flowActive then
        if frame.flow then
            auras:SuspendFlow(frame)
        else
            auras:Clear(frame)
        end
    end
    local unchanged = false
    if flowActive then
        self:LayoutAuraRow(frame)
    elseif not layout:IsFree(node) then
        local collapse = node.layout.collapse
        -- Inside another group, collapsing only moves items within this group; it keeps its full size so the
        -- parent's layout stays put.
        local keepSize = collapse and self:IsPositionedByParent(node)
        local settings = node.layout
        local wraps = settings.mode == 'grid' or settings.mode == 'auraRow'
        local cells, full = {}, {}
        for _, child in ipairs(self:GetChildren(id)) do
            local childFrame = self.frames[child.id]
            if childFrame then
                local width, height = childFrame:GetSize()
                -- Kept-size groups keep each child on its full-layout line so the rest can't wrap past the box.
                local line = child.node.line
                if keepSize and settings.mode ~= 'custom' then
                    line = wraps and math.floor(#full / math.max(1, settings.perLine)) + 1 or 1
                end
                full[#full + 1] = { width = width, height = height, line = child.node.line }
                if childFrame.present or not collapse then
                    cells[#cells + 1] = { frame = childFrame, width = width, height = height, line = line }
                end
            end
        end
        local width, height
        if keepSize then
            width, height = layout:Arrange(nil, full, settings)
            local horizontal = settings.direction == 'horizontal'
            layout:Arrange(frame, cells, setmetatable({ mode = 'custom' }, { __index = settings }),
                horizontal and width or height)
            local oldWidth, oldHeight = frame:GetSize()
            unchanged = math.abs(oldWidth - width) < 0.01 and math.abs(oldHeight - height) < 0.01
        else
            width, height = layout:Arrange(frame, cells, settings)
        end
        frame:SetSize(width, height)
    end
    if not skipParents and not unchanged and self:IsPositionedByParent(node) then
        self:LayoutGroup(data:GetParentID(node))
    end
end

