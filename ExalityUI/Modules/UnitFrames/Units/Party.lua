---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

---@class EXUIOptionsEditor
local editor = EXUI:GetModule('editor')

---@class EXUIUnitFramesParty
local party = EXUI:GetModule('uf-unit-party')

party.unit = 'party'
party.container = nil
party.frames = {}

party.Init = function(self)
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
        ['overrideHealthColor'] = true,
        ['useCustomHealthColor'] = false,
        ['useSmoothHealthColor'] = false,
        ['customHealthColor'] = { r = 0.5, g = 0.5, b = 0.5, a = 1 },
        ['useClassColoredBackdrop'] = false,
        ['useCustomBackdropColor'] = true,
        ['customBackdropColor'] = { r = 0.07, g = 0.07, b = 0.07, a = 1 },
        ['useCustomHealthAbsorbsColor'] = false,
        ['healAbsorbColor'] = { r = 100 / 255, g = 100 / 255, b = 100 / 255, a = 0.8 },
        ['damageAbsorbColor'] = { r = 0, g = 133 / 255, b = 163 / 255, a = 1 },
        -- Header Specific
        ['sizeWidth'] = 160,
        ['sizeHeight'] = 50,
        ['barOrientation'] = 'HORIZONTAL',
        ['barReverseFill'] = false,
        ['positionAnchorPoint'] = 'CENTER',
        ['positionRelativePoint'] = 'CENTER',
        ['positionXOff'] = -570,
        ['positionYOff'] = 0,
        ['spacing'] = 0,
        -- Name
        ['nameEnable'] = true,
        ['nameFont'] = 'DMSans',
        ['nameFontSize'] = 12,
        ['nameFontFlag'] = 'OUTLINE',
        ['nameFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['nameAnchorPoint'] = 'BOTTOMLEFT',
        ['nameRelativeAnchorPoint'] = 'BOTTOMLEFT',
        ['nameTag'] = '[name]',
        ['nameXOffset'] = 3,
        ['nameYOffset'] = 2,
        ['nameMaxWidth'] = 60,
        -- Health Text
        ['healthEnable'] = false,
        ['healthFont'] = 'DMSans',
        ['healthFontSize'] = 12,
        ['healthFontFlag'] = 'OUTLINE',
        ['healthFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['healthAnchorPoint'] = 'RIGHT',
        ['healthRelativeAnchorPoint'] = 'RIGHT',
        ['healthXOffset'] = -5,
        ['healthYOffset'] = -10,
        ['healthTag'] = '[curhp:formatted]',
        -- Health Percentage
        ['healthpercEnable'] = true,
        ['healthpercFont'] = 'DMSans',
        ['healthpercFontSize'] = 13,
        ['healthpercFontFlag'] = 'OUTLINE',
        ['healthpercFontColor'] = { r = 1, g = 1, b = 1, a = 1 },
        ['healthpercAnchorPoint'] = 'BOTTOMRIGHT',
        ['healthpercRelativeAnchorPoint'] = 'BOTTOMRIGHT',
        ['healthpercXOffset'] = -3,
        ['healthpercYOffset'] = 3,
        ['healthpercTag'] = '[perhp]%',
        -- Power
        ['powerEnable'] = true,
        ['powerHeight'] = 3,
        ['powerOrientation'] = 'HORIZONTAL',
        ['powerReverseFill'] = false,
        -- Raid Roles
        ['raidRolesEnable'] = true,
        ['raidRolesAnchorPoint'] = 'LEFT',
        ['raidRolesRelativeAnchorPoint'] = 'TOPLEFT',
        ['raidRolesXOff'] = 0,
        ['raidRolesYOff'] = 0,
        ['raidRolesScale'] = 1,
        -- Raid Target Indicator
        ['raidTargetIndicatorEnable'] = true,
        ['raidTargetIndicatorAnchorPoint'] = 'CENTER',
        ['raidTargetIndicatorRelativeAnchorPoint'] = 'TOP',
        ['raidTargetIndicatorXOff'] = 0,
        ['raidTargetIndicatorYOff'] = 0,
        ['raidTargetIndicatorScale'] = 1,
        -- Offline Text
        ['offlineEnable'] = true,
        ['offlineFont'] = 'DMSans',
        ['offlineFontSize'] = 10,
        ['offlineFontFlag'] = 'OUTLINE',
        ['offlineFontColor'] = { r = 1, g = 0, b = 0, a = 1 },
        ['offlineAnchorPoint'] = 'CENTER',
        ['offlineRelativeAnchorPoint'] = 'CENTER',
        ['offlineXOffset'] = 0,
        ['offlineYOffset'] = 0,
        ['offlineTag'] = '[offline]',
        -- Resurrect Indicator
        ['ressurectEnable'] = true,
        ['ressurectAnchorPoint'] = 'CENTER',
        ['ressurectRelativeAnchorPoint'] = 'CENTER',
        ['ressurectXOff'] = 0,
        ['ressurectYOff'] = 0,
        ['ressurectScale'] = 1,
        -- Summon Indicator
        ['summonEnable'] = true,
        ['summonAnchorPoint'] = 'CENTER',
        ['summonRelativeAnchorPoint'] = 'CENTER',
        ['summonXOff'] = 0,
        ['summonYOff'] = 0,
        ['summonScale'] = 1,
        -- Absorbs
        ['damageAbsorbEnable'] = true,
        ['damageAbsorbShowOverIndicator'] = false,
        ['damageAbsorbShowAt'] = 'AS_EXTENSION',
        ['healAbsorbEnable'] = true,
        ['healAbsorbShowOverIndicator'] = true,
        -- Phase Indicator
        ['phaseIndicatorEnable'] = true,
        ['phaseIndicatorAnchorPoint'] = 'CENTER',
        ['phaseIndicatorRelativeAnchorPoint'] = 'CENTER',
        ['phaseIndicatorXOff'] = 0,
        ['phaseIndicatorYOff'] = 0,
        ['phaseIndicatorScale'] = 1,
        -- Group Role Indicator
        ['groupRoleIndicatorEnable'] = true,
        ['groupRoleIndicatorAnchorPoint'] = 'TOPLEFT',
        ['groupRoleIndicatorRelativeAnchorPoint'] = 'TOPLEFT',
        ['groupRoleIndicatorXOff'] = 3,
        ['groupRoleIndicatorYOff'] = -3,
        ['groupRoleIndicatorScale'] = 0.8,
        ['groupRoleIndicatorHideTank'] = true,
        ['groupRoleIndicatorHideHealer'] = false,
        ['groupRoleIndicatorHideDamager'] = true,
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
        -- Targeting
        ['targetBorderEnable'] = true,
        ['targetBorderColor'] = { r = 1, g = 1, b = 1, a = 0.55 },
        ['mouseoverBorderEnable'] = false,
        ['mouseoverBorderColor'] = { r = 1, g = 1, b = 1, a = 0.7 },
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
            ['le3WTvMPFh'] = {
                ['enable'] = true,
                ['tag'] = '[status]',
                ['font'] = 'DMSans',
                ['fontSize'] = 12,
                ['fontFlag'] = 'OUTLINE',
                ['fontColor'] = { r = 1, g = 1, b = 1, a = 1 },
                ['fontShadow'] = false,
                ['fontShadowX'] = 1,
                ['fontShadowY'] = -1,
                ['fontShadowColor'] = { r = 0, g = 0, b = 0, a = 1 },
                ['anchorPoint'] = 'RIGHT',
                ['relativeAnchorPoint'] = 'RIGHT',
                ['XOffset'] = 0,
                ['YOffset'] = 0,
                ['maxWidth'] = 100,
                ['frameStrata'] = 'LOW',
                ['frameLevel'] = 1,
            },
        },
    })

    local shouldShowBlizzardFrame = core:GetValueForUnit('party', 'showBlizzardFrame') and
        not core:GetValueForUnit('party', 'enable')
    if not shouldShowBlizzardFrame then
        EXUI:GetModule('uf-unit-raid'):DisableBlizzard()
    end
end

party.Create = function(self, frame, unit)
    core:Base(frame)

    frame.Health = EXUI:GetModule('uf-element-health'):Create(frame)
    frame.Portrait = EXUI:GetModule('uf-element-portrait'):Create(frame)
    frame.Name = EXUI:GetModule('uf-element-name'):Create(frame)
    frame.Range = EXUI:GetModule('uf-element-range'):Create(frame)
    frame.HealthText = EXUI:GetModule('uf-element-health-text'):Create(frame)
    frame.HealthPerc = EXUI:GetModule('uf-element-health-perc'):Create(frame)
    frame.Power = EXUI:GetModule('uf-element-power'):Create(frame)
    frame.RaidTargetIndicator = EXUI:GetModule('uf-element-raid-target-indicator'):Create(frame)
    frame.RaidRoles = EXUI:GetModule('uf-element-raid-roles'):Create(frame)
    frame.PhaseIndicator = EXUI:GetModule('uf-element-phase-indicator'):Create(frame)
    frame.Offline = EXUI:GetModule('uf-element-offline'):Create(frame)
    frame.HealthPrediction = EXUI:GetModule('uf-element-healthprediction'):Create(frame)
    frame.ReadyCheckIndicator = EXUI:GetModule('uf-element-ready-check-indicator'):Create(frame)
    frame.ResurrectIndicator = EXUI:GetModule('uf-element-ressurect-indicator'):Create(frame)
    frame.SummonIndicator = EXUI:GetModule('uf-element-summon-indicator'):Create(frame)
    frame.CustomTexts = EXUI:GetModule('uf-element-custom-texts'):Create(frame)
    frame.GroupRoleIndicator = EXUI:GetModule('uf-element-group-role-indicator'):Create(frame)
    frame.DispelOverlay = EXUI:GetModule('uf-element-dispel-overlay'):Create(frame)
    frame.SelectionHighlight = EXUI:GetModule('uf-element-selection-highlight'):Create(frame)

    frame.Update = function(self) party:Update(self) end

    self:Update(frame)
end

party.Update = function(self, frame)
    local db = frame.db
    if (not InCombatLockdown()) then
        EXUI:SetSize(frame, db.sizeWidth, db.sizeHeight)
    end

    core:UpdateFrame(frame)
end

core:RegisterPlayerGroupUnit('party', 'party', {
    showParty = true,
    showPlayer = true,
    showSolo = true,
    showRaid = false,
    yOffset = 1
})
