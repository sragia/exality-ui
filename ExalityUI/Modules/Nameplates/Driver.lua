---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub('LibSharedMedia-3.0')

---@class EXUINameplatesCore
local npCore = EXUI:GetModule('np-core')

---@class EXUINameplatesDriver
local driver = EXUI:GetModule('np-driver')

driver.oUFDriver = nil
driver.eventFrame = nil

local function wrapProtectedNamePlateApis()
    if driver.protectedApisWrapped then
        return
    end
    if C_NamePlateManager and C_NamePlateManager.SetNamePlateHitTestInsets then
        C_NamePlateManager.SetNamePlateHitTestInsets = function() end
    end
    driver.protectedApisWrapped = true
end

local function callWithoutNamePlateSize(fn)
    local namePlate = C_NamePlate
    if not namePlate or not namePlate.SetNamePlateSize then
        return fn()
    end
    local orig = namePlate.SetNamePlateSize
    namePlate.SetNamePlateSize = function() end
    local ok, result = pcall(fn)
    namePlate.SetNamePlateSize = orig
    if not ok then
        error(result)
    end
    return result
end

local function disableOUFDriverSize(oUFDriver)
    if not oUFDriver then
        return
    end
    oUFDriver.SetSize = function(self, width, height)
        self.plateWidth = width
        self.plateHeight = height or width
    end
    if oUFDriver.UnregisterEvent then
        oUFDriver:UnregisterEvent('PLAYER_LOGIN')
    end
end

local PLATE_SIZE_RESTRICTIONS = {
    'Combat',
    'Encounter',
    'ChallengeMode',
    'PvPMatch',
    'Map',
}

local function isNamePlateSizeRestricted()
    if InCombatLockdown() then
        return true
    end
    local restricted = C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
    local types = Enum and Enum.AddOnRestrictionType
    if not restricted or not types then
        return false
    end
    for _, key in ipairs(PLATE_SIZE_RESTRICTIONS) do
        local restrictionType = types[key]
        if restrictionType and restricted(restrictionType) then
            return true
        end
    end
    return false
end

driver.ApplyEnginePlateSize = function(self)
    if isNamePlateSizeRestricted() then
        self.engineSizeDirty = true
        return
    end
    local visW, visH = npCore:GetPlateSize()
    local db = npCore:GetDB()
    local hitW = math.max(1, db and db.friendlyHitWidth or 80)
    local hitH = math.max(1, db and db.friendlyHitHeight or 18)
    if not self.blizzardPlateWidth and C_NamePlate and C_NamePlate.GetNamePlateSize then
        self.blizzardPlateWidth, self.blizzardPlateHeight = C_NamePlate.GetNamePlateSize()
    end
    local width = math.max(self.blizzardPlateWidth or visW, visW, hitW)
    local height = math.max(self.blizzardPlateHeight or visH, visH, hitH)
    if issecretvalue(width) or issecretvalue(height) then
        self.engineSizeDirty = true
        return
    end
    self.engineSizeDirty = nil
    if C_NamePlate and C_NamePlate.SetNamePlateSize then
        C_NamePlate.SetNamePlateSize(width, height)
    end
end

driver.ApplySize = function(self)
    local width, height = npCore:GetPlateSize()
    if NamePlateDriverFrame then
        NamePlateDriverFrame.baseNamePlateWidth = width
        NamePlateDriverFrame.baseNamePlateHeight = height
    end
    if self.oUFDriver then
        self.oUFDriver.plateWidth = width
        self.oUFDriver.plateHeight = height
    end
    self:ApplyEnginePlateSize()
    npCore:ForEachPlate(function(frame)
        self:ApplyFrameSize(frame)
    end)
end

driver.ApplyFrameSize = function(self, frame)
    if not frame or frame:IsForbidden() then
        return
    end
    local plate = frame:GetParent()
    local width, height = npCore:GetPlateSize()
    frame:ClearAllPoints()
    frame:SetSize(width, height)
    if plate then
        frame:SetPoint('BOTTOM', plate, 'BOTTOM')
        if plate.SetStackingBoundsFrame then
            plate:SetStackingBoundsFrame(frame)
        end
    end
end

local HIT_PREVIEW_COLOR = { 1, 0.82, 0.2, 1 }
local HIT_PREVIEW_FILL = { 1, 0.82, 0.2, 0.22 }

local function ensureHitMarker(owner)
    local marker = owner.exuiHitMarker
    if marker then
        return marker
    end
    marker = CreateFrame('Frame', nil, owner)
    marker:EnableMouse(false)
    local fill = marker:CreateTexture(nil, 'BACKGROUND')
    fill:SetAllPoints()
    fill:SetColorTexture(unpack(HIT_PREVIEW_FILL))
    marker.fill = fill
    local edges = {}
    for _, key in ipairs({ 'Top', 'Bottom', 'Left', 'Right' }) do
        local edge = marker:CreateTexture(nil, 'OVERLAY')
        edge:SetColorTexture(unpack(HIT_PREVIEW_COLOR))
        edges[key] = edge
    end
    marker.edges = edges
    owner.exuiHitMarker = marker
    return marker
end

local function layoutHitMarker(marker)
    local edges = marker.edges
    local thickness = 2
    edges.Top:ClearAllPoints()
    edges.Top:SetPoint('TOPLEFT')
    edges.Top:SetPoint('TOPRIGHT')
    edges.Top:SetHeight(thickness)
    edges.Bottom:ClearAllPoints()
    edges.Bottom:SetPoint('BOTTOMLEFT')
    edges.Bottom:SetPoint('BOTTOMRIGHT')
    edges.Bottom:SetHeight(thickness)
    edges.Left:ClearAllPoints()
    edges.Left:SetPoint('TOPLEFT')
    edges.Left:SetPoint('BOTTOMLEFT')
    edges.Left:SetWidth(thickness)
    edges.Right:ClearAllPoints()
    edges.Right:SetPoint('TOPRIGHT')
    edges.Right:SetPoint('BOTTOMRIGHT')
    edges.Right:SetWidth(thickness)
end

driver.hitBoxPreview = false

driver.ShowHitBoxMarker = function(self, owner, anchor, shown)
    if not owner then
        return
    end
    local marker = owner.exuiHitMarker
    if not shown or not anchor then
        if marker then
            marker:Hide()
        end
        return
    end
    local db = npCore:GetDB()
    marker = ensureHitMarker(owner)
    marker:SetSize(math.max(1, db and db.friendlyHitWidth or 80), math.max(1, db and db.friendlyHitHeight or 18))
    layoutHitMarker(marker)
    marker:ClearAllPoints()
    marker:SetPoint('CENTER', anchor, 'CENTER')
    marker:SetFrameStrata(owner:GetFrameStrata() or 'MEDIUM')
    local level = owner:GetFrameLevel() or 0
    if anchor.GetFrameLevel then
        level = anchor:GetFrameLevel() or level
    end
    marker:SetFrameLevel(level + 20)
    marker:Show()
end

driver.SetHitBoxPreview = function(self, enabled)
    self.hitBoxPreview = enabled and true or false
    npCore:ForEachPlate(function(frame)
        self:ApplyFriendlyHitTest(frame)
    end)
    local preview = EXUI:GetModule('np-preview')
    if preview and preview.Refresh then
        preview:Refresh()
    end
end

local function ensureFriendlyHitFrame(plate)
    local hit = plate.exuiFriendlyHit
    if hit then
        return hit
    end
    hit = CreateFrame('Frame', nil, plate)
    hit:EnableMouse(false)
    plate.exuiFriendlyHit = hit
    return hit
end

driver.ApplyFriendlyHitTest = function(self, frame)
    if not frame or frame:IsForbidden() or not frame.isFriendly or IsInInstance() then
        return
    end
    local plate = frame:GetParent()
    if not plate or plate:IsForbidden() or not plate.SetAllHitTestPoints then
        return
    end
    local db = frame.db or npCore:GetDB()
    local width = math.max(1, db and db.friendlyHitWidth or 80)
    local height = math.max(1, db and db.friendlyHitHeight or 18)
    local anchor = frame.Name
    if not npCore:IsFriendlyNameOnly(frame) then
        anchor = frame.HealthHost or frame.Health or anchor
    end
    if not anchor then
        return
    end
    local hit = ensureFriendlyHitFrame(plate)
    hit:ClearAllPoints()
    hit:SetSize(width, height)
    hit:SetPoint('CENTER', anchor, 'CENTER')
    hit:Show()
    self:ShowHitBoxMarker(plate, anchor, self.hitBoxPreview)
    if plate.CanChangeHitTestPoints and not plate:CanChangeHitTestPoints() then
        self.hitTestDirty = true
        return
    end
    plate:SetAllHitTestPoints(hit)
end

local function hookFriendlyHitTest()
    if driver.hitTestHooked or not NamePlateUnitFrameMixin or not NamePlateUnitFrameMixin.UpdateHitTestArea then
        return
    end
    hooksecurefunc(NamePlateUnitFrameMixin, 'UpdateHitTestArea', function(unitFrame)
        local plate = unitFrame.namePlateFrame
        local owner = plate and plate.unitFrame
        if owner and owner.isNamePlate and not owner:IsForbidden() then
            driver:ApplyFriendlyHitTest(owner)
        end
    end)
    driver.hitTestHooked = true
end

local function hookBlizzardPlateSize()
    if driver.blizzardSizeHooked or not NamePlateDriverFrame then
        return
    end
    local function reapply()
        if C_NamePlate and C_NamePlate.GetNamePlateSize then
            driver.blizzardPlateWidth, driver.blizzardPlateHeight = C_NamePlate.GetNamePlateSize()
        end
        driver:ApplySize()
    end
    if NamePlateDriverFrame.UpdateNamePlateOptions then
        hooksecurefunc(NamePlateDriverFrame, 'UpdateNamePlateOptions', reapply)
    end
    if NamePlateDriverFrame.UpdateNamePlateSize then
        hooksecurefunc(NamePlateDriverFrame, 'UpdateNamePlateSize', reapply)
    end
    driver.blizzardSizeHooked = true
end

local BLIZZARD_PLATE_FONTS = { 'SystemFont_NamePlate', 'SystemFont_NamePlate_Outlined' }

-- Blizzard plates (friendly in instances) override text height themselves, so only the font file is swapped
driver.ApplyBlizzardPlateFont = function(self)
    local path = LSM:Fetch('font', npCore:GetDB().friendlyNameFont)
    if path == self.blizzardFontPath then
        return
    end
    for _, fontName in ipairs(BLIZZARD_PLATE_FONTS) do
        local fontObject = _G[fontName]
        if fontObject then
            local _, height, flags = fontObject:GetFont()
            if height then
                fontObject:SetFont(path, height, flags)
            end
        end
    end
    self.blizzardFontPath = path
end

driver.HideBlizzardPlate = function(self, plate)
    if not plate or plate:IsForbidden() then
        return
    end
    local blizzard = plate.UnitFrame
    if not blizzard or blizzard:IsForbidden() then
        return
    end
    if not blizzard._exuiSuppressed then
        blizzard._exuiSuppressed = true
        blizzard:HookScript('OnShow', function(selfFrame)
            selfFrame:Hide()
        end)
    end
    blizzard:Hide()
    if blizzard.HealthBarsContainer then
        blizzard.HealthBarsContainer:Hide()
    end
    if blizzard.healthBar then
        blizzard.healthBar:Hide()
    end
    if blizzard.name then
        blizzard.name:Hide()
    end
    if blizzard.castBar then
        blizzard.castBar:Hide()
    end
end

driver.OnPlateAdded = function(self, frame, event, unit)
    if not frame or frame:IsForbidden() then
        return
    end
    local plate = frame:GetParent()
    self:HideBlizzardPlate(plate)
    if plate and plate.SetClipsChildren then
        plate:SetClipsChildren(false)
    end
    frame:SetClipsChildren(false)
    self:ApplyFrameSize(frame)
    frame.db = npCore:GetDB()
    npCore:BindPlateUnit(frame)
    self:ApplyFriendlyHitTest(frame)
end

driver.OnPlateRemoved = function(self, frame)
    if not frame then
        return
    end
    EXUI:GetModule('np-element-target-highlight'):OnPlateRemoved(frame)
    local apply = EXUI:GetModule('np-auras-apply')
    if apply and apply.DetachFrame then
        apply:DetachFrame(frame)
    end
end

driver.OnTargetChanged = function(self)
    EXUI:GetModule('np-element-target-highlight'):OnTargetChanged()
end

driver.Enable = function(self)
    if self.oUFDriver then
        return
    end

    wrapProtectedNamePlateApis()
    self:ApplyBlizzardPlateFont()
    hookBlizzardPlateSize()
    hookFriendlyHitTest()

    local oUF = EXUI.oUF
    oUF:RegisterStyle(npCore.STYLE_NAME, npCore.Style)

    local previous = oUF:GetActiveStyle()
    oUF:SetActiveStyle(npCore.STYLE_NAME)
    self.oUFDriver = callWithoutNamePlateSize(function()
        return oUF:SpawnNamePlates('ExalityUI')
    end)
    disableOUFDriverSize(self.oUFDriver)
    if previous then
        oUF:SetActiveStyle(previous)
    else
        oUF:SetActiveStyle('ExalityUI')
    end

    self.oUFDriver:SetAddedCallback(function(frame, event, unit)
        driver:OnPlateAdded(frame, event, unit)
    end)
    self.oUFDriver:SetRemovedCallback(function(frame, event, unit)
        driver:OnPlateRemoved(frame, event, unit)
    end)
    self.oUFDriver:SetTargetCallback(function()
        driver:OnTargetChanged()
    end)

    self:ApplySize()
    self:RegisterSupportEvents()
    npCore.enabled = true
    npCore:ScanCoTank()
end

local SPELLCAST_EVENTS = {
    'UNIT_SPELLCAST_START',
    'UNIT_SPELLCAST_STOP',
    'UNIT_SPELLCAST_CHANNEL_START',
    'UNIT_SPELLCAST_CHANNEL_STOP',
    'UNIT_SPELLCAST_INTERRUPTED',
    'UNIT_SPELLCAST_FAILED',
}

local ROSTER_DEBOUNCE = 0.2
local QUEST_THROTTLE = 0.2

local function wantsSpellcastEvents()
    local db = npCore:GetDB()
    -- Threat colors have no event of their own; cast recolors keep idle mobs current
    return db and (db.colorCasting or db.colorThreat) and true or false
end

local function onRosterTimer()
    driver.rosterPending = false
    if InCombatLockdown() then
        return
    end
    npCore:ScanCoTank()
    npCore:RefreshPlateHealthColors()
end

local function onQuestTimer()
    driver.questPending = false
    npCore:RefreshPlateHealthColors()
end

local function onSpellcast(unit)
    if type(unit) == 'string' and unit:find('^nameplate') then
        npCore:UpdateHealthColorForUnit(unit)
    end
end

local EVENT_HANDLERS = {
    PLAYER_TARGET_CHANGED = function()
        EXUI:GetModule('np-element-target-highlight'):OnTargetChanged()
    end,
    UPDATE_MOUSEOVER_UNIT = function()
        EXUI:GetModule('np-element-target-highlight'):OnMouseoverChanged()
    end,
    PLAYER_ENTERING_WORLD = function()
        hookBlizzardPlateSize()
        driver:ApplySize()
        npCore.rosterDirty = true
        if InCombatLockdown() then
            npCore.restyleDirty = true
            return
        end
        npCore:ScanCoTank()
        npCore:UpdateAllPlates()
    end,
    GROUP_ROSTER_UPDATE = function()
        npCore.rosterDirty = true
        if driver.rosterPending then
            return
        end
        driver.rosterPending = true
        C_Timer.After(ROSTER_DEBOUNCE, onRosterTimer)
    end,
    PLAYER_REGEN_ENABLED = function()
        if driver.engineSizeDirty then
            driver:ApplyEnginePlateSize()
        end
        if npCore.rosterDirty then
            npCore:ScanCoTank()
        end
        if npCore.restyleDirty then
            npCore:UpdateAllPlates()
            return
        end
        if driver.hitTestDirty then
            driver.hitTestDirty = nil
            npCore:ForEachPlate(function(frame)
                driver:ApplyFriendlyHitTest(frame)
            end)
        end
        npCore:RefreshPlateHealthColors()
    end,
    ADDON_RESTRICTION_STATE_CHANGED = function(_, state)
        if driver.engineSizeDirty and state == Enum.AddOnRestrictionState.Inactive then
            driver:ApplyEnginePlateSize()
        end
    end,
    UNIT_CLASSIFICATION_CHANGED = function(unit)
        local frame = npCore:GetPlateFrameForUnit(unit)
        if frame then
            npCore:RefreshPlateHealthColor(frame)
        end
    end,
    QUEST_LOG_UPDATE = function()
        if driver.questPending or not npCore:GetValue('colorQuest') then
            return
        end
        driver.questPending = true
        C_Timer.After(QUEST_THROTTLE, onQuestTimer)
    end,
    PLAYER_LEVEL_UP = function()
        npCore:RefreshPlateHealthColors()
    end,
    INSTANCE_ENCOUNTER_ENGAGE_UNIT = function()
        npCore:RefreshPlateHealthColors()
    end,
    UNIT_FACTION = function(unit)
        if type(unit) == 'string' and unit:find('^nameplate') then
            npCore:RefreshPlateFriendship(unit)
        end
    end,
    DUEL_FINISHED = function()
        npCore:RefreshPlateFriendship()
    end,
}

for _, event in ipairs(SPELLCAST_EVENTS) do
    EVENT_HANDLERS[event] = onSpellcast
end
EVENT_HANDLERS.PLAYER_ROLES_ASSIGNED = EVENT_HANDLERS.GROUP_ROSTER_UPDATE

local ALWAYS_EVENTS = {
    'GROUP_ROSTER_UPDATE',
    'PLAYER_ROLES_ASSIGNED',
    'PLAYER_ENTERING_WORLD',
    'PLAYER_REGEN_ENABLED',
    'ADDON_RESTRICTION_STATE_CHANGED',
    'PLAYER_TARGET_CHANGED',
    'UPDATE_MOUSEOVER_UNIT',
    'UNIT_CLASSIFICATION_CHANGED',
    'QUEST_LOG_UPDATE',
    'PLAYER_LEVEL_UP',
    'INSTANCE_ENCOUNTER_ENGAGE_UNIT',
    'UNIT_FACTION',
    'DUEL_FINISHED',
}

driver.RegisterSupportEvents = function(self)
    if self.eventFrame then
        return
    end
    local frame = CreateFrame('Frame')
    for _, event in ipairs(ALWAYS_EVENTS) do
        frame:RegisterEvent(event)
    end
    frame:SetScript('OnEvent', function(_, event, ...)
        local handler = EVENT_HANDLERS[event]
        if handler then
            handler(...)
        end
    end)
    self.eventFrame = frame
    self:UpdateOptionalEvents()
end

driver.UpdateOptionalEvents = function(self)
    local frame = self.eventFrame
    if not frame then
        return
    end
    local wantCasts = wantsSpellcastEvents()
    if wantCasts == self.spellcastRegistered then
        return
    end
    self.spellcastRegistered = wantCasts
    for _, event in ipairs(SPELLCAST_EVENTS) do
        if wantCasts then
            frame:RegisterEvent(event)
        else
            frame:UnregisterEvent(event)
        end
    end
end
