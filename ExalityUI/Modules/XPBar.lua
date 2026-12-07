---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIData
local data = EXUI:GetModule('data')

---@class EXUIOptionsController
local optionsController = EXUI:GetModule('options-controller')

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUIOptionsEditor
local editor = EXUI:GetModule('editor')

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

---@class EXUIUnitFramesElementsShape
local ufShape = EXUI:GetModule('uf-element-shape')

local LSM = LibStub:GetLibrary("LibSharedMedia-3.0", true)

local SPARK_WIDTH = 50
local SPARK_LIGHTEN = 0.2
local SPARK_MIN_ALPHA = 0.6
local SHADOW_WIDTH = 16
local SHADOW_OVERLAP = 6
local SHADOW_ALPHA = 0.6
local UNDERLAP = 20

local function CreateSpark(bar)
    local spark = bar:CreateTexture(nil, 'OVERLAY')
    spark:SetTexture(EXUI.const.textures.frame.solidBg)
    spark:SetWidth(SPARK_WIDTH)
    spark:SetPoint('TOPRIGHT', bar:GetStatusBarTexture(), 'TOPRIGHT', 0, 0)
    spark:SetPoint('BOTTOMRIGHT', bar:GetStatusBarTexture(), 'BOTTOMRIGHT', 0, 0)
    return spark
end

local function SetSparkColor(spark, r, g, b, a)
    spark:SetGradient('HORIZONTAL', CreateColor(r, g, b, 0), CreateColor(r, g, b, a))
end

local function SetLightenedSparkColor(spark, color)
    local r = color.r + (1 - color.r) * SPARK_LIGHTEN
    local g = color.g + (1 - color.g) * SPARK_LIGHTEN
    local b = color.b + (1 - color.b) * SPARK_LIGHTEN
    SetSparkColor(spark, r, g, b, math.max(color.a, SPARK_MIN_ALPHA))
end

-----------------------------------

---@class EXUIXPBarModule
local xpBar = EXUI:GetModule('xp-bar')

xpBar.frame = nil
xpBar.EVENTS = {
    'PLAYER_ENTERING_WORLD',
    'QUEST_LOG_UPDATE',
    'UNIT_QUEST_LOG_CHANGED',
    'PLAYER_XP_UPDATE',
    'PLAYER_LEVEL_UP',
    'UPDATE_EXHAUSTION',
    'UPDATE_EXPANSION_LEVEL',
    'TIME_PLAYED_MSG',
    'ENABLE_XP_GAIN',
    'DISABLE_XP_GAIN',
    'UPDATE_FACTION',
    'MAJOR_FACTION_RENOWN_LEVEL_CHANGED'
}

xpBar.ticker = nil
xpBar.maxLevel = 0
xpBar.startTime = time()
xpBar.repStartTime = time()
xpBar.repLevelStartTime = time()
xpBar.timePlayedThisLevelReq = 0
xpBar.inReputationMode = false
xpBar.values = {
    currentXP = UnitXP('player'),
    maxXP = UnitXPMax('player'),
    currentLevel = UnitLevel('player'),
    gainedXP = 0,
    xpPerHour = 0,
    timePlayedThisLevel = 0,
    completedQuestXP = 0,
    restedXP = GetXPExhaustion() or 0,
    currentRep = 0,
    maxRep = 0,
    gainedRep = 0,
    repPerHour = 0,
    repFactionID = nil,
    repStandingLevel = nil,
    repLevelText = '',
}

local function GetStandingLabel(reaction)
    if not reaction then
        return ''
    end
    if GetText then
        return GetText('FACTION_STANDING_LABEL' .. reaction, UnitSex('player')) or ''
    end
    return _G['FACTION_STANDING_LABEL' .. reaction] or ''
end

xpBar.Init = function(self)
    self.Data:UpdateDefaults({
        enable = false,
        width = 600,
        height = 40,
        anchorPoint = 'TOP',
        relativeAnchor = 'TOP',
        xOffset = 0,
        yOffset = -60,
        font = 'DMSans',
        fontSize = 12,
        fontFlag = 'OUTLINE',
        barTexture = 'ExalityUI Status Bar',
        showAtMaxLevel = false,
        showWatchedReputation = false,
        xpBarColor = { r = 1, g = 210 / 255, b = 0, a = 1 },
        restedBarColor = { r = 0, g = 162 / 255, b = 1, a = 0.2 },
        completedQuestBarColor = { r = 1, g = 72 / 255, b = 0, a = 1 },
        sparkColor = { r = 1, g = 1, b = 1, a = 1 },
        style = styles.NONE,
    })
    optionsController:RegisterModule(self)

    styles:RegisterCallback(function()
        if self.frame and self.Data:GetValue('enable') then
            self:ApplyShape()
        end
    end)
    styles:RegisterTarget('xp-bar', {
        label = 'XP Bar',
        order = 30,
        get = function() return self.Data:GetValue('style') end,
        set = function(styleID)
            self.Data:SetValue('style', styleID)
            if self.frame and self.Data:GetValue('enable') then
                self:ApplyShape()
            end
        end,
    })
    self.maxLevel = GetMaxLevelForExpansionLevel(GetExpansionLevel())
    if (self.Data:GetValue('enable')) then
        self:Enable()
    else
        self:Disable()
    end

    C_Timer.After(1, function()
        self:Configure()
    end)
end

xpBar.GetName = function(self)
    return 'XP Bar'
end

xpBar.GetCategory = function(self)
    return 'Quality of Life'
end

xpBar.GetOrder = function(self)
    return 20
end

xpBar.GetProfileExportSpec = function(self)
    return { id = 'xp-bar', keys = { 'xpBar' } }
end

xpBar.GetOptions = function(self)
    local strataFields = EXUI.utils.frameStrataFields(function(key)
        return self.Data:GetValue(key)
    end, function(key, value)
        self.Data:SetValue(key, value)
        self:Configure()
    end, {
        depends = function()
            return self.Data:GetValue('enable')
        end,
    })
    local fields = {
        {
            type = 'toggle',
            label = 'Enable',
            name = 'enable',
            onChange = function(value)
                self.Data:SetValue('enable', value)
                optionsFields:RefreshOptions()
                if (value) then
                    self:Enable()
                else
                    self:Disable()
                end
            end,
            currentValue = function()
                return self.Data:GetValue('enable')
            end,
            width = 100
        },
        {
            type = 'toggle',
            label = 'Show At Max Level',
            name = 'showAtMaxLevel',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            onChange = function(value)
                self.Data:SetValue('showAtMaxLevel', value)
                self:HandleVisibility()
            end,
            currentValue = function()
                return self.Data:GetValue('showAtMaxLevel')
            end,
            width = 50
        },
        {
            type = 'toggle',
            label = 'Show Watched Reputation',
            name = 'showWatchedReputation',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            onChange = function(value)
                self.Data:SetValue('showWatchedReputation', value)
                self:HandleVisibility()
                if self.frame and self.frame:IsShown() then
                    self:Update('FORCE')
                end
            end,
            currentValue = function()
                return self.Data:GetValue('showWatchedReputation')
            end,
            width = 50
        },
        {
            type = 'title',
            label = 'Size & Position',
            width = 100,
        },
        {
            type = 'range',
            label = 'Width',
            name = 'width',
            min = 1,
            max = 1000,
            step = 1,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('width')
            end,
            onChange = function(value)
                self.Data:SetValue('width', value)
                self:Configure()
            end,
            width = 20
        },
        {
            type = 'range',
            label = 'Height',
            name = 'height',
            min = 1,
            max = 100,
            step = 1,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('height')
            end,
            onChange = function(value)
                self.Data:SetValue('height', value)
                self:Configure()
            end,
            width = 20
        },
        {
            type = 'spacer',
            width = 60,
            depends = function()
                return self.Data:GetValue('enable')
            end,
        },
        {
            type = 'anchor-point',
            label = 'Anchor Point',
            name = 'anchorPoint',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('anchorPoint')
            end,
            onChange = function(value)
                self.Data:SetValue('anchorPoint', value)
                self:Configure()
            end,
            width = 23
        },
        {
            type = 'anchor-point',
            label = 'Relative Anchor Point',
            name = 'relativeAnchor',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('relativeAnchor')
            end,
            onChange = function(value)
                self.Data:SetValue('relativeAnchor', value)
                self:Configure()
            end,
            width = 23
        },
        {
            type = 'spacer',
            width = 54
        },
        {
            type = 'range',
            label = 'X Offset',
            name = 'xOffset',
            min = -1000,
            max = 1000,
            step = 1,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('xOffset')
            end,
            onChange = function(value)
                self.Data:SetValue('xOffset', value)
                self:Configure()
            end,
            width = 23
        },
        {
            type = 'range',
            label = 'Y Offset',
            name = 'yOffset',
            min = -1000,
            max = 1000,
            step = 1,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('yOffset')
            end,
            onChange = function(value)
                self.Data:SetValue('yOffset', value)
                self:Configure()
            end,
            width = 23
        },
        {
            type = 'spacer',
            width = 54
        },
        strataFields[1],
        strataFields[2],
        {
            type = 'spacer',
            width = 10,
            depends = function()
                return self.Data:GetValue('enable')
            end,
        },
        {
            type = 'title',
            label = 'Style',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            width = 100,
        },
        {
            type = 'dropdown',
            label = 'Font',
            name = 'font',
            getOptions = function()
                local fonts = LSM:List('font')
                local options = {}
                for _, font in ipairs(fonts) do
                    options[font] = font
                end
                return options
            end,
            isFontDropdown = true,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('font')
            end,
            onChange = function(value)
                self.Data:SetValue('font', value)
                self:Configure()
            end,
            width = 20
        },
        {
            type = 'range',
            label = 'Font Size',
            name = 'fontSize',
            min = 1,
            max = 40,
            step = 1,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('fontSize')
            end,
            onChange = function(value)
                self.Data:SetValue('fontSize', value)
                self:Configure()
            end,
            width = 20
        },
        {
            type = 'dropdown',
            label = 'Font Flag',
            name = 'fontFlag',
            getOptions = function()
                return EXUI.const.fontFlags
            end,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('fontFlag')
            end,
            onChange = function(value)
                self.Data:SetValue('fontFlag', value)
                self:Configure()
            end,
            width = 20
        },
        {
            type = 'dropdown',
            label = 'Bar Texture',
            name = 'barTexture',
            isTextureDropdown = true,
            getOptions = function()
                local options = {}
                for _, texture in ipairs(LSM:List('statusbar')) do
                    options[texture] = texture
                end
                return options
            end,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('barTexture')
            end,
            onChange = function(value)
                self.Data:SetValue('barTexture', value)
                self:Configure()
            end,
            width = 40
        },
        {
            type = 'color-picker',
            name = 'xpBarColor',
            label = 'XP Bar Color',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('xpBarColor')
            end,
            onChange = function(value)
                self.Data:SetValue('xpBarColor', value)
                self:Configure()
            end,
            width = 16
        },
        {
            type = 'color-picker',
            name = 'restedBarColor',
            label = 'Rested Bar Color',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('restedBarColor')
            end,
            onChange = function(value)
                self.Data:SetValue('restedBarColor', value)
                self:Configure()
            end,
            width = 16
        },
        {
            type = 'color-picker',
            name = 'completedQuestBarColor',
            label = 'Completed Quest Bar Color',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('completedQuestBarColor')
            end,
            onChange = function(value)
                self.Data:SetValue('completedQuestBarColor', value)
                self:Configure()
            end,
            width = 22
        },
        {
            type = 'color-picker',
            name = 'sparkColor',
            label = 'Spark Color',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('sparkColor')
            end,
            onChange = function(value)
                self.Data:SetValue('sparkColor', value)
                self:UpdateSparkColors()
            end,
            width = 16
        },
        {
            type = 'spacer',
            width = 30,
            depends = function()
                return self.Data:GetValue('enable')
            end,
        },
        {
            type = 'dropdown',
            label = 'Bar Style',
            name = 'style',
            getOptions = function()
                return styles:GetDropdownOptions()
            end,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('style')
            end,
            onChange = function(value)
                self.Data:SetValue('style', value)
                self:ApplyShape()
            end,
            width = 40
        },
        {
            type = 'button',
            label = 'Manage Styles',
            name = 'manageStyles',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            onClick = function()
                EXUI:GetModule('styles-options'):Open()
            end,
            width = 20
        },
    }
    EXUI.utils.spreadTable(fields, EXUI.barGradient:Fields('xpBar',
        function(key) return self.Data:GetValue(key) end,
        function(key, value) self.Data:SetValue(key, value) end,
        {
            label = 'XP Bar Fill',
            texture = function() return self.Data:GetValue('barTexture') end,
            previewColor = function() return self.Data:GetValue('xpBarColor') end,
            depends = function() return self.Data:GetValue('enable') end,
            onChange = function() self:Configure() end,
            refreshOptions = function() optionsFields:RefreshOptions() end,
        }))
    return EXUI.utils.insertAfterField(fields, 'barTexture', EXUI.utils.fontShadowFields(
        'font',
        function(key)
            return self.Data:GetValue(key)
        end,
        function(key, value)
            self.Data:SetValue(key, value)
            self:Configure()
        end,
        25,
        function()
            optionsFields:RefreshOptions()
        end,
        {
            depends = function()
                return self.Data:GetValue('enable')
            end,
            fillRow = true,
        }
    ))
end

xpBar.CreateFrame = function(self)
    self.frame = CreateFrame('Frame', 'ExalityUI_XPBar', UIParent, 'BackdropTemplate')

    local background = self.frame:CreateTexture(nil, 'BACKGROUND')
    background:SetAllPoints()
    background:SetTexture(EXUI.const.textures.frame.solidBg)
    background:SetColorTexture(0, 0, 0, 0.5)
    self.frame.Background = background

    self.frame.PPBorder = EXUI:AddPixelPerfectBorder(self.frame, 1)
    self.frame.PPBorder:SetBorderColor(0, 0, 0, 1)

    -- Containers
    local statusBarFrame = CreateFrame('Frame', nil, self.frame)
    statusBarFrame:SetClipsChildren(true)
    self.frame.StatusBarContainer = statusBarFrame

    local elementFrame = CreateFrame('Frame', nil, self.frame)
    self.frame.ElementFrame = elementFrame

    --- Bars
    local statusBar = CreateFrame('StatusBar', nil, statusBarFrame)
    statusBar:SetAllPoints()
    statusBar:SetStatusBarTexture(LSM:Fetch('statusbar', 'ExalityUI Status Bar'))
    self.frame.XPBar = statusBar

    self.frame.Spark = CreateSpark(statusBar)

    local restedBar = CreateFrame('StatusBar', nil, statusBarFrame)
    restedBar:SetPoint('TOPLEFT', statusBar:GetStatusBarTexture(), 'TOPRIGHT', 0, 0)
    restedBar:SetPoint('BOTTOMLEFT', statusBar:GetStatusBarTexture(), 'BOTTOMRIGHT', 0, 0)
    restedBar:SetStatusBarTexture(LSM:Fetch('statusbar', 'ExalityUI Status Bar'))
    restedBar:SetWidth(100) -- Temp until it gets updated from config
    restedBar.Spark = CreateSpark(restedBar)
    self.frame.RestedBar = restedBar

    local completedQuestBar = CreateFrame('StatusBar', nil, statusBarFrame)
    completedQuestBar:SetPoint('TOPLEFT', statusBar:GetStatusBarTexture(), 'TOPRIGHT', 0, 0)
    completedQuestBar:SetPoint('BOTTOMLEFT', statusBar:GetStatusBarTexture(), 'BOTTOMRIGHT', 0, 0)
    completedQuestBar:SetStatusBarTexture(LSM:Fetch('statusbar', 'ExalityUI Status Bar'))
    completedQuestBar:SetWidth(100) -- Temp until it gets updated from config
    completedQuestBar.Spark = CreateSpark(completedQuestBar)
    self.frame.CompletedQuestBar = completedQuestBar

    -- Layered look: XP bar casts a shadow over the rested/quest bars, starting under its tip so it follows a rounded end
    local shadowFrame = CreateFrame('Frame', nil, statusBarFrame)
    shadowFrame:SetAllPoints()
    local shadow = shadowFrame:CreateTexture(nil, 'ARTWORK')
    shadow:SetTexture(EXUI.const.textures.frame.solidBg)
    shadow:SetWidth(SHADOW_WIDTH)
    shadow:SetPoint('TOPLEFT', statusBar:GetStatusBarTexture(), 'TOPRIGHT', -SHADOW_OVERLAP, 0)
    shadow:SetPoint('BOTTOMLEFT', statusBar:GetStatusBarTexture(), 'BOTTOMRIGHT', -SHADOW_OVERLAP, 0)
    shadow:SetGradient('HORIZONTAL', CreateColor(0, 0, 0, SHADOW_ALPHA), CreateColor(0, 0, 0, 0))
    self.frame.Shadow = shadow

    local baseLevel = statusBarFrame:GetFrameLevel()
    restedBar:SetFrameLevel(baseLevel + 1)
    completedQuestBar:SetFrameLevel(baseLevel + 1)
    shadowFrame:SetFrameLevel(baseLevel + 2)
    statusBar:SetFrameLevel(baseLevel + 3)

    -- Texts
    self.frame.Texts = {}

    local levelText = elementFrame:CreateFontString(nil, 'OVERLAY')
    levelText:SetFont(LSM:Fetch('font', self.Data:GetValue('font')), self.Data:GetValue('fontSize'),
        self.Data:GetValue('fontFlag'))
    levelText:SetPoint('LEFT', elementFrame, 'TOPLEFT', 3, 0)
    levelText:SetText('Level 67')
    levelText:SetJustifyH('LEFT')
    self.frame.Texts.Level = levelText

    local currentXPText = elementFrame:CreateFontString(nil, 'OVERLAY')
    currentXPText:SetFont(LSM:Fetch('font', self.Data:GetValue('font')), self.Data:GetValue('fontSize'),
        self.Data:GetValue('fontFlag'))
    currentXPText:SetPoint('CENTER', elementFrame, 'TOP', 0, 0)
    currentXPText:SetText('100/1000')
    self.frame.Texts.CurrentXP = currentXPText

    local currentXPPercentText = elementFrame:CreateFontString(nil, 'OVERLAY')
    currentXPPercentText:SetFont(LSM:Fetch('font', self.Data:GetValue('font')), self.Data:GetValue('fontSize'),
        self.Data:GetValue('fontFlag'))
    currentXPPercentText:SetPoint('RIGHT', elementFrame, 'TOPRIGHT', -3, 0)
    currentXPPercentText:SetText('10% (20%)')
    currentXPPercentText:SetJustifyH('RIGHT')
    self.frame.Texts.CurrentXPPercent = currentXPPercentText

    local thisLevelText = elementFrame:CreateFontString(nil, 'OVERLAY')
    thisLevelText:SetFont(LSM:Fetch('font', self.Data:GetValue('font')), self.Data:GetValue('fontSize'),
        self.Data:GetValue('fontFlag'))
    thisLevelText:SetPoint('LEFT', elementFrame, 'BOTTOMLEFT', 3, 0)
    thisLevelText:SetText('This Level: 1h 15m')
    thisLevelText:SetJustifyH('LEFT')
    self.frame.Texts.ThisLevel = thisLevelText

    local predictionText = elementFrame:CreateFontString(nil, 'OVERLAY')
    predictionText:SetFont(LSM:Fetch('font', self.Data:GetValue('font')), self.Data:GetValue('fontSize'),
        self.Data:GetValue('fontFlag'))
    predictionText:SetPoint('CENTER', elementFrame, 'BOTTOM', 0, 0)
    predictionText:SetText('15m - 100.2K XP/h')
    self.frame.Texts.Prediction = predictionText

    -- Texts and the style border sit above the bars
    elementFrame:SetFrameLevel(statusBar:GetFrameLevel() + 1)

    local shapeMask = self.frame:CreateMaskTexture()
    shapeMask:SetAllPoints(self.frame)
    local shapeBorder = elementFrame:CreateTexture(nil, 'OVERLAY', nil, -8)
    shapeBorder:SetAllPoints(self.frame)
    shapeBorder:SetVertexColor(0, 0, 0, 1)
    shapeBorder:Hide()
    self.frame.Shape = { Mask = shapeMask, Border = shapeBorder, masked = {} }
    self.frame.EdgeShape = { Mask = self.frame:CreateMaskTexture(), masked = {} }
    self.frame.XPEdgeShape = { Mask = self.frame:CreateMaskTexture(), masked = {} }

    self:SetLogic(self.frame)
    self:ApplyContentInsets()
    self.frame.ApplyContentInsets = function()
        xpBar:ApplyContentInsets()
    end

    editor:RegisterFrameForEditor(self.frame, 'XP Bar', function(frame)
        local point, _, relativePoint, xOfs, yOfs = frame:GetPoint(1)
        self.Data:SetValue('anchorPoint', point)
        self.Data:SetValue('relativeAnchor', relativePoint)
        self.Data:SetValue('xOffset', xOfs)
        self.Data:SetValue('yOffset', yOfs)
    end, nil, function()
        if (self.Data:GetValue('enable')) then
            self:HandleVisibility()
        else
            self.frame:Hide()
        end
    end, {
        isEnabled = function()
            return self.Data:GetValue('enable') and true or false
        end,
    })
end

xpBar.ApplyContentInsets = function(self)
    if not self.frame then return end

    local inset = EXUI:ScalePixels(1, self.frame)
    self.frame.StatusBarContainer:ClearAllPoints()
    self.frame.StatusBarContainer:SetPoint('TOPLEFT', self.frame, 'TOPLEFT', inset, -inset)
    self.frame.StatusBarContainer:SetPoint('BOTTOMRIGHT', self.frame, 'BOTTOMRIGHT', -inset, 0)

    self.frame.ElementFrame:ClearAllPoints()
    self.frame.ElementFrame:SetPoint('TOPLEFT', self.frame, 'TOPLEFT', inset, -inset)
    self.frame.ElementFrame:SetPoint('BOTTOMRIGHT', self.frame, 'BOTTOMRIGHT', -inset, inset)
end

xpBar.Configure = function(self)
    if (not self.frame) then return end

    local db = self.Data:GetDB()
    EXUI:SetSize(self.frame, db.width, db.height)
    EXUI:SetPoint(self.frame, db.anchorPoint, UIParent, db.relativeAnchor, db.xOffset, db.yOffset)
    EXUI.utils.applyFrameStrata(self.frame, db.frameStrata, db.frameLevel)
    self:ApplyContentInsets()
    self.frame.RestedBar:SetWidth(db.width)
    self.frame.CompletedQuestBar:SetWidth(db.width)
    self.frame.Texts.Level:SetFont(LSM:Fetch('font', db.font), db.fontSize, db.fontFlag)
    self.frame.Texts.CurrentXP:SetFont(LSM:Fetch('font', db.font), db.fontSize, db.fontFlag)
    self.frame.Texts.CurrentXPPercent:SetFont(LSM:Fetch('font', db.font), db.fontSize, db.fontFlag)
    self.frame.Texts.ThisLevel:SetFont(LSM:Fetch('font', db.font), db.fontSize, db.fontFlag)
    self.frame.Texts.Prediction:SetFont(LSM:Fetch('font', db.font), db.fontSize, db.fontFlag)
    for _, text in pairs(self.frame.Texts) do
        EXUI.utils.applyFontShadowFrom(text, db, 'font')
    end

    local barTexture = LSM:Fetch('statusbar', db.barTexture)
    self.frame.XPBar:SetStatusBarTexture(barTexture)
    self.frame.RestedBar:SetStatusBarTexture(barTexture)
    self.frame.CompletedQuestBar:SetStatusBarTexture(barTexture)

    self.frame.XPBar:SetStatusBarColor(db.xpBarColor.r, db.xpBarColor.g, db.xpBarColor.b, db.xpBarColor.a)
    self.frame.RestedBar:SetStatusBarColor(db.restedBarColor.r, db.restedBarColor.g, db.restedBarColor.b,
        db.restedBarColor.a)
    self.frame.CompletedQuestBar:SetStatusBarColor(db.completedQuestBarColor.r, db.completedQuestBarColor.g,
        db.completedQuestBarColor.b, db.completedQuestBarColor.a)
    EXUI.barGradient:Apply(self.frame.XPBar, 'xpBar', function(key) return db[key] end)
    self:UpdateSparkColors()
    self:ApplyShape()
end

xpBar.ApplyShape = function(self)
    local frame = self.frame
    if not frame then return end

    local state = frame.Shape
    local enabled = ufShape:SelectStyle(state, self.Data:GetValue('style'))
    ufShape:SetMasked(state, frame.Background, enabled)
    ufShape:SetMasked(state, frame.Spark, enabled)
    ufShape:SetMasked(state, frame.Shadow, enabled)
    ufShape:SetMasked(state, frame.RestedBar.Spark, enabled)
    ufShape:SetMasked(state, frame.CompletedQuestBar.Spark, enabled)
    ufShape:SetBarMasked(state, frame.XPBar, enabled)
    ufShape:SetBarMasked(state, frame.RestedBar, enabled)
    ufShape:SetBarMasked(state, frame.CompletedQuestBar, enabled)

    local xpEdge = frame.XPEdgeShape
    ufShape:SelectStyle(xpEdge, self.Data:GetValue('style'))
    ufShape:SetMasked(xpEdge, frame.Spark, enabled)
    ufShape:SetBarMasked(xpEdge, frame.XPBar, enabled)

    local edge = frame.EdgeShape
    ufShape:SelectStyle(edge, self.Data:GetValue('style'))
    ufShape:SetMasked(edge, frame.RestedBar.Spark, enabled)
    ufShape:SetMasked(edge, frame.CompletedQuestBar.Spark, enabled)
    ufShape:SetBarMasked(edge, frame.RestedBar, enabled)
    ufShape:SetBarMasked(edge, frame.CompletedQuestBar, enabled)
    self:UpdateLeadingEdge()
    -- Clipping shrinks the masked corners; the mask already hides the overflow
    frame.StatusBarContainer:SetClipsChildren(not enabled)

    state.Border:SetShown(enabled)
    if enabled then
        frame.PPBorder:Hide()
    else
        frame.PPBorder:Show()
    end
end

xpBar.UpdateSparkColors = function(self)
    local db = self.Data:GetDB()
    local color = db.sparkColor
    SetSparkColor(self.frame.Spark, color.r, color.g, color.b, color.a)
    SetLightenedSparkColor(self.frame.RestedBar.Spark, db.restedBarColor)
    SetLightenedSparkColor(self.frame.CompletedQuestBar.Spark, db.completedQuestBarColor)
end

-- Rested and quest bars start at the XP tip, so keep their spark within their own fill
local function FitSpark(bar, value, maxValue, barWidth)
    local fill = maxValue > 0 and value / maxValue * barWidth or 0
    bar.Spark:SetShown(fill > 0)
    bar.Spark:SetWidth(math.max(math.min(SPARK_WIDTH, fill), 1))
end

-- Starts the bar under the XP tip so a rounded XP end has the bar behind it, keeping its end in place
local function SetUnderlappedValue(bar, xpTip, value, maxValue, underlap)
    if value <= 0 then
        underlap = 0
    end
    bar:SetPoint('TOPLEFT', xpTip, 'TOPRIGHT', -underlap, 0)
    bar:SetPoint('BOTTOMLEFT', xpTip, 'BOTTOMRIGHT', -underlap, 0)
    bar:SetMinMaxValues(0, maxValue)
    bar:SetValue(value + underlap / bar:GetWidth() * maxValue, Enum.StatusBarInterpolation.ExponentialEaseOut)
end

-- XP bar has its own shaped end; the rested/quest bars share one at whichever reaches furthest
xpBar.UpdateLeadingEdge = function(self)
    local frame = self.frame
    local tip = frame.XPBar
    if (frame.RestedBar:IsShown()) then
        local rested = frame.RestedBar:GetValue() or 0
        local completed = frame.CompletedQuestBar:GetValue() or 0
        if (rested > 0 or completed > 0) then
            tip = rested >= completed and frame.RestedBar or frame.CompletedQuestBar
        end
    end
    local mask = frame.EdgeShape.Mask
    mask:ClearAllPoints()
    mask:SetPoint('TOPLEFT', frame, 'TOPLEFT', 0, 0)
    mask:SetPoint('BOTTOMLEFT', frame, 'BOTTOMLEFT', 0, 0)
    mask:SetPoint('RIGHT', tip:GetStatusBarTexture(), 'RIGHT', 0, 0)

    local xpMask = frame.XPEdgeShape.Mask
    xpMask:ClearAllPoints()
    xpMask:SetPoint('TOPLEFT', frame, 'TOPLEFT', 0, 0)
    xpMask:SetPoint('BOTTOMLEFT', frame, 'BOTTOMLEFT', 0, 0)
    xpMask:SetPoint('RIGHT', frame.XPBar:GetStatusBarTexture(), 'RIGHT', 0, 0)
end

xpBar.GetWatchedFaction = function(self)
    local watched = C_Reputation.GetWatchedFactionData()
    if not watched or not watched.factionID or watched.factionID == 0 then
        return nil
    end
    if not watched.name or watched.name == '' then
        return nil
    end
    return watched
end

xpBar.IsReputationMode = function(self)
    if not self.Data:GetValue('showWatchedReputation') then
        return false
    end
    if UnitLevel('player') < self.maxLevel then
        return false
    end
    return self:GetWatchedFaction() ~= nil
end

xpBar.GetReputationProgress = function(self)
    local watched = self:GetWatchedFaction()
    if not watched then
        return nil
    end

    local factionID = watched.factionID
    local minBar, maxBar, value = watched.currentReactionThreshold, watched.nextReactionThreshold,
        watched.currentStanding
    local standingLevel = watched.reaction or 0
    local levelText = GetStandingLabel(standingLevel)

    local friendship = C_GossipInfo.GetFriendshipReputation(factionID)
    local friendshipID = friendship and friendship.friendshipFactionID or 0

    if C_Reputation.IsFactionParagonForCurrentPlayer(factionID) then
        local currentValue, threshold, _, hasRewardPending = C_Reputation.GetFactionParagonInfo(factionID)
        minBar, maxBar = 0, threshold or 1
        if currentValue and threshold and threshold > 0 then
            value = currentValue % threshold
        else
            value = 0
        end
        if hasRewardPending then
            value = value + (threshold or 0)
        end
        if C_Reputation.IsMajorFaction(factionID) then
            local major = C_MajorFactions.GetMajorFactionData(factionID)
            standingLevel = major and major.renownLevel or standingLevel
            levelText = (RENOWN_LEVEL_LABEL or 'Renown %d'):format(standingLevel)
        end
    elseif C_Reputation.IsMajorFaction(factionID) then
        local major = C_MajorFactions.GetMajorFactionData(factionID)
        standingLevel = major and major.renownLevel or 0
        levelText = (RENOWN_LEVEL_LABEL or 'Renown %d'):format(standingLevel)
        if C_MajorFactions.HasMaximumRenown(factionID) then
            minBar, maxBar, value = 0, 1, 1
        else
            minBar, maxBar = 0, (major and major.renownLevelThreshold) or 1
            value = major and major.renownReputationEarned or 0
        end
    elseif friendshipID > 0 then
        local ranks = C_GossipInfo.GetFriendshipReputationRanks(factionID)
        standingLevel = ranks and ranks.currentLevel or 0
        levelText = friendship.reaction or levelText
        if friendship.nextThreshold then
            minBar, maxBar, value = friendship.reactionThreshold, friendship.nextThreshold, friendship.standing
        else
            minBar, maxBar, value = 0, 1, 1
        end
    else
        local maxReaction = MAX_REPUTATION_REACTION or 8
        if standingLevel >= maxReaction then
            minBar, maxBar, value = 0, 1, 1
        end
    end

    maxBar = (maxBar or 1) - (minBar or 0)
    value = (value or 0) - (minBar or 0)
    if maxBar <= 0 then
        maxBar = 1
        value = 1
    end
    if value < 0 then
        value = 0
    end

    return {
        factionID = factionID,
        current = value,
        max = maxBar,
        levelText = levelText,
        standingLevel = standingLevel,
    }
end

xpBar.ShouldShow = function(self)
    local atMaxLevel = UnitLevel('player') >= self.maxLevel
    if not atMaxLevel then
        return true
    end
    if self.Data:GetValue('showAtMaxLevel') then
        return true
    end
    return self:IsReputationMode()
end

xpBar.HandleVisibility = function(self)
    if not self.frame then return end

    local shouldShow = self:ShouldShow()

    if shouldShow then
        FrameUtil.RegisterFrameForEvents(self.frame, self.EVENTS)
        self.frame:Show()
        if not self.ticker then
            self.ticker = C_Timer.NewTicker(5, function()
                if self.inReputationMode then
                    self:UpdatePerHourRep()
                else
                    self:UpdatePerHourXP()
                end
                self:UpdateValues()
            end)
        end
    else
        self.frame:UnregisterAllEvents()
        self.frame:Hide()
        self.inReputationMode = false
        if self.ticker then
            self.ticker:Cancel()
            self.ticker = nil
        end
    end
end

xpBar.SetLogic = function(self, frame)
    frame:SetScript('OnShow', function(self)
        xpBar:Update('FORCE')
    end)
    frame:SetScript('OnEvent', function(self, event, ...)
        xpBar:Update(event, ...)
    end)
end

xpBar.ResetReputationSession = function(self, progress)
    local now = time()
    self.repStartTime = now
    self.repLevelStartTime = now
    self.values.gainedRep = 0
    self.values.currentRep = progress.current
    self.values.maxRep = progress.max
end

xpBar.UpdateReputation = function(self)
    local progress = self:GetReputationProgress()
    if not progress then
        self:HandleVisibility()
        return
    end

    local entered = not self.inReputationMode
    local factionChanged = self.values.repFactionID ~= progress.factionID
    local standingUp = not entered and not factionChanged
        and self.values.repStandingLevel
        and progress.standingLevel > self.values.repStandingLevel

    if entered or factionChanged then
        self:ResetReputationSession(progress)
    else
        local gained = progress.current - (self.values.currentRep or 0)
        if gained < 0 then
            gained = (self.values.maxRep or 0) - (self.values.currentRep or 0) + progress.current
        end
        self.values.gainedRep = (self.values.gainedRep or 0) + gained
        self.values.currentRep = progress.current
        self.values.maxRep = progress.max
        if standingUp then
            self.repLevelStartTime = time()
        end
    end

    self.inReputationMode = true
    self.values.repFactionID = progress.factionID
    self.values.repStandingLevel = progress.standingLevel
    self.values.repLevelText = progress.levelText

    self:UpdatePerHourRep()
    self:UpdateValues()
end

xpBar.UpdateValues = function(self)
    local isRep = self.inReputationMode
    local current = isRep and self.values.currentRep or self.values.currentXP
    local maxValue = isRep and self.values.maxRep or self.values.maxXP
    if (not maxValue or maxValue == 0) then return end

    self.frame.RestedBar:SetShown(not isRep)
    self.frame.CompletedQuestBar:SetShown(not isRep)

    local now = time()
    local percent = current / maxValue * 100

    self.frame.Texts.CurrentXP:SetText(EXUI.utils.formatNumberWithCommas(current) ..
        '/' .. EXUI.utils.formatNumberWithCommas(maxValue))

    if isRep then
        self.frame.Texts.Level:SetText(self.values.repLevelText or '')
        self.frame.Texts.CurrentXPPercent:SetText(string.format('%.1f%%', percent))
        self.frame.Texts.ThisLevel:SetText('This Level: ' .. EXUI.utils.formatTime(now - self.repLevelStartTime, true))

        local remaining = maxValue - current
        if (self.values.repPerHour > 0) then
            if remaining > 0 then
                local seconds = math.floor((remaining / self.values.repPerHour) * 3600)
                self.frame.Texts.Prediction:SetText(string.format('%s - %s Rep/h',
                    EXUI.utils.formatTime(seconds, true),
                    EXUI.utils.formatNumber(self.values.repPerHour)))
            else
                self.frame.Texts.Prediction:SetText(string.format('%s Rep/h',
                    EXUI.utils.formatNumber(self.values.repPerHour)))
            end
        else
            self.frame.Texts.Prediction:SetText('N/A Rep/h')
        end

        self.frame.XPBar:SetMinMaxValues(0, maxValue)
        self.frame.XPBar:SetValue(current, Enum.StatusBarInterpolation.ExponentialEaseOut)
        self:UpdateLeadingEdge()
        return
    end

    local timePlayed = now - (self.timePlayedThisLevelReq - self.values.timePlayedThisLevel)

    self.frame.Texts.Level:SetText('Level ' .. self.values.currentLevel)
    if (self.values.completedQuestXP > 0) then
        local percentXPWithCompletedQuest = (self.values.currentXP +
            self.values.completedQuestXP) / self.values.maxXP * 100
        self.frame.Texts.CurrentXPPercent:SetText(string.format('%.1f%% (%.1f%%)', percent, percentXPWithCompletedQuest))
    else
        self.frame.Texts.CurrentXPPercent:SetText(string.format('%.1f%%', percent))
    end
    self.frame.Texts.ThisLevel:SetText('This Level: ' .. EXUI.utils.formatTime(timePlayed, true))

    local remainingXP = self.values.maxXP - self.values.currentXP
    if (self.values.xpPerHour > 0) then
        local remainingTime = remainingXP / self.values.xpPerHour -- time to reach max XP in hours
        local seconds = math.floor(remainingTime * 3600)
        self.frame.Texts.Prediction:SetText(string.format('%s - %s XP/h',
            EXUI.utils.formatTime(seconds, true),
            EXUI.utils.formatNumber(self.values.xpPerHour)))
    else
        self.frame.Texts.Prediction:SetText('N/A XP/h')
    end

    self.frame.XPBar:SetMinMaxValues(0, self.values.maxXP)
    self.frame.XPBar:SetValue(self.values.currentXP, Enum.StatusBarInterpolation.ExponentialEaseOut)
    local barWidth = self.frame.XPBar:GetWidth()
    local xpTip = self.frame.XPBar:GetStatusBarTexture()
    local underlap = math.min(UNDERLAP, self.values.currentXP / self.values.maxXP * barWidth)
    SetUnderlappedValue(self.frame.RestedBar, xpTip, self.values.restedXP, self.values.maxXP, underlap)
    SetUnderlappedValue(self.frame.CompletedQuestBar, xpTip, self.values.completedQuestXP, self.values.maxXP, underlap)
    FitSpark(self.frame.RestedBar, self.values.restedXP, self.values.maxXP, barWidth)
    FitSpark(self.frame.CompletedQuestBar, self.values.completedQuestXP, self.values.maxXP, barWidth)
    self:UpdateLeadingEdge()
end

xpBar.GetCompletedQuestXP = function(self)
    local numQuests = C_QuestLog.GetNumQuestLogEntries()
    local completedQuestXP = 0

    for i = 1, numQuests do
        local questId = C_QuestLog.GetQuestIDForLogIndex(i)

        if (questId > 0) then
            local rewardXP = GetQuestLogRewardXP(questId) or 0
            if (rewardXP > 0) then
                if (C_QuestLog.IsComplete(questId) or C_QuestLog.ReadyForTurnIn(questId)) then
                    completedQuestXP = completedQuestXP + rewardXP
                end
            end
        end
    end

    self.values.completedQuestXP = completedQuestXP
end

xpBar.UpdatePerHourXP = function(self)
    local now = time()
    local timePassed = now - self.startTime
    local xpPerHour = 0
    if (timePassed > 0) then
        xpPerHour = self.values.gainedXP / (timePassed / 3600)
    end
    self.values.xpPerHour = xpPerHour
end

xpBar.UpdatePerHourRep = function(self)
    local now = time()
    local timePassed = now - self.repStartTime
    local repPerHour = 0
    if (timePassed > 0) then
        repPerHour = self.values.gainedRep / (timePassed / 3600)
    end
    self.values.repPerHour = repPerHour
end

xpBar.UpdateExperience = function(self)
    local currentXP = UnitXP('player')
    local maxXP = UnitXPMax('player')

    if (self.values.currentXP > 0) then
        local gainedXP = currentXP - self.values.currentXP

        if (gainedXP < 0) then
            -- Leveled up
            gainedXP = self.values.maxXP - self.values.currentXP + currentXP
        end
        self.values.gainedXP = self.values.gainedXP + gainedXP
    end

    self.values.currentXP = currentXP
    self.values.maxXP = maxXP

    self:UpdatePerHourXP()

    self.values.restedXP = GetXPExhaustion() or 0
    self.values.currentLevel = UnitLevel('player')

    self:UpdateValues()
end

xpBar.Update = function(self, event, ...)
    local now = time()
    if (event == 'PLAYER_ENTERING_WORLD') then
        self:HandleVisibility()
        if not self:IsReputationMode() then
            RequestTimePlayed()
        end
    elseif (event == 'UPDATE_EXPANSION_LEVEL') then -- Expansion Launch
        local arg1, arg2, arg3, arg4 = ...
        local maxExpLevel = max(arg1, arg2, arg3, arg4)
        self.maxLevel = GetMaxLevelForExpansionLevel(maxExpLevel)
        self.startTime = time() -- Restart start time
        self:HandleVisibility()
    elseif (event == 'PLAYER_LEVEL_UP') then
        self.timePlayedThisLevelReq = now
        self.values.timePlayedThisLevel = 0
        self:HandleVisibility() -- Check if we need to hide cause we reached max level
    elseif (event == 'UPDATE_FACTION' or event == 'MAJOR_FACTION_RENOWN_LEVEL_CHANGED') then
        self:HandleVisibility()
    elseif (event == 'TIME_PLAYED_MSG') then
        local _, timePlayedThisLevel = ...
        self.timePlayedThisLevelReq = now
        self.values.timePlayedThisLevel = timePlayedThisLevel
    elseif (event == 'QUEST_LOG_UPDATE' or (event == 'UNIT_QUEST_LOG_CHANGED' and ... == 'player')) then
        if not self:IsReputationMode() then
            self:GetCompletedQuestXP()
        end
    end

    if not self.frame or not self.frame:IsShown() then
        return
    end

    if self:IsReputationMode() then
        self:UpdateReputation()
        return
    end

    if self.inReputationMode then
        self:GetCompletedQuestXP()
    end
    self.inReputationMode = false
    self:UpdateExperience()
end

xpBar.Enable = function(self)
    if (not self.frame) then
        self:CreateFrame()
    end
    self:Configure()
    self:HandleVisibility()

    if (self.frame:IsShown()) then
        if not self:IsReputationMode() then
            self:GetCompletedQuestXP() -- Event where this is requested will not be called on Update here
        end
        self:Update()
    end
end

xpBar.Disable = function(self)
    if (self.frame) then
        self.frame:Hide()
        self.frame:UnregisterAllEvents()
        self.inReputationMode = false
        if self.ticker then
            self.ticker:Cancel()
            self.ticker = nil
        end
    end
end

xpBar.Data = data:GetControlsForKey('xpBar')
