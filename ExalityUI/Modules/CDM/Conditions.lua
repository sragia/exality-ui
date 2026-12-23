---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUICDMData
local data = EXUI:GetModule('cdm-data')

---@class EXUICDMDefaults
local defaults = EXUI:GetModule('cdm-defaults')

---@class EXUICDMBridge
local bridge = EXUI:GetModule('cdm-bridge')

---@class EXUICDMConditions
local conditions = EXUI:GetModule('cdm-conditions')

-- Rule: { id, enable, checks = { check, ... }, effects = { effect, ... } }, checked top to bottom; when two
-- rules change the same thing the higher one wins. Only checks[1] can be a live check (time left or an aura);
-- later checks are plain and-checks on state addons may read.
--
-- Channels an effect runs through:
--   plain  - Lua decides from non-secret state.
--   curve  - the cooldown's (possibly secret) time left is evaluated by a curve; the result goes straight
--            into setters that accept secrets.
--   slot   - regions inside Blizzard's aura slot, shown by Blizzard while the aura is up (or in pandemic).
--   bridge - Blizzard's Cooldown Manager tells whether the aura is up.

local COOLDOWN_SOURCES = { spell = true, item = true, equipment = true }

local NO_SPELLS = {}
local sourceSpells = {}

-- Reused list, only valid until the next call.
local function spellIDsOf(source)
    local spellID = tonumber(source.spellID)
    if not spellID then
        return NO_SPELLS
    end
    sourceSpells[1] = spellID
    sourceSpells[2] = C_Spell.GetOverrideSpell(spellID)
    return sourceSpells
end

-- Checks read through Blizzard's Cooldown Manager; unknown (not tracked, or previewing) counts as false.
local function bridgeIs(ctx, spellIDs, wanted)
    if ctx.previewing then
        return false
    end
    local active = bridge:IsActive(spellIDs)
    return active ~= nil and active == wanted
end

local function auraIs(ctx, _, check, node)
    local watch = conditions:GetAuraWatch(node, check.aura)
    return watch ~= nil and bridgeIs(ctx, watch.spellIDs, check.state == 'active')
end
local SPELL = { spell = true }
local USABLE = { spell = true, item = true }

conditions.CHECKS = {
    ['combat:in'] = { label = 'In Combat', order = 1, test = function(ctx) return ctx.inCombat end },
    ['combat:out'] = { label = 'Out of Combat', order = 2, test = function(ctx) return not ctx.inCombat end },
    ['cooldown:on'] = {
        label = 'On Cooldown', order = 3, sources = COOLDOWN_SOURCES,
        test = function(_, state) return state.onCooldown end,
    },
    ['cooldown:ready'] = {
        label = 'Ready', order = 4, sources = COOLDOWN_SOURCES,
        test = function(_, state) return not state.onCooldown end,
    },
    ['charges:recharging'] = {
        label = 'Recharging a Charge', order = 5, sources = SPELL,
        test = function(_, state) return state.recharging end,
    },
    ['usable:yes'] = { label = 'Usable', order = 6, sources = USABLE, test = function(_, state) return state.usable end },
    ['usable:no'] = {
        label = 'Not Usable', order = 7, sources = USABLE,
        test = function(_, state) return not state.usable end,
    },
    ['range:out'] = {
        label = 'Out of Range', order = 8, sources = SPELL,
        test = function(_, state) return state.inRange == false end,
    },
    ['range:in'] = {
        label = 'In Range', order = 9, sources = SPELL,
        test = function(_, state) return state.inRange ~= false end,
    },
    ['proc:active'] = {
        label = 'Proc Active', order = 10, sources = SPELL,
        test = function(_, state) return state.procActive end,
    },
    ['proc:none'] = {
        label = 'No Proc', order = 11, sources = SPELL,
        test = function(_, state) return not state.procActive end,
    },
    ['effect:active'] = {
        label = 'Effect Active', order = 12, sources = SPELL, bridge = 'cooldown',
        test = function(ctx, _, _, node) return bridgeIs(ctx, spellIDsOf(node.source), true) end,
    },
    ['effect:none'] = {
        label = 'Effect Not Active', order = 13, sources = SPELL, bridge = 'cooldown',
        test = function(ctx, _, _, node) return bridgeIs(ctx, spellIDsOf(node.source), false) end,
    },
    cdRemaining = { label = 'Cooldown Time Left', order = 14, sources = COOLDOWN_SOURCES, live = true },
    aura = { live = true },
    -- An aura (own or linked) as a plain check: { key = 'auraIs', aura, state = 'active' | 'missing' }.
    auraIs = { bridge = 'buff', test = auraIs },
}

conditions.AURA_IS = {
    active = { label = 'Is Active', order = 1 },
    missing = { label = 'Is Missing', order = 2 },
}

conditions.AURA_STATES = {
    active = { label = 'Is Active', order = 1 },
    missing = { label = 'Is Missing', order = 2 },
    pandemic = { label = 'Can Be Refreshed', order = 3 },
    remaining = { label = 'Time Left Below', order = 4 },
}

conditions.OPS = {
    below = { label = 'Below', order = 1 },
    above = { label = 'Above', order = 2 },
}

conditions.EFFECTS = {
    glow = { label = 'Glow', order = 1 },
    border = { label = 'Border', order = 2 },
    alpha = { label = 'Set Alpha', order = 3 },
    desaturate = { label = 'Desaturate Icon', order = 4 },
    iconColor = { label = 'Icon Color', order = 5 },
    barColor = { label = 'Bar Color', order = 6 },
    textColor = { label = 'Text Color', order = 7 },
    auraTextColor = { label = 'Aura Time Text Color', order = 8 },
    textSize = { label = 'Text Size', order = 9 },
    textPosition = { label = 'Text Position', order = 10 },
    textVisibility = { label = 'Show / Hide Text', order = 11 },
    sound = { label = 'Play Sound', order = 12 },
}

-- Per-text effects and the property each resolves into, 'text:' (color) followed by the text id.
conditions.TEXT_EFFECTS = {
    textColor = 'text:',
    textSize = 'textSize:',
    textPosition = 'textPosition:',
    textVisibility = 'textShown:',
}

-- Font size, anchors and sounds cannot take a value from a curve, so these skip time-left checks.
local NO_CURVE = { auraTextColor = true, textSize = true, textPosition = true, sound = true }

conditions.GLOW_KINDS = {
    style = { label = 'Style Glow', order = 1 },
    edge = { label = 'Edge', order = 2 },
    bottom = { label = 'Fill', order = 3 },
    proc = { label = 'Proc', order = 4 },
    ants = { label = 'Marching Ants', order = 5 },
    flash = { label = 'Flash', order = 6 },
    pandemic = { label = 'Pandemic', order = 7 },
}

local SLOT_EFFECTS = { glow = true, border = true }

------------------------------------------------------------
-- Rule shape

function conditions:IsLive(check)
    local entry = check and self.CHECKS[check.key]
    return entry ~= nil and entry.live == true
end

function conditions:Live(rule)
    local first = rule.checks[1]
    return self:IsLive(first) and first or nil
end

-- 'source' for aura items, a linked aura id for cooldowns.
function conditions:GetAuraWatch(node, key)
    if node.source.type == 'aura' then
        return key == 'source' and node.source or nil
    end
    for _, linked in ipairs(node.linkedAuras) do
        if linked.id == key then
            return linked
        end
    end
    return nil
end

function conditions:CheckValid(node, check, isFirst)
    local entry = check and self.CHECKS[check.key]
    if not entry or (entry.live and not isFirst) then
        return false
    end
    if entry.sources and not entry.sources[node.source.type] then
        return false
    end
    if check.key == 'aura' then
        return self:GetAuraWatch(node, check.aura) ~= nil and self.AURA_STATES[check.state] ~= nil
    elseif check.key == 'auraIs' then
        return self:GetAuraWatch(node, check.aura) ~= nil and self.AURA_IS[check.state] ~= nil
    end
    return true
end

-- 'buff' / 'cooldown' viewer kinds the rule's checks read through Blizzard's Cooldown Manager.
function conditions:BridgeChecks(rule)
    local kinds = {}
    for _, check in ipairs(rule.checks) do
        local entry = self.CHECKS[check.key]
        if entry and entry.bridge then
            kinds[entry.bridge] = kinds[entry.bridge] or {}
            table.insert(kinds[entry.bridge], check)
        end
    end
    return kinds
end

function conditions:RuleValid(node, rule)
    if #rule.checks == 0 then
        return false
    end
    for index, check in ipairs(rule.checks) do
        if not self:CheckValid(node, check, index == 1) then
            return false
        end
    end
    return #rule.checks == 1 or self:AllowsAnds(rule)
end

-- Aura time left only exists inside Blizzard's slot, which Lua cannot gate.
function conditions:AllowsAnds(rule)
    local live = self:Live(rule)
    return not live or live.key ~= 'aura' or live.state ~= 'remaining'
end

-- Rules about an aura the item no longer has (source type changed, linked aura gone).
-- And checks on such an aura are removed from their rule.
function conditions:DropOrphans(node)
    for index = #node.conditions, 1, -1 do
        local checks = node.conditions[index].checks
        local first = checks[1]
        if first and first.key == 'aura' and not self:GetAuraWatch(node, first.aura) then
            table.remove(node.conditions, index)
        else
            for checkIndex = #checks, 2, -1 do
                if checks[checkIndex].key == 'auraIs' and not self:GetAuraWatch(node, checks[checkIndex].aura) then
                    table.remove(checks, checkIndex)
                end
            end
        end
    end
end

function conditions:CanHaveConditions(node)
    return node ~= nil and node.kind == 'item' and node.source ~= nil and node.source.type ~= 'resourceDisplay'
end

local function sharesSpellID(auraA, auraB)
    local set = {}
    for _, spellID in ipairs(auraA.spellIDs or {}) do
        set[spellID] = true
    end
    for _, spellID in ipairs(auraB.spellIDs or {}) do
        if set[spellID] then
            return true
        end
    end
    return false
end

local function mapLinkedAuras(sourceNode, targetNode)
    local map = {}
    if sourceNode.source.type == 'aura' or targetNode.source.type == 'aura' then
        return map
    end
    local srcList = sourceNode.linkedAuras or {}
    local dstList = targetNode.linkedAuras or {}
    local used = {}
    for _, src in ipairs(srcList) do
        for dstIndex, dst in ipairs(dstList) do
            if not used[dstIndex] and sharesSpellID(src, dst) then
                map[src.id] = dst.id
                used[dstIndex] = true
                break
            end
        end
    end
    for srcIndex, src in ipairs(srcList) do
        if not map[src.id] and dstList[srcIndex] and not used[srcIndex] then
            map[src.id] = dstList[srcIndex].id
            used[srcIndex] = true
        end
    end
    return map
end

local function mapTextTargets(sourceNode, targetNode)
    local map = {}
    local srcTexts = data:ResolveTexts(sourceNode)
    local dstTexts = data:ResolveTexts(targetNode)
    local dstByID = {}
    local dstByKind = {}
    for _, text in ipairs(dstTexts) do
        dstByID[text.id] = true
        local kind = text.kind or 'custom'
        dstByKind[kind] = dstByKind[kind] or {}
        table.insert(dstByKind[kind], text.id)
    end
    local kindSeen = {}
    for index, text in ipairs(srcTexts) do
        local kind = text.kind or 'custom'
        kindSeen[kind] = (kindSeen[kind] or 0) + 1
        if dstByID[text.id] then
            map[text.id] = text.id
        elseif dstByKind[kind] and dstByKind[kind][kindSeen[kind]] then
            map[text.id] = dstByKind[kind][kindSeen[kind]]
        elseif dstTexts[index] then
            map[text.id] = dstTexts[index].id
        else
            map[text.id] = 'all'
        end
    end
    return map
end

function conditions:CopyRules(sourceNode, targetNode, append)
    if not self:CanHaveConditions(sourceNode) or not self:CanHaveConditions(targetNode) then
        return false
    end
    local sourceRules = sourceNode.conditions
    if not sourceRules or #sourceRules == 0 then
        return false
    end

    local auraMap = mapLinkedAuras(sourceNode, targetNode)
    local textMap = mapTextTargets(sourceNode, targetNode)

    if not append then
        targetNode.conditions = {}
    else
        targetNode.conditions = targetNode.conditions or {}
    end

    for _, rule in ipairs(sourceRules) do
        local copy = EXUI.utils.deepCloneTable(rule)
        copy.id = nil
        for _, check in ipairs(copy.checks or {}) do
            if (check.key == 'aura' or check.key == 'auraIs') and check.aura and check.aura ~= 'source' then
                if auraMap[check.aura] then
                    check.aura = auraMap[check.aura]
                end
            end
        end
        for _, effect in ipairs(copy.effects or {}) do
            if self.TEXT_EFFECTS[effect.type] and effect.target and effect.target ~= 'all' then
                effect.target = textMap[effect.target] or 'all'
            end
        end
        defaults:MergeRule(copy)
        table.insert(targetNode.conditions, copy)
    end

    self:DropOrphans(targetNode)
    return true
end

-- Texts Blizzard's slot draws for aura items (see element ApplyTexts); rules cannot change those.
function conditions:TextInSlot(node, text)
    if node.source.type ~= 'aura' then
        return false
    end
    return node.visibility.auraState == 'active' or text.kind == 'cooldown' or text.kind == 'charges'
end

-- While an aura item's aura is up its slot covers the icon and bar, so these only show while it is missing.
local BASE_LOOK = { iconColor = true, barColor = true, desaturate = true }

-- While its aura is up the slot's own icon covers the item's, so icon colour has to go into the slot.
function conditions:SlotDrawsIcon(node, key)
    if node.display == 'bar' and data:ResolveBar(node).iconPosition == 'none' then
        return false
    end
    if node.source.type == 'aura' then
        return key == 'source'
    end
    local watch = self:GetAuraWatch(node, key)
    return watch ~= nil and (watch.takeover or watch.icon ~= 'none')
end

-- How an effect runs for this rule, nil when it cannot.
function conditions:Support(node, rule, effectType)
    if not self.EFFECTS[effectType] then
        return nil
    end
    if effectType == 'barColor' and node.display ~= 'bar' then
        return nil
    end
    local live = self:Live(rule)
    if effectType == 'iconColor' and live and live.key == 'aura' and live.state == 'active' and #rule.checks == 1
        and self:SlotDrawsIcon(node, live.aura) then
        return 'slot'
    end
    if BASE_LOOK[effectType] and node.source.type == 'aura'
        and not (live and live.key == 'aura' and live.state == 'missing') then
        return nil
    end
    if not live then
        return effectType ~= 'auraTextColor' and 'plain' or nil
    end
    if live.key == 'cdRemaining' then
        return not NO_CURVE[effectType] and 'curve' or nil
    end
    if live.state == 'pandemic' then
        if effectType == 'auraTextColor' then
            return nil
        end
        if SLOT_EFFECTS[effectType] and #rule.checks == 1 then
            return 'slot'
        end
        return 'bridge'
    end
    if live.state == 'remaining' then
        return effectType == 'auraTextColor' and 'slot' or nil
    end
    if effectType == 'auraTextColor' then
        return nil
    end
    if live.state == 'active' and SLOT_EFFECTS[effectType] and #rule.checks == 1 then
        return 'slot'
    end
    return 'bridge'
end

function conditions:UsesBridge(node)
    if node.kind ~= 'item' then
        return false
    end
    for _, rule in ipairs(node.conditions) do
        if rule.enable and self:RuleValid(node, rule) then
            if next(self:BridgeChecks(rule)) and #rule.effects > 0 then
                return true
            end
            for _, effect in ipairs(rule.effects) do
                if self:Support(node, rule, effect.type) == 'bridge' then
                    return true
                end
            end
        end
    end
    return false
end

-- Removing a linked aura drops the rules and And checks about it.
function conditions:DropAura(node, key)
    for index = #node.conditions, 1, -1 do
        local rule = node.conditions[index]
        local first = rule.checks[1]
        if first and first.key == 'aura' and first.aura == key then
            table.remove(node.conditions, index)
        else
            for checkIndex = #rule.checks, 2, -1 do
                if rule.checks[checkIndex].key == 'auraIs' and rule.checks[checkIndex].aura == key then
                    table.remove(rule.checks, checkIndex)
                end
            end
        end
    end
end

------------------------------------------------------------
-- Compile / resolve

local function propsOf(effect, texts, candidateKey)
    if effect.type == 'sound' then
        return { 'sound:' .. candidateKey }
    end
    local prefix = conditions.TEXT_EFFECTS[effect.type]
    if prefix then
        local props = {}
        for _, text in ipairs(texts) do
            if effect.target == 'all' or effect.target == text.id then
                props[#props + 1] = prefix .. text.id
            end
        end
        return props
    end
    return { effect.type }
end

-- plan.props[prop] = candidates in rule order; plan.overlays = glow / border candidates drawn by the element;
-- plan.slots[auraKey] = { effects = { { effect, pandemic } }, timeLeft = { { op, value, color } } }
function conditions:Compile(node)
    local plan = { props = {}, overlays = {}, sounds = {}, slots = {}, curve = false }
    if node.kind ~= 'item' then
        return plan
    end
    local texts = {}
    for _, text in ipairs(data:ResolveTexts(node)) do
        if not self:TextInSlot(node, text) then
            texts[#texts + 1] = text
        end
    end
    for index, rule in ipairs(node.conditions) do
        if rule.enable and self:RuleValid(node, rule) then
            local live = self:Live(rule)
            local info = {
                live = live,
                gates = {},
                watch = live and live.key == 'aura' and self:GetAuraWatch(node, live.aura) or nil,
            }
            for checkIndex = live and 2 or 1, #rule.checks do
                local check = rule.checks[checkIndex]
                info.gates[#info.gates + 1] = { entry = self.CHECKS[check.key], check = check, node = node }
            end
            for effectIndex, effect in ipairs(rule.effects) do
                local channel = self:Support(node, rule, effect.type)
                if channel == 'slot' then
                    local slot = plan.slots[live.aura] or { effects = {}, timeLeft = {} }
                    plan.slots[live.aura] = slot
                    if effect.type == 'auraTextColor' then
                        slot.timeLeft[#slot.timeLeft + 1] = { op = 'below', value = live.value, color = effect.color }
                    else
                        slot.effects[#slot.effects + 1] = { effect = effect, pandemic = live.state == 'pandemic' }
                    end
                elseif channel then
                    plan.curve = plan.curve or channel == 'curve'
                    local candidateKey = index .. ':' .. effectIndex
                    local candidate = { key = candidateKey, rule = info, effect = effect, channel = channel }
                    if SLOT_EFFECTS[effect.type] then
                        plan.overlays[#plan.overlays + 1] = candidate
                    end
                    for _, prop in ipairs(propsOf(effect, texts, candidateKey)) do
                        if effect.type == 'sound' then
                            plan.sounds[#plan.sounds + 1] = prop
                        end
                        plan.props[prop] = plan.props[prop] or {}
                        table.insert(plan.props[prop], candidate)
                    end
                end
            end
        end
    end
    return plan
end

local function gatesPass(info, ctx, state)
    for _, gate in ipairs(info.gates) do
        if not gate.entry.test(ctx, state, gate.check, gate.node) then
            return false
        end
    end
    return true
end

-- result[prop] = { winner = candidate or nil, segments = { curve candidates above the winner } }
-- ctx: { inCombat, previewing }. Previews skip fading (the item would vanish while edited) and the bridge.
-- The result is kept on the plan and rewritten by the next call.
function conditions:Resolve(plan, state, ctx)
    local result = plan.resolved
    if not result then
        result = {}
        plan.resolved = result
    end
    for prop, candidates in pairs(plan.props) do
        local entry = result[prop]
        if entry then
            entry.winner = nil
            wipe(entry.segments)
        else
            entry = { segments = {} }
            result[prop] = entry
        end
        for _, candidate in ipairs(candidates) do
            local skipped = ctx.previewing and (candidate.channel == 'bridge' or candidate.effect.type == 'alpha')
            if not skipped and gatesPass(candidate.rule, ctx, state) then
                if candidate.channel == 'curve' then
                    -- Time left only counts while on cooldown; ready is not "below".
                    if state.onCooldown then
                        entry.segments[#entry.segments + 1] = candidate
                    end
                elseif candidate.channel == 'bridge' then
                    local liveState = candidate.rule.live.state
                    if liveState == 'pandemic' then
                        if bridge:IsPandemic(candidate.rule.watch.spellIDs) == true then
                            entry.winner = candidate
                            break
                        end
                    else
                        local active = bridge:IsActive(candidate.rule.watch.spellIDs)
                        if active ~= nil and active == (liveState == 'active') then
                            entry.winner = candidate
                            break
                        end
                    end
                else
                    entry.winner = candidate
                    break
                end
            end
        end
    end
    return result
end

-- Step points over the time left for segments { op, value, result }: in each stretch the first segment that
-- matches gives the value, otherwise fallback. Point x holds from x up to the next point.
function conditions:Steps(segments, fallback)
    local xs = { 0 }
    for _, segment in ipairs(segments) do
        xs[#xs + 1] = math.max(0, segment.value)
    end
    table.sort(xs)
    local steps = {}
    local last
    for _, x in ipairs(xs) do
        if x ~= last then
            last = x
            local value = fallback
            for _, segment in ipairs(segments) do
                local inside
                if segment.op == 'above' then
                    inside = x >= segment.value
                else
                    inside = x < segment.value
                end
                if inside then
                    value = segment.result
                    break
                end
            end
            steps[#steps + 1] = { x = x, value = value }
        end
    end
    return steps
end

function conditions:Signature(entry)
    local parts = { entry.winner and entry.winner.key or '-' }
    for _, candidate in ipairs(entry.segments) do
        parts[#parts + 1] = candidate.key
    end
    return table.concat(parts, ',')
end

------------------------------------------------------------
-- Text for options

function conditions:AuraName(node, key)
    if key == 'source' then
        return 'Aura'
    end
    local watch = self:GetAuraWatch(node, key)
    local spellID = watch and watch.spellIDs[1]
    return spellID and C_Spell.GetSpellName(spellID) or 'Linked Aura'
end

-- Option titles: values are left out, so sliders never leave a stale title behind.
function conditions:DescribeCheck(node, check)
    if check.key == 'cdRemaining' then
        return 'Cooldown Time Left ' .. (check.op == 'above' and 'Above' or 'Below')
    elseif check.key == 'aura' or check.key == 'auraIs' then
        local state = (check.key == 'aura' and self.AURA_STATES or self.AURA_IS)[check.state]
        return self:AuraName(node, check.aura) .. ' ' .. (state and state.label or '?')
    end
    local entry = self.CHECKS[check.key]
    return entry and entry.label or '?'
end

function conditions:DescribeRule(node, rule)
    local parts = {}
    for _, check in ipairs(rule.checks) do
        parts[#parts + 1] = self:DescribeCheck(node, check)
    end
    local effects = {}
    for _, effect in ipairs(rule.effects) do
        local entry = self.EFFECTS[effect.type]
        effects[#effects + 1] = entry and entry.label or '?'
    end
    local text = 'When ' .. (#parts > 0 and table.concat(parts, ' and ') or '...')
    if #effects > 0 then
        text = text .. ': ' .. table.concat(effects, ', ')
    end
    return text
end
