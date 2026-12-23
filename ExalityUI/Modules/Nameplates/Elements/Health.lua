---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub('LibSharedMedia-3.0')

---@class EXUINameplatesCore
local npCore = EXUI:GetModule('np-core')

---@class EXUINameplatesElementHealth
local health = EXUI:GetModule('np-element-health')

local CLASSIFICATION_COLORS = {
    elite = 'classificationElite',
    rare = 'classificationRare',
    rareelite = 'classificationRareElite',
    worldboss = 'classificationWorldBoss',
    minus = 'classificationMinus',
    trivial = 'classificationTrivial',
}

local function isPetUnit(unit)
    if UnitIsPlayer(unit) then
        return false
    end
    if UnitIsOtherPlayersPet and UnitIsOtherPlayersPet(unit) then
        return true
    end
    return UnitPlayerControlled(unit)
end

local function isCasting(unit)
    return UnitCastingInfo(unit) or UnitChannelInfo(unit)
end

local envAt
local envDungeon
local envDungeonOrRaid
local envTank
local curveGen
local curveValues

local function refreshEnv()
    local now = GetTime()
    if envAt == now then
        return
    end
    envAt = now
    local inInstance, instanceType = IsInInstance()
    envDungeon = inInstance and instanceType == 'party' or false
    envDungeonOrRaid = envDungeon or (inInstance and instanceType == 'raid') or false
    envTank = false
    if IsInGroup() then
        local role = UnitGroupRolesAssigned('player')
        if not issecretvalue(role) and role ~= 'NONE' then
            envTank = role == 'TANK'
            return
        end
    end
    local spec = GetSpecialization and GetSpecialization()
    envTank = spec and GetSpecializationRole and GetSpecializationRole(spec) == 'TANK' or false
end

local function inDungeonOrRaid()
    refreshEnv()
    return envDungeonOrRaid
end

local function inDungeon()
    refreshEnv()
    return envDungeon
end

local function playerIsTank()
    refreshEnv()
    return envTank
end

local LEVEL_DIFF_COLORS = {
    'levelDiffColor1',
    'levelDiffColor2',
    'levelDiffColor3',
    'levelDiffColor4',
}

-- Levels above the player, capped at 4. Skull (??) units count as 4.
local function getLevelDiff(unit)
    if UnitIsPlayer(unit) or UnitPlayerControlled(unit) then
        return 0
    end
    local unitLevel = UnitEffectiveLevel(unit)
    local playerLevel = UnitEffectiveLevel('player')
    if issecretvalue(unitLevel) or issecretvalue(playerLevel) then
        return 0
    end
    if unitLevel < 0 then
        return 4
    end
    if unitLevel == 0 then
        return 0
    end
    return math.max(0, math.min(4, unitLevel - playerLevel))
end

local function isMiniboss(unit, frame)
    if frame and frame._exuiMinibossUnit == unit and frame._exuiIsMiniboss ~= nil then
        return frame._exuiIsMiniboss
    end
    local result = false
    if not UnitIsPlayer(unit) and not UnitPlayerControlled(unit) then
        if UnitIsBossMob and UnitIsBossMob(unit) then
            result = true
        elseif UnitIsLieutenant and UnitIsLieutenant(unit) then
            result = true
        elseif inDungeonOrRaid() then
            local unitLevel = UnitEffectiveLevel(unit)
            local playerLevel = UnitEffectiveLevel('player')
            if not (issecretvalue(unitLevel) or issecretvalue(playerLevel)) then
                result = unitLevel > 0 and unitLevel == playerLevel + 1
            end
        end
    end
    if frame then
        frame._exuiMinibossUnit = unit
        frame._exuiIsMiniboss = result
    end
    return result
end

local function unitHasMana(unit)
    return UnitPowerType(unit) == Enum.PowerType.Mana
end

local curveEndValues
local DEFAULT_END = CreateColor(0, 0, 0, 0.6)

local function toColor(color)
    return CreateColor(color.r, color.g, color.b, color.a or 1)
end

local function getCurveValues(db)
    local gen = EXUI:GetModule('np-core').styleGen
    if curveValues and curveGen == gen then
        return curveValues, curveEndValues
    end
    curveGen = gen
    curveValues = curveValues or C_CurveUtil.CreateColorCurve()
    curveEndValues = curveEndValues or C_CurveUtil.CreateColorCurve()
    curveValues:ClearPoints()
    curveEndValues:ClearPoints()
    local ends = db.healthCurveGradientEnd or {}
    for breakpoint, point in pairs(db.healthCurve or {}) do
        curveValues:AddPoint(breakpoint, toColor(point))
        curveEndValues:AddPoint(breakpoint, toColor(ends[breakpoint] or EXUI.barGradient:DefaultEnd(point)))
    end
    return curveValues, curveEndValues
end

-- Gradient end of a DB color, rebuilt when the color or its end is replaced
local endCache = {}
local function endColor(db, key)
    local color, stored = db[key], db[key .. 'GradientEnd']
    if not color then
        return nil
    end
    local entry = endCache[key]
    if not entry or entry.color ~= color or entry.stored ~= stored then
        entry = { color = color, stored = stored, value = toColor(stored or EXUI.barGradient:DefaultEnd(color)) }
        endCache[key] = entry
    end
    return entry.value
end

-- Single end color for colors that can't be edited here (reaction, class)
local plainEndCache = {}
local function plainEndColor(db, key)
    local stored = db[key]
    if not stored then
        return DEFAULT_END
    end
    local entry = plainEndCache[key]
    if not entry or entry.stored ~= stored then
        entry = { stored = stored, value = toColor(stored) }
        plainEndCache[key] = entry
    end
    return entry.value
end

local function classColor(unit)
    local _, class = UnitClass(unit)
    if class and C_ClassColor and C_ClassColor.GetClassColor then
        return C_ClassColor.GetClassColor(class)
    end
    return nil
end

health.Create = function(self, frame)
    local bar = CreateFrame('StatusBar', '$parent_Health', frame.HealthHost or frame, 'BackdropTemplate')
    bar:SetAllPoints()
    bar:SetStatusBarTexture(LSM:Fetch('statusbar', 'ExalityUI Status Bar'))
    bar.PostUpdate = self.PostUpdate
    bar.PostUpdateColor = self.PostUpdateColor
    bar.smoothing = Enum.StatusBarInterpolation.ExponentialEaseOut

    -- Blocks the inset border fill from showing through the empty portion of the bar.
    local occlude = bar:CreateTexture(nil, 'BACKGROUND', nil, -8)
    occlude:SetAllPoints()
    occlude:SetColorTexture(0, 0, 0, 1)
    bar.occlude = occlude

    local background = bar:CreateTexture(nil, 'BACKGROUND')
    background:SetAllPoints()
    background.multiplier = 1
    bar.bg = background

    return bar
end

local function applyBackdrop(bar, db)
    local backdrop = db and db.healthBackdropColor
    local r, g, b, a = 0, 0, 0, 1
    if backdrop then
        r, g, b, a = backdrop.r or 0, backdrop.g or 0, backdrop.b or 0, backdrop.a or 1
    end
    if bar._exuiBackdropR == r and bar._exuiBackdropG == g and bar._exuiBackdropB == b and bar._exuiBackdropA == a then
        return
    end
    bar._exuiBackdropR = r
    bar._exuiBackdropG = g
    bar._exuiBackdropB = b
    bar._exuiBackdropA = a
    if bar.occlude then
        bar.occlude:SetColorTexture(r, g, b, 1)
        bar.occlude:Show()
    end
    if bar.bg then
        bar.bg:SetVertexColor(r, g, b, a)
    end
end

local function applyColor(bar, c, gradientEnd)
    if not c then return false end
    if c.GetRGB then
        bar:SetStatusBarColor(c:GetRGB())
        bar._exuiGradientEnd = gradientEnd
        return true
    end
    if c.r then
        bar:SetStatusBarColor(c.r, c.g, c.b, c.a or 1)
        bar._exuiGradientEnd = gradientEnd
        return true
    end
    return false
end

local function applyKey(bar, db, key)
    return applyColor(bar, db[key], endColor(db, key))
end

local function applyThreatColor(bar, db, playerStatus, tankAggro)
    if playerStatus == 3 then
        return applyKey(bar, db, 'threatHaveAggro')
    end
    if playerStatus == 2 then
        return applyKey(bar, db, db.threatAggroLow and 'threatAggroLow' or 'threatHaveAggro')
    end
    if playerStatus == 1 then
        if tankAggro then
            return applyKey(bar, db, db.threatPullingTank and 'threatPullingTank' or 'threatNoAggro')
        end
        return applyKey(bar, db, 'threatNoAggro')
    end
    if tankAggro then
        return applyKey(bar, db, 'threatCoTank')
    end
    return applyKey(bar, db, 'threatNoAggro')
end

local function applyCasterColor(bar, db, unit)
    if not db.colorCaster or not inDungeonOrRaid() or not unitHasMana(unit) then
        return false
    end
    return applyKey(bar, db, db.casterColor and 'casterColor' or 'manaUnitColor')
end

local function applyMinibossColor(bar, db, unit)
    if not db.colorMiniboss or not isMiniboss(unit, bar.__owner) then
        return false
    end
    return applyKey(bar, db, 'minibossColor')
end

local function applyLevelDiffColor(bar, db, unit)
    if not db.colorLevelDiff or inDungeonOrRaid() then
        return false
    end
    local diff = getLevelDiff(unit)
    if diff == 0 then
        return false
    end
    return applyKey(bar, db, LEVEL_DIFF_COLORS[diff])
end

health.PostUpdateColor = function(self, unit)
    local db = self.__owner and self.__owner.db
    unit = unit or (self.__owner and (self.__owner.unit or self.__owner.__unit))
    if not db or not unit then return end

    local applied = false
    self._exuiGradientEnd = nil

    if db.colorTapped and not UnitPlayerControlled(unit) and UnitIsTapDenied(unit) then
        applied = applyKey(self, db, 'tappedColor')
    end

    local rankOverThreat = db.rankOverThreatInDungeon and playerIsTank() and inDungeon()
    if not applied and rankOverThreat then
        applied = applyCasterColor(self, db, unit)
        if not applied then
            applied = applyMinibossColor(self, db, unit)
        end
    end

    if not applied and db.colorThreat and not UnitPlayerControlled(unit) then
        local playerStatus = UnitThreatSituation('player', unit)
        if not issecretvalue(playerStatus) and playerStatus ~= nil then
            local tankAggro
            if db.colorCoTank then
                tankAggro = EXUI:GetModule('np-core'):OtherTankHasAggro(unit)
            end
            applied = applyThreatColor(self, db, playerStatus, tankAggro)
        end
    end

    if not applied and db.colorQuest and (
        UnitIsQuestBoss(unit)
        or (C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest and C_QuestLog.UnitIsRelatedToActiveQuest(unit))
    ) then
        applied = applyKey(self, db, 'questColor')
    end

    if not applied and db.colorEnemyPlayer and UnitIsPlayer(unit) then
        local color = db.enemyPlayerUseClassColor and classColor(unit)
        if color then
            applied = applyColor(self, color, plainEndColor(db, 'enemyPlayerClassGradientEnd'))
        else
            applied = applyKey(self, db, 'enemyPlayerColor')
        end
    end

    if not applied and db.colorPet and isPetUnit(unit) then
        applied = applyKey(self, db, 'petColor')
    end

    if not applied and db.colorEncounterBoss and UnitIsBossMob and UnitIsBossMob(unit) then
        applied = applyKey(self, db, 'encounterBossColor')
    end

    if not applied and db.colorNeutral then
        local reaction = UnitReaction(unit, 'player')
        if reaction == 4 then
            applied = applyKey(self, db, 'neutralColor')
        elseif reaction == 3 then
            applied = applyKey(self, db, db.unfriendlyColor and 'unfriendlyColor' or 'neutralColor')
        end
    end

    if not applied then
        applied = applyCasterColor(self, db, unit)
    end

    if not applied and db.colorCasting and isCasting(unit) then
        applied = applyKey(self, db, 'castingColor')
    end

    if not applied then
        applied = applyMinibossColor(self, db, unit)
    end

    if not applied then
        applied = applyLevelDiffColor(self, db, unit)
    end

    if not applied and db.colorClassification then
        local classification = UnitClassification(unit)
        local key = CLASSIFICATION_COLORS[classification]
        if key then
            applied = applyKey(self, db, key)
        end
    end

    if not applied then
        if db.healthColorMode == 'reaction' then
            local reaction = UnitReaction(unit, 'player')
            local colors = self.__owner.colors and self.__owner.colors.reaction
            if reaction and colors and colors[reaction] then
                applied = applyColor(self, colors[reaction], plainEndColor(db, 'reactionGradientEnd'))
            end
        elseif db.healthColorMode == 'curve' then
            if self.values and self.values.EvaluateCurrentHealthPercent then
                local values, ends = getCurveValues(db)
                local gradientEnd = EXUI.barGradient:IsActive(self) and self.values:EvaluateCurrentHealthPercent(ends)
                applied = applyColor(self, self.values:EvaluateCurrentHealthPercent(values), gradientEnd or nil)
            end
        end
        if not applied then
            applyKey(self, db, 'customHealthColor')
        end
    end

    if EXUI.barGradient:IsActive(self) then
        EXUI.barGradient:SetEndColor(self, self._exuiGradientEnd)
    end
    applyBackdrop(self, db)
end

health.PostUpdate = function(self, unit, cur, max)
    EXUI:GetModule('uf-element-execute-highlight'):UpdateNameplate(self.__owner, unit, cur, max)
end

health.Update = function(self, frame)
    local db = frame.db
    local bar = frame.Health
    if npCore:IsFriendlyNameOnly(frame) then
        EXUI:GetModule('uf-element-execute-highlight'):Hide(frame)
        frame:DisableElement('Health')
        bar:Hide()
        bar._exuiBackdropR = nil
        bar._exuiBackdropG = nil
        bar._exuiBackdropB = nil
        bar._exuiBackdropA = nil
        if bar.bg then
            bar.bg:Hide()
        end
        if bar.occlude then
            bar.occlude:Hide()
        end
        EXUI:GetModule('np-core'):ApplyHealthChrome(frame)
        return
    end

    frame:EnableElement('Health')
    bar:Show()
    if bar.bg then
        bar.bg:Show()
    end
    applyBackdrop(bar, db)
    EXUI:GetModule('np-core'):ApplyHealthChrome(frame)
    bar.colorTapping = db.colorTapped
    bar.colorThreat = false
    bar.colorClass = false
    bar.colorReaction = false
    bar.colorSmooth = db.healthColorMode == 'curve'
    bar.colorHealth = true

    local texture = LSM:Fetch('statusbar', db.statusBarTexture or 'ExalityUI Status Bar')
    bar:SetStatusBarTexture(texture)
    EXUI.barGradient:ApplyRamp(bar, db.healthGradientMode == 'gradient', db.healthGradientDirection)
    bar.bg:SetTexture(texture)
    local unit = frame.unit or frame.__unit
    if unit then
        health.PostUpdateColor(bar, unit)
    end
    EXUI:GetModule('uf-element-execute-highlight'):UpdateNameplate(frame, unit)
end

-- Gradient end for a DB color key, for callers that color the bar themselves (preview)
health.GetGradientEnd = function(self, db, key)
    return endColor(db, key)
end
