---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

---@class EXUIOptionsEditor
local editor = EXUI:GetModule('editor')

---@class EXUIUnitFramesBoss
local boss = EXUI:GetModule('uf-unit-boss')

boss.unit = 'boss'
boss.container = nil
boss.frames = {}

boss.Init = function(self)
    self.container = CreateFrame('Frame', nil, UIParent)
    self.container:SetSize(200, 40 * 5 + 5 * 4) -- Container of all boss units
    self.container:SetFrameStrata('LOW')
    self.container:SetFrameLevel(1)

    core:SetDefaultsForUnit(self.unit, {
        -- General
        ['enable'] = true,
        ['fadeOutOfRange'] = true,
        ['showBlizzardFrame'] = false,
        ['overrideStatusBarTexture'] = '',
        ['overrideBackgroundTexture'] = '',
        ['overrideDamageAbsorbTexture'] = '',
        ['overrideHealAbsorbTexture'] = '',
        ['overrideFrameStyle'] = '',
        ['overrideFrameBorderColor'] = false,
        ['frameBorderColor'] = { r = 0, g = 0, b = 0, a = 1 },
        ['frameBorderClassColor'] = false,
        ['executeEnable'] = false,
        ['executeThreshold'] = 20,
        ['executeStyle'] = 'border',
        ['executeColor'] = { r = 1, g = 0.2, b = 0.2, a = 1 },
        ['overrideHealthColor'] = false,
        ['useCustomHealthColor'] = false,
        ['useSmoothHealthColor'] = false,
        ['customHealthColor'] = { r = 0.5, g = 0.5, b = 0.5, a = 1 },
        ['useClassColoredBackdrop'] = false,
        ['useCustomBackdropColor'] = false,
        ['customBackdropColor'] = { r = 0.5, g = 0.5, b = 0.5, a = 1 },
        ['useCustomHealthAbsorbsColor'] = false,
        ['healAbsorbColor'] = { r = 100 / 255, g = 100 / 255, b = 100 / 255, a = 0.8 },
        ['damageAbsorbColor'] = { r = 0, g = 133 / 255, b = 163 / 255, a = 1 },
        -- Container
        ['positionAnchorPoint'] = 'RIGHT',
        ['positionRelativePoint'] = 'RIGHT',
        ['positionXOff'] = -317,
        ['positionYOff'] = 0,
        ['spacing'] = 18,
        -- Individual Unit
        ['sizeWidth'] = 200,
        ['sizeHeight'] = 40,
        ['barOrientation'] = 'HORIZONTAL',
        ['barReverseFill'] = false,
        -- Name
        ['nameEnable'] = true,
        ['nameFont'] = 'DMSans',
        ['nameFontSize'] = 13,
        ['nameFontFlag'] = 'OUTLINE',
        ['nameFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['nameAnchorPoint'] = 'LEFT',
        ['nameRelativeAnchorPoint'] = 'LEFT',
        ['nameTag'] = '[name]',
        ['nameXOffset'] = 2,
        ['nameYOffset'] = 0,
        ['nameMaxWidth'] = 75,
        -- Health Text
        ['healthEnable'] = true,
        ['healthFont'] = 'DMSans',
        ['healthFontSize'] = 11,
        ['healthFontFlag'] = 'OUTLINE',
        ['healthFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['healthAnchorPoint'] = 'BOTTOMRIGHT',
        ['healthRelativeAnchorPoint'] = 'BOTTOMRIGHT',
        ['healthXOffset'] = -1,
        ['healthYOffset'] = 1,
        ['healthTag'] = '[curhp:formatted]',
        -- Health Percentage
        ['healthpercEnable'] = true,
        ['healthpercFont'] = 'DMSans',
        ['healthpercFontSize'] = 17,
        ['healthpercFontFlag'] = 'OUTLINE',
        ['healthpercFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['healthpercAnchorPoint'] = 'RIGHT',
        ['healthpercRelativeAnchorPoint'] = 'RIGHT',
        ['healthpercXOffset'] = -1,
        ['healthpercYOffset'] = 0,
        ['healthpercTag'] = '[perhp]%',
        -- Power
        ['powerEnable'] = true,
        ['powerHeight'] = 5,
        ['powerOrientation'] = 'HORIZONTAL',
        ['powerReverseFill'] = false,
        -- Raid Target Indicator
        ['raidTargetIndicatorEnable'] = true,
        ['raidTargetIndicatorScale'] = 1.3,
        ['raidTargetIndicatorAnchorPoint'] = 'CENTER',
        ['raidTargetIndicatorRelativeAnchorPoint'] = 'TOP',
        ['raidTargetIndicatorXOff'] = 0,
        ['raidTargetIndicatorYOff'] = 0,
        ['raidRolesEnable'] = true,
        ['raidRolesAnchorPoint'] = 'RIGHT',
        ['raidRolesRelativeAnchorPoint'] = 'TOPRIGHT',
        ['raidRolesXOff'] = 0,
        ['raidRolesYOff'] = 0,
        ['raidRolesScale'] = 1,
        -- Cast Bar
        ['castbarEnable'] = true,
        ['castbarStyle'] = '',
        ['castbarAnchorToFrame'] = true,
        ['castbarAnchorPoint'] = 'TOP',
        ['castbarRelativeAnchorPoint'] = 'BOTTOM',
        ['castbarXOff'] = 0,
        ['castbarYOff'] = 0,
        ['castbarAnchorPointUIParent'] = 'CENTER',
        ['castbarRelativeAnchorPointUIParent'] = 'CENTER',
        ['castbarXOffUIParent'] = 100,
        ['castbarYOffUIParent'] = -100,
        ['castbarMatchFrameWidth'] = true,
        ['castbarWidth'] = 200,
        ['castbarHeight'] = 15,
        ['castbarFont'] = 'DMSans',
        ['castbarFontSize'] = 11,
        ['castbarFontFlag'] = 'OUTLINE',
        ['castbarFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['castbarBackgroundColor'] = { r = 0, g = 0, b = 0, a = 0.5 },
        ['castbarBackgroundBorderColor'] = { r = 0, g = 0, b = 0, a = 1 },
        ['castbarForegroundColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['castbarOverrideColor'] = false,
        ['castbarEmpoweredStageWidth'] = 1,
        ['castbarEmpoweredStageColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['castbarSparkWidth'] = 1,
        ['castbarSparkColor'] = { r = 1, g = 1, b = 1, a = 1 },
        -- Absorbs
        ['damageAbsorbEnable'] = true,
        ['damageAbsorbShowOverIndicator'] = true,
        ['damageAbsorbShowAt'] = 'AS_EXTENSION',
        ['healAbsorbEnable'] = true,
        ['healAbsorbShowOverIndicator'] = true,
        -- Portrait
        ['portraitEnable'] = false,
        ['portraitStyle'] = 'circle',
        ['portraitType'] = 'static',
        ['portraitClassIcon'] = false,
        ['portraitSize'] = 36,
        ['portraitAttachedSide'] = 'LEFT',
        ['portraitAttachedWidth'] = 40,
        ['portraitBorderColor'] = { r = 0, g = 0, b = 0, a = 1 },
        ['portraitBorderClassColor'] = false,
        ['portraitAnchorPoint'] = 'RIGHT',
        ['portraitRelativeAnchorPoint'] = 'LEFT',
        ['portraitXOff'] = -4,
        ['portraitYOff'] = 0,
        -- Custom Texts
        ['customTexts'] = {
            ['swUGSe9pSE'] = {
                ['enable'] = true,
                ['tag'] = '[curpp]',
                ['font'] = 'DMSans',
                ['fontSize'] = 10,
                ['fontFlag'] = 'OUTLINE',
                ['fontColor'] = { r = 1, g = 1, b = 1, a = 1 },
                ['fontShadow'] = false,
                ['fontShadowX'] = 1,
                ['fontShadowY'] = -1,
                ['fontShadowColor'] = { r = 0, g = 0, b = 0, a = 1 },
                ['anchorPoint'] = 'CENTER',
                ['relativeAnchorPoint'] = 'BOTTOM',
                ['XOffset'] = 0,
                ['YOffset'] = 2,
                ['maxWidth'] = 100,
                ['frameStrata'] = 'LOW',
                ['frameLevel'] = 1,
            },
        },
    })

    self.container:SetPoint(
        core:GetValueForUnit('boss', 'positionAnchorPoint'),
        UIParent,
        core:GetValueForUnit('boss', 'positionRelativePoint'),
        core:GetValueForUnit('boss', 'positionXOff'),
        core:GetValueForUnit('boss', 'positionYOff')
    )

    editor:RegisterFrameForEditor(self.container, 'Boss Frames', function(frame)
        core:PersistEditorFramePosition(frame, self.unit)
    end, function(frame)
        frame.editor:SetEditorAsMovable()
    end, nil, core:GetEditorMeta(self.unit))
end

boss.Create = function(self, frame)
    core:Base(frame)

    frame.Health = EXUI:GetModule('uf-element-health'):Create(frame)
    frame.Portrait = EXUI:GetModule('uf-element-portrait'):Create(frame)
    frame.Name = EXUI:GetModule('uf-element-name'):Create(frame)
    frame.HealthText = EXUI:GetModule('uf-element-health-text'):Create(frame)
    frame.HealthPerc = EXUI:GetModule('uf-element-health-perc'):Create(frame)
    frame.Power = EXUI:GetModule('uf-element-power'):Create(frame)
    frame.RaidTargetIndicator = EXUI:GetModule('uf-element-raid-target-indicator'):Create(frame)
    frame.HealthPrediction = EXUI:GetModule('uf-element-healthprediction'):Create(frame)
    frame.Castbar = EXUI:GetModule('uf-element-cast-bar'):Create(frame)
    frame.CustomTexts = EXUI:GetModule('uf-element-custom-texts'):Create(frame)

    frame:SetPoint('TOPLEFT', self.container, 'TOPLEFT', 0, 0)
end

boss.Update = function(self, frame)
    self.frames[frame.index] = frame
    local db = core:GetDBForUnit(self.unit)
    local generalDB = core:GetDBForUnit('general')
    local spacing = EXUI:ScalePixel(db.spacing, self.container)
    local containerHeight = db.sizeHeight * #self.frames + spacing * (#self.frames - 1)
    core:ApplyContainerLayout(self.container, db, db.sizeWidth, containerHeight)

    frame.db = db
    frame.generalDB = generalDB
    EXUI:SetSize(frame, db.sizeWidth, db.sizeHeight)
    core:ApplyFrameStrata(self.container, db)
    frame:SetFrameLevel(self.container:GetFrameLevel() + 1)

    if (frame.index == 1) then
        frame:ClearAllPoints()
        EXUI:SetPoint(frame, 'TOPLEFT', self.container, 'TOPLEFT', 0, 0)
    else
        frame:ClearAllPoints()
        EXUI:SetPoint(frame, 'TOPLEFT', self.frames[frame.index - 1], 'BOTTOMLEFT', 0, -spacing)
    end
    core:SnapUnitFrame(frame)
    core:ApplyFrameStrata(frame, db, true)

    core:UpdateFrame(frame)
    EXUI:GetModule('uf-element-range'):UpdateBoss(self)
end

EXUI:GetModule('uf-core'):RegisterUnit('boss', true, 5)
