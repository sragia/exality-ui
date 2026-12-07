---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub('LibSharedMedia-3.0')

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

local power = EXUI:GetModule('uf-element-power')

power.Create = function(self, frame)
    local power = CreateFrame('StatusBar', '$parent_Power', frame)
    power:SetStatusBarTexture(LSM:Fetch('statusbar', 'ExalityUI Status Bar'))
    -- Background
    local background = power:CreateTexture(nil, 'BACKGROUND')
    background:SetTexture(LSM:Fetch('statusbar', 'ExalityUI Status Bar'))
    background:SetVertexColor(0, 0, 0, 1)
    background:SetAllPoints()
    background.multiplier = 0.2
    power.bg = background
    power.smoothing = Enum.StatusBarInterpolation.ExponentialEaseOut

    -- Options
    power.colorPower = true
    power.PostUpdateColor = self.PostUpdateColor

    return power
end

power.PostUpdateColor = function(self, unit, color)
    if EXUI.barGradient:IsActive(self) then
        EXUI.barGradient:SetEndColor(self, core:GetGradientEnd(color))
    end
end

power.Update = function(self, frame)
    local db = frame.db
    local generalDB = frame.generalDB
    local powerBar = frame.Power
    if (not db.powerEnable) then
        core:DisableElementForFrame(frame, 'Power')
        return
    end
    core:EnableElementForFrame(frame, 'Power')
    local insetLeft, insetRight = EXUI:GetModule('uf-element-portrait'):GetBarInsets(frame)
    powerBar:ClearAllPoints()
    if db.powerOrientation == 'VERTICAL' then
        powerBar:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', -insetRight, 0)
        powerBar:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -insetRight, 0)
        powerBar:SetWidth(db.powerHeight)
    else
        powerBar:SetPoint('BOTTOMLEFT', frame, 'BOTTOMLEFT', insetLeft, 0)
        powerBar:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -insetRight, 0)
        powerBar:SetHeight(db.powerHeight)
    end
    EXUI:GetModule('uf-element-health'):ApplyOrientation(powerBar, db.powerOrientation, db.powerReverseFill)
    local statusBarTexture = db.overrideStatusBarTexture ~= '' and db.overrideStatusBarTexture or
        generalDB.statusBarTexture
    powerBar:SetStatusBarTexture(LSM:Fetch('statusbar', statusBarTexture))
    local fillDB = db.overrideBarGradient and db or generalDB
    EXUI.barGradient:ApplyRamp(powerBar, fillDB.powerGradientMode == 'gradient', fillDB.powerGradientDirection)
    powerBar.bg:SetTexture(LSM:Fetch('statusbar', core:GetBackgroundTexture(frame, statusBarTexture)))

    powerBar:SetFrameLevel(frame.Health:GetFrameLevel() + 5)
end
