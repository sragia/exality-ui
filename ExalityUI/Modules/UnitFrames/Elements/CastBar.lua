---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub('LibSharedMedia-3.0')

local castBar = EXUI:GetModule('uf-element-cast-bar')

---@class EXUIUnitFramesElementsShape
local shape = EXUI:GetModule('uf-element-shape')

local function applyCastBarDrawLayers(castBarFrame)
    local statusBarTexture = castBarFrame:GetStatusBarTexture()
    if statusBarTexture then
        statusBarTexture:SetDrawLayer('BORDER', 0)
    end
end

local function updatePips(element, stages)
    local elementSize = element.layoutSize
    if not stages or not elementSize then
        return
    end

    local reverseFill = element:GetReverseFill()
    local lastOffset = 0
    element.Pips = element.Pips or {}
    for stage, stageSection in next, stages do
        local offset = lastOffset + (elementSize * stageSection)
        lastOffset = offset

        local pip = element.Pips[stage]
        if not pip then
            pip = element:CreatePip(stage)
            element.Pips[stage] = pip
        end

        pip:ClearAllPoints()
        pip:Show()
        if reverseFill then
            pip:SetPoint('TOP', element, 'TOPRIGHT', -offset, 0)
            pip:SetPoint('BOTTOM', element, 'BOTTOMRIGHT', -offset, 0)
        else
            pip:SetPoint('TOP', element, 'TOPLEFT', offset, 0)
            pip:SetPoint('BOTTOM', element, 'BOTTOMLEFT', offset, 0)
        end
    end

    if element.PostUpdatePips then
        element:PostUpdatePips(stages)
    end
end

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')
---@class EXUIOptionsEditor
local editor = EXUI:GetModule('editor')

-- Possess spellcast events fire on pet/vehicle; still display player cast info.
local PLAYER_CAST_WATCH_EVENTS = {
    'UNIT_SPELLCAST_START',
    'UNIT_SPELLCAST_CHANNEL_START',
    'UNIT_SPELLCAST_EMPOWER_START',
    'UNIT_SPELLCAST_STOP',
    'UNIT_SPELLCAST_CHANNEL_STOP',
    'UNIT_SPELLCAST_EMPOWER_STOP',
    'UNIT_SPELLCAST_FAILED',
    'UNIT_SPELLCAST_INTERRUPTED',
}
local playerCastWatch = CreateFrame('Frame')
local playerCastWatchActive = false

castBar.SetPlayerCastWatch = function(self, enabled)
    enabled = enabled and true or false
    if (enabled == playerCastWatchActive) then
        return
    end
    playerCastWatchActive = enabled
    if (enabled) then
        playerCastWatch:RegisterUnitEvent('UNIT_PET', 'player')
        for _, event in ipairs(PLAYER_CAST_WATCH_EVENTS) do
            playerCastWatch:RegisterUnitEvent(event, 'pet', 'vehicle')
        end
    else
        playerCastWatch:UnregisterAllEvents()
    end
end

playerCastWatch:SetScript('OnEvent', function(_, event, unit)
    local frame = core.frames.player
    if not frame or frame.isFake or not frame.Castbar then
        return
    end
    if event == 'UNIT_PET' then
        if unit ~= 'player' then
            return
        end
        if not UnitIsPossessed('pet') and not frame.Castbar:IsShown() then
            return
        end
    else
        if not UnitIsPossessed('pet') then
            return
        end
        if unit ~= 'pet' and unit ~= 'vehicle' then
            return
        end
    end
    local handler = frame.UNIT_SPELLCAST_START
    if handler then
        handler(frame, 'UNIT_SPELLCAST_START', 'player')
    end
end)

castBar.Create = function(self, frame, unit)
    local castBarContainer = CreateFrame('Frame', '$parent_CastBar', frame)
    local castBar = CreateFrame('StatusBar', nil, castBarContainer)
    castBar.container = castBarContainer
    castBar:SetSize(200, 20)
    castBar:SetStatusBarTexture(LSM:Fetch('statusbar', 'ExalityUI Status Bar'))
    applyCastBarDrawLayers(castBar)
    castBar.PPBorder = EXUI:AddPixelPerfectBorder(castBar)

    -- Background
    local background = castBar:CreateTexture(nil, 'BACKGROUND')
    background:SetAllPoints()
    background:SetColorTexture(0, 0, 0, 0.5)
    castBar.bg = background

    -- Spark
    local spark = castBar:CreateTexture(nil, 'OVERLAY')
    spark:SetSize(1, 20)
    spark:SetBlendMode('ADD')
    spark:SetTexture(EXUI.const.textures.frame.solidBg)
    spark:SetVertexColor(1, 1, 1, 1)
    spark:SetPoint('CENTER', castBar:GetStatusBarTexture(), 'RIGHT', 0, 0)
    castBar.Spark = spark

    -- Time
    local time = castBar:CreateFontString(nil, 'OVERLAY')
    time:SetPoint('RIGHT', -(EXUI:GetBorderInset(castBar, 1, 2)), 0)
    time:SetFont(EXUI.const.fonts.DEFAULT, 12, 'OUTLINE')
    castBar.Time = time

    -- Spell Text
    local spellText = castBar:CreateFontString(nil, 'OVERLAY')
    spellText:SetPoint('LEFT', EXUI:GetBorderInset(castBar, 1, 2), 0)
    spellText:SetFont(EXUI.const.fonts.DEFAULT, 12, 'OUTLINE')
    spellText:SetWidth(300)
    spellText:SetHeight(20)
    spellText:SetJustifyH('LEFT')
    castBar.Text = spellText

    -- Icon
    local icon = castBar:CreateTexture(nil, 'ARTWORK')
    icon:SetSize(20, 20)
    icon:SetPoint('TOPLEFT', castBarContainer, 'TOPLEFT', 0, 0)
    icon:SetTexCoord(EXUI.utils.getTexCoords(1, 1, 30))
    castBar.Icon = icon


    if (frame.db.castbarAnchorToFrame) then
        castBarContainer:SetPoint(
            frame.db.castbarAnchorPoint,
            frame,
            frame.db.castbarRelativeAnchorPoint,
            frame.db.castbarXOff,
            frame.db.castbarYOff
        )
    else
        castBarContainer:SetPoint(
            frame.db.castbarAnchorPointUIParent,
            UIParent,
            frame.db.castbarRelativeAnchorPointUIParent,
            frame.db.castbarXOffUIParent,
            frame.db.castbarYOffUIParent
        )
    end
    castBar:SetPoint('BOTTOMLEFT', icon, 'BOTTOMRIGHT', 0, 0)
    castBar:SetPoint('TOPRIGHT')
    castBar:HookScript('OnShow', function(self)
        if self.container then
            self.container:Show()
        end
    end)

    castBar.CreatePip = function(self)
        local db = self.__owner.db
        local pip = CreateFrame('Frame', nil, self)
        pip:SetWidth(db.castbarEmpoweredStageWidth or 1)
        local line = pip:CreateTexture(nil, 'OVERLAY')
        line:SetAllPoints()
        line:SetBlendMode('ADD')
        line:SetTexture(EXUI.const.textures.frame.solidBg)
        line:SetVertexColor(db.castbarEmpoweredStageColor.r or 1, db.castbarEmpoweredStageColor.g or 1,
            db.castbarEmpoweredStageColor.b or 1, db.castbarEmpoweredStageColor.a or 1)
        pip.line = line
        shape:MaskPip(self, pip)

        return pip
    end
    castBar.UpdatePips = updatePips
    castBar.layoutSize = 180
    castBar.Shape = shape:CreateCastbar(castBar, castBarContainer)

    return castBar
end

castBar.Update = function(self, frame)
    local db = frame.db
    local generalDB = frame.generalDB
    local Castbar = frame.Castbar
    local container = Castbar.container

    if (not db.castbarEnable) then
        if frame.Castbar then
            frame.Castbar.ShouldShow = nil
        end
        if frame == core.frames.player then
            self:SetPlayerCastWatch(false)
        end
        frame:DisableElement('Castbar')
        return
    end

    frame:EnableElement('Castbar')
    if frame == core.frames.player then
        self:SetPlayerCastWatch(true)
        Castbar.ShouldShow = function(element, unit)
            return unit == 'player' or unit == element.__owner.__unit
        end
    end

    local iconSize = db.castbarHeight
    local containerWidth = db.castbarMatchFrameWidth and db.sizeWidth or db.castbarWidth
    EXUI:SetSize(container, containerWidth, db.castbarHeight)
    EXUI:SetSize(Castbar.Icon, iconSize, iconSize)
    Castbar.layoutSize = math.max(1, EXUI:ScalePixel(containerWidth, container) - EXUI:ScalePixel(iconSize, Castbar.Icon))
    Castbar.Time:SetFont(LSM:Fetch('font', db.castbarFont), db.castbarFontSize, db.castbarFontFlag)
    EXUI.utils.applyFontShadow(Castbar.Time, db.castbarFontShadow, db.castbarFontShadowX, db.castbarFontShadowY,
        db.castbarFontShadowColor)
    Castbar.Time:SetVertexColor(db.castbarFontColor.r, db.castbarFontColor.g, db.castbarFontColor.b,
        db.castbarFontColor.a)
    Castbar.Text:SetFont(LSM:Fetch('font', db.castbarFont), db.castbarFontSize, db.castbarFontFlag)
    EXUI.utils.applyFontShadow(Castbar.Text, db.castbarFontShadow, db.castbarFontShadowX, db.castbarFontShadowY,
        db.castbarFontShadowColor)
    Castbar.Text:SetVertexColor(db.castbarFontColor.r, db.castbarFontColor.g, db.castbarFontColor.b,
        db.castbarFontColor.a)
    Castbar.Text:SetWidth(container:GetWidth() - 50)
    Castbar.Text:SetHeight(db.castbarHeight)

    for _, pip in pairs(Castbar.Pips or {}) do
        pip:SetWidth(db.castbarEmpoweredStageWidth or 1)
        pip.line:SetVertexColor(db.castbarEmpoweredStageColor.r or 1, db.castbarEmpoweredStageColor.g or 1,
            db.castbarEmpoweredStageColor.b or 1, db.castbarEmpoweredStageColor.a or 1)
    end

    Castbar.Spark:SetVertexColor(db.castbarSparkColor.r or 1, db.castbarSparkColor.g or 1,
        db.castbarSparkColor.b or 1, db.castbarSparkColor.a or 1)
    EXUI:SetWidth(Castbar.Spark, db.castbarSparkWidth or 1)
    EXUI:SetHeight(Castbar.Spark, db.castbarHeight)

    Castbar.bg:SetColorTexture(db.castbarBackgroundColor.r, db.castbarBackgroundColor.g, db.castbarBackgroundColor.b,
        db.castbarBackgroundColor.a)
    Castbar.PPBorder:SetBorderColor(
        db.castbarBackgroundBorderColor.r,
        db.castbarBackgroundBorderColor.g,
        db.castbarBackgroundBorderColor.b,
        db.castbarBackgroundBorderColor.a
    )
    Castbar:SetStatusBarColor(
        db.castbarForegroundColor.r,
        db.castbarForegroundColor.g,
        db.castbarForegroundColor.b,
        db.castbarForegroundColor.a
    )

    local statusBarTexture = db.overrideStatusBarTexture ~= '' and db.overrideStatusBarTexture or
        generalDB.statusBarTexture

    Castbar:SetStatusBarTexture(LSM:Fetch('statusbar', statusBarTexture))
    applyCastBarDrawLayers(Castbar)
    local gradientDB = db.overrideBarGradient and db or generalDB
    EXUI.barGradient:Apply(Castbar, 'castbar', function(key) return gradientDB[key] end)
    shape:UpdateCastbar(frame)

    container:ClearAllPoints()
    if (db.castbarAnchorToFrame) then
        EXUI:SetPoint(container,
            db.castbarAnchorPoint,
            frame,
            db.castbarRelativeAnchorPoint,
            db.castbarXOff,
            db.castbarYOff)
    else
        EXUI:SetPoint(container,
            db.castbarAnchorPointUIParent,
            UIParent,
            db.castbarRelativeAnchorPointUIParent,
            db.castbarXOffUIParent,
            db.castbarYOffUIParent
        )
    end
    EXUI:SnapFrameToPixels(container)
    Castbar.PPBorder:SetBorderThickness(1)

    self:UpdateMover(frame)

    if (frame:IsElementPreviewEnabled('castbar') and not Castbar:IsShown()) then
        local dur = C_DurationUtil.CreateDuration()
        dur:SetTimeFromStart(GetTime(), 12)
        Castbar.isPreview = true
        if (not Castbar.BAKOnUpdate) then
            Castbar.BAKOnUpdate = Castbar:GetScript('OnUpdate')
            Castbar:SetScript('OnUpdate', function(self, elapsed)
                local durationObject = self:GetTimerDuration() -- can be nil
                if (durationObject) then
                    self.Time:SetFormattedText('%.1f', durationObject:GetRemainingDuration())
                end
            end)
        end
        Castbar:SetTimerDuration(dur, Castbar.smoothing or Enum.StatusBarInterpolation.Immediate,
            Enum.StatusBarTimerDirection.ElapsedTime)
        Castbar.Text:SetText('Preview Spell')
        Castbar.Icon:SetTexture(656176)
        Castbar.Spark:Show()
        Castbar:Show()
    elseif (not frame:IsElementPreviewEnabled('castbar') and Castbar.isPreview) then
        Castbar:Hide()
        Castbar:SetScript('OnUpdate', Castbar.BAKOnUpdate)
        Castbar.BAKOnUpdate = nil
        Castbar.isPreview = false
    end
end

castBar.UpdateMover = function(self, baseFrame)
    local container = baseFrame.Castbar.container
    if (not baseFrame.db.castbarEnable) then
        if (editor:IsFrameRegistered(container)) then
            editor:UnregisterFrameForEditor(container)
        end
        return
    end

    if (not editor:IsFrameRegistered(container) and not baseFrame.db.castbarAnchorToFrame) then
        local label = EXUI.utils.capitalize(baseFrame.__unit)

        editor:RegisterFrameForEditor(container, label .. ' Cast Bar', function(frame)
            local point, _, relativePoint, xOfs, yOfs = frame:GetPoint(1)
            core:UpdateValueForUnit(baseFrame.__unit, 'castbarAnchorPointUIParent', point)
            core:UpdateValueForUnit(baseFrame.__unit, 'castbarRelativeAnchorPointUIParent', relativePoint)
            core:UpdateValueForUnit(baseFrame.__unit, 'castbarXOffUIParent', xOfs)
            core:UpdateValueForUnit(baseFrame.__unit, 'castbarYOffUIParent', yOfs)
            core:UpdateFrameForUnit(baseFrame.__unit)
        end)
    elseif (editor:IsFrameRegistered(container) and baseFrame.db.castbarAnchorToFrame) then
        editor:UnregisterFrameForEditor(container)
    end
end
