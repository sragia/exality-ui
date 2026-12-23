---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUINameplatesOptionsHelpers
local helpers = EXUI:GetModule('np-options-helpers')

---@class EXUINameplatesCore
local npCore = EXUI:GetModule('np-core')

---@class EXUINameplatesOptionsHealth
local health = EXUI:GetModule('np-options-health')

local function isGradient()
    return helpers.Get('healthGradientMode') == 'gradient'
end

-- Color that turns into a gradient input while the health bar uses a gradient fill
local function healthColor(label, key, width, depends)
    return EXUI.barGradient:ColorFields({
        label = label,
        name = key,
        width = width,
        depends = depends,
        isGradient = isGradient,
        getColor = function() return helpers.Get(key) end,
        setColor = function(value) helpers.Set(key, value) end,
        getEnd = function() return helpers.Get(key .. 'GradientEnd') end,
        setEnd = function(value) npCore:SetValue(key .. 'GradientEnd', value) end,
        texture = function() return helpers.Get('statusBarTexture') end,
    })
end

-- End color drawn over colors that can't be changed here (reaction, class)
local function gradientEnd(label, key, width, depends)
    return {
        type = 'color-picker',
        label = label,
        name = key,
        width = width,
        depends = function()
            return isGradient() and depends()
        end,
        currentValue = function()
            return helpers.Get(key) or { r = 0, g = 0, b = 0, a = 0.6 }
        end,
        onChange = function(value)
            helpers.Set(key, value)
        end,
    }
end

local function curveColor(label, name, breakpoint)
    return EXUI.barGradient:ColorFields({
        label = label,
        name = name,
        width = 20,
        depends = function()
            return npCore:GetValue('healthColorMode') == 'curve'
        end,
        isGradient = isGradient,
        getColor = function()
            local curve = npCore:GetValue('healthCurve')
            return curve and curve[breakpoint]
        end,
        setColor = function(value)
            local curve = npCore:GetValue('healthCurve') or {}
            curve[breakpoint] = value
            helpers.Set('healthCurve', curve)
            npCore:UpdateHealthCurve()
        end,
        getEnd = function()
            local ends = npCore:GetValue('healthCurveGradientEnd')
            return ends and ends[breakpoint]
        end,
        setEnd = function(value)
            local ends = npCore:GetValue('healthCurveGradientEnd') or {}
            ends[breakpoint] = value
            npCore:SetValue('healthCurveGradientEnd', ends)
        end,
        texture = function() return helpers.Get('statusBarTexture') end,
    })
end

-- Accepts single fields and lists of fields
local function collect(...)
    local fields = {}
    for i = 1, select('#', ...) do
        local item = select(i, ...)
        if item.type then
            fields[#fields + 1] = item
        else
            EXUI.utils.append(fields, item)
        end
    end
    return fields
end

local function refreshView()
    EXUI:GetModule('np-options'):RefreshCurrentView()
end

function health:GetMenu()
    return {
        {
            id = 'base',
            name = 'Base Color',
            options = function()
                local colorMode = helpers.Dropdown('Color Mode', 'healthColorMode', function()
                    return {
                        custom = 'Custom',
                        reaction = 'Reaction',
                        curve = 'Health Curve',
                    }
                end, 25)
                local setMode = colorMode.onChange
                colorMode.onChange = function(value)
                    setMode(value)
                    refreshView()
                end
                local customColor = healthColor('Custom Color', 'customHealthColor', 25)
                customColor[1].tooltip = { text = 'Used in Custom mode and whenever no other color applies.' }
                customColor[2].tooltip = customColor[1].tooltip
                return collect(
                    colorMode,
                    EXUI.barGradient:FillFields('health', helpers.Get, helpers.Set, {
                        label = 'Health Fill',
                        width = 25,
                        refreshOptions = refreshView,
                    }),
                    { type = 'spacer', width = 25 },
                    customColor,
                    helpers.Color('Backdrop', 'healthBackdropColor', 25),
                    gradientEnd('Reaction Gradient End', 'reactionGradientEnd', 25, function()
                        return helpers.Get('healthColorMode') == 'reaction'
                    end),
                    { type = 'title', label = 'Health Curve', width = 100 },
                    curveColor('0%', 'healthCurve0', 0),
                    curveColor('25%', 'healthCurve025', 0.25),
                    curveColor('50%', 'healthCurve05', 0.5),
                    curveColor('75%', 'healthCurve075', 0.75),
                    curveColor('100%', 'healthCurve1', 1)
                )
            end,
        },
        {
            id = 'conditional',
            name = 'Colors',
            options = function()
                local function when(...)
                    local keys = { ... }
                    return function()
                        for _, key in ipairs(keys) do
                            if not helpers.Get(key) then
                                return false
                            end
                        end
                        return true
                    end
                end
                local function colorWhen(label, key, ...)
                    return healthColor(label, key, 25, when(...))
                end
                local function toggleWhen(label, key, width, ...)
                    local field = helpers.Toggle(label, key, width)
                    field.depends = when(...)
                    return field
                end
                local playerColor = healthColor('Color', 'enemyPlayerColor', 25, function()
                    return helpers.Get('colorEnemyPlayer') and not helpers.Get('enemyPlayerUseClassColor')
                end)
                local classEnd = gradientEnd('Gradient End', 'enemyPlayerClassGradientEnd', 25, function()
                    return helpers.Get('colorEnemyPlayer') and helpers.Get('enemyPlayerUseClassColor')
                end)
                classEnd.shareSlot = true
                local rankOverThreat = helpers.Toggle('Rank Over Aggro in Dungeons', 'rankOverThreatInDungeon', 100)
                rankOverThreat.tooltip = {
                    text = 'While you tank in a dungeon, caster and miniboss colors take priority over threat colors.',
                }
                return collect(
                    { type = 'title', label = 'State', width = 100 },
                    helpers.Toggle('Color Tapped', 'colorTapped', 50),
                    colorWhen('Color', 'tappedColor', 'colorTapped'),
                    helpers.Toggle('Color Quest', 'colorQuest', 50),
                    colorWhen('Color', 'questColor', 'colorQuest'),
                    helpers.Toggle('Color While Casting', 'colorCasting', 50),
                    colorWhen('Color', 'castingColor', 'colorCasting'),
                    { type = 'title', label = 'Combat', width = 100 },
                    helpers.Toggle('Color Threat', 'colorThreat', 100),
                    colorWhen('Aggro', 'threatHaveAggro', 'colorThreat'),
                    colorWhen('Losing Aggro', 'threatAggroLow', 'colorThreat'),
                    colorWhen('No Aggro', 'threatNoAggro', 'colorThreat'),
                    toggleWhen('Color Co-Tank Aggro', 'colorCoTank', 50, 'colorThreat'),
                    colorWhen('Co-Tank Aggro', 'threatCoTank', 'colorThreat', 'colorCoTank'),
                    colorWhen('Overaggroing', 'threatPullingTank', 'colorThreat', 'colorCoTank'),
                    rankOverThreat,
                    { type = 'title', label = 'Units', width = 100 },
                    helpers.Toggle('Color Encounter Boss', 'colorEncounterBoss', 50),
                    colorWhen('Color', 'encounterBossColor', 'colorEncounterBoss'),
                    helpers.Toggle('Color Enemy Players', 'colorEnemyPlayer', 50),
                    toggleWhen('Use Class Color', 'enemyPlayerUseClassColor', 25, 'colorEnemyPlayer'),
                    playerColor,
                    classEnd,
                    helpers.Toggle('Color Pets', 'colorPet', 50),
                    colorWhen('Color', 'petColor', 'colorPet'),
                    helpers.Toggle('Color Neutral', 'colorNeutral', 50),
                    colorWhen('Neutral', 'neutralColor', 'colorNeutral'),
                    colorWhen('Unfriendly', 'unfriendlyColor', 'colorNeutral'),
                    helpers.Toggle('Color Casters in Instances', 'colorCaster', 50),
                    colorWhen('Color', 'casterColor', 'colorCaster'),
                    { type = 'title', label = 'Rank', width = 100 },
                    helpers.Toggle('Color Miniboss', 'colorMiniboss', 50),
                    colorWhen('Color', 'minibossColor', 'colorMiniboss'),
                    helpers.Toggle('Color by Level Difference (Outside Instances)', 'colorLevelDiff', 100),
                    colorWhen('+1 Level', 'levelDiffColor1', 'colorLevelDiff'),
                    colorWhen('+2 Levels', 'levelDiffColor2', 'colorLevelDiff'),
                    colorWhen('+3 Levels', 'levelDiffColor3', 'colorLevelDiff'),
                    colorWhen('+4 and Above', 'levelDiffColor4', 'colorLevelDiff'),
                    helpers.Toggle('Color by Classification', 'colorClassification', 100),
                    colorWhen('Elite', 'classificationElite', 'colorClassification'),
                    colorWhen('Rare', 'classificationRare', 'colorClassification'),
                    colorWhen('Rare Elite', 'classificationRareElite', 'colorClassification'),
                    colorWhen('World Boss', 'classificationWorldBoss', 'colorClassification'),
                    colorWhen('Minus', 'classificationMinus', 'colorClassification'),
                    colorWhen('Trivial', 'classificationTrivial', 'colorClassification'),
                    { type = 'title', label = 'Execute Range', width = 100 },
                    helpers.Toggle('Enable', 'executeEnable', 100),
                    (function()
                        local field = helpers.Range('Threshold %', 'executeThreshold', 5, 50, 1, 33)
                        field.depends = when('executeEnable')
                        return field
                    end)(),
                    (function()
                        local field = helpers.Dropdown('Style', 'executeStyle', function()
                            return {
                                border = { label = 'Border', order = 1 },
                                glow = { label = 'Glow', order = 2 },
                            }
                        end, 33)
                        field.depends = when('executeEnable')
                        return field
                    end)(),
                    (function()
                        local field = helpers.Color('Color', 'executeColor', 33)
                        field.depends = when('executeEnable')
                        return field
                    end)()
                )
            end,
        },
        {
            id = 'absorbs',
            name = 'Absorbs',
            options = function()
                local function when(key, field)
                    field.depends = function()
                        return helpers.Get(key)
                    end
                    return field
                end
                local showAt = when('damageAbsorbEnable', helpers.Dropdown('Position', 'damageAbsorbShowAt', function()
                    return {
                        AS_EXTENSION = 'As Extension of Health',
                        AT_END = 'At the End of the Health Bar',
                        AT_START = 'At the Start of the Health Bar',
                    }
                end, 50))
                local overDamage = helpers.Toggle('Over Absorb Indicator', 'damageAbsorbShowOverIndicator', 50)
                overDamage.depends = function()
                    return helpers.Get('damageAbsorbEnable') and helpers.Get('damageAbsorbShowAt') == 'AS_EXTENSION'
                end
                local setShowAt = showAt.onChange
                showAt.onChange = function(value)
                    setShowAt(value)
                    refreshView()
                end
                return {
                    { type = 'title', label = 'Damage Absorb', width = 100 },
                    helpers.Toggle('Enable', 'damageAbsorbEnable', 50),
                    when('damageAbsorbEnable', helpers.Color('Color', 'damageAbsorbColor', 25)),
                    when('damageAbsorbEnable', helpers.TextureDropdown('Texture', 'damageAbsorbTexture', 25)),
                    showAt,
                    overDamage,
                    { type = 'title', label = 'Heal Absorb', width = 100 },
                    helpers.Toggle('Enable', 'healAbsorbEnable', 50),
                    when('healAbsorbEnable', helpers.Color('Color', 'healAbsorbColor', 25)),
                    when('healAbsorbEnable', helpers.TextureDropdown('Texture', 'healAbsorbTexture', 25)),
                    when('healAbsorbEnable', helpers.Toggle('Over Absorb Indicator', 'healAbsorbShowOverIndicator', 50)),
                }
            end,
        },
    }
end
