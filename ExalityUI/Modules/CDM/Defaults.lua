---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUICDMDefaults
local defaults = EXUI:GetModule('cdm-defaults')

defaults.SCHEMA_VERSION = 13

defaults.QUESTION_MARK_ICON = 134400
defaults.GROUP_ICON = EXUI.const.textures.logo

defaults.POSITION = {
    anchorPoint = 'CENTER',
    relativePoint = 'CENTER',
    XOff = 0,
    YOff = 0,
}

defaults.ICON = {
    width = 40,
    height = 40,
    zoom = 8,
    style = 'default',
    iconColor = { r = 1, g = 1, b = 1, a = 1 },
    borderSize = 1,
    borderColor = { r = 0, g = 0, b = 0, a = 1 },
    dispelBorder = false,
    backgroundColor = { r = 0, g = 0, b = 0, a = 0.4 },
    showSwipe = true,
    swipeColor = { r = 0, g = 0, b = 0, a = 0.7 },
    reverseSwipe = false,
    showEdge = false,
    showBling = false,
}

defaults.BAR = {
    width = 180,
    height = 22,
    orientation = 'horizontal',
    iconPosition = 'start',
    gap = 0,
    zoom = 8,
    iconColor = { r = 1, g = 1, b = 1, a = 1 },
    texture = 'ExalityUI Status Bar',
    color = { r = 0.25, g = 0.55, b = 1, a = 1 },
    backgroundColor = { r = 0, g = 0, b = 0, a = 0.5 },
    fillWhenReady = true,
    reverseFill = false,
    style = 'default',
    borderSize = 1,
    borderColor = { r = 0, g = 0, b = 0, a = 1 },
    dispelBorder = false,
    showSwipe = false,
    swipeColor = { r = 0, g = 0, b = 0, a = 0.7 },
    barGradientMode = 'none',
    barGradientDirection = 'HORIZONTAL',
}

defaults.TEXT = {
    kind = 'cooldown',
    enable = true,
    text = '',
    font = 'DMSans',
    fontSize = 12,
    fontFlag = 'OUTLINE',
    color = { r = 1, g = 1, b = 1, a = 1 },
    anchorPoint = 'CENTER',
    relativePoint = 'CENTER',
    XOff = 0,
    YOff = 0,
    justify = 'CENTER',
    format = 'mmss',
    updateInterval = 0.1,
    textShadow = false,
}

-- Remaining time and count read from the aura for aura sources and linked auras.
defaults.TEXT_KINDS = {
    cooldown = { label = 'Remaining Time', order = 1 },
    charges = { label = 'Charges / Stacks', order = 2 },
    name = { label = 'Name', order = 3 },
    custom = { label = 'Custom Text', order = 4 },
}

defaults.LINKED_AURA = {
    input = '',
    spellIDs = {},
    unit = 'player',
    filter = 'HELPFUL',
    onlyMine = true,
    icon = 'none',
    takeover = false,
    swipe = false,
    swipeColor = { r = 1, g = 0.82, b = 0, a = 0.35 },
    reverseSwipe = true,
    texts = {
        { kind = 'cooldown', anchorPoint = 'TOP', relativePoint = 'TOP', YOff = -2, color = { r = 1, g = 0.82, b = 0, a = 1 } },
    },
}

-- Seconds; 0 shows or hides at once.
defaults.FADE = {
    enable = false,
    fadeIn = 0.2,
    fadeOut = 0.2,
}

defaults.VISIBILITY = {
    combat = 'any',
    cooldownState = 'any',
    auraState = 'always',
    hiddenAlpha = 0,
}

defaults.LOAD = {
    hasLoadConditions = false,
    onlyLoadOnPlayer = '',
    dontLoadOnPlayer = '',
    loadClasses = {},
    loadSpecs = {},
    loadInstances = {},
    loadRoles = {},
}

defaults.LAYOUT = {
    mode = 'row',
    direction = 'horizontal',
    growX = 'RIGHT',
    growY = 'DOWN',
    perLine = 8,
    spacingX = 4,
    spacingY = 4,
    align = 'start',
    collapse = false,
    flowUnit = 'player',
}

defaults.GROUP = {
    kind = 'group',
    name = 'New Group',
    icon = defaults.GROUP_ICON,
    enable = true,
    layout = defaults.LAYOUT,
    position = defaults.POSITION,
    frameStrata = 'LOW',
    frameLevel = 10,
    iconAppearance = defaults.ICON,
    barAppearance = defaults.BAR,
    fade = defaults.FADE,
    texts = {
        { kind = 'cooldown' },
        { kind = 'charges', anchorPoint = 'BOTTOMRIGHT', relativePoint = 'BOTTOMRIGHT', XOff = -2, YOff = 2 },
    },
    visibility = defaults.VISIBILITY,
    load = defaults.LOAD,
}

defaults.ITEM = {
    kind = 'item',
    name = 'New Cooldown',
    enable = true,
    display = 'icon',
    source = {
        type = 'spell',
        spellID = nil,
        itemID = nil,
        slot = 13,
        displayID = nil,
        ignoreGCD = true,
        input = '',
        spellIDs = {},
        unit = 'player',
        filter = 'HELPFUL',
        onlyMine = true,
        missingAlpha = 0.4,
    },
    position = defaults.POSITION,
    frameStrata = 'LOW',
    frameLevel = 10,
    override = {
        size = false,
        icon = false,
        bar = false,
        texts = false,
        fade = false,
    },
    iconAppearance = defaults.ICON,
    barAppearance = defaults.BAR,
    fade = defaults.FADE,
    texts = {
        { kind = 'cooldown' },
        { kind = 'charges', anchorPoint = 'BOTTOMRIGHT', relativePoint = 'BOTTOMRIGHT', XOff = -2, YOff = 2 },
    },
    linkedAuras = {},
    conditions = {},
    visibility = defaults.VISIBILITY,
    load = defaults.LOAD,
}

-- Rule effects; every effect carries type plus the keys of its entry here.
defaults.EFFECTS = {
    glow = { kind = 'style', color = { r = 1, g = 0.82, b = 0, a = 1 }, size = 10, pulse = false },
    border = { color = { r = 1, g = 0.82, b = 0, a = 1 }, size = 2 },
    alpha = { value = 0.5 },
    desaturate = {},
    iconColor = { color = { r = 1, g = 0.35, b = 0.35, a = 1 } },
    barColor = { color = { r = 1, g = 0.35, b = 0.35, a = 1 } },
    textColor = { target = 'all', color = { r = 1, g = 0.2, b = 0.2, a = 1 } },
    textSize = { target = 'all', size = 16 },
    textPosition = { target = 'all', anchorPoint = 'CENTER', relativePoint = 'CENTER', XOff = 0, YOff = 0 },
    textVisibility = { target = 'all', visibility = 'hide' },
    auraTextColor = { color = { r = 1, g = 0.2, b = 0.2, a = 1 } },
    sound = { sound = 'None', channel = 'Master' },
}

defaults.SCOPE_MODES = {
    character = { label = 'This Character', order = 1 },
    class = { label = 'My Class', order = 2 },
    all = { label = 'All Characters', order = 3 },
}

function defaults:CopyTable(value)
    return EXUI.utils.deepCloneTable(value)
end

function defaults:IsMetadataKey(key)
    return type(key) == 'string' and key:sub(1, 2) == '__'
end

local function mergeMissing(target, source)
    for key, value in pairs(source) do
        if target[key] == nil then
            target[key] = type(value) == 'table' and EXUI.utils.deepCloneTable(value) or value
        elseif type(value) == 'table' and type(target[key]) == 'table' and #value == 0 and next(value) then
            mergeMissing(target[key], value)
        end
    end
end

function defaults:MergeText(text)
    mergeMissing(text, self.TEXT)
    text.id = text.id or EXUI.utils.generateRandomString(6)
end

function defaults:MergeLinkedAura(aura)
    mergeMissing(aura, self.LINKED_AURA)
    aura.id = aura.id or EXUI.utils.generateRandomString(6)
    for _, text in ipairs(aura.texts) do
        self:MergeText(text)
    end
end

function defaults:MergeEffect(effect)
    mergeMissing(effect, self.EFFECTS[effect.type] or {})
end

function defaults:MergeRule(rule)
    rule.id = rule.id or EXUI.utils.generateRandomString(6)
    if rule.enable == nil then
        rule.enable = true
    end
    rule.checks = rule.checks or {}
    rule.effects = rule.effects or {}
    for _, check in ipairs(rule.checks) do
        if check.key == 'cdRemaining' then
            check.op = check.op or 'below'
            check.value = check.value or 5
        elseif check.key == 'aura' then
            check.state = check.state or 'active'
            check.value = check.value or 5
        end
    end
    for _, effect in ipairs(rule.effects) do
        self:MergeEffect(effect)
    end
end

function defaults:MergeNode(node)
    mergeMissing(node, node.kind == 'group' and self.GROUP or self.ITEM)
    for _, rule in ipairs(node.conditions or {}) do
        self:MergeRule(rule)
    end
    for _, text in ipairs(node.texts) do
        self:MergeText(text)
    end
    for _, aura in ipairs(node.linkedAuras or {}) do
        self:MergeLinkedAura(aura)
    end
end

function defaults:BuildNode(kind)
    local node = self:CopyTable(kind == 'group' and self.GROUP or self.ITEM)
    node.createdAt = time()
    self:MergeNode(node)
    return EXUI:GetModule('styles-typography'):ApplyGlobalTo(node)
end

function defaults:BuildText(text)
    self:MergeText(text)
    return EXUI:GetModule('styles-typography'):ApplyGlobalTo(text)
end

function defaults:BuildLinkedAura(aura)
    self:MergeLinkedAura(aura)
    return EXUI:GetModule('styles-typography'):ApplyGlobalTo(aura)
end
