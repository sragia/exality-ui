---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub('LibSharedMedia-3.0')

local healthPrediction = EXUI:GetModule('uf-element-healthprediction')

healthPrediction.Create = function(self, frame)
    local health = frame.Health

    local damageAbsorb = CreateFrame('StatusBar', '$parent_DamageAbsorb', health)
    damageAbsorb:SetPoint('TOP')
    damageAbsorb:SetPoint('BOTTOM')
    damageAbsorb:SetPoint('LEFT', health:GetStatusBarTexture(), 'RIGHT')
    damageAbsorb:SetWidth(200)
    damageAbsorb:SetFrameLevel(health:GetFrameLevel() + 1)
    damageAbsorb:SetMinMaxValues(0, 1)
    damageAbsorb:SetValue(0)

    local overDamageAbsorbIndicator = frame.ElementFrame:CreateTexture(nil, 'OVERLAY')
    overDamageAbsorbIndicator:SetPoint('TOP')
    overDamageAbsorbIndicator:SetPoint('BOTTOM')
    overDamageAbsorbIndicator:SetPoint('LEFT', health, 'RIGHT', -4, 0)
    overDamageAbsorbIndicator:SetWidth(10)
    overDamageAbsorbIndicator:SetAlpha(0)

    local healAbsorb = CreateFrame('StatusBar', '$parent_HealAbsorb', health)
    healAbsorb:SetPoint('TOP')
    healAbsorb:SetPoint('BOTTOM')
    healAbsorb:SetPoint('RIGHT', health:GetStatusBarTexture())
    healAbsorb:SetWidth(200)
    healAbsorb:SetReverseFill(true)
    healAbsorb:SetFrameLevel(health:GetFrameLevel() + 1)
    healAbsorb:SetMinMaxValues(0, 1)
    healAbsorb:SetValue(0)

    local overHealAbsorbIndicator = frame.ElementFrame:CreateTexture(nil, 'OVERLAY')
    overHealAbsorbIndicator:SetPoint('TOP')
    overHealAbsorbIndicator:SetPoint('BOTTOM')
    overHealAbsorbIndicator:SetPoint('RIGHT', health, 'LEFT')
    overHealAbsorbIndicator:SetWidth(10)
    overHealAbsorbIndicator:SetAlpha(0)

    health.DamageAbsorb = damageAbsorb
    health.OverDamageAbsorbIndicator = overDamageAbsorbIndicator
    health.HealAbsorb = healAbsorb
    health.OverHealAbsorbIndicator = overHealAbsorbIndicator

    return {
        DamageAbsorbOriginal = damageAbsorb,
        OverDamageAbsorbIndicatorOriginal = overDamageAbsorbIndicator,
        HealAbsorbOriginal = healAbsorb,
        OverHealAbsorbIndicatorOriginal = overHealAbsorbIndicator,
    }
end

local INDICATOR_SIZE = 10
local INDICATOR_OVERLAP = { LEFT = -4, RIGHT = 4, BOTTOM = -4, TOP = 4 }

local function SetLength(region, isVertical, length)
    if isVertical then
        region:SetHeight(length)
    else
        region:SetWidth(length)
    end
end

local function setWidget(health, key, original, enabled)
    if enabled then
        if not health[key] then
            health[key] = original
        end
        health[key]:Show()
    elseif health[key] then
        health[key]:Hide()
        health[key] = nil
    end
end

healthPrediction.Update = function(self, frame)
    local generalDB = frame.generalDB
    local db = frame.db
    local health = frame.Health
    local originals = frame.HealthPrediction

    local dmgAbsorbShowAt = db.damageAbsorbShowAt or 'AS_EXTENSION'
    local dmgAbsorbEnable = db.damageAbsorbEnable == nil or db.damageAbsorbEnable
    local dmgAbsorbShowOverIndicator = db.damageAbsorbShowOverIndicator == nil or db.damageAbsorbShowOverIndicator
    local healAbsorbEnable = db.healAbsorbEnable == nil or db.healAbsorbEnable
    local healAbsorbShowOverIndicator = db.healAbsorbShowOverIndicator == nil or db.healAbsorbShowOverIndicator

    setWidget(health, 'DamageAbsorb', originals.DamageAbsorbOriginal, dmgAbsorbEnable)
    setWidget(
        health,
        'OverDamageAbsorbIndicator',
        originals.OverDamageAbsorbIndicatorOriginal,
        dmgAbsorbEnable and dmgAbsorbShowOverIndicator and dmgAbsorbShowAt == 'AS_EXTENSION'
    )
    setWidget(health, 'HealAbsorb', originals.HealAbsorbOriginal, healAbsorbEnable)
    setWidget(
        health,
        'OverHealAbsorbIndicator',
        originals.OverHealAbsorbIndicatorOriginal,
        healAbsorbEnable and healAbsorbShowOverIndicator
    )

    local startSide, endSide, crossA, crossB, isVertical = EXUI:GetModule('uf-element-health'):GetFillSides(frame)
    local reverseFill = db.barReverseFill and true or false
    local fillTexture = health:GetStatusBarTexture()
    local barLength = isVertical and db.sizeHeight or db.sizeWidth

    if dmgAbsorbEnable and health.DamageAbsorb then
        local damageAbsorb = health.DamageAbsorb
        local damageAbsorbTexture = db.overrideDamageAbsorbTexture ~= '' and db.overrideDamageAbsorbTexture
            or generalDB.damageAbsorbTexture
        damageAbsorb:SetStatusBarTexture(LSM:Fetch('statusbar', damageAbsorbTexture))
        EXUI:GetModule('uf-element-health'):ApplyOrientation(damageAbsorb, db.barOrientation, reverseFill)
        SetLength(damageAbsorb, isVertical, barLength)
        if db.useCustomHealthAbsorbsColor then
            damageAbsorb:SetStatusBarColor(
                db.damageAbsorbColor.r,
                db.damageAbsorbColor.g,
                db.damageAbsorbColor.b,
                db.damageAbsorbColor.a
            )
        else
            damageAbsorb:SetStatusBarColor(
                generalDB.damageAbsorbColor.r,
                generalDB.damageAbsorbColor.g,
                generalDB.damageAbsorbColor.b,
                generalDB.damageAbsorbColor.a
            )
        end

        damageAbsorb:ClearAllPoints()
        damageAbsorb:SetPoint(crossA)
        damageAbsorb:SetPoint(crossB)
        if dmgAbsorbShowAt == 'AS_EXTENSION' then
            damageAbsorb:SetPoint(startSide, fillTexture, endSide)
            health.damageAbsorbClampMode = Enum.UnitDamageAbsorbClampMode.MissingHealth
        elseif dmgAbsorbShowAt == 'AT_END' then
            damageAbsorb:SetPoint(endSide, fillTexture, endSide)
            health.damageAbsorbClampMode = Enum.UnitDamageAbsorbClampMode.MaximumHealth
            damageAbsorb:SetReverseFill(not reverseFill)
        elseif dmgAbsorbShowAt == 'AT_START' then
            damageAbsorb:SetPoint(startSide, fillTexture, startSide)
            health.damageAbsorbClampMode = Enum.UnitDamageAbsorbClampMode.MaximumHealth
        end

        if health.values then
            health.values:SetDamageAbsorbClampMode(health.damageAbsorbClampMode)
        end
    end

    if health.OverDamageAbsorbIndicator then
        local indicator = health.OverDamageAbsorbIndicator
        local offset = INDICATOR_OVERLAP[startSide]
        indicator:ClearAllPoints()
        indicator:SetPoint(crossA)
        indicator:SetPoint(crossB)
        indicator:SetPoint(startSide, health, endSide, isVertical and 0 or offset, isVertical and offset or 0)
        SetLength(indicator, isVertical, INDICATOR_SIZE)
    end

    if healAbsorbEnable and health.HealAbsorb then
        local healAbsorb = health.HealAbsorb
        local healAbsorbTexture = db.overrideHealAbsorbTexture ~= '' and db.overrideHealAbsorbTexture
            or generalDB.healAbsorbTexture
        healAbsorb:SetStatusBarTexture(LSM:Fetch('statusbar', healAbsorbTexture))
        EXUI:GetModule('uf-element-health'):ApplyOrientation(healAbsorb, db.barOrientation, not reverseFill)
        SetLength(healAbsorb, isVertical, barLength)
        healAbsorb:ClearAllPoints()
        healAbsorb:SetPoint(crossA)
        healAbsorb:SetPoint(crossB)
        healAbsorb:SetPoint(endSide, fillTexture, endSide)
        if db.useCustomHealthAbsorbsColor then
            healAbsorb:SetStatusBarColor(
                db.healAbsorbColor.r,
                db.healAbsorbColor.g,
                db.healAbsorbColor.b,
                db.healAbsorbColor.a
            )
        else
            healAbsorb:SetStatusBarColor(
                generalDB.healAbsorbColor.r,
                generalDB.healAbsorbColor.g,
                generalDB.healAbsorbColor.b,
                generalDB.healAbsorbColor.a
            )
        end
    end

    if health.OverHealAbsorbIndicator then
        local indicator = health.OverHealAbsorbIndicator
        indicator:ClearAllPoints()
        indicator:SetPoint(crossA)
        indicator:SetPoint(crossB)
        indicator:SetPoint(endSide, health, startSide)
        SetLength(indicator, isVertical, INDICATOR_SIZE)
    end

    if health.ForceUpdate then
        health:ForceUpdate()
    end
end
