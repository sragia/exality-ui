---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local ufCore = EXUI:GetModule('uf-core')

---@class EXUIUnitFramesOptionsCore
local core = EXUI:GetModule('uf-options-core')

core:AddOption({
    name = 'Player',
    id = 'player',
    menu = {
        {
            name = 'General',
            id = 'general',
            options = {
                function()
                    return EXUI:GetModule('uf-options-general-frame'):GetOptions('player')
                end
            }
        },
        {
            name = 'Size & Position',
            id = 'sizeposition',
            options = {
                function()
                    return EXUI:GetModule('uf-options-size-and-position'):GetOptions('player')
                end
            }
        },
        {
            name = 'Name',
            id = 'name',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('player', 'name')
                end,
                {
                    type = 'range',
                    label = 'Name Max Width %',
                    name = 'nameMaxWidth',
                    min = 0,
                    max = 100,
                    step = 1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('player', 'nameMaxWidth')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('player', 'nameMaxWidth', value)
                        ufCore:UpdateFrameForUnit('player')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('player', 'name')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('player', 'name')
                end,
            }
        },
        {
            name = 'Health Text',
            id = 'health',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('player', 'health')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('player', 'health')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('player', 'health')
                end
            }
        },
        {
            name = 'Health %',
            id = 'healthperc',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('player', 'healthperc')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('player', 'healthperc')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('player', 'healthperc')
                end
            }
        },
        {
            name = 'Absorbs',
            id = 'absorbs',
            options = {
                function()
                    return EXUI:GetModule('uf-options-absorbs'):GetOptions('player')
                end
            }
        },
        {
            name = 'Power',
            id = 'power',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('player', 'power')
                end,
                {
                    type = 'range',
                    name = 'powerHeight',
                    label = 'Size',
                    currentValue = function()
                        return ufCore:GetValueForUnit('player', 'powerHeight')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('player', 'powerHeight', value)
                        ufCore:UpdateFrameForUnit('player')
                    end,
                    width = 25
                },
                function()
                    return EXUI:GetModule('uf-options-bar-orientation'):GetOptions('player', 'powerOrientation',
                        'powerReverseFill')
                end
            }
        },
        {
            name = 'Portrait',
            id = 'portrait',
            options = {
                function()
                    return EXUI:GetModule('uf-options-portrait'):GetOptions('player')
                end
            }
        },
        {
            name = 'Cast Bar',
            id = 'castbar',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('player', 'castbar')
                end,
                function()
                    return EXUI:GetModule('uf-options-cast-bar'):GetOptions('player')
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
                        EXUI:GetModule('uf-aura-editor'):Show('player')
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
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('player', 'raidTargetIndicator')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'raidTargetIndicatorScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('player', 'raidTargetIndicatorScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('player', 'raidTargetIndicatorScale', value)
                        ufCore:UpdateFrameForUnit('player')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('player', 'raidTargetIndicator')
                end,
            }
        },
        {
            name = 'Raid Role Icons',
            id = 'raidroles',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('player', 'raidRoles')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'raidRolesScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('player', 'raidRolesScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('player', 'raidRolesScale', value)
                        ufCore:UpdateFrameForUnit('player')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('player', 'raidRoles')
                end,
            }
        },
        {
            name = 'Combat Icon',
            id = 'combatindicator',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('player', 'combatIndicator')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'combatIndicatorScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('player', 'combatIndicatorScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('player', 'combatIndicatorScale', value)
                        ufCore:UpdateFrameForUnit('player')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('player', 'combatIndicator')
                end,
            }
        },
        {
            name = 'Resurrect Icon',
            id = 'resurrectindicator',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('player', 'ressurect')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'ressurectScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('player', 'ressurectScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('player', 'ressurectScale', value)
                        ufCore:UpdateFrameForUnit('player')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('player', 'ressurect')
                end,
            }
        },
        {
            name = 'Dispel Overlay',
            id = 'dispeloverlay',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-dispel-overlay'):GetOptions('player')
                end
            }
        },
        {
            name = 'Custom Texts',
            id = 'customtexts',
            options = {
                function()
                    return EXUI:GetModule('uf-options-custom-texts'):GetOptions('player')
                end
            }
        }
    }
})
