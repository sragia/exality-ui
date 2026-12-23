---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUICDMData
local data = EXUI:GetModule('cdm-data')

---@class EXUICDMDefaults
local defaults = EXUI:GetModule('cdm-defaults')

---@class EXUICDMConditions
local conditions = EXUI:GetModule('cdm-conditions')

---@class EXUICDMOptionsBuilder
local B = EXUI:GetModule('cdm-options-builder')

---@class EXUICDMConditionOptions
local conditionOptions = EXUI:GetModule('cdm-condition-options')

local LSM = LibStub:GetLibrary('LibSharedMedia-3.0', true)
local L = EXUI.L

local append = EXUI.utils.append

local function cdm()
    return EXUI:GetModule('cdm')
end

local function refreshAll()
    cdm():Refresh()
    optionsFields:RefreshOptions()
end

local ICON_BUTTON = 28
-- Row share per icon button; the button keeps its square size inside it.
local ICON_WIDTH = 5
-- When / Then column.
local FIRST_WIDTH = 33

local function usedWidth(fields)
    local used = 0
    for _, field in ipairs(fields) do
        used = used + (field.width or 25)
    end
    return used
end

-- Rows here keep their raw widths so rows ending in icon buttons share columns with the rest. Pads are built
-- from 25s and pieces under the grid's smallest step, so only the 33 column would snap and the row stays off the grid.
local function pad(fields, width)
    while width >= 25 do
        fields[#fields + 1] = B:Spacer(25)
        width = width - 25
    end
    local half = math.floor(width / 2)
    for _, piece in ipairs({ half, width - half }) do
        if piece > 0 then
            fields[#fields + 1] = B:Spacer(piece)
        end
    end
end

-- Pads a row to 100 so the next field starts a new row.
local function row(fields)
    local used = usedWidth(fields)
    if used < 100 then
        pad(fields, 100 - used)
    end
    return fields
end

local ICON_SPRITE = EXUI.const.textures.cdm.icons
local SPRITE_W, SPRITE_H = 172, 89

local function spriteCoord(left, top, right, bottom)
    return { left / SPRITE_W, (right + 1) / SPRITE_W, top / SPRITE_H, (bottom + 1) / SPRITE_H }
end

local ICONS = {
    chevronDown = {
        texCoord = spriteCoord(0, 9, 41, 38),
        hoverTexCoord = spriteCoord(0, 54, 41, 83),
        width = 23,
        height = 17,
    },
    chevronUp = {
        texCoord = spriteCoord(46, 9, 87, 38),
        hoverTexCoord = spriteCoord(46, 54, 87, 83),
        width = 23,
        height = 17,
    },
    delete = {
        texCoord = spriteCoord(92, 0, 131, 43),
        hoverTexCoord = spriteCoord(92, 45, 131, 88),
        width = 22,
        height = 24,
    },
    play = {
        texCoord = spriteCoord(136, 5, 171, 42),
        hoverTexCoord = spriteCoord(136, 49, 171, 86),
        width = 20,
        height = 21,
    },
}

local function iconButton(name, icon, onClick, disabled, tooltipText)
    local sprite = ICONS[icon]
    return {
        type = 'button',
        name = name,
        label = '',
        width = ICON_WIDTH,
        squareSize = ICON_BUTTON,
        iconOnly = true,
        disabled = disabled,
        tooltip = tooltipText and { text = tooltipText } or nil,
        icon = {
            texture = ICON_SPRITE,
            texCoord = sprite.texCoord,
            hoverTexCoord = sprite.hoverTexCoord,
            width = sprite.width,
            height = sprite.height,
        },
        onClick = onClick,
    }
end

local function removeButton(name, onClick, tooltipText)
    return iconButton(name, 'delete', onClick, false, tooltipText or 'Remove')
end

-- Puts the remove button at the end of the row.
local function withRemove(fields, name, onClick)
    pad(fields, 100 - usedWidth(fields) - ICON_WIDTH)
    fields[#fields + 1] = removeButton(name, onClick)
    return fields
end

local function bridgeTracks(spellIDs, kind)
    return EXUI:GetModule('cdm-bridge'):IsTracked(spellIDs, kind)
end

------------------------------------------------------------
-- Sections: the item's own rules first, then one per aura. Display order is priority.

local function getSections(node)
    local list = { { key = 'own', label = 'Rules' } }
    if node.source.type ~= 'aura' then
        for _, linked in ipairs(node.linkedAuras) do
            list[#list + 1] = { key = linked.id, label = L['%s (Linked Aura)']:format(conditions:AuraName(node, linked.id)) }
        end
    end
    return list
end

-- Keeps rules grouped by section, in section order, so the list order matches what options show.
local function normalize(node)
    local rank = {}
    for index, entry in ipairs(getSections(node)) do
        rank[entry.key] = index
    end
    for index, rule in ipairs(node.conditions) do
        rule.__position = index
    end
    table.sort(node.conditions, function(a, b)
        local rankA = rank[conditions:SectionOf(a)] or math.huge
        local rankB = rank[conditions:SectionOf(b)] or math.huge
        if rankA ~= rankB then
            return rankA < rankB
        end
        return a.__position < b.__position
    end)
    for _, rule in ipairs(node.conditions) do
        rule.__position = nil
    end
end

local function newEffect(effectType)
    local effect = { type = effectType }
    defaults:MergeEffect(effect)
    return effect
end

local function addRule(id, sectionKey)
    local node = data:GetNode(id)
    local first
    if sectionKey == 'own' then
        first = { key = node.source.type == 'aura' and 'combat:in' or 'cooldown:ready' }
    else
        first = { key = 'aura', aura = sectionKey, state = 'active' }
    end
    local rule = { checks = { first }, effects = { newEffect('glow') } }
    defaults:MergeRule(rule)
    table.insert(node.conditions, rule)
    normalize(node)
    refreshAll()
end

local function adjacentRuleIndex(list, ruleIndex, step)
    local section = conditions:SectionOf(list[ruleIndex])
    local other = ruleIndex + step
    while list[other] and conditions:SectionOf(list[other]) ~= section do
        other = other + step
    end
    return list[other] and other or nil
end

local function moveRule(id, ruleIndex, step)
    local list = data:GetNode(id).conditions
    local other = adjacentRuleIndex(list, ruleIndex, step)
    if other then
        list[ruleIndex], list[other] = list[other], list[ruleIndex]
        refreshAll()
    end
end

------------------------------------------------------------
-- Checks

-- Aura items check their own aura as 'aura:<state>', shown in the same list as the plain checks.
local function checkOptions(node, first)
    local options = {}
    for key, entry in pairs(conditions.CHECKS) do
        if entry.label and (first or not entry.live) and (not entry.sources or entry.sources[node.source.type]) then
            options[key] = { label = entry.label, order = entry.order }
        end
    end
    if first and node.source.type == 'aura' then
        for state, entry in pairs(conditions.AURA_STATES) do
            options['aura:' .. state] = { label = 'Aura ' .. entry.label, order = 20 + entry.order }
        end
    elseif not first then
        local keys = node.source.type == 'aura' and { 'source' } or {}
        for _, linked in ipairs(node.source.type ~= 'aura' and node.linkedAuras or {}) do
            keys[#keys + 1] = linked.id
        end
        for auraIndex, key in ipairs(keys) do
            for state, entry in pairs(conditions.AURA_IS) do
                options['auraIs:' .. key .. ':' .. state] = {
                    label = conditions:AuraName(node, key) .. ' ' .. entry.label,
                    order = 30 + auraIndex * 2 + entry.order,
                }
            end
        end
    end
    return options
end

-- Dropdown keys: plain check keys, 'aura:<state>' (own aura) and 'auraIs:<auraKey>:<state>'.
local function applyCheckKey(rule, check, value)
    local state = value:match('^aura:(.+)$')
    local auraKey, auraState = value:match('^auraIs:(.+):(%a+)$')
    if state then
        check.key, check.aura, check.state = 'aura', 'source', state
    elseif auraKey then
        check.key, check.aura, check.state = 'auraIs', auraKey, auraState
    else
        check.key, check.aura, check.state = value, nil, nil
    end
    defaults:MergeRule(rule)
end

local function checkValue(check)
    if check.key == 'aura' and check.aura == 'source' then
        return 'aura:' .. (check.state or 'active')
    elseif check.key == 'auraIs' then
        return 'auraIs:' .. tostring(check.aura) .. ':' .. tostring(check.state)
    end
    return check.key
end

local function firstEffect(node, rule)
    local pick, pickOrder
    for key, entry in pairs(conditions.EFFECTS) do
        if conditions:Support(node, rule, key) and (not pickOrder or entry.order < pickOrder) then
            pick, pickOrder = key, entry.order
        end
    end
    return pick
end

-- After a check changes: pandemic and aura time left take no And checks, and effects the new check cannot
-- drive are swapped for one it can.
local function fitRule(node, rule)
    if not conditions:AllowsAnds(rule) then
        for index = #rule.checks, 2, -1 do
            table.remove(rule.checks, index)
        end
    end
    local fallback = firstEffect(node, rule)
    for index, effect in ipairs(rule.effects) do
        if not conditions:Support(node, rule, effect.type) and fallback then
            rule.effects[index] = { type = fallback }
            defaults:MergeEffect(rule.effects[index])
        end
    end
end

local function checkFields(id, node, ruleIndex, rule, checkIndex, check)
    local path = 'conditions.' .. ruleIndex .. '.checks.' .. checkIndex
    local prefix = rule.id .. 'c' .. checkIndex
    local fields = {}
    if check.key == 'aura' and check.aura ~= 'source' and checkIndex == 1 then
        fields[1] = {
            type = 'dropdown',
            name = prefix .. 'auraState',
            label = L['When %s']:format(conditions:AuraName(node, check.aura)),
            width = FIRST_WIDTH,
            getOptions = function() return conditions.AURA_STATES end,
            currentValue = function() return check.state end,
            onChange = function(value)
                check.state = value
                defaults:MergeRule(rule)
                fitRule(node, rule)
                refreshAll()
            end,
        }
        if check.state == 'remaining' then
            fields[2] = B:Range(id, { path = path .. '.value', name = prefix .. 'seconds', label = 'Seconds', width = 25 },
                1, 60, 1)
        end
        return row(fields)
    end

    fields[1] = {
        type = 'dropdown',
        name = prefix .. 'key',
        label = checkIndex == 1 and 'When' or 'And',
        width = FIRST_WIDTH,
        getOptions = function() return checkOptions(node, checkIndex == 1) end,
        currentValue = function() return checkValue(check) end,
        onChange = function(value)
            applyCheckKey(rule, check, value)
            fitRule(node, rule)
            refreshAll()
        end,
    }
    if check.key == 'aura' and check.state == 'remaining' then
        fields[2] = B:Range(id, { path = path .. '.value', name = prefix .. 'seconds', label = 'Seconds', width = 25 },
            1, 60, 1)
    elseif check.key == 'cdRemaining' then
        fields[2] = B:Dropdown(id, { path = path .. '.op', name = prefix .. 'op', label = 'Is', width = 25, refresh = true },
            conditions.OPS)
        fields[3] = B:Range(id, { path = path .. '.value', name = prefix .. 'seconds', label = 'Seconds', width = 25 },
            1, 120, 1)
    end
    if checkIndex > 1 then
        withRemove(fields, prefix .. 'remove', function()
            table.remove(rule.checks, checkIndex)
            refreshAll()
        end)
    end
    return row(fields)
end

local function addAndButton(rule, node)
    return B:Button(rule.id .. 'addAnd', 'Add And Check', function()
        local used = {}
        for _, check in ipairs(rule.checks) do
            used[checkValue(check)] = true
        end
        local pick, pickOrder
        for key, entry in pairs(checkOptions(node, false)) do
            if not used[key] and (not pickOrder or entry.order < pickOrder) then
                pick, pickOrder = key, entry.order
            end
        end
        local check = {}
        table.insert(rule.checks, check)
        applyCheckKey(rule, check, pick or 'combat:in')
        refreshAll()
    end, FIRST_WIDTH)
end

------------------------------------------------------------
-- Effects

local function effectOptions(node, rule, current)
    local options = {}
    for key, entry in pairs(conditions.EFFECTS) do
        if conditions:Support(node, rule, key) or key == current then
            options[key] = { label = entry.label, order = entry.order }
        end
    end
    return options
end

local TEXT_VISIBILITY = {
    hide = { label = 'Hidden', order = 1 },
    show = { label = 'Shown', order = 2 },
}

local SOUND_CHANNELS = {
    Master = { label = 'Master', order = 1 },
    SFX = { label = 'Effects', order = 2 },
    Dialog = { label = 'Dialog', order = 3 },
    Ambience = { label = 'Ambience', order = 4 },
    Music = { label = 'Music', order = 5 },
}

local function soundOptions()
    local options = { None = { label = 'None', order = 0 } }
    if LSM then
        local list = LSM:List('sound')
        for index, name in ipairs(list) do
            if name ~= 'None' then
                options[name] = { label = name, order = index }
            end
        end
    end
    return options
end

local function textOptions(node)
    local options = { all = { label = 'All Texts', order = 0 } }
    for index, text in ipairs(data:ResolveTexts(node)) do
        if not conditions:TextInSlot(node, text) then
            local kind = defaults.TEXT_KINDS[text.kind] or defaults.TEXT_KINDS.custom
            options[text.id] = { label = L['Text %d: %s']:format(index, L[kind.label]), order = index }
        end
    end
    return options
end

local function effectFields(id, node, ruleIndex, rule, effectIndex, effect)
    local path = 'conditions.' .. ruleIndex .. '.effects.' .. effectIndex
    local prefix = rule.id .. 'e' .. effectIndex .. effect.type
    local function spec(key, label, width, extra)
        local result = { path = path .. '.' .. key, name = prefix .. key, label = label, width = width }
        for k, v in pairs(extra or {}) do
            result[k] = v
        end
        return result
    end
    local first = {
        {
            type = 'dropdown',
            name = prefix .. 'type',
            label = effectIndex == 1 and 'Then' or 'And',
            width = FIRST_WIDTH,
            getOptions = function() return effectOptions(node, rule, effect.type) end,
            currentValue = function() return effect.type end,
            onChange = function(value)
                rule.effects[effectIndex] = newEffect(value)
                refreshAll()
            end,
        },
    }
    local second, third
    local kind = effect.type
    if kind == 'alpha' then
        first[2] = B:Range(id, spec('value', 'Alpha', 50), 0, 1, 0.05)
    elseif kind == 'glow' then
        first[2] = B:Dropdown(id, spec('kind', 'Type', 25, { refresh = true }), conditions.GLOW_KINDS)
        first[3] = B:Color(id, spec('color', 'Color', 25))
        -- Flash already fades in and out.
        second = effect.kind ~= 'flash' and { B:Spacer(FIRST_WIDTH), B:Toggle(id, spec('pulse', 'Pulse', 25)) } or nil
        if effect.kind == 'edge' then
            second[3] = B:Range(id, spec('size', 'Size', 25), 4, 40, 1)
        end
    elseif kind == 'border' then
        first[2] = B:Color(id, spec('color', 'Color', 25))
        first[3] = B:Range(id, spec('size', 'Size', 25, {
            tooltip = { text = 'Used when the item has no Style. With a Style the border follows its shape.' },
        }), 1, 10, 1)
    elseif conditions.TEXT_EFFECTS[kind] then
        first[2] = B:Dropdown(id, spec('target', 'Text', 25), function() return textOptions(node) end)
        if kind == 'textColor' then
            first[3] = B:Color(id, spec('color', 'Color', 25))
        elseif kind == 'textSize' then
            first[3] = B:Range(id, spec('size', 'Size', 25), 6, 64, 1)
        elseif kind == 'textVisibility' then
            first[3] = B:Dropdown(id, spec('visibility', 'Text Is', 25), TEXT_VISIBILITY)
        else
            second = {
                B:Spacer(FIRST_WIDTH),
                B:Anchor(id, spec('anchorPoint', 'Anchor Point', 25)),
                B:Anchor(id, spec('relativePoint', 'Relative Anchor Point', 25)),
            }
            third = {
                B:Spacer(FIRST_WIDTH),
                B:Range(id, spec('XOff', 'X Offset', 25, { advanced = false }), -200, 200, 1),
                B:Range(id, spec('YOff', 'Y Offset', 25, { advanced = false }), -200, 200, 1),
            }
        end
    elseif kind == 'iconColor' or kind == 'barColor' or kind == 'auraTextColor' then
        first[2] = B:Color(id, spec('color', 'Color', 25))
    elseif kind == 'sound' then
        local soundFile = effect.sound and effect.sound ~= 'None' and LSM and LSM:Fetch('sound', effect.sound, true)
        first[2] = B:Dropdown(id, spec('sound', 'Sound', 25, { refresh = true }), soundOptions)
        first[3] = B:Dropdown(id, spec('channel', 'Channel', 25), SOUND_CHANNELS)
        first[4] = iconButton(prefix .. 'test', 'play', function()
            local file = effect.sound and effect.sound ~= 'None' and LSM and LSM:Fetch('sound', effect.sound, true)
            if file then
                PlaySoundFile(file, effect.channel or 'Master')
            end
        end, not soundFile, 'Test Sound')
    end
    local fields = withRemove(first, prefix .. 'remove', function()
        table.remove(rule.effects, effectIndex)
        refreshAll()
    end)
    if second then
        append(fields, row(second))
    end
    if third then
        append(fields, row(third))
    end
    if not conditions:Support(node, rule, kind) then
        append(fields, { B:Disclaimer(prefix .. 'unsupported', 'This effect cannot react to this check, so it is skipped.') })
    end
    return fields
end

------------------------------------------------------------
-- Rules

local function ruleNotices(node, rule)
    local live = conditions:Live(rule)
    local usesBridge, usesAlpha = false, false
    for _, effect in ipairs(rule.effects) do
        usesBridge = usesBridge or conditions:Support(node, rule, effect.type) == 'bridge'
        usesAlpha = usesAlpha or effect.type == 'alpha'
    end
    local fields = {}
    if not conditions:RuleValid(node, rule) then
        fields[#fields + 1] = B:Disclaimer(rule.id .. 'invalid', 'A check here does not apply to this source, so the rule is skipped.')
    end
    local bridgeChecks = conditions:BridgeChecks(rule)
    local watches = {}
    if usesBridge then
        watches[#watches + 1] = conditions:GetAuraWatch(node, live.aura)
    end
    for _, check in ipairs(bridgeChecks.buff or {}) do
        watches[#watches + 1] = conditions:GetAuraWatch(node, check.aura)
    end
    if #watches > 0 then
        fields[#fields + 1] = B:Info(rule.id .. 'bridge',
            "Is Missing, Is Active And checks and effects the aura does not draw itself know whether the aura is up from Blizzard's Cooldown Manager. The aura has to be under Tracked Buffs there, with Tracked Buffs visibility set to Always in Edit Mode. It is turned on for you and kept hidden.")
        fields[#fields + 1] = B:Disclaimer(rule.id .. 'untracked',
            "An aura used here is not in Blizzard's Cooldown Manager right now, so this rule does nothing. Add it under Tracked Buffs.",
            function()
                for _, watch in ipairs(watches) do
                    if bridgeTracks(watch.spellIDs, 'buff') == false then
                        return true
                    end
                end
                return false
            end)
    end
    if bridgeChecks.cooldown then
        local spellID = tonumber(node.source.spellID)
        fields[#fields + 1] = B:Info(rule.id .. 'effect',
            "Effect Active is true while the spell's buff or totem is up. It needs the spell in Blizzard's Cooldown Manager under Essential or Utility, with that bar's visibility set to Always in Edit Mode. It is turned on for you and kept hidden.")
        fields[#fields + 1] = B:Disclaimer(rule.id .. 'effectUntracked',
            "This spell is not in Blizzard's Cooldown Manager right now, so Effect Active is never true.",
            function()
                return spellID ~= nil and bridgeTracks({ spellID, C_Spell.GetOverrideSpell(spellID) }, 'cooldown') == false
            end)
    end
    if live and live.key == 'aura' and live.state == 'pandemic' then
        fields[#fields + 1] = B:Info(rule.id .. 'pandemic',
            'Only auras with a refresh window have one, mostly your own damage and healing over time.')
    end
    if usesAlpha then
        fields[#fields + 1] = B:Info(rule.id .. 'alpha',
            'Set Alpha only fades the item; it keeps its spot in groups. It is not applied while the item is previewed.')
    end
    return fields
end

local function ruleFields(id, node, ruleIndex, rule, number)
    local prefix = rule.id
    local fields = {
        B:Title(string.format('%d. %s', number, conditions:DescribeRule(node, rule)), { size = 12 }),
    }
    local canMoveUp = adjacentRuleIndex(node.conditions, ruleIndex, -1) ~= nil
    local canMoveDown = adjacentRuleIndex(node.conditions, ruleIndex, 1) ~= nil
    append(fields, row({
        B:Toggle(id, { path = 'conditions.' .. ruleIndex .. '.enable', name = prefix .. 'enable', label = 'Enable', width = 25 }),
        B:Spacer(75 - ICON_WIDTH * 3),
        iconButton(prefix .. 'up', 'chevronUp', function() moveRule(id, ruleIndex, -1) end, not canMoveUp, 'Move Up'),
        iconButton(prefix .. 'down', 'chevronDown', function() moveRule(id, ruleIndex, 1) end, not canMoveDown, 'Move Down'),
        removeButton(prefix .. 'remove', function()
            table.remove(node.conditions, ruleIndex)
            refreshAll()
        end, 'Delete'),
    }))
    for checkIndex, check in ipairs(rule.checks) do
        append(fields, checkFields(id, node, ruleIndex, rule, checkIndex, check))
    end
    for effectIndex, effect in ipairs(rule.effects) do
        append(fields, effectFields(id, node, ruleIndex, rule, effectIndex, effect))
    end
    local buttons = {}
    if conditions:AllowsAnds(rule) then
        buttons[#buttons + 1] = addAndButton(rule, node)
    end
    buttons[#buttons + 1] = B:Button(prefix .. 'addEffect', 'Add Effect', function()
        local pick = firstEffect(node, rule)
        if pick then
            table.insert(rule.effects, newEffect(pick))
            refreshAll()
        end
    end, FIRST_WIDTH)
    append(fields, row(buttons))
    append(fields, ruleNotices(node, rule))
    return fields
end

function conditionOptions:GetFields(id)
    local node = data:GetNode(id)
    normalize(node)
    local fields = {
        B:Info('conditionsInfo',
            'Rules are checked top to bottom. When two rules change the same thing, the higher one wins. Showing and hiding the item is under General.'),
    }
    if node.source.type == 'aura' or #node.linkedAuras > 0 then
        append(fields, {
            B:Info('slotOrder',
                'Glows and borders of an aura rule (Is Active or Can Be Refreshed, without And checks) are drawn by the aura itself, on top of the other rules while it is up. So is Icon Color of an Is Active rule when the aura draws an icon (Aura Icon, Full Color Icon or Take Over).'),
        })
    end
    if cdm():IsFlowChild(id) then
        append(fields, {
            B:Info('auraRowRules',
                'In an Aura Row only Aura rules with Glow, Border, Icon Color or Aura Time Text Color apply.'),
        })
    end
    local number = 0
    for _, section in ipairs(getSections(node)) do
        append(fields, { B:Title(section.label) })
        for ruleIndex, rule in ipairs(node.conditions) do
            if conditions:SectionOf(rule) == section.key then
                number = number + 1
                append(fields, ruleFields(id, node, ruleIndex, rule, number))
            end
        end
        append(fields, {
            B:Button(section.key .. 'addRule', section.key == 'own' and 'Add Rule' or 'Add Rule for This Aura', function()
                addRule(id, section.key)
            end, 100),
        })
    end
    return fields
end
