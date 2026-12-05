---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesOptionsCore
local core = EXUI:GetModule('uf-options-core')

---@class EXUIUnitFramesCore
local ufCore = EXUI:GetModule('uf-core')

core:AddOption({
    name = 'Boss',
    id = 'boss',
    allowPreview = true,
    menu = {
        {
            name = 'General',
            id = 'general',
            options = {
                function()
                    local options = EXUI:GetModule('uf-options-general-frame'):GetOptions('boss')
                    table.insert(options, 2, {
                        type = 'toggle',
                        label = 'Fade Out of Range',
                        name = 'fadeOutOfRange',
                        tooltip = {
                            text =
                            'Fades the boss frame the same way party and raid frames fade when you are too far away.',
                        },
                        currentValue = function()
                            return ufCore:GetValueForUnit('boss', 'fadeOutOfRange')
                        end,
                        onChange = function(value)
                            ufCore:UpdateValueForUnit('boss', 'fadeOutOfRange', value)
                            ufCore:UpdateFrameForUnit('boss')
                        end,
                        width = 100,
                    })
                    return options
                end
            }
        },
        {
            name = 'Size & Position',
            id = 'sizeposition',
            options = {
                function()
                    return EXUI:GetModule('uf-options-size-and-position'):GetOptions('boss')
                end,
                {
                    type = 'range',
                    label = 'Spacing',
                    name = 'spacing',
                    min = 0,
                    max = 30,
                    step = 1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('boss', 'spacing')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('boss', 'spacing', value)
                        ufCore:UpdateFrameForUnit('boss')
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
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('boss', 'name')
                end,
                {
                    type = 'range',
                    label = 'Name Max Width %',
                    name = 'nameMaxWidth',
                    min = 0,
                    max = 100,
                    step = 1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('boss', 'nameMaxWidth')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('boss', 'nameMaxWidth', value)
                        ufCore:UpdateFrameForUnit('boss')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('boss', 'name')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('boss', 'name')
                end
            }
        },
        {
            name = 'Health Text',
            id = 'health',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('boss', 'health')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('boss', 'health')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('boss', 'health')
                end
            }
        },
        {
            name = 'Health %',
            id = 'healthperc',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('boss', 'healthperc')
                end,
                function()
                    return EXUI:GetModule('uf-options-generic-text'):GetOptions('boss', 'healthperc')
                end,
                function()
                    return EXUI:GetModule('uf-options-tag'):GetOptions('boss', 'healthperc')
                end
            }
        },
        {
            name = 'Absorbs',
            id = 'absorbs',
            options = {
                function()
                    return EXUI:GetModule('uf-options-absorbs'):GetOptions('boss')
                end
            }
        },
        {
            name = 'Power',
            id = 'power',
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('boss', 'power')
                end,
                {
                    type = 'range',
                    name = 'powerHeight',
                    label = 'Size',
                    currentValue = function()
                        return ufCore:GetValueForUnit('boss', 'powerHeight')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('boss', 'powerHeight', value)
                        ufCore:UpdateFrameForUnit('boss')
                    end,
                    width = 25
                },
                function()
                    return EXUI:GetModule('uf-options-bar-orientation'):GetOptions('boss', 'powerOrientation',
                        'powerReverseFill')
                end
            }
        },
        {
            name = 'Portrait',
            id = 'portrait',
            options = {
                function()
                    return EXUI:GetModule('uf-options-portrait'):GetOptions('boss')
                end
            }
        },
        {
            name = 'Cast Bar',
            id = 'castbar',
            allowPreview = true,
            options = {
                function()
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('boss', 'castbar')
                end,
                function()
                    return EXUI:GetModule('uf-options-cast-bar'):GetOptions('boss')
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
                        EXUI:GetModule('uf-aura-editor'):Show('boss')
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
                    return EXUI:GetModule('uf-options-generic-enable'):GetOptions('boss', 'raidTargetIndicator')
                end,
                {
                    type = 'range',
                    label = 'Scale',
                    name = 'raidTargetIndicatorScale',
                    min = 0.1,
                    max = 3,
                    step = 0.1,
                    currentValue = function()
                        return ufCore:GetValueForUnit('boss', 'raidTargetIndicatorScale')
                    end,
                    onChange = function(value)
                        ufCore:UpdateValueForUnit('boss', 'raidTargetIndicatorScale', value)
                        ufCore:UpdateFrameForUnit('boss')
                    end,
                },
                function()
                    return EXUI:GetModule('uf-options-generic-position'):GetOptions('boss', 'raidTargetIndicator')
                end,
            }
        },
        {
            name = 'Custom Texts',
            id = 'customtexts',
            options = {
                function()
                    return EXUI:GetModule('uf-options-custom-texts'):GetOptions('boss')
                end
            }
        }
    }
})
