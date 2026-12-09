---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIBarGradient
local barGradient = {}
EXUI.barGradient = barGradient

local LSM = LibStub('LibSharedMedia-3.0')

local OVERLAY_KEY = 'EXUIGradientOverlay'
local RAMP_MASKS = {
    HORIZONTAL = [[Interface/Addons/ExalityUI/Assets/Images/Generic/gradient-mask-horizontal.png]],
    VERTICAL = [[Interface/Addons/ExalityUI/Assets/Images/Generic/gradient-mask-vertical.png]],
}
local DEFAULT_TEXTURE = 'ExalityUI Status Bar'

-- Gradient colors: { from = color|nil, to = color }. A nil `from` keeps the bar's own color,
-- the end is `to` drawn over the start with `to.a` opacity.
local DEFAULT_COLORS = { to = { r = 0, g = 0, b = 0, a = 0.6 } }

local PRESETS = {
    { label = 'Sunset', from = { r = 1, g = 0.62, b = 0.2, a = 1 }, to = { r = 0.86, g = 0.2, b = 0.55, a = 1 } },
    { label = 'Ember', from = { r = 1, g = 0.85, b = 0.25, a = 1 }, to = { r = 0.8, g = 0.12, b = 0.08, a = 1 } },
    { label = 'Ocean', from = { r = 0.2, g = 0.85, b = 0.95, a = 1 }, to = { r = 0.1, g = 0.25, b = 0.7, a = 1 } },
    { label = 'Aurora', from = { r = 0.25, g = 0.95, b = 0.7, a = 1 }, to = { r = 0.55, g = 0.3, b = 0.9, a = 1 } },
    { label = 'Toxic', from = { r = 0.75, g = 1, b = 0.2, a = 1 }, to = { r = 0.1, g = 0.55, b = 0.2, a = 1 } },
    { label = 'Rose', from = { r = 1, g = 0.6, b = 0.75, a = 1 }, to = { r = 0.6, g = 0.25, b = 0.75, a = 1 } },
    { label = 'Frost', from = { r = 0.9, g = 0.97, b = 1, a = 1 }, to = { r = 0.35, g = 0.65, b = 1, a = 1 } },
    { label = 'Gold', from = { r = 1, g = 0.9, b = 0.55, a = 1 }, to = { r = 0.7, g = 0.45, b = 0.12, a = 1 } },
    { label = 'Void', from = { r = 0.65, g = 0.35, b = 1, a = 1 }, to = { r = 0.12, g = 0.05, b = 0.3, a = 1 } },
}

local DIRECTIONS = {
    HORIZONTAL = { label = 'Left to Right', order = 1 },
    HORIZONTAL_REVERSE = { label = 'Right to Left', order = 2 },
    VERTICAL = { label = 'Bottom to Top', order = 3 },
    VERTICAL_REVERSE = { label = 'Top to Bottom', order = 4 },
}

barGradient.KEYS = { 'GradientMode', 'GradientDirection', 'GradientColors' }

local function IsGradient(get, prefix)
    return get(prefix .. 'GradientMode') == 'gradient'
end

local function MixedEnd(from, to)
    local t = to.a or 1
    return CreateColor(from.r + (to.r - from.r) * t, from.g + (to.g - from.g) * t, from.b + (to.b - from.b) * t,
        from.a or 1)
end

local function Orientation(direction)
    local vertical = direction == 'VERTICAL' or direction == 'VERTICAL_REVERSE'
    return vertical and 'VERTICAL' or 'HORIZONTAL', direction == 'HORIZONTAL_REVERSE' or direction == 'VERTICAL_REVERSE'
end

local function SyncMasks(overlay, target)
    for index = overlay:GetNumMaskTextures(), 1, -1 do
        overlay:RemoveMaskTexture(overlay:GetMaskTexture(index))
    end
    for index = 1, target:GetNumMaskTextures() do
        overlay:AddMaskTexture(target:GetMaskTexture(index))
    end
    if overlay.useRamp then
        overlay:AddMaskTexture(overlay.rampMask)
    end
end

-- Alpha ramp so a flat (possibly secret) vertex color still fades in along the bar
local function ApplyRampMask(overlay, target, orientation, reversed)
    local mask = overlay.rampMask
    if not mask then
        mask = target:GetParent():CreateMaskTexture()
        overlay.rampMask = mask
    end
    mask:SetTexture(RAMP_MASKS[orientation], 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
    mask:SetRotation(reversed and math.pi or 0)
    mask:ClearAllPoints()
    mask:SetAllPoints(target)
end

-- Overlay above the target, so it works with any (also secret) bar color and only takes constant colors.
-- colors == nil: ramp only, its color is set later through SetEndColor.
local function ApplyOverlay(holder, target, enabled, direction, colors, followShown)
    local overlay = holder[OVERLAY_KEY]
    if not enabled then
        if overlay then
            overlay.active = false
            overlay:Hide()
        end
        return
    end

    if not overlay then
        overlay = target:GetParent():CreateTexture()
        holder[OVERLAY_KEY] = overlay
    end
    local layer, sublevel = target:GetDrawLayer()
    overlay:SetDrawLayer(layer, math.min((sublevel or 0) + 1, 7))
    overlay:ClearAllPoints()
    overlay:SetAllPoints(target)
    overlay:SetTexture(target:GetTexture())

    local orientation, reversed = Orientation(direction)
    local from = colors and colors.from
    overlay.useRamp = not from
    if from then
        local startColor, endColor = CreateColor(from.r, from.g, from.b, from.a or 1), MixedEnd(from, colors.to)
        if reversed then
            startColor, endColor = endColor, startColor
        end
        overlay:SetVertexColor(1, 1, 1, 1)
        overlay:SetGradient(orientation, startColor, endColor)
    else
        ApplyRampMask(overlay, target, orientation, reversed)
        local to = colors and colors.to
        if to then
            overlay:SetVertexColor(to.r, to.g, to.b, to.a or 1)
        else
            overlay:SetVertexColor(0, 0, 0, 0)
        end
    end
    SyncMasks(overlay, target)
    overlay.active = true
    overlay:SetShown(not followShown or target:IsShown())
end

local function GetSettings(prefix, get)
    return IsGradient(get, prefix), get(prefix .. 'GradientDirection'), get(prefix .. 'GradientColors') or DEFAULT_COLORS
end

barGradient.Apply = function(self, bar, prefix, get)
    local enabled, direction, colors = GetSettings(prefix, get)
    ApplyOverlay(bar, bar:GetStatusBarTexture(), enabled, direction, colors)
end

barGradient.ApplyToTexture = function(self, texture, prefix, get)
    local enabled, direction, colors = GetSettings(prefix, get)
    ApplyOverlay(texture, texture, enabled, direction, colors, true)
end

-- Bar keeps its own color at the start, the end color is picked at runtime with SetEndColor
barGradient.ApplyRamp = function(self, bar, enabled, direction)
    ApplyOverlay(bar, bar:GetStatusBarTexture(), enabled, direction)
end

-- Color may be secret, it is only passed on to SetVertexColor. nil clears the gradient.
barGradient.SetEndColor = function(self, bar, color)
    local overlay = bar[OVERLAY_KEY]
    if not overlay or not overlay.active or not overlay.useRamp then
        return
    end
    if color then
        overlay:SetVertexColor(color:GetRGBA())
    else
        overlay:SetVertexColor(0, 0, 0, 0)
    end
end

barGradient.IsActive = function(self, bar)
    local overlay = bar[OVERLAY_KEY]
    return overlay and overlay.active or false
end

-- For textures passed to ApplyToTexture that get shown and hidden
barGradient.SetShown = function(self, texture, shown)
    local overlay = texture[OVERLAY_KEY]
    if overlay then
        overlay:SetShown(overlay.active and shown)
    end
end

-- Call after changing masks on a bar's fill (or on a texture passed to ApplyToTexture)
barGradient.SyncMasks = function(self, region)
    local overlay = region[OVERLAY_KEY]
    if overlay then
        SyncMasks(overlay, region.GetStatusBarTexture and region:GetStatusBarTexture() or region)
    end
end

barGradient.GetPresets = function(self)
    return PRESETS
end

barGradient.PlayerClassColor = function(self)
    local _, class = UnitClass('player')
    return RAID_CLASS_COLORS[class]
end

-- Arguments for texture:SetGradient on a texture we color ourselves, like a bar backdrop
barGradient.GetTextureGradient = function(self, direction, from, to)
    local orientation, reversed = Orientation(direction)
    local startColor, endColor = CreateColor(from.r, from.g, from.b, from.a or 1), MixedEnd(from, to)
    if reversed then
        return orientation, endColor, startColor
    end
    return orientation, startColor, endColor
end

barGradient.DefaultEnd = function(self, color)
    return { r = color.r * 0.4, g = color.g * 0.4, b = color.b * 0.4, a = 1 }
end

local function TextureGetter(opts)
    return function()
        local texture = opts.texture and opts.texture() or DEFAULT_TEXTURE
        return LSM:Fetch('statusbar', texture) or LSM:Fetch('statusbar', DEFAULT_TEXTURE)
    end
end

local function Notify(opts, refresh)
    if opts.onChange then
        opts.onChange()
    end
    if refresh and opts.refreshOptions then
        opts.refreshOptions()
    end
end

-- Fill (Solid / Gradient) and Direction dropdowns.
-- opts: label, width, depends, onChange, refreshOptions
barGradient.FillFields = function(self, prefix, get, set, opts)
    opts = opts or {}
    local depends = opts.depends
    local width = opts.width or 33
    return {
        {
            type = 'dropdown',
            label = opts.label or 'Fill',
            name = prefix .. 'GradientMode',
            width = width,
            depends = depends,
            getOptions = function()
                return {
                    none = { label = 'Solid', order = 1 },
                    gradient = { label = 'Gradient', order = 2 },
                }
            end,
            currentValue = function() return IsGradient(get, prefix) and 'gradient' or 'none' end,
            onChange = function(value)
                set(prefix .. 'GradientMode', value)
                Notify(opts, true)
            end,
        },
        {
            type = 'dropdown',
            label = 'Direction',
            name = prefix .. 'GradientDirection',
            width = width,
            depends = function()
                return (not depends or depends()) and IsGradient(get, prefix)
            end,
            getOptions = function() return DIRECTIONS end,
            currentValue = function() return get(prefix .. 'GradientDirection') or 'HORIZONTAL' end,
            onChange = function(value)
                set(prefix .. 'GradientDirection', value)
                Notify(opts)
            end,
        },
    }
end

-- Fill, Direction and the gradient colors of a single bar.
-- opts: label, width, depends, onChange, refreshOptions, texture (LSM name getter), previewColor
barGradient.Fields = function(self, prefix, get, set, opts)
    opts = opts or {}
    local depends = opts.depends
    local fields = self:FillFields(prefix, get, set, opts)
    table.insert(fields, {
        type = 'gradient-picker',
        label = 'Gradient Colors',
        name = prefix .. 'GradientColors',
        width = opts.width or 33,
        depends = function()
            return (not depends or depends()) and IsGradient(get, prefix)
        end,
        allowBarColor = true,
        barColor = opts.previewColor,
        presets = PRESETS,
        texture = TextureGetter(opts),
        currentValue = function() return get(prefix .. 'GradientColors') or DEFAULT_COLORS end,
        onChange = function(value)
            set(prefix .. 'GradientColors', value)
            Notify(opts)
        end,
    })
    return fields
end

-- A color that turns into a gradient input when its bar uses a gradient fill.
-- opts: label, name, width, depends, isGradient, getColor, setColor, getEnd, setEnd (only stores, setColor applies), texture
barGradient.ColorFields = function(self, opts)
    local depends = opts.depends
    local function Visible(gradient)
        return function()
            return (not depends or depends()) and (opts.isGradient() == gradient)
        end
    end
    return {
        {
            type = 'color-picker',
            label = opts.label,
            name = opts.name,
            width = opts.width or 20,
            depends = Visible(false),
            currentValue = opts.getColor,
            onChange = opts.setColor,
        },
        {
            type = 'gradient-picker',
            label = opts.label,
            name = opts.name .. 'Gradient',
            width = opts.width or 20,
            shareSlot = true,
            depends = Visible(true),
            presets = PRESETS,
            texture = TextureGetter(opts),
            currentValue = function()
                local color = opts.getColor()
                return { from = color, to = opts.getEnd() or self:DefaultEnd(color) }
            end,
            onChange = function(value)
                opts.setEnd(value.to)
                opts.setColor(value.from)
            end,
        },
    }
end
