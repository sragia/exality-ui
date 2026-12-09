---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesOptionsCore
local core = EXUI:GetModule('uf-options-core')

---@class EXUIUnitFramesCore
local ufCore = EXUI:GetModule('uf-core')

core:AddOption({
    name = 'Target of Target',
    id = 'targettarget',
    allowPreview = true,
    menu = {
        {
            name = 'General',
            id = 'general',
            options = {
                function()
                    return EXUI:GetModule('uf-options-general-frame'):GetOptions('targettarget')
                end
            }
        },
        {
            name = 'Size & Position',
            id = 'sizeposition',
            options = {
                function()
                    return EXUI:GetModule('uf-options-size-and-position'):GetOptions('targettarget')
                end
            }
        },
        {
            name = 'Name',
            id = 'name',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('targettarget', 'name')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('targettarget', 'name')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('targettarget', 'name')
                end
            }
        },
        {
            name = 'Health Text',
            id = 'health',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('targettarget', 'health')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('targettarget', 'health')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('targettarget', 'health')
                end
            }
        },
        {
            name = 'Health %',
            id = 'healthperc',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('targettarget', 'healthperc')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('targettarget', 'healthperc')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('targettarget', 'healthperc')
                end
            }
        },
        {
            name = 'Absorbs',
            id = 'absorbs',
            options = {
                function()
                    return EXUI:GetModule('uf-options-absorbs'):GetOptions('targettarget')
                end
            }
        },
        {
            name = 'Power',
            id = 'power',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('targettarget', 'power')
                end,
                {
                    type = 'range',
                    name = 'powerHeight',
                    label = 'Size',
                    currentValue = function()
                        return ufCore:GetValueForUnit('targettarget', 'powerHeight')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('targettarget', 'powerHeight', value)
                        ufCore:UpdateFrameForUnit('targettarget')
                    end,
                    width = 25
                },
                function()
                    return EXUI:GetModule('uf-options-bar-orientation'):GetOptions('targettarget', 'powerOrientation',
                        'powerReverseFill')
                end
            }
        },
        {
            name = 'Portrait',
            id = 'portrait',
            options = {
                function()
                    return EXUI:GetModule('uf-options-portrait'):GetOptions('targettarget')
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
                        EXUI:GetModule('uf-aura-editor'):Show('targettarget')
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
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('targettarget', 'raidTargetIndicator')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'raidTargetIndicatorScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('targettarget', 'raidTargetIndicatorScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('targettarget', 'raidTargetIndicatorScale', value)
                        ufCore:UpdateFrameForUnit('targettarget')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('targettarget', 'raidTargetIndicator')
                end,
            }
        },
        {
            name = 'Raid Role Icons',
            id = 'raidroles',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('targettarget', 'raidRoles')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'raidRolesScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('targettarget', 'raidRolesScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('targettarget', 'raidRolesScale', value)
                        ufCore:UpdateFrameForUnit('targettarget')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('targettarget', 'raidRoles')
                end,
            }
        },
        {
            name = 'Offline Text',
            id = 'offline',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('targettarget', 'offline')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('targettarget', 'offline')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('targettarget', 'offline')
                end
            }
        },
        {
            name = 'Resurrect Icon',
            id = 'resurrectindicator',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('targettarget', 'ressurect')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'ressurectScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('targettarget', 'ressurectScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('targettarget', 'ressurectScale', value)
                        ufCore:UpdateFrameForUnit('targettarget')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('targettarget', 'ressurect')
                end,
            }
        },
        {
            name = 'Summon Icon',
            id = 'summonindicator',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('targettarget', 'summon')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'summonScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('targettarget', 'summonScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('targettarget', 'summonScale', value)
                        ufCore:UpdateFrameForUnit('targettarget')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('targettarget', 'summon')
                end,
            }
        },
        {
            name = 'Phase Indicator',
            id = 'phaseindicator',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('targettarget', 'phaseIndicator')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'phaseIndicatorScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('targettarget', 'phaseIndicatorScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('targettarget', 'phaseIndicatorScale', value)
                        ufCore:UpdateFrameForUnit('targettarget')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('targettarget', 'phaseIndicator')
                end,
            }
        },
        {
            name = 'Dispel Overlay',
            id = 'dispeloverlay',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-dispel-overlay'):GetOptions('targettarget')
                end
            }
        },
        {
            name = 'Custom Texts',
            id = 'customtexts',
            options = {
                function()
                    return EXUI:GetModule('uf-options-custom-texts'):GetOptions('targettarget')
                end
            }
        }
    }
})
