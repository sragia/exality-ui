---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

---@class EXUIOptionsEditor
local editor = EXUI:GetModule('editor')

---@class EXUIUnitFramesPlayer
local player = EXUI:GetModule('uf-unit-player')

player.unit = 'player'

player.Init = function(self)
    core:SetDefaultsForUnit(self.unit, {
        -- General
        ['enable'] = true,
        ['showBlizzardFrame'] = false,
        ['overrideStatusBarTexture'] = '',
        ['overrideBackgroundTexture'] = '',
        ['overrideDamageAbsorbTexture'] = '',
        ['overrideHealAbsorbTexture'] = '',
        ['overrideFrameStyle'] = '',
        ['overrideFrameBorderColor'] = false,
        ['frameBorderColor'] = { r = 0, g = 0, b = 0, a = 1 },
        ['frameBorderClassColor'] = false,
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
        -- Size & Position
        ['sizeWidth'] = 200,
        ['sizeHeight'] = 40,
        ['barOrientation'] = 'HORIZONTAL',
        ['barReverseFill'] = false,
        ['positionAnchorPoint'] = 'CENTER',
        ['positionRelativePoint'] = 'CENTER',
        ['positionXOff'] = -354,
        ['positionYOff'] = -170,
        -- Name
        ['nameEnable'] = true,
        ['nameFont'] = 'DMSans',
        ['nameFontSize'] = 13,
        ['nameFontFlag'] = 'OUTLINE',
        ['nameFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['nameAnchorPoint'] = 'BOTTOMLEFT',
        ['nameTag'] = '[name]',
        ['nameRelativeAnchorPoint'] = 'BOTTOMLEFT',
        ['nameXOffset'] = 3,
        ['nameYOffset'] = 0,
        ['nameMaxWidth'] = 85,
        -- Health
        ['healthEnable'] = true,
        ['healthFont'] = 'DMSans',
        ['healthFontSize'] = 11,
        ['healthFontFlag'] = 'OUTLINE',
        ['healthFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['healthAnchorPoint'] = 'RIGHT',
        ['healthRelativeAnchorPoint'] = 'BOTTOMRIGHT',
        ['healthXOffset'] = -1,
        ['healthYOffset'] = 0,
        ['healthTag'] = '[curhp:formatted]',
        -- Health Percentage
        ['healthpercEnable'] = true,
        ['healthpercFont'] = 'DMSans',
        ['healthpercFontSize'] = 18,
        ['healthpercFontFlag'] = 'OUTLINE',
        ['healthpercFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['healthpercAnchorPoint'] = 'BOTTOMRIGHT',
        ['healthpercRelativeAnchorPoint'] = 'BOTTOMRIGHT',
        ['healthpercXOffset'] = -1,
        ['healthpercYOffset'] = 6,
        ['healthpercTag'] = '[perhp]%',
        -- Raid Target Indicator
        ['raidTargetIndicatorEnable'] = true,
        ['raidTargetIndicatorAnchorPoint'] = 'CENTER',
        ['raidTargetIndicatorRelativeAnchorPoint'] = 'TOP',
        ['raidTargetIndicatorXOff'] = 0,
        ['raidTargetIndicatorYOff'] = 0,
        ['raidTargetIndicatorScale'] = 1.3,
        -- Raid Roles
        ['raidRolesEnable'] = true,
        ['raidRolesAnchorPoint'] = 'LEFT',
        ['raidRolesRelativeAnchorPoint'] = 'TOPLEFT',
        ['raidRolesXOff'] = 0,
        ['raidRolesYOff'] = 0,
        ['raidRolesScale'] = 1,
        -- Combat Indicator
        ['combatIndicatorEnable'] = true,
        ['combatIndicatorAnchorPoint'] = 'RIGHT',
        ['combatIndicatorRelativeAnchorPoint'] = 'TOPRIGHT',
        ['combatIndicatorXOff'] = 0,
        ['combatIndicatorYOff'] = 0,
        ['combatIndicatorScale'] = 1,
        -- Cast Bar
        ['castbarEnable'] = true,
        ['castbarStyle'] = '',
        ['castbarAnchorToFrame'] = false,
        ['castbarAnchorPoint'] = 'TOP',
        ['castbarRelativeAnchorPoint'] = 'BOTTOM',
        ['castbarXOff'] = 0,
        ['castbarYOff'] = 0,
        ['castbarAnchorPointUIParent'] = 'CENTER',
        ['castbarRelativeAnchorPointUIParent'] = 'CENTER',
        ['castbarXOffUIParent'] = 0,
        ['castbarYOffUIParent'] = -349,
        ['castbarMatchFrameWidth'] = false,
        ['castbarWidth'] = 300,
        ['castbarHeight'] = 35,
        ['castbarFont'] = 'DMSans',
        ['castbarFontSize'] = 14,
        ['castbarFontFlag'] = 'OUTLINE',
        ['castbarFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['castbarBackgroundColor'] = { r = 0, g = 0, b = 0, a = 0.5 },
        ['castbarBackgroundBorderColor'] = { r = 0, g = 0, b = 0, a = 1 },
        ['castbarForegroundColor'] = { r = 0.35, g = 0.17, b = 0, a = 1 },
        ['castbarOverrideColor'] = false,
        ['castbarBarTexture'] = 'ExalityUI Status Bar',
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
        -- Power
        ['powerEnable'] = false,
        ['powerHeight'] = 5,
        ['powerOrientation'] = 'HORIZONTAL',
        ['powerReverseFill'] = false,
        -- Dispel Overlay
        ['dispelOverlayEnable'] = true,
        ['dispelOverlayFilter'] = 'RAID',
        ['dispelOverlayAlpha'] = 1,
        ['dispelOverlayShowOverlay'] = true,
        ['dispelOverlayShowIcon'] = true,
        ['dispelOverlayIconSize'] = 16,
        ['dispelOverlayAnchorPoint'] = 'RIGHT',
        ['dispelOverlayRelativeAnchorPoint'] = 'TOPRIGHT',
        ['dispelOverlayXOff'] = -3,
        ['dispelOverlayYOff'] = 0,
        -- Resurrect Indicator
        ['ressurectEnable'] = true,
        ['ressurectAnchorPoint'] = 'CENTER',
        ['ressurectRelativeAnchorPoint'] = 'CENTER',
        ['ressurectXOff'] = 0,
        ['ressurectYOff'] = 0,
        ['ressurectScale'] = 1,
        -- Portrait
        ['portraitEnable'] = false,
        ['portraitStyle'] = 'circle',
        ['portraitType'] = 'static',
        ['portraitClassIcon'] = false,
        ['portraitSize'] = 48,
        ['portraitAttachedSide'] = 'LEFT',
        ['portraitAttachedWidth'] = 40,
        ['portraitBorderColor'] = { r = 0, g = 0, b = 0, a = 1 },
        ['portraitBorderClassColor'] = false,
        ['portraitAnchorPoint'] = 'RIGHT',
        ['portraitRelativeAnchorPoint'] = 'LEFT',
        ['portraitXOff'] = -4,
        ['portraitYOff'] = 0,
    })
end

player.Create = function(self, frame)
    core:Base(frame)

    frame.Health = EXUI:GetModule('uf-element-health'):Create(frame)
    frame.Portrait = EXUI:GetModule('uf-element-portrait'):Create(frame)
    frame.Name = EXUI:GetModule('uf-element-name'):Create(frame)
    frame.HealthText = EXUI:GetModule('uf-element-health-text'):Create(frame)
    frame.HealthPerc = EXUI:GetModule('uf-element-health-perc'):Create(frame)
    frame.RaidTargetIndicator = EXUI:GetModule('uf-element-raid-target-indicator'):Create(frame)
    frame.RaidRoles = EXUI:GetModule('uf-element-raid-roles'):Create(frame)
    frame.CombatIndicator = EXUI:GetModule('uf-element-combat-indicator'):Create(frame)
    frame.Castbar = EXUI:GetModule('uf-element-cast-bar'):Create(frame)
    frame.HealthPrediction = EXUI:GetModule('uf-element-healthprediction'):Create(frame)
    frame.Power = EXUI:GetModule('uf-element-power'):Create(frame)
    frame.CustomTexts = EXUI:GetModule('uf-element-custom-texts'):Create(frame)
    frame.DispelOverlay = EXUI:GetModule('uf-element-dispel-overlay'):Create(frame)
    frame.ResurrectIndicator = EXUI:GetModule('uf-element-ressurect-indicator'):Create(frame)

    editor:RegisterFrameForEditor(frame, 'Player', function(frame)
        core:PersistEditorFramePosition(frame, self.unit)
    end, function(frame)
        frame.editor:SetEditorAsMovable()
    end, nil, core:GetEditorMeta(self.unit))
end

player.Update = function(self, frame)
    local db = core:GetDBForUnit('player')
    if (not db.enable) then
        frame:Disable()
        EXUI:GetModule('uf-element-cast-bar'):SetPlayerCastWatch(false)
        return
    end
    if (not frame.isFake) then
        frame:Enable()
    end
    local generalDB = core:GetDBForUnit('general')
    frame.db = db
    frame.generalDB = generalDB
    core:ApplyUnitFrameLayout(frame, db)
    core:ApplyFrameStrata(frame, db)

    core:UpdateFrame(frame)
end

EXUI:GetModule('uf-core'):RegisterUnit('player')
