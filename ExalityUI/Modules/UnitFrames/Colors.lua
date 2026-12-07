---@class ExalityUI
local EXUI = select(2, ...)

-- Loaded before the options, which build their color fields from these tables
---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

local POWER_TYPES = {
    { 'Mana', 'Mana' },
    { 'Rage', 'Rage' },
    { 'Focus', 'Focus' },
    { 'Energy', 'Energy' },
    { 'RunicPower', 'Runic Power', true },
    { 'LunarPower', 'Astral Power', true },
    { 'Maelstrom', 'Maelstrom', true },
    { 'Insanity', 'Insanity', true },
    { 'Fury', 'Fury', true },
    { 'Pain', 'Pain', true },
}

core.POWER_COLORS = {}
core.POWER_LABELS = {}
for _, info in ipairs(POWER_TYPES) do
    local powerType = Enum.PowerType[info[1]]
    if powerType and (not info[3] or EXUI:IsRetail()) then
        table.insert(core.POWER_COLORS, powerType)
        core.POWER_LABELS[powerType] = info[2]
    end
end

-- Unit frames get their own health colors, so changing them leaves nameplates alone
core.colors = setmetatable({ class = {}, reaction = {} }, { __index = EXUI.oUF.colors })
core.HEALTH_COLORS = {}
-- oUF color object -> gradient end color
core.gradientEnds = {}

local function addHealthColor(group, key, label, default, holder, index)
    local color = EXUI.oUF:CreateColor(default.r, default.g, default.b)
    holder[index] = color
    table.insert(core.HEALTH_COLORS, {
        group = group,
        key = key,
        label = label,
        color = color,
        default = { r = default.r, g = default.g, b = default.b, a = 1 },
    })
end

for _, token in ipairs(CLASS_SORT_ORDER) do
    local color = RAID_CLASS_COLORS[token]
    if color then
        addHealthColor('class', 'classColor' .. token, LOCALIZED_CLASS_NAMES_MALE[token] or token, color,
            core.colors.class, token)
    end
end
for reaction = 1, 8 do
    local color = FACTION_BAR_COLORS[reaction]
    if color then
        addHealthColor('reaction', 'reactionColor' .. reaction, _G['FACTION_STANDING_LABEL' .. reaction] or tostring(reaction),
            color, core.colors.reaction, reaction)
    end
end
addHealthColor('other', 'tappedColor', 'Tapped', EXUI.oUF.colors.tapped, core.colors, 'tapped')
addHealthColor('other', 'disconnectedColor', 'Disconnected', EXUI.oUF.colors.disconnected, core.colors, 'disconnected')
