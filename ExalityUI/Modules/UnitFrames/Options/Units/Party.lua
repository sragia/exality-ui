---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesOptionsCore
local core = EXUI:GetModule('uf-options-core')

---@class EXUIUnitFramesCore
local ufCore = EXUI:GetModule('uf-core')

core:AddOption({
    name = 'Party',
    id = 'party',
    allowPreview = true,
    menu = {
        {
            name = 'General',
            id = 'general',
            options = {
                function()
                    return EXUI:GetModule('uf-options-general-frame'):GetOptions('party')
                end
            }
        },
        {
            name = 'Size & Position',
            id = 'sizeposition',
            options = {
                function()
                    return EXUI:GetModule('uf-options-size-and-position'):GetOptions('party')
                end,
                {
                    type = 'range',
                    label = 'Spacing',
                    name = 'spacing',
                    min = -30,
                    max = 30,
                    step = 1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'spacing')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'spacing', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                    width = 20
                }
            }
        },
        {
            name = 'Name',
            id = 'name',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'name')
                end,
                {
                    type = 'range',
                    label = 'Name Max Width %',
                    name = 'nameMaxWidth',
                    min = 0,
                    max = 100,
                    step = 1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'nameMaxWidth')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'nameMaxWidth', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('party', 'name')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('party', 'name')
                end
            }
        },
        {
            name = 'Health Text',
            id = 'health',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'health')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('party', 'health')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('party', 'health')
                end
            }
        },
        {
            name = 'Health %',
            id = 'healthperc',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'healthperc')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('party', 'healthperc')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('party', 'healthperc')
                end
            }
        },
        {
            name = 'Absorbs',
            id = 'absorbs',
            options = {
                function()
                    return EXUI:GetModule('uf-options-absorbs'):GetOptions('party')
                end
            }
        },
        {
            name = 'Power',
            id = 'power',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'power')
                end,
                {
                    type = 'range',
                    name = 'powerHeight',
                    label = 'Size',
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'powerHeight')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'powerHeight', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                    width = 25
                },
                function()
                    return EXUI:GetModule('uf-options-bar-orientation'):GetOptions('party', 'powerOrientation',
                        'powerReverseFill')
                end
            }
        },
        {
            name = 'Portrait',
            id = 'portrait',
            options = {
                function()
                    return EXUI:GetModule('uf-options-portrait'):GetOptions('party')
                end
            }
        },
        {
            name = 'Auras',
            id = 'auras',
            options = {
                {
                    type = 'button',
                    label = 'Open Aura Editor',
                    name = 'openAuraEditor',
                    width = 100,
                    color = { 249 / 255, 95 / 255, 9 / 255, 1 },
                    onClick = function()
                        EXUI:GetModule('uf-aura-editor'):Show('party')
                    end,
                },
            }
        },
        {
            name = 'Marker Icon',
            id = 'markericon',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'raidTargetIndicator')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'raidTargetIndicatorScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'raidTargetIndicatorScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'raidTargetIndicatorScale', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('party', 'raidTargetIndicator')
                end,
            }
        },
        {
            name = 'Raid Role Icons',
            id = 'raidroles',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'raidRoles')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'raidRolesScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'raidRolesScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'raidRolesScale', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('party', 'raidRoles')
                end,
            }
        },
        {
            name = 'Offline Text',
            id = 'offline',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'offline')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('party', 'offline')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('party', 'offline')
                end
            }
        },
        {
            name = 'Resurrect Icon',
            id = 'resurrectindicator',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'ressurect')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'ressurectScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'ressurectScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'ressurectScale', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('party', 'ressurect')
                end,
            }
        },
        {
            name = 'Summon Icon',
            id = 'summonindicator',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'summon')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'summonScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'summonScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'summonScale', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('party', 'summon')
                end,
            }
        },
        {
            name = 'Phase Indicator',
            id = 'phaseindicator',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'phaseIndicator')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'phaseIndicatorScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'phaseIndicatorScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'phaseIndicatorScale', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('party', 'phaseIndicator')
                end,
            }
        },
        {
            name = 'Group Role Icon',
            id = 'grouproleindicator',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('party', 'groupRoleIndicator')
                end,
                {
                    type = 'toggle',
                    label = 'Hide Tank',
                    name = 'groupRoleIndicatorHideTank',
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'groupRoleIndicatorHideTank')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'groupRoleIndicatorHideTank', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                    width = 33
                },
                {
                    type = 'toggle',
                    label = 'Hide Healer',
                    name = 'groupRoleIndicatorHideHealer',
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'groupRoleIndicatorHideHealer')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'groupRoleIndicatorHideHealer', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                    width = 33
                },
                {
                    type = 'toggle',
                    label = 'Hide DPS',
                    name = 'groupRoleIndicatorHideDamager',
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'groupRoleIndicatorHideDamager')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'groupRoleIndicatorHideDamager', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                    width = 34
                },
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'groupRoleIndicatorScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('party', 'groupRoleIndicatorScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('party', 'groupRoleIndicatorScale', value)
                        ufCore:UpdateFrameForUnit('party')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('party', 'groupRoleIndicator')
                end,
            }
        },
        {
            name = 'Dispel Overlay',
            id = 'dispeloverlay',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-dispel-overlay'):GetOptions('party')
                end
            }
        },
        {
            name = 'Custom Texts',
            id = 'customtexts',
            options = {
                function()
                    return EXUI:GetModule('uf-options-custom-texts'):GetOptions('party')
                end
            }
        }
    }
})
