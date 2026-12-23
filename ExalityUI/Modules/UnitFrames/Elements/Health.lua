---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub('LibSharedMedia-3.0')


---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

local health = EXUI:GetModule('uf-element-health')

health.Create = function(self, frame)
    local health = CreateFrame('StatusBar', '$parent_Health', frame, 'BackdropTemplate')
    health:SetAllPoints()
    health:SetStatusBarTexture(LSM:Fetch('statusbar', 'ExalityUI Status Bar'))
    health.PostUpdate = self.PostUpdate
    health.PostUpdateColor = self.PostUpdateColor

    -- Background
    local background = health:CreateTexture(nil, 'BACKGROUND')
    background:SetTexture(LSM:Fetch('statusbar', 'ExalityUI Status Bar'))
    background:SetAllPoints()
    background.multiplier = 0.2
    health.bg = background
    health.smoothing = Enum.StatusBarInterpolation.ExponentialEaseOut

    return health
end

local function resolveHealthColorSettings(baseFrame)
    local generalDB = baseFrame.generalDB
    local db = baseFrame.db
    local cache = baseFrame._healthColorCache
    if not cache then
        cache = {}
        baseFrame._healthColorCache = cache
    end

    local isOverriden = db.overrideHealthColor
    local colorDB = isOverriden and db or generalDB
    local customEnd = colorDB.customHealthColorGradientEnd or EXUI.barGradient:DefaultEnd(colorDB.customHealthColor)
    cache.customEnd = CreateColor(customEnd.r, customEnd.g, customEnd.b, customEnd.a or 1)
    local fillDB = db.overrideBarGradient and db or generalDB
    local backdrop = colorDB.customBackdropColor
    cache.backdropOrientation, cache.backdropStart, cache.backdropEnd = EXUI.barGradient:GetTextureGradient(
        fillDB.healthGradientDirection,
        { r = backdrop.r, g = backdrop.g, b = backdrop.b, a = 1 },
        colorDB.customBackdropColorGradientEnd or EXUI.barGradient:DefaultEnd(backdrop))
    if isOverriden then
        cache.useCustomColor = db.useCustomHealthColor
        cache.useSmoothHealthColor = db.useSmoothHealthColor
        cache.customColor = db.customHealthColor
        cache.useCustomBackdropColor = db.useCustomBackdropColor
        cache.customBackdropColor = db.customBackdropColor
        cache.useClassColoredBackdrop = db.useClassColoredBackdrop
    else
        cache.useCustomColor = generalDB.useCustomHealthColor
        cache.useSmoothHealthColor = generalDB.useSmoothHealthColor
        cache.customColor = generalDB.customHealthColor
        cache.useCustomBackdropColor = generalDB.useCustomBackdropColor
        cache.customBackdropColor = generalDB.customBackdropColor
        cache.useClassColoredBackdrop = generalDB.useClassColoredBackdrop
    end
    cache.valid = true
    return cache
end

health.PostUpdate = function(self, unit, cur, max)
    EXUI:GetModule('uf-element-execute-highlight'):UpdateUnitFrame(self:GetParent(), unit, cur, max)
end

health.PostUpdateColor = function(self, unit, color)
    local baseFrame = self:GetParent()
    local cache = baseFrame._healthColorCache
    if not cache or not cache.valid then
        cache = resolveHealthColorSettings(baseFrame)
    end

    local barColor, gradientEnd = color, nil
    if (cache.useCustomColor and not cache.useSmoothHealthColor) then
        local customColor = cache.customColor
        if (UnitIsConnected(unit)) then
            self:SetStatusBarColor(customColor.r, customColor.g, customColor.b)
            gradientEnd = cache.customEnd
        elseif (color) then
            self:SetStatusBarColor(color:GetRGB())
        end
    end

    if (cache.useCustomBackdropColor) then
        local customBackdropColor = cache.customBackdropColor
        if EXUI.barGradient:IsActive(self) then
            self.bg:SetGradient(cache.backdropOrientation, cache.backdropStart, cache.backdropEnd)
        else
            self.bg:SetVertexColor(customBackdropColor.r, customBackdropColor.g, customBackdropColor.b)
        end
    elseif (cache.useClassColoredBackdrop and color) then
        if (cache.useSmoothHealthColor) then
            if (UnitIsPlayer(unit) or UnitInPartyIsAI(unit)) then
                local _, class = UnitClass(unit)
                color = self.__owner.colors.class[class]
            elseif (UnitReaction(unit, 'player')) then
                color = self.__owner.colors.reaction[UnitReaction(unit, 'player')]
            end
        end
        self.bg:SetVertexColor(color:GetRGB())
    end

    if EXUI.barGradient:IsActive(self) then
        gradientEnd = gradientEnd or core:GetGradientEnd(barColor)
        if not gradientEnd and self.colorSmooth and core.healthEndCurve then
            gradientEnd = self.values:EvaluateCurrentHealthPercent(core.healthEndCurve)
        end
        EXUI.barGradient:SetEndColor(self, gradientEnd)
    end

    EXUI:GetModule('uf-element-shape'):RefreshBorderColor(baseFrame)
end

health.ApplyOrientation = function(self, bar, orientation, reverseFill)
    local isVertical = orientation == 'VERTICAL'
    bar:SetOrientation(isVertical and 'VERTICAL' or 'HORIZONTAL')
    bar:SetRotatesTexture(isVertical)
    bar:SetReverseFill(reverseFill and true or false)
end

-- Sides along the fill direction: where the fill starts, where it grows towards and the two cross sides
health.GetFillSides = function(self, frame)
    local db = frame.db
    if db.barOrientation == 'VERTICAL' then
        if db.barReverseFill then
            return 'TOP', 'BOTTOM', 'LEFT', 'RIGHT', true
        end
        return 'BOTTOM', 'TOP', 'LEFT', 'RIGHT', true
    end
    if db.barReverseFill then
        return 'RIGHT', 'LEFT', 'TOP', 'BOTTOM', false
    end
    return 'LEFT', 'RIGHT', 'TOP', 'BOTTOM', false
end

health.Update = function(self, frame)
    local db = frame.db
    local generalDB = frame.generalDB
    local health = frame.Health

    resolveHealthColorSettings(frame)

    local useSmoothHealthColor = generalDB.useSmoothHealthColor
    if (db.overrideHealthColor) then
        useSmoothHealthColor = db.useSmoothHealthColor
    end

    if (useSmoothHealthColor) then
        health.colorSmooth = true
        health.colorDisconnected = true
        health.colorTapping = true
        health.colorClass = false
        health.colorReaction = false
    else
        health.colorSmooth = false
        health.colorDisconnected = true
        health.colorTapping = true
        health.colorClass = true
        health.colorReaction = true
    end

    local insetLeft, insetRight = EXUI:GetModule('uf-element-portrait'):GetBarInsets(frame)
    health:ClearAllPoints()
    health:SetPoint('TOPLEFT', frame, 'TOPLEFT', insetLeft, 0)
    health:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -insetRight, 0)
    self:ApplyOrientation(health, db.barOrientation, db.barReverseFill)

    health.bg.multiplier = generalDB.useClassColoredBackdrop and 1 or 0.2
    local statusBarTexture = db.overrideStatusBarTexture ~= '' and db.overrideStatusBarTexture or
        generalDB.statusBarTexture

    health:SetStatusBarTexture(LSM:Fetch('statusbar', statusBarTexture))
    local fillDB = db.overrideBarGradient and db or generalDB
    EXUI.barGradient:ApplyRamp(health, fillDB.healthGradientMode == 'gradient', fillDB.healthGradientDirection)
    health.bg:SetTexture(LSM:Fetch('statusbar', EXUI:GetModule('uf-core'):GetBackgroundTexture(frame, statusBarTexture)))
    EXUI:GetModule('uf-element-execute-highlight'):UpdateUnitFrame(frame)
end
