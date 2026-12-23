---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIResourceDisplaysCore
local core = EXUI:GetModule('resource-displays-core')

---@class EXUIResourceDisplaysPreview
local preview = EXUI:GetModule('resource-displays-preview')

local LSM = LibStub:GetLibrary('LibSharedMedia-3.0', true)

local genericPower = EXUI:GetModule('resource-displays-generic-power')
local statusBarElement = EXUI:GetModule('resource-displays-elements-status-bar')
local textElement = EXUI:GetModule('resource-displays-elements-text')

---@class EXUIResourceDisplaysHelpers
local helpers = EXUI:GetModule('resource-displays-helpers')

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

genericPower.Types = {
    ['Energy'] = Enum.PowerType.Energy,
    ['Mana'] = Enum.PowerType.Mana,
    ['Rage'] = Enum.PowerType.Rage,
    ['Focus'] = Enum.PowerType.Focus,
    ['Runic Power'] = Enum.PowerType.RunicPower,
    ['Fury'] = Enum.PowerType.Fury,
    ['Insanity'] = Enum.PowerType.Insanity,
    ['Astral Power'] = Enum.PowerType.LunarPower,
    ['Arcane Charges'] = Enum.PowerType.ArcaneCharges,
}

local CAST_EVENTS = {
    'UNIT_SPELLCAST_START', 'UNIT_SPELLCAST_STOP', 'UNIT_SPELLCAST_FAILED', 'UNIT_SPELLCAST_INTERRUPTED',
    'UNIT_SPELLCAST_SUCCEEDED',
}
local IS_CAST_EVENT = tInvert(CAST_EVENTS)

local function usesCostPrediction(frame)
    return EXUI.IsRetail() and frame.db.costPrediction
end

local function getSpellCost(spellID, powerType)
    for _, info in ipairs(C_Spell.GetSpellPowerCost(spellID) or {}) do
        if info.type == powerType and info.cost > 0 then
            return info.cost
        end
    end
end

local function trackCast(frame, event, castGUID, spellID)
    if event == 'UNIT_SPELLCAST_START' then
        if issecretvalue(spellID) or issecretvalue(castGUID) then
            return
        end
        frame.castCost = getSpellCost(spellID, frame.powerType)
        frame.castGUID = frame.castCost and castGUID
    elseif frame.castGUID and (issecretvalue(castGUID) or castGUID == frame.castGUID) then
        frame.castCost = nil
        frame.castGUID = nil
    end
end

local function applyPower(frame)
    local power = UnitPower('player', frame.powerType)
    local maxPower = UnitPowerMax('player', frame.powerType)
    statusBarElement:ApplyPowerValue(frame, power, maxPower)
    helpers:ApplyPowerFadeAlpha(frame, power, maxPower, frame.powerType)
    local percent
    if helpers:IsPercentFormat(frame.db.textFormat) then
        percent = UnitPowerPercent('player', frame.powerType, false, CurveConstants.ScaleTo100)
    end
    textElement:SetPowerText(frame, power, maxPower, percent)
end

genericPower.Create = function(self, frame)
    frame.IsActive = function(self) return genericPower:IsActive(self) end
    frame.KeepsAlpha = function(self)
        return helpers:UsesPowerFade(self.db) and not self.editing and not preview:ShouldUsePreview(self)
    end
    frame.StatusBar = statusBarElement:Create(frame)
    frame.Text = textElement:Create(frame)

    frame.OnChange = function(self, event, _, castGUID, spellID)
        if preview:ApplyBarPreview(self, self.db.resourceType) then
            return
        end
        if self.powerType == '' then
            self.powerType = nil
        end
        if IS_CAST_EVENT[event] then
            trackCast(self, event, castGUID, spellID)
        end
        if event == 'UNIT_POWER_FREQUENT' or event == 'TRAIT_CONFIG_UPDATED' or event == 'UNIT_DISPLAYPOWER'
            or IS_CAST_EVENT[event] then
            applyPower(self)
        end
        if event == 'PLAYER_ENTERING_WORLD' then
            C_Timer.After(0.1, function()
                if self.OnChange then
                    self:OnChange('UNIT_POWER_FREQUENT')
                end
            end)
        end
    end

    frame.Enable = function(self)
        self:RegisterUnitEvent('UNIT_POWER_FREQUENT', 'player')
        self:RegisterUnitEvent('UNIT_DISPLAYPOWER', 'player')
        self:RegisterEvent('PLAYER_ENTERING_WORLD')
        self:RegisterEvent('TRAIT_CONFIG_UPDATED')
        local predict = usesCostPrediction(self)
        self.castCost = nil
        self.castGUID = nil
        for _, castEvent in ipairs(CAST_EVENTS) do
            if predict then
                self:RegisterUnitEvent(castEvent, 'player')
            else
                self:UnregisterEvent(castEvent)
            end
        end
        self:SetScript('OnEvent', self.OnChange)
        self:OnChange('UNIT_POWER_FREQUENT')
    end

    frame.Disable = function(self)
        self:UnregisterAllEvents()
        self:SetScript('OnEvent', nil)
    end
end

genericPower.Update = function(frame)
    local db = frame.db
    frame.powerType = genericPower.Types[db.resourceType]
    if preview:ApplyBarPreview(frame, db.resourceType) then
        return
    end
    applyPower(frame)
end

genericPower.IsActive = function(self, frame)
    local db = frame.db
    if not db.enable then
        return false
    end
    local powerType = self.Types[db.resourceType]
    if not powerType then
        return false
    end
    local unitPowerType = UnitPowerType('player')
    local isPrimaryResource = unitPowerType == powerType or powerType == Enum.PowerType.ArcaneCharges
    local maxPower = UnitPowerMax('player', powerType)
    return maxPower > 0 and (isPrimaryResource or db.showOverride)
end

genericPower.GetOptions = function(self, displayID)
    local options = {}
    tAppendAll(options, statusBarElement:GetOptions(displayID))
    if EXUI.IsRetail() then
        tAppendAll(options, {
            {
                type = 'toggle',
                label = 'Cost Prediction',
                name = 'costPrediction',
                tooltip = {
                    text = 'While casting, show the part of the bar the spell will spend',
                },
                currentValue = function()
                    return core:GetValueForDisplay(displayID, 'costPrediction')
                end,
                onChange = function(value)
                    core:UpdateValueForDisplay(displayID, 'costPrediction', value)
                    core:RefreshDisplayByID(displayID)
                    optionsFields:RefreshOptionsDelayed()
                end,
                width = 25,
            },
            {
                type = 'dropdown',
                label = 'Cost Texture',
                name = 'costPredictionTexture',
                depends = function()
                    return core:GetValueForDisplay(displayID, 'costPrediction')
                end,
                getOptions = function()
                    local options = {}
                    for _, texture in pairs(LSM:List('statusbar')) do
                        options[texture] = texture
                    end
                    return options
                end,
                isTextureDropdown = true,
                currentValue = function()
                    return core:GetValueForDisplay(displayID, 'costPredictionTexture')
                        or core:GetValueForDisplay(displayID, 'barTexture')
                end,
                onChange = function(value)
                    core:UpdateValueForDisplay(displayID, 'costPredictionTexture', value)
                    core:RefreshDisplayByID(displayID)
                end,
                width = 50,
            },
            {
                type = 'color-picker',
                label = 'Cost Color',
                name = 'costPredictionColor',
                depends = function()
                    return core:GetValueForDisplay(displayID, 'costPrediction')
                end,
                currentValue = function()
                    return core:GetValueForDisplay(displayID, 'costPredictionColor')
                end,
                onChange = function(value)
                    core:UpdateValueForDisplay(displayID, 'costPredictionColor', value)
                    core:RefreshDisplayByID(displayID)
                end,
                width = 25,
            },
        })
    end
    tAppendAll(options, textElement:GetOptions(displayID, true))
    return options
end

genericPower.UpdateDefault = function(self, displayID)
    core:UpdateDefaultValuesForDisplay(displayID, {
        barTexture = 'ExalityUI Status Bar',
        barColor = { r = 0, g = 0.5, b = 1, a = 1 },
        font = 'DMSans',
        fontSize = 12,
        fontFlag = 'OUTLINE',
        textAnchorPoint = 'CENTER',
        textRelativeAnchorPoint = 'CENTER',
        textXOff = 0,
        textYOff = 0,
        textColor = { r = 1, g = 1, b = 1, a = 1 },
        showText = true,
        textFormat = 'current',
        textJustify = 'CENTER',
        smoothFill = true,
        costPrediction = false,
        costPredictionColor = { r = 1, g = 1, b = 1, a = 0.5 },
    })
end

local genericTypes = {
    'Energy', 'Mana', 'Rage', 'Focus', 'Runic Power', 'Fury', 'Insanity', 'Astral Power', 'Arcane Charges',
}
for _, name in ipairs(genericTypes) do
    core:RegisterPowerType({ name = name, control = genericPower, class = 'ANY' })
end
