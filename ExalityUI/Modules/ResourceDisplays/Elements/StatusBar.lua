---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub:GetLibrary('LibSharedMedia-3.0', true)

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUIResourceDisplaysCore
local RDCore = EXUI:GetModule('resource-displays-core')

---@class EXUIResourceDisplaysHelpers
local helpers = EXUI:GetModule('resource-displays-helpers')

---@class EXUIResourceDisplaysDefaults
local defaults = EXUI:GetModule('resource-displays-defaults')

---@class EXUIUnitFramesElementsShape
local ufShape = EXUI:GetModule('uf-element-shape')

local statusBar = EXUI:GetModule('resource-displays-elements-status-bar')

statusBar.ApplyInsets = function(self, statusBarFrame, parent)
    local inset = EXUI:ScalePixels(1, parent)
    statusBarFrame:ClearAllPoints()
    statusBarFrame:SetPoint('TOPLEFT', parent, 'TOPLEFT', inset, -inset)
    statusBarFrame:SetPoint('BOTTOMRIGHT', parent, 'BOTTOMRIGHT', -inset, 0)
end

statusBar.Create = function(self, frame)
    local bar = CreateFrame('StatusBar', nil, frame)
    bar:SetStatusBarTexture(EXUI.const.textures.frame.statusBar)
    bar:SetMinMaxValues(0, 100)
    bar:SetValue(0)
    self:ApplyInsets(bar, frame)
    frame.TickLines = frame.TickLines or {}

    -- Ends at the fill edge and extends back by the spell cost; clipped so it never leaves the bar.
    local costClip = CreateFrame('Frame', nil, frame)
    costClip:SetClipsChildren(true)
    costClip:SetFrameLevel(bar:GetFrameLevel() + 1)
    costClip:SetAllPoints(bar)
    costClip:Hide()
    local costBar = CreateFrame('StatusBar', nil, costClip)
    costBar:SetStatusBarTexture(EXUI.const.textures.frame.statusBar)
    costBar:SetMinMaxValues(0, 100)
    costBar:SetValue(0)
    bar:HookScript('OnSizeChanged', function(_, width)
        costBar:SetWidth(width)
    end)
    frame.CostClip = costClip
    frame.CostBar = costBar
    return bar
end

statusBar.UpdateTickMarks = function(self, frame)
    local db = frame.db
    local bar = frame.StatusBar
    if not bar then
        return
    end

    for _, line in ipairs(frame.TickLines or {}) do
        line:Hide()
    end
    wipe(frame.TickLines)

    if not db.tickMarksEnabled or not db.tickMarks then
        return
    end

    local _, max = bar:GetMinMaxValues()
    for i, threshold in ipairs(db.tickMarks) do
        local value = threshold.value or threshold
        local isPercent = threshold.isPercent
        local position = isPercent and (max * (value / 100)) or value
        if max > 0 and position > 0 and position < max then
            local line = frame.TickLines[i] or bar:CreateTexture(nil, 'OVERLAY')
            frame.TickLines[i] = line
            line:SetColorTexture(1, 1, 1, 0.6)
            line:SetSize(1, bar:GetHeight() or 16)
            local ratio = position / max
            local width = bar:GetWidth() or 100
            line:ClearAllPoints()
            line:SetPoint('BOTTOMLEFT', bar, 'BOTTOMLEFT', width * ratio, 0)
            if frame.exuiShape then
                ufShape:SetMasked(frame.exuiShape, line, frame.exuiShape.enabled)
            end
            line:Show()
        end
    end
end

statusBar.ApplyBaseColor = function(self, frame)
    local db = frame.db
    local bar = frame.StatusBar
    if not bar or self.NOCOLOR then
        return
    end

    if db.resourceColorCurveEnabled and #helpers:GetResourceColorCurvePoints(db) > 0 then
        return
    end

    if db.useClassColor then
        local _, class = UnitClass('player')
        local color = RAID_CLASS_COLORS[class]
        if color then
            bar:SetStatusBarColor(color.r, color.g, color.b, 1)
        end
    elseif db.barColor then
        bar:SetStatusBarColor(db.barColor.r, db.barColor.g, db.barColor.b, db.barColor.a)
    end
end

statusBar.Update = function(self, frame)
    local db = frame.db
    local bar = frame.StatusBar
    if not bar then
        return
    end

    self:ApplyInsets(bar, frame)

    if db.barTexture then
        bar:SetStatusBarTexture(LSM:Fetch('statusbar', db.barTexture))
    end

    helpers:ApplyReverseFill(bar, db.reverseFill)

    local costBar = frame.CostBar
    if costBar then
        local fill = bar:GetStatusBarTexture()
        local edge = db.reverseFill and 'LEFT' or 'RIGHT'
        costBar:ClearAllPoints()
        costBar:SetPoint('TOP' .. edge, fill, 'TOP' .. edge)
        costBar:SetPoint('BOTTOM' .. edge, fill, 'BOTTOM' .. edge)
        costBar:SetWidth(bar:GetWidth())
        local costTexture = db.costPredictionTexture or db.barTexture
        if costTexture then
            costBar:SetStatusBarTexture(LSM:Fetch('statusbar', costTexture))
        end
        helpers:ApplyReverseFill(costBar, not db.reverseFill)
    end

    helpers:ClearResourceBarColorCurve(bar)

    self:ApplyBaseColor(frame)
    EXUI.barGradient:Apply(bar, 'bar', function(key) return db[key] end)

    self:UpdateTickMarks(frame)
end

local DEFAULT_COST_COLOR = { r = 1, g = 1, b = 1, a = 0.5 }

local function applyCostPrediction(frame, db, max)
    local costClip = frame.CostClip
    if not costClip then
        return
    end
    local cost = frame.castCost
    if not cost then
        costClip:Hide()
        return
    end
    local costBar = frame.CostBar
    local color = db.costPredictionColor or DEFAULT_COST_COLOR
    costBar:SetStatusBarColor(color.r, color.g, color.b, color.a)
    costBar:SetMinMaxValues(0, max)
    costBar:SetValue(cost)
    costClip:Show()
end

statusBar.ApplyPowerValue = function(self, frame, current, max)
    local db = frame.db
    local bar = frame.StatusBar
    if not bar then
        return
    end

    max = max or 0
    current = current or 0
    local interpolation = helpers:GetInterpolation(db.smoothFill)
    bar:SetMinMaxValues(0, max)
    bar:SetValue(current, interpolation)
    applyCostPrediction(frame, db, max)

    if not self.NOCOLOR then
        if not helpers:ApplyBarThresholdColor(bar, db, current, max, frame.powerType) then
            self:ApplyBaseColor(frame)
        end
    end
end

statusBar.GetOptions = function(self, displayID)
    local options = {
        {
            type = 'title',
            label = 'Bar Style',
            width = 100,
        },
        {
            type = 'dropdown',
            label = 'Bar Texture',
            name = 'barTexture',
            getOptions = function()
                local list = LSM:List('statusbar')
                local options = {}
                for _, texture in pairs(list) do
                    options[texture] = texture
                end
                return options
            end,
            isTextureDropdown = true,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'barTexture')
            end,
            onChange = function(value)
                RDCore:UpdateValueForDisplay(displayID, 'barTexture', value)
                RDCore:RefreshDisplayByID(displayID)
            end,
            width = 50,
        },
        {
            type = 'spacer',
            width = 50,
        },
        {
            type = 'toggle',
            label = 'Use Class Color',
            name = 'useClassColor',
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'useClassColor')
            end,
            onChange = function(value)
                RDCore:UpdateValueForDisplay(displayID, 'useClassColor', value)
                RDCore:RefreshDisplayByID(displayID)
                optionsFields:RefreshOptionsDelayed()
            end,
            width = 50,
        },
        {
            type = 'color-picker',
            label = 'Bar Color',
            name = 'barColor',
            depends = function()
                return not RDCore:GetValueForDisplay(displayID, 'useClassColor')
            end,
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'barColor')
            end,
            onChange = function(value)
                RDCore:UpdateValueForDisplay(displayID, 'barColor', value)
                RDCore:RefreshDisplayByID(displayID)
            end,
            width = 25,
        },
        {
            type = 'toggle',
            label = 'Resource Color Curve',
            name = 'resourceColorCurveEnabled',
            tooltip = { text = 'Change the bar color with how full the resource is, using the color points below.' },
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'resourceColorCurveEnabled')
            end,
            onChange = function(value)
                RDCore:UpdateValueForDisplay(displayID, 'resourceColorCurveEnabled', value)
                if value then
                    local display = RDCore:GetDBByDisplayID(displayID)
                    local curve = defaults:EnsureResourceColorCurve(display and display.resourceColorCurve, display)
                    RDCore:UpdateValueForDisplay(displayID, 'resourceColorCurve', curve)
                end
                RDCore:RefreshDisplayByID(displayID)
                optionsFields:RefreshOptionsDelayed()
            end,
            width = 100,
        },
        {
            type = 'resource-color-curve',
            name = 'resourceColorCurve',
            width = 100,
            depends = function()
                return RDCore:GetValueForDisplay(displayID, 'resourceColorCurveEnabled')
            end,
            currentValue = function()
                local display = RDCore:GetDBByDisplayID(displayID)
                return defaults:EnsureResourceColorCurve(display and display.resourceColorCurve, display)
            end,
            onChange = function(value)
                RDCore:UpdateValueForDisplay(displayID, 'resourceColorCurve', value)
                RDCore:RefreshDisplayByID(displayID)
            end,
        },
        {
            type = 'toggle',
            label = 'Smooth Fill',
            name = 'smoothFill',
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'smoothFill') ~= false
            end,
            onChange = function(value)
                RDCore:UpdateValueForDisplay(displayID, 'smoothFill', value)
                RDCore:RefreshDisplayByID(displayID)
            end,
            width = 50,
        },
        {
            type = 'toggle',
            label = 'Reverse Fill',
            name = 'reverseFill',
            currentValue = function()
                return RDCore:GetValueForDisplay(displayID, 'reverseFill')
            end,
            onChange = function(value)
                RDCore:UpdateValueForDisplay(displayID, 'reverseFill', value)
                RDCore:RefreshDisplayByID(displayID)
            end,
            width = 50,
        },
    }
    return EXUI.utils.insertAfterField(options, 'barColor', helpers:GradientFields(displayID, 'bar', 'barTexture', function()
        if RDCore:GetValueForDisplay(displayID, 'useClassColor') then
            return EXUI.barGradient:PlayerClassColor()
        end
        return RDCore:GetValueForDisplay(displayID, 'barColor')
    end))
end
