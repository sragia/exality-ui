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

function health:GetMenu()
    return {
        {
            id = 'base',
            name = 'Base Color',
            options = function()
                return collect(
                    helpers.Dropdown('Color Mode', 'healthColorMode', function()
                        return {
                            custom = 'Custom',
                            reaction = 'Reaction',
                            curve = 'Health Curve',
                        }
                    end, 33),
                    EXUI.barGradient:FillFields('health', helpers.Get, helpers.Set, {
                        label = 'Health Fill',
                        width = 33,
                        refreshOptions = function() EXUI:GetModule('np-options'):RefreshCurrentView() end,
                    }),
                    healthColor('Custom Color', 'customHealthColor', 33),
                    helpers.Color('Backdrop', 'healthBackdropColor', 33),
                    gradientEnd('Reaction Gradient End', 'reactionGradientEnd', 33, function()
                        return helpers.Get('healthColorMode') == 'reaction'
                    end),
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
                local function colorWhen(label, key, width, dependsKey)
                    return healthColor(label, key, width, function()
                        return helpers.Get(dependsKey)
                    end)
                end
                local playerColor = healthColor('Enemy Player Color', 'enemyPlayerColor', 50, function()
                    return helpers.Get('colorEnemyPlayer') and not helpers.Get('enemyPlayerUseClassColor')
                end)
                local classEnd = gradientEnd('Class Color Gradient End', 'enemyPlayerClassGradientEnd', 50, function()
                    return helpers.Get('colorEnemyPlayer') and helpers.Get('enemyPlayerUseClassColor')
                end)
                local classColorToggle = helpers.Toggle('Use Class Color', 'enemyPlayerUseClassColor')
                classColorToggle.depends = function()
                    return helpers.Get('colorEnemyPlayer')
                end
                local classificationDepends = function()
                    return helpers.Get('colorClassification')
                end
                local elite = healthColor('Elite', 'classificationElite', 25, classificationDepends)
                local rare = healthColor('Rare', 'classificationRare', 25, classificationDepends)
                local rareElite = healthColor('Rare Elite', 'classificationRareElite', 25, classificationDepends)
                local worldBoss = healthColor('World Boss', 'classificationWorldBoss', 25, classificationDepends)
                local minus = healthColor('Minus', 'classificationMinus', 25, classificationDepends)
                local trivial = healthColor('Trivial', 'classificationTrivial', 25, classificationDepends)
                return collect(
                    { type = 'title', label = 'State',  width = 100 },
                    helpers.Toggle('Color Tapped', 'colorTapped'),
                    colorWhen('Tapped Color', 'tappedColor', 50, 'colorTapped'),
                    helpers.Toggle('Color Quest', 'colorQuest'),
                    colorWhen('Quest Color', 'questColor', 50, 'colorQuest'),
                    helpers.Toggle('Color While Casting', 'colorCasting'),
                    colorWhen('Casting Color', 'castingColor', 50, 'colorCasting'),
                    { type = 'title', label = 'Combat', width = 100 },
                    helpers.Toggle('Color Threat', 'colorThreat'),
                    colorWhen('Aggro', 'threatHaveAggro', 33, 'colorThreat'),
                    colorWhen('Losing Aggro', 'threatAggroLow', 33, 'colorThreat'),
                    colorWhen('No Aggro', 'threatNoAggro', 33, 'colorThreat'),
                    helpers.Toggle('Color Co-Tank Aggro', 'colorCoTank'),
                    colorWhen('Co-Tank Aggro', 'threatCoTank', 50, 'colorCoTank'),
                    colorWhen('Overaggroing', 'threatPullingTank', 50, 'colorCoTank'),
                    helpers.Toggle('Rank Over Aggro in Dungeons', 'rankOverThreatInDungeon'),
                    { type = 'title', label = 'Units', width = 100 },
                    helpers.Toggle('Color Encounter Boss', 'colorEncounterBoss'),
                    colorWhen('Encounter Boss Color', 'encounterBossColor', 50, 'colorEncounterBoss'),
                    helpers.Toggle('Color Enemy Players', 'colorEnemyPlayer'),
                    classColorToggle,
                    playerColor,
                    classEnd,
                    helpers.Toggle('Color Pets', 'colorPet'),
                    colorWhen('Pet Color', 'petColor', 50, 'colorPet'),
                    helpers.Toggle('Color Neutral', 'colorNeutral'),
                    colorWhen('Neutral Color', 'neutralColor', 50, 'colorNeutral'),
                    colorWhen('Unfriendly Color', 'unfriendlyColor', 50, 'colorNeutral'),
                    helpers.Toggle('Color Casters in Instances', 'colorCaster'),
                    colorWhen('Caster Color', 'casterColor', 50, 'colorCaster'),
                    { type = 'title', label = 'Rank',  width = 100 },
                    helpers.Toggle('Color Miniboss', 'colorMiniboss'),
                    colorWhen('Miniboss Color', 'minibossColor', 50, 'colorMiniboss'),
                    helpers.Toggle('Color by Level Difference (Outside Instances)', 'colorLevelDiff'),
                    colorWhen('+1 Level', 'levelDiffColor1', 25, 'colorLevelDiff'),
                    colorWhen('+2 Levels', 'levelDiffColor2', 25, 'colorLevelDiff'),
                    colorWhen('+3 Levels', 'levelDiffColor3', 25, 'colorLevelDiff'),
                    colorWhen('+4 and Above', 'levelDiffColor4', 25, 'colorLevelDiff'),
                    helpers.Toggle('Color by Classification', 'colorClassification'),
                    elite,
                    rare,
                    rareElite,
                    worldBoss,
                    minus,
                    trivial
                )
            end,
        },
        {
            id = 'absorbs',
            name = 'Absorbs',
            options = function()
                local damageEnable = function()
                    return helpers.Get('damageAbsorbEnable')
                end
                local healEnable = function()
                    return helpers.Get('healAbsorbEnable')
                end
                local showAt = helpers.Dropdown('Show Damage Absorb', 'damageAbsorbShowAt', function()
                    return {
                        AS_EXTENSION = 'As Extension of Health',
                        AT_END = 'At the End of the Health Bar',
                        AT_START = 'At the Start of the Health Bar',
                    }
                end, 50)
                showAt.depends = damageEnable
                local overDamage = helpers.Toggle('Show Over Damage Absorb Indicator', 'damageAbsorbShowOverIndicator')
                overDamage.depends = function()
                    return helpers.Get('damageAbsorbEnable') and helpers.Get('damageAbsorbShowAt') == 'AS_EXTENSION'
                end
                local damageTexture = helpers.TextureDropdown('Damage Absorb Texture', 'damageAbsorbTexture', 50)
                damageTexture.depends = damageEnable
                local damageColor = helpers.Color('Damage Absorb Color', 'damageAbsorbColor', 50)
                damageColor.depends = damageEnable
                local overHeal = helpers.Toggle('Show Over Heal Absorb Indicator', 'healAbsorbShowOverIndicator')
                overHeal.depends = healEnable
                local healTexture = helpers.TextureDropdown('Heal Absorb Texture', 'healAbsorbTexture', 50)
                healTexture.depends = healEnable
                local healColor = helpers.Color('Heal Absorb Color', 'healAbsorbColor', 50)
                healColor.depends = healEnable
                return {
                    { type = 'title', label = 'Damage Absorb', width = 100 },
                    helpers.Toggle('Enable', 'damageAbsorbEnable'),
                    showAt,
                    overDamage,
                    damageTexture,
                    damageColor,
                    { type = 'title', label = 'Heal Absorb',   width = 100 },
                    helpers.Toggle('Enable', 'healAbsorbEnable'),
                    overHeal,
                    healTexture,
                    healColor,
                }
            end,
        },
    }
end
