---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIBlizzardGlows
local glows = EXUI:GetModule('blizzard-glows')

-- Copies of the glows Blizzard's Cooldown Manager and action bars draw. Their templates carry alert-manager
-- scripts and a fixed strata, so the textures and animations are rebuilt here.
glows.KINDS = { proc = true, ants = true, flash = true, pandemic = true }

-- Square art goes on a bar's icon, as Blizzard does; pandemic has its own bar art around the bar.
function glows:UsesBarArt(kind)
    return kind == 'pandemic'
end

-- Flipbooks skip final alpha, so a stopped one drops back to its hidden start instead of showing the sheet.
local function newGroup(frame, looping, isFlipbook)
    local group = frame:CreateAnimationGroup()
    group:SetLooping(looping)
    group:SetToFinalAlpha(not isFlipbook)
    return group
end

-- The sheet starts hidden and an instant alpha step reveals it, as Blizzard does, so a stopped or not yet
-- started flipbook never shows the whole sheet.
local function flipbook(group, texture)
    texture:SetAlpha(0)
    local reveal = group:CreateAnimation('Alpha')
    reveal:SetTarget(texture)
    reveal:SetFromAlpha(1)
    reveal:SetToAlpha(1)
    reveal:SetDuration(0.001)
    local anim = group:CreateAnimation('FlipBook')
    anim:SetTarget(texture)
    anim:SetDuration(1)
    anim:SetFlipBookRows(6)
    anim:SetFlipBookColumns(5)
    anim:SetFlipBookFrames(30)
    anim:SetFlipBookFrameWidth(0)
    anim:SetFlipBookFrameHeight(0)
end

local function animate(group, kind, texture, from, to, duration, delay)
    local anim = group:CreateAnimation(kind)
    anim:SetTarget(texture)
    anim:SetDuration(duration)
    anim:SetStartDelay(delay or 0)
    anim:SetSmoothing('IN_OUT')
    if kind == 'Scale' then
        anim:SetScaleFrom(from, from)
        anim:SetScaleTo(to, to)
    else
        anim:SetFromAlpha(from)
        anim:SetToAlpha(to)
    end
end

local function texture(frame, atlas)
    local tex = frame:CreateTexture(nil, 'ARTWORK')
    tex:SetAtlas(atlas)
    tex:SetAllPoints()
    return tex
end

local function mask(frame, atlas, masked)
    local maskTexture = frame:CreateMaskTexture()
    maskTexture:SetAtlas(atlas, false, nil, nil, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
    maskTexture:SetAllPoints()
    for _, tex in ipairs(masked) do
        tex:AddMaskTexture(maskTexture)
    end
end

local BUILD = {
    proc = function(frame, glow)
        local loop = texture(frame, 'UI-HUD-ActionBar-Proc-Loop-Flipbook')
        glow.tinted = { loop }
        glow.desaturate = true
        glow.anim = newGroup(frame, 'REPEAT', true)
        flipbook(glow.anim, loop)
    end,
    ants = function(frame, glow)
        local ants = texture(frame, 'VisualAlert_Ants_Flipbook')
        glow.tinted = { ants }
        glow.anim = newGroup(frame, 'REPEAT', true)
        flipbook(glow.anim, ants)
    end,
    flash = function(frame, glow)
        local flash = texture(frame, 'UI-CooldownManager-VisualAlert-Glow')
        glow.tinted = { flash }
        glow.anim = newGroup(frame, 'BOUNCE')
        animate(glow.anim, 'Alpha', flash, 0.25, 1, 0.5)
    end,
    pandemic = function(frame, glow)
        local border = texture(frame, 'UI-CooldownManager-PandemicBorder')
        local fx = {}
        glow.anim = newGroup(frame, 'REPEAT')
        for index = 1, 3 do
            local tex = texture(frame, 'UI-CooldownManager-PandemicFX-Icon0' .. index)
            tex:SetAlpha(0)
            fx[index] = tex
            local delay = (index - 1) * 1.5
            animate(glow.anim, 'Scale', tex, 0.25, 1.5, 2, delay)
            animate(glow.anim, 'Alpha', tex, 0, 1, 0.5, delay)
            animate(glow.anim, 'Alpha', tex, 1, 1, 1, delay + 0.5)
            animate(glow.anim, 'Alpha', tex, 1, 0, 0.5, delay + 1.5)
        end
        mask(frame, 'UI-CooldownManager-PandemicBorder-Mask', fx)
        glow.tinted = { border, unpack(fx) }
        glow.desaturate = true
    end,
    pandemicBar = function(frame, glow)
        local border = texture(frame, 'UI-CooldownManager-PandemicBorderBar')
        local fx = frame:CreateTexture(nil, 'ARTWORK')
        fx:SetAtlas('UI-CooldownManager-PandemicFX-Bar')
        fx:SetPoint('TOPLEFT', -256, 95)
        fx:SetPoint('BOTTOMRIGHT', 251, -199)
        mask(frame, 'UI-CooldownManager-PandemicBorderBar-Mask', { fx })
        glow.anim = newGroup(frame, 'REPEAT')
        local spin = glow.anim:CreateAnimation('Rotation')
        spin:SetTarget(fx)
        spin:SetDuration(5)
        spin:SetDegrees(360)
        spin:SetOrigin('CENTER', 0, 0)
        glow.tinted = { border, fx }
        glow.desaturate = true
    end,
}

-- Extra space around the target on each side (left, top, right, bottom) as a share of its width / height; the
-- art stretches with the frame, so its ring only meets the target's edges when each axis scales on its own.
local PADDING = {
    proc = { 0.2, 0.2, 0.2, 0.2 },
    ants = { 0.25, 0.25, 0.28, 0.28 },
    flash = { 0.25, 0.25, 0.28, 0.28 },
    pandemic = { 0.17, 0.17, 0.17, 0.17 },
}

local function key(kind, isBar)
    return (isBar and glows:UsesBarArt(kind)) and kind .. 'Bar' or kind
end

-- One glow frame inside parent; its animations only target its own textures, so parent alpha stays free.
function glows:Create(parent, kind, isBar)
    local frame = CreateFrame('Frame', nil, parent)
    local glow = { frame = frame, kind = key(kind, isBar) }
    BUILD[glow.kind](frame, glow)
    return glow
end

-- rect: { x, y, w, h } from anchor's top left, nil for the whole anchor.
function glows:Layout(glow, anchor, rect, color)
    local frame = glow.frame
    local x, y = rect and rect.x or 0, rect and rect.y or 0
    local w, h = rect and rect.w or anchor:GetWidth(), rect and rect.h or anchor:GetHeight()
    local left, top, right, bottom
    if glow.kind == 'pandemicBar' then
        left, top, right, bottom = 9, 10, 9, 10
    else
        local pad = PADDING[glow.kind]
        left, top, right, bottom = pad[1] * w, pad[2] * h, pad[3] * w, pad[4] * h
    end
    frame:ClearAllPoints()
    frame:SetPoint('TOPLEFT', anchor, 'TOPLEFT', x - left, -y + top)
    if rect then
        frame:SetPoint('BOTTOMRIGHT', anchor, 'TOPLEFT', x + w + right, -y - h - bottom)
    else
        frame:SetPoint('BOTTOMRIGHT', anchor, 'BOTTOMRIGHT', right, -bottom)
    end
    for _, tex in ipairs(glow.tinted) do
        tex:SetDesaturated(glow.desaturate or false)
        tex:SetVertexColor(color.r, color.g, color.b, color.a)
    end
end

function glows:Get(holder, kind, isBar)
    holder.BlizzardGlows = holder.BlizzardGlows or {}
    local glowKey = key(kind, isBar)
    local glow = holder.BlizzardGlows[glowKey]
    if not glow then
        glow = self:Create(holder, kind, isBar)
        holder.BlizzardGlows[glowKey] = glow
    end
    return glow
end

function glows:HideAll(holder)
    for _, glow in pairs(holder.BlizzardGlows or {}) do
        glow.anim:Stop()
        glow.frame:Hide()
    end
end
