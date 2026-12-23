---@class ExalityUI
local EXUI = select(2, ...)

local LSM = LibStub:GetLibrary('LibSharedMedia-3.0', true)

---@class EXUICDMSources
local sources = EXUI:GetModule('cdm-sources')

---@class EXUIBlizzardGlows
local glows = EXUI:GetModule('blizzard-glows')

---@class EXUIAuraDisplaysDurationFormat
local durationFormat = EXUI:GetModule('aura-displays-duration-format')

---@class EXUIUnitFramesElementsShape
local ufShape = EXUI:GetModule('uf-element-shape')

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

---@class EXUICDMAuras
local auras = EXUI:GetModule('cdm-auras')

---@class EXUICDMConditions
local conditions = EXUI:GetModule('cdm-conditions')

---@class EXUICDMElement
local element = EXUI:GetModule('cdm-element')

local function data()
    return EXUI:GetModule('cdm-data')
end

---@class EXUIGlowTextureGlow
local textureGlow = EXUI:GetModule('texture-glow')


-- Show / hide rules fade the holder: the duration binding rewrites the text's own colour alpha on every update.
local function createText(frame)
    local holder = CreateFrame('Frame', nil, frame.Overlay)
    holder:SetAllPoints()
    local text = holder:CreateFontString(nil, 'OVERLAY')
    text:SetFont(EXUI.const.fonts.DEFAULT, 12, 'OUTLINE')
    return { Holder = holder, FontString = text }
end

local function releaseTexts(frame, fromIndex)
    for index = fromIndex, #frame.Texts do
        local entry = frame.Texts[index]
        entry.FontString:SetText('')
        entry.FontString:Hide()
        if entry.Binding then
            entry.Binding:SetEnabled(false)
        end
        entry.config = nil
    end
end

local function ensureBinding(entry)
    if not entry.Binding then
        entry.Binding = C_DurationUtil.CreateDurationTextBinding()
        entry.Binding:SetFontString(entry.FontString)
        entry.Binding:SetExpiredText('')
        entry.Binding:SetZeroDurationText('')
        entry.Binding:SetDuration(sources.ZERO_DURATION)
    end
    return entry.Binding
end

function element:Create(parent)
    local frame = CreateFrame('Frame', nil, parent)
    frame:Hide()

    frame.Background = frame:CreateTexture(nil, 'BACKGROUND')
    frame.Background:SetAllPoints()
    frame.Background:SetTexture(EXUI.const.textures.frame.solidBg)

    frame.BarBackground = frame:CreateTexture(nil, 'BACKGROUND', nil, 1)
    frame.BarBackground:SetTexture(EXUI.const.textures.frame.solidBg)
    frame.Bar = CreateFrame('StatusBar', nil, frame)
    frame.Bar:SetMinMaxValues(0, 1)
    frame.BarReady = frame.Bar:CreateTexture(nil, 'ARTWORK', nil, 2)
    frame.BarReady:SetAllPoints()

    frame.Texture = frame:CreateTexture(nil, 'ARTWORK')
    -- Desaturated copy faded in over the icon, see applyIconLook.
    frame.TextureDesat = frame:CreateTexture(nil, 'ARTWORK', nil, 1)
    frame.TextureDesat:SetDesaturated(true)
    frame.TextureDesat:SetAllPoints(frame.Texture)

    frame.Cooldown = CreateFrame('Cooldown', nil, frame, 'CooldownFrameTemplate')
    frame.Cooldown:SetHideCountdownNumbers(true)

    frame.BorderFrame = CreateFrame('Frame', nil, frame)
    frame.BorderFrame:SetAllPoints()
    frame.PPBorder = EXUI:AddPixelPerfectBorder(frame.BorderFrame, 1, { register = false, layer = 'OVERLAY' })

    frame.RuleOverlays = {}

    frame.Overlay = CreateFrame('Frame', nil, frame)
    frame.Overlay:SetAllPoints()

    frame.Shape = {
        Mask = frame:CreateMaskTexture(),
        Border = frame.BorderFrame:CreateTexture(nil, 'OVERLAY'),
        masked = {},
        isIcon = true,
    }
    frame.Shape.Border:SetAllPoints()
    -- A bar's icon gets its own icon mask; icon masks stay unsliced.
    frame.IconShape = { Mask = frame:CreateMaskTexture(), masked = {}, isIcon = true }

    frame.Texts = {}
    frame.state = {}
    EXUI:RegisterSnapFrame(frame)
    return frame
end

-- Border, background, style mask and cooldown look shared by icons and bars. Returns the border inset.
local function applyFrame(frame, look)
    EXUI:SetSize(frame, look.width, look.height)
    frame.look = look
    -- Border +2, rule glows / borders +3 to +11 with children, aura slots +12 and up, texts +30 (+11 under a
    -- taking-over aura, see ApplyAuras).
    frame.Bar:SetFrameLevel(frame:GetFrameLevel() + 1)
    frame.Cooldown:SetFrameLevel(frame:GetFrameLevel() + 1)
    frame.BorderFrame:SetFrameLevel(frame:GetFrameLevel() + 2)
    frame.Overlay:SetFrameLevel(frame:GetFrameLevel() + 30)

    local isIcon = not frame.isBar
    if frame.Shape.isIcon ~= isIcon then
        frame.Shape.isIcon = isIcon
        frame.Shape.styleKey = nil
    end
    local shaped = ufShape:SelectStyle(frame.Shape, look.style)
    frame.Shape.Mask:SetAllPoints(frame)
    ufShape:SetMasked(frame.Shape, frame.Background, shaped)
    ufShape:SetMasked(frame.Shape, frame.BarBackground, shaped)
    ufShape:SetMasked(frame.Shape, frame.BarReady, shaped)
    EXUI.barGradient:SyncMasks(frame.BarReady)
    ufShape:SetBarMasked(frame.Shape, frame.Bar, shaped)

    local border = look.borderColor
    if shaped then
        frame.PPBorder:Hide()
        frame.Shape.Border:SetVertexColor(border.r, border.g, border.b, border.a)
        frame.Shape.Border:SetShown(look.borderSize > 0)
        frame.Cooldown:SetSwipeTexture((styles:GetArt(look.style)))
    else
        frame.Shape.Border:Hide()
        frame.PPBorder:SetBorderColor(border.r, border.g, border.b, border.a)
        if look.borderSize > 0 then
            frame.PPBorder:SetBorderThickness(look.borderSize)
            frame.PPBorder:Show()
        else
            frame.PPBorder:Hide()
        end
        frame.Cooldown:SetSwipeTexture(EXUI.const.textures.frame.solidBg)
    end

    local swipe = look.swipeColor
    frame.Cooldown:SetDrawSwipe(look.showSwipe)
    frame.Cooldown:SetSwipeColor(swipe.r, swipe.g, swipe.b, swipe.a)
    frame.Cooldown:SetReverse(look.reverseSwipe or false)
    frame.Cooldown:SetDrawEdge(look.showEdge or false)
    frame.Cooldown:SetDrawBling(look.showBling or false)
    return shaped and 0 or EXUI:GetBorderInset(frame, look.borderSize)
end

local function placeRect(region, frame, rect)
    region:ClearAllPoints()
    region:SetPoint('TOPLEFT', frame, 'TOPLEFT', rect.x, -rect.y)
    region:SetSize(rect.w, rect.h)
end

local function maskIcon(frame, shape, enabled)
    ufShape:SetMasked(shape, frame.Texture, enabled)
    ufShape:SetMasked(shape, frame.TextureDesat, enabled)
end

local function setIconTexCoord(frame, ...)
    frame.Texture:SetTexCoord(...)
    frame.TextureDesat:SetTexCoord(...)
end

local function setIconShown(frame, shown)
    frame.Texture:SetShown(shown)
    frame.TextureDesat:SetShown(shown)
end

function element:ApplyIcon(frame, look)
    frame.isBar = false
    local inset = applyFrame(frame, look)
    maskIcon(frame, frame.IconShape, false)
    maskIcon(frame, frame.Shape, styles:IsStyle(look.style))
    frame.contentWidth = math.max(1, look.width - inset * 2)
    frame.contentHeight = math.max(1, look.height - inset * 2)
    frame.slotAnchor = frame.Texture
    frame.iconRect = nil
    frame.barRect = nil
    setIconShown(frame, true)
    frame.Texture:ClearAllPoints()
    frame.Texture:SetPoint('TOPLEFT', inset, -inset)
    frame.Texture:SetPoint('BOTTOMRIGHT', -inset, inset)
    frame.Cooldown:ClearAllPoints()
    frame.Cooldown:SetAllPoints(frame.Texture)
    frame.Bar:Hide()
    frame.BarBackground:Hide()

    local bg = look.backgroundColor
    frame.Background:SetVertexColor(bg.r, bg.g, bg.b, bg.a)
    setIconTexCoord(frame, EXUI.utils.getTexCoords(look.width, look.height, look.zoom))
end

-- Icon and bar rects inside the border, relative to the frame's top left corner.
local function barRects(look, inset)
    local innerW = math.max(1, look.width - inset * 2)
    local innerH = math.max(1, look.height - inset * 2)
    local horizontal = look.orientation == 'horizontal'
    local size = math.min(horizontal and innerH or innerW, horizontal and innerW or innerH)
    local bar = { x = inset, y = inset, w = innerW, h = innerH }
    if look.iconPosition == 'none' then
        return nil, bar
    end
    local icon = { x = inset, y = inset, w = size, h = size }
    local used = math.min(size + look.gap, (horizontal and innerW or innerH) - 1)
    if horizontal then
        bar.w = math.max(1, innerW - used)
        if look.iconPosition == 'start' then
            bar.x = inset + used
        else
            icon.x = inset + innerW - size
        end
    else
        bar.h = math.max(1, innerH - used)
        if look.iconPosition == 'start' then
            bar.y = inset + used
        else
            icon.y = inset + innerH - size
        end
    end
    return icon, bar
end

element.BarRects = barRects

-- Full slot content for an aura item laid out by an Aura Row: the slot is the whole element, so it carries
-- its own background and border and needs no item frame.
function element:BuildFlowContent(node, region)
    local isBar = node.display == 'bar'
    local look = isBar and data():ResolveBar(node, true) or data():ResolveIcon(node, true)
    local slot = conditions:Compile(node).slots.source
    local styled = styles:IsStyle(look.style)
    local inset = styled and 0 or EXUI:GetBorderInset(region, look.borderSize)
    local iconRect, barRect
    if isBar then
        iconRect, barRect = barRects(look, inset)
    else
        iconRect = { x = inset, y = inset, w = math.max(1, look.width - inset * 2), h = math.max(1, look.height - inset * 2) }
    end
    return {
        width = look.width,
        height = look.height,
        inset = 0,
        iconRect = iconRect,
        barRect = barRect,
        isBar = isBar,
        zoom = look.zoom,
        style = look.style,
        iconColor = look.iconColor,
        background = not isBar and look.backgroundColor or nil,
        baseBorderColor = look.borderColor,
        baseBorderSize = look.borderSize,
        icon = 'aura',
        ownBorder = true,
        durationBar = isBar and {
            rect = barRect,
            texture = LSM:Fetch('statusbar', look.texture),
            color = look.color,
            orientation = look.orientation,
            reverseFill = look.reverseFill,
            backgroundColor = look.backgroundColor,
            look = look,
        } or nil,
        swipe = look.showSwipe,
        swipeColor = look.swipeColor,
        reverseSwipe = look.reverseSwipe,
        effects = slot and slot.effects or {},
        timeLeft = slot and slot.timeLeft or {},
        texts = data():ResolveTexts(node),
    }
end

function element:ApplyBar(frame, look)
    frame.isBar = true
    local inset = applyFrame(frame, look)
    local iconRect, barRect = barRects(look, inset)
    frame.contentWidth = look.width
    frame.contentHeight = look.height
    frame.slotAnchor = frame
    frame.iconRect = iconRect
    frame.barRect = barRect

    maskIcon(frame, frame.Shape, false)
    if iconRect then
        placeRect(frame.Texture, frame, iconRect)
        frame.IconShape.Mask:SetAllPoints(frame.Texture)
        maskIcon(frame, frame.IconShape, ufShape:SelectStyle(frame.IconShape, look.style))
        setIconTexCoord(frame, EXUI.utils.getTexCoords(iconRect.w, iconRect.h, look.zoom))
        setIconShown(frame, true)
        frame.Cooldown:ClearAllPoints()
        frame.Cooldown:SetAllPoints(frame.Texture)
    else
        setIconShown(frame, false)
        frame.Cooldown:SetDrawSwipe(false)
    end

    local texture = LSM:Fetch('statusbar', look.texture)
    placeRect(frame.Bar, frame, barRect)
    placeRect(frame.BarBackground, frame, barRect)
    frame.Bar:SetStatusBarTexture(texture)
    frame.Bar:SetOrientation(look.orientation == 'horizontal' and 'HORIZONTAL' or 'VERTICAL')
    frame.Bar:SetReverseFill(look.reverseFill)
    local color = look.color
    frame.Bar:SetStatusBarColor(color.r, color.g, color.b, color.a)
    frame.BarReady:SetTexture(texture)
    local function gradientValue(key) return look[key] end
    EXUI.barGradient:Apply(frame.Bar, 'bar', gradientValue)
    EXUI.barGradient:ApplyToTexture(frame.BarReady, 'bar', gradientValue)
    local bg = look.backgroundColor
    frame.BarBackground:SetVertexColor(bg.r, bg.g, bg.b, bg.a)
    frame.Background:SetVertexColor(0, 0, 0, 0)
    frame.Bar:Show()
    frame.BarBackground:Show()
end

-- Remaining time and stacks of an aura item come from its slot; with "Only When Active" every text does.
local AURA_TEXT_KINDS = { cooldown = true, charges = true }

local function inSlot(config, auraMode)
    return auraMode == 'active' or (auraMode == 'always' and AURA_TEXT_KINDS[config.kind])
end

-- A disabled text is still built, hidden, when a rule names it to be shown.
local function shownByRule(plan, config)
    for _, candidate in ipairs(plan.props['textShown:' .. config.id] or {}) do
        if candidate.effect.visibility == 'show' and candidate.effect.target == config.id then
            return true
        end
    end
    return false
end

function element:ApplyTexts(frame, texts, auraMode, plan)
    local used = 0
    for _, config in ipairs(texts) do
        if (config.enable or shownByRule(plan, config)) and not inSlot(config, auraMode) then
            used = used + 1
            local entry = frame.Texts[used] or createText(frame)
            frame.Texts[used] = entry
            entry.config = config

            local fontString = entry.FontString
            fontString:SetFont(LSM:Fetch('font', config.font), config.fontSize, config.fontFlag)
            fontString:SetTextColor(config.color.r, config.color.g, config.color.b, config.color.a)
            fontString:SetJustifyH(config.justify)
            fontString:ClearAllPoints()
            fontString:SetPoint(config.anchorPoint, frame.Overlay, config.relativePoint, config.XOff, config.YOff)
            EXUI.utils.applyFontShadow(fontString, config.textShadow, config.textShadowX, config.textShadowY,
                config.textShadowColor)
            fontString:Show()

            entry.colorSig = nil
            entry.fontSize = config.fontSize
            entry.placed = nil
            if config.kind == 'cooldown' then
                local binding = ensureBinding(entry)
                binding:SetFormatter(durationFormat:GetFormatter(config.format))
                binding:SetUpdateInterval(config.updateInterval)
                binding:SetEnabled(true)
            elseif entry.Binding then
                entry.Binding:SetEnabled(false)
            end
            if config.kind == 'custom' then
                fontString:SetText(config.text)
            end
        end
    end
    releaseTexts(frame, used + 1)
end

local function slotContent(frame, look, overrides)
    local content = {
        width = frame.contentWidth,
        height = frame.contentHeight,
        inset = (look.width - frame.contentWidth) / 2,
        iconRect = frame.iconRect,
        barRect = frame.barRect,
        isBar = frame.isBar,
        zoom = look.zoom,
        style = look.style,
        iconColor = look.iconColor,
        baseBorderColor = look.borderColor,
        baseBorderSize = look.borderSize,
    }
    for key, value in pairs(overrides) do
        content[key] = value
    end
    return content
end

local function slotRules(frame, key)
    local slot = frame.plan.slots[key]
    return slot and slot.effects or {}, slot and slot.timeLeft or {}
end

local function durationBar(frame, look)
    return frame.isBar and {
        rect = frame.barRect,
        texture = LSM:Fetch('statusbar', look.texture),
        color = look.color,
        orientation = look.orientation,
        reverseFill = look.reverseFill,
        backgroundColor = look.backgroundColor,
        look = look,
    } or nil
end

function element:ApplyAuras(frame, node, look, texts)
    local watches = {}
    local takeover = false
    frame.takeovers = {}
    local source = node.source
    local spellTexture = sources:GetTexture(source)
    -- Aura items draw everything inside the slot, so "Only When Active" hides them completely.
    if source.type == 'aura' then
        local auraMode = node.visibility.auraState == 'active' and 'active' or 'always'
        local slotTexts = {}
        local effects, timeLeft = slotRules(frame, 'source')
        for _, config in ipairs(texts) do
            if inSlot(config, auraMode) then
                slotTexts[#slotTexts + 1] = config
            end
        end
        watches[#watches + 1] = {
            key = 'source',
            unit = source.unit,
            filter = source.filter,
            onlyMine = source.onlyMine,
            spellIDs = source.spellIDs,
            content = slotContent(frame, look, {
                icon = 'aura',
                ownBorder = auraMode == 'active',
                durationBar = durationBar(frame, look),
                swipe = look.showSwipe,
                swipeColor = look.swipeColor,
                reverseSwipe = look.reverseSwipe,
                effects = effects,
                timeLeft = timeLeft,
                texts = slotTexts,
            }),
        }
    end
    for _, linked in ipairs(node.source.type ~= 'aura' and node.linkedAuras or {}) do
        local effects, timeLeft = slotRules(frame, linked.id)
        -- Take Over: the slot covers the cooldown with the aura's icon (and bar) while the aura is up.
        if linked.takeover and #linked.spellIDs > 0 then
            takeover = true
            -- Blizzard's Cooldown Manager tracks the player's auras, so only those can hide the item's own parts.
            if linked.unit == 'player' then
                frame.takeovers[#frame.takeovers + 1] = linked.spellIDs
            end
        end
        watches[#watches + 1] = {
            key = linked.id,
            unit = linked.unit,
            filter = linked.filter,
            onlyMine = linked.onlyMine,
            spellIDs = linked.spellIDs,
            content = slotContent(frame, look, {
                icon = linked.takeover and linked.icon == 'none' and 'aura' or linked.icon,
                durationBar = linked.takeover and durationBar(frame, look) or nil,
                spellTexture = spellTexture,
                swipe = linked.swipe,
                swipeColor = linked.swipeColor,
                reverseSwipe = linked.reverseSwipe,
                effects = effects,
                timeLeft = timeLeft,
                texts = linked.texts,
            }),
        }
    end
    frame.auraArgs = { node = node, look = look, texts = texts, spellTexture = spellTexture }
    auras:Sync(frame, frame.slotAnchor, watches)
    -- The item's own texts (in holders one level up) go under the aura slots (+12) so a taking-over aura hides them.
    frame.Overlay:SetFrameLevel(frame:GetFrameLevel() + (takeover and 10 or 30))
    local placeholderAlpha = 1
    if source.type == 'aura' then
        placeholderAlpha = node.visibility.auraState == 'active' and 0 or source.missingAlpha
    end
    -- Vertex alpha and SetAlpha are one value on textures, so background colour and placeholder alpha are
    -- written together; the icon texture picks placeholderAlpha up in Refresh.
    frame.placeholderAlpha = placeholderAlpha
    local bg = look.backgroundColor
    if frame.isBar then
        frame.Background:SetVertexColor(0, 0, 0, 0)
        frame.BarBackground:SetVertexColor(bg.r, bg.g, bg.b, bg.a * placeholderAlpha)
    else
        frame.Background:SetVertexColor(bg.r, bg.g, bg.b, bg.a * placeholderAlpha)
    end
    frame.BorderFrame:SetAlpha(source.type == 'aura' and node.visibility.auraState == 'active' and 0 or 1)
end

------------------------------------------------------------
-- Conditions: glows and borders from rules the element runs itself, and every resolved value.

local TICK = 0.05
local NO_RULES = {}

local function createOverlay(frame)
    local holder = CreateFrame('Frame', nil, frame)
    holder:SetAllPoints()
    holder.Content = CreateFrame('Frame', nil, holder)
    holder.Content:SetAllPoints()
    holder.Pulse = holder.Content:CreateAnimationGroup()
    holder.Pulse:SetLooping('BOUNCE')
    local fade = holder.Pulse:CreateAnimation('Alpha')
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.3)
    fade:SetDuration(0.6)
    return holder
end

local function clearOverlay(holder)
    local content = holder.Content
    holder.Pulse:Stop()
    holder.Anim = nil
    glows:HideAll(content)
    if content.TextureGlow then
        textureGlow:Hide(content.TextureGlow)
    end
    for _, texture in pairs(content.TargetGlow or {}) do
        texture:Hide()
    end
    if content.BorderArt then
        content.BorderArt:Hide()
    end
    if content.PPBorder then
        content.PPBorder:Hide()
    end
end

local function configureGlow(holder, frame, look, effect)
    local color = effect.color
    if glows.KINDS[effect.kind] then
        local glow = glows:Get(holder.Content, effect.kind, frame.isBar)
        local rect = frame.isBar and (glows:UsesBarArt(effect.kind) and frame.barRect or frame.iconRect) or nil
        glows:Layout(glow, frame, rect, color)
        glow.frame:Show()
        holder.Anim = glow.anim
    elseif effect.kind == 'style' then
        EXUI:GetModule('np-element-target-highlight'):ApplyGlow(holder.Content, frame, look.style, color)
    else
        local glow = textureGlow:Ensure(holder.Content)
        textureGlow:Apply(glow, frame, {
            kind = effect.kind,
            color = { r = color.r, g = color.g, b = color.b, a = color.a },
            size = effect.size,
        })
        glow:Show()
    end
end

local function configureBorder(holder, look, effect)
    local content = holder.Content
    local color = effect.color
    if styles:IsStyle(look.style) then
        local _, borderArt, margins = styles:GetArt(look.style)
        content.BorderArt = content.BorderArt or content:CreateTexture(nil, 'OVERLAY')
        content.BorderArt:SetAllPoints()
        content.BorderArt:SetTexture(borderArt)
        styles:ApplySlices(content.BorderArt, margins)
        content.BorderArt:SetVertexColor(color.r, color.g, color.b, color.a)
        content.BorderArt:Show()
        return
    end
    content.PPBorder = content.PPBorder or EXUI:AddPixelPerfectBorder(content, effect.size, {
        register = false,
        layer = 'OVERLAY',
        outwardSides = true,
        outwardBottom = true,
    })
    content.PPBorder:SetBorderThickness(effect.size)
    content.PPBorder:SetBorderColor(color.r, color.g, color.b, color.a)
    content.PPBorder:Show()
end

-- Higher rules sit on top; every overlay starts hidden (alpha 0) until Refresh resolves it.
function element:ApplyRules(frame, plan, look)
    frame.plan = plan
    frame.curveCache = {}
    frame.liveCurves = {}
    frame.soundActive = {}
    frame.soundPrimed = false
    frame.alphaCurve = false
    frame.ruleAlpha = nil
    local count = #plan.overlays
    for index, candidate in ipairs(plan.overlays) do
        local holder = frame.RuleOverlays[index] or createOverlay(frame)
        frame.RuleOverlays[index] = holder
        clearOverlay(holder)
        -- Children sit up to 3 levels higher, so the top one stays below the aura slots (+12).
        holder:SetFrameLevel(frame:GetFrameLevel() + 3 + math.min(5, count - index))
        holder:SetAlpha(0)
        holder:Show()
        holder.candidate = candidate
        if candidate.effect.type == 'glow' then
            configureGlow(holder, frame, look, candidate.effect)
        else
            configureBorder(holder, look, candidate.effect)
        end
    end
    for index = count + 1, #frame.RuleOverlays do
        local holder = frame.RuleOverlays[index]
        clearOverlay(holder)
        holder.candidate = nil
        holder:Hide()
    end
end

-- Number rules (alpha, shown) are carried in a colour curve's alpha, as alpha setters only take Color secrets.
local function alphaSteps(steps)
    local curve = C_CurveUtil.CreateColorCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    for _, step in ipairs(steps) do
        curve:AddPoint(step.x, CreateColor(1, 1, 1, step.value))
    end
    return curve
end

local function colorCurve(steps)
    local curve = C_CurveUtil.CreateColorCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    for _, step in ipairs(steps) do
        local color = step.value
        curve:AddPoint(step.x, CreateColor(color.r, color.g, color.b, color.a))
    end
    return curve
end

local function buildSteps(entry, valueOf, winnerValue)
    local segments = {}
    for _, candidate in ipairs(entry and entry.segments or {}) do
        segments[#segments + 1] = {
            op = candidate.rule.live.op,
            value = candidate.rule.live.value,
            result = valueOf(candidate),
        }
    end
    return conditions:Steps(segments, winnerValue)
end

local function stepAt(steps, x)
    local value = steps[1].value
    for _, step in ipairs(steps) do
        if step.x > x then
            break
        end
        value = step.value
    end
    return value
end

-- Static value of a property, or its curve over the cooldown's time left (cached while the winners stay).
local function resolve(frame, cacheKey, entry, valueOf, fallback, isColor, alwaysCurve)
    local winnerValue = entry and entry.winner and valueOf(entry.winner) or fallback
    if not alwaysCurve and (not entry or #entry.segments == 0) then
        frame.curveCache[cacheKey] = nil
        return winnerValue, nil
    end
    local signature = entry and conditions:Signature(entry) or '-'
    local cached = frame.curveCache[cacheKey]
    if cached and cached.signature == signature then
        return nil, cached.curve
    end
    local steps = buildSteps(entry, valueOf, winnerValue)
    local curve = isColor and colorCurve(steps) or alphaSteps(steps)
    frame.curveCache[cacheKey] = { signature = signature, curve = curve }
    return nil, curve
end

local function effectColor(alpha)
    return function(candidate)
        local color = candidate.effect.color
        return { r = color.r, g = color.g, b = color.b, a = color.a * alpha }
    end
end

local APPLY = {
    iconColor = function(_, r, g, b, a, texture) texture:SetVertexColor(r, g, b, a) end,
    barColor = function(frame, r, g, b, a)
        frame.Bar:SetStatusBarColor(r, g, b, a)
        frame.BarReady:SetVertexColor(r, g, b, a)
    end,
    text = function(_, r, g, b, a, entry) entry.FontString:SetTextColor(r, g, b, a) end,
    textShown = function(_, value, entry) entry.Holder:SetAlpha(value) end,
    overlay = function(_, value, holder) holder:SetAlpha(value) end,
}

local function addLive(frame, kind, curve, target, isColor)
    frame.liveCurves[#frame.liveCurves + 1] = { kind = kind, curve = curve, target = target, isColor = isColor }
end

local function tickDuration(frame)
    local state = frame.state
    return frame.previewing and state.duration or (state.cooldownDuration or state.duration)
end

-- Values from the time left may be secret, so they only go straight into setters and are never read back.
local function applyLive(frame)
    local duration = tickDuration(frame)
    for _, live in ipairs(frame.liveCurves) do
        if live.kind ~= 'alpha' or frame.alphaLive then
            local r, g, b, a = duration:EvaluateRemainingDuration(live.curve):GetRGBA()
            if live.kind == 'alpha' then
                frame:SetAlpha(a)
            elseif live.isColor then
                APPLY[live.kind](frame, r, g, b, a, live.target)
            else
                APPLY[live.kind](frame, a, live.target)
            end
        end
    end
end

local RUNNING_CHECK = 0.5

local function onRulesUpdate(frame, elapsed)
    frame.rulesElapsed = frame.rulesElapsed + elapsed
    if frame.rulesElapsed < TICK then
        return
    end
    frame.runningElapsed = frame.runningElapsed + frame.rulesElapsed
    frame.rulesElapsed = 0
    applyLive(frame)
    -- Backup for a missed OnCooldownDone: the refresh reads the ended cooldown and stops the ticker.
    if frame.runningElapsed >= RUNNING_CHECK then
        frame.runningElapsed = 0
        if not frame.previewing and not sources:CooldownRunning(frame.source) then
            EXUI:GetModule('cdm'):RefreshItem(frame)
        end
    end
end

-- Curves only change while the cooldown runs; once it ends the last applyLive left them at their ready value.
local function updateTicker(frame)
    local needed = false
    if frame.previewing or (frame.state and frame.state.onCooldown) then
        for _, live in ipairs(frame.liveCurves or {}) do
            if live.kind ~= 'alpha' or frame.alphaLive then
                needed = true
                break
            end
        end
    end
    if needed == (frame.ticking or false) then
        return
    end
    frame.ticking = needed
    frame.rulesElapsed = TICK
    frame.runningElapsed = 0
    frame:SetScript('OnUpdate', needed and onRulesUpdate or nil)
end

-- Visibility decides whether an alpha curve drives the frame; hidden and preview states keep their own alpha.
function element:SetAlphaLive(frame, live)
    if (frame.alphaLive or false) == live then
        return
    end
    frame.alphaLive = live
    updateTicker(frame)
    if live then
        applyLive(frame)
    end
end

-- Property names per text, built once per text id.
local textKeys = setmetatable({}, { __mode = 'k' })

local function keysOf(config)
    local keys = textKeys[config]
    if not keys or keys.id ~= config.id then
        keys = {
            id = config.id,
            color = 'text:' .. config.id,
            size = 'textSize:' .. config.id,
            position = 'textPosition:' .. config.id,
            shown = 'textShown:' .. config.id,
        }
        textKeys[config] = keys
    end
    return keys
end

local function effectSize(c) return c.effect.size end
local function effectPoint(c) return c.effect end
local function effectShown(c) return c.effect.visibility == 'show' and 1 or 0 end

-- Size and position rules never run on a curve, so they always resolve to a plain winner.
local function applyTextLayout(frame, entry, result, keys)
    local config = entry.config
    local fontString = entry.FontString
    local size = resolve(frame, keys.size, result[keys.size], effectSize, config.fontSize)
    if entry.fontSize ~= size then
        entry.fontSize = size
        fontString:SetFont(LSM:Fetch('font', config.font), size, config.fontFlag)
    end
    local point = resolve(frame, keys.position, result[keys.position], effectPoint, config)
    local placed = entry.placed
    if not placed or placed.anchorPoint ~= point.anchorPoint or placed.relativePoint ~= point.relativePoint
        or placed.XOff ~= point.XOff or placed.YOff ~= point.YOff then
        entry.placed = {
            anchorPoint = point.anchorPoint,
            relativePoint = point.relativePoint,
            XOff = point.XOff,
            YOff = point.YOff,
        }
        fontString:ClearAllPoints()
        fontString:SetPoint(point.anchorPoint, frame.Overlay, point.relativePoint, point.XOff, point.YOff)
    end
end

-- Desaturation is a crossfade to a desaturated copy (SetDesaturation refuses secret curve results). Colour and
-- crossfade share the vertex alpha, so both are merged into one colour per texture.
local function splitIconColor(color, desaturated)
    return { r = color.r, g = color.g, b = color.b, a = color.a * (1 - desaturated) },
        { r = color.r, g = color.g, b = color.b, a = color.a * desaturated }
end

local function applyIconLook(frame, result, placeholder)
    local own = frame.look.iconColor
    local tint = { r = own.r, g = own.g, b = own.b, a = own.a * placeholder }
    local base = frame.source.type == 'aura' and 1 or 0
    local colorEntry, desatEntry = result.iconColor, result.desaturate
    local colorValue = effectColor(placeholder)
    local desatValue = function() return 1 end
    local colorWinner = colorEntry and colorEntry.winner and colorValue(colorEntry.winner) or tint
    local desatWinner = desatEntry and desatEntry.winner and 1 or base

    local colorLive = colorEntry and #colorEntry.segments > 0
    local desatLive = desatEntry and #desatEntry.segments > 0
    if not colorLive and not desatLive then
        frame.curveCache.icon = nil
        local color, desatColor = splitIconColor(colorWinner, desatWinner)
        APPLY.iconColor(frame, color.r, color.g, color.b, color.a, frame.Texture)
        APPLY.iconColor(frame, desatColor.r, desatColor.g, desatColor.b, desatColor.a, frame.TextureDesat)
        return
    end

    local signature = string.format('%s|%s|%s|%s', colorEntry and conditions:Signature(colorEntry) or '-',
        desatEntry and conditions:Signature(desatEntry) or '-', placeholder, base)
    local cached = frame.curveCache.icon
    if not cached or cached.signature ~= signature then
        local colorSteps = colorLive and buildSteps(colorEntry, colorValue, colorWinner) or { { x = 0, value = colorWinner } }
        local desatSteps = desatLive and buildSteps(desatEntry, desatValue, desatWinner) or { { x = 0, value = desatWinner } }
        local xs, seen = {}, {}
        for _, steps in ipairs({ colorSteps, desatSteps }) do
            for _, step in ipairs(steps) do
                if not seen[step.x] then
                    seen[step.x] = true
                    xs[#xs + 1] = step.x
                end
            end
        end
        table.sort(xs)
        local normal, desaturated = {}, {}
        for _, x in ipairs(xs) do
            local color, desatColor = splitIconColor(stepAt(colorSteps, x), stepAt(desatSteps, x))
            normal[#normal + 1] = { x = x, value = color }
            desaturated[#desaturated + 1] = { x = x, value = desatColor }
        end
        cached = { signature = signature, normal = colorCurve(normal), desaturated = colorCurve(desaturated) }
        frame.curveCache.icon = cached
    end
    addLive(frame, 'iconColor', cached.normal, frame.Texture, true)
    addLive(frame, 'iconColor', cached.desaturated, frame.TextureDesat, true)
end

local resolveCtx = {}

function element:ApplyResolved(frame, state)
    local cdm = EXUI:GetModule('cdm')
    local result = NO_RULES
    if next(frame.plan.props) then
        resolveCtx.inCombat = cdm.inCombat
        resolveCtx.previewing = frame.previewing or cdm.previewAll
        result = conditions:Resolve(frame.plan, state, resolveCtx)
    end
    wipe(frame.liveCurves)
    local look = frame.look
    local placeholder = frame.placeholderAlpha or 1

    local alpha, alphaCurve = resolve(frame, 'alpha', result.alpha, function(c) return c.effect.value end, 1)
    frame.ruleAlpha = alpha
    frame.alphaCurve = alphaCurve ~= nil
    if alphaCurve then
        addLive(frame, 'alpha', alphaCurve)
    end

    applyIconLook(frame, result, placeholder)

    if frame.isBar then
        local barColor, barCurve = resolve(frame, 'barColor', result.barColor, effectColor(1), look.color, true)
        if barCurve then
            addLive(frame, 'barColor', barCurve, nil, true)
        else
            APPLY.barColor(frame, barColor.r, barColor.g, barColor.b, barColor.a)
        end
    end

    for _, entry in ipairs(frame.Texts) do
        local config = entry.config
        if config then
            local keys = keysOf(config)
            local prop = keys.color
            local isCooldown = config.kind == 'cooldown' and entry.Binding ~= nil
            local color, curve = resolve(frame, prop, result[prop], effectColor(1), config.color, true, isCooldown)
            if isCooldown then
                -- The binding colours its own text, so it gets the curve and evaluates it itself.
                if entry.colorSig ~= curve then
                    entry.colorSig = curve
                    entry.Binding:SetTextColorCurve(curve, Enum.DurationTextBindingProperty.RemainingDuration)
                end
            elseif curve then
                addLive(frame, 'text', curve, entry, true)
            else
                APPLY.text(frame, color.r, color.g, color.b, color.a, entry)
            end
            applyTextLayout(frame, entry, result, keys)

            local shown, shownCurve = resolve(frame, keys.shown, result[keys.shown], effectShown,
                config.enable and 1 or 0)
            if shownCurve then
                addLive(frame, 'textShown', shownCurve, entry)
            else
                APPLY.textShown(frame, shown, entry)
            end
        end
    end

    -- Glows share one property and borders another; only the winning rule's overlay shows.
    for index, holder in ipairs(frame.RuleOverlays) do
        local candidate = holder.candidate
        if candidate then
            local value, curve = resolve(frame, 'overlay' .. index, result[candidate.effect.type], function(c)
                return c == candidate and 1 or 0
            end, 0)
            if curve then
                addLive(frame, 'overlay', curve, holder)
            else
                holder:SetAlpha(value)
            end
            local visible = curve ~= nil or value == 1
            local pulse = candidate.effect.type == 'glow' and candidate.effect.pulse
                and candidate.effect.kind ~= 'flash' and visible
            if pulse and not holder.Pulse:IsPlaying() then
                holder.Pulse:Play()
            elseif not pulse then
                holder.Pulse:Stop()
            end
            if holder.Anim and visible and not holder.Anim:IsPlaying() then
                holder.Anim:Play()
            elseif holder.Anim and not visible then
                holder.Anim:Stop()
            end
        end
    end
    for _, prop in ipairs(frame.plan.sounds or {}) do
        local entry = result[prop]
        local active = entry ~= nil and entry.winner ~= nil
        if frame.soundPrimed and not resolveCtx.previewing and active and not frame.soundActive[prop] then
            local effect = entry.winner.effect
            local soundFile = effect.sound and effect.sound ~= 'None' and LSM and LSM:Fetch('sound', effect.sound, true)
            if soundFile then
                PlaySoundFile(soundFile, effect.channel or 'Master')
            end
        end
        frame.soundActive[prop] = active
    end
    frame.soundPrimed = true

    updateTicker(frame)
    if #frame.liveCurves > 0 then
        applyLive(frame)
    end
end

function element:SetSource(frame, source)
    frame.source = source
    frame.state.textureFinal = false
    frame.state.isOnGCD = nil
    self:RefreshTexture(frame)
end

function element:RefreshTexture(frame)
    if frame.state.textureFinal then
        return
    end
    local texture, final = sources:GetTexture(frame.source)
    frame.Texture:SetTexture(texture)
    frame.TextureDesat:SetTexture(texture)
    frame.state.textureFinal = final
end

-- "Full Color Icon" slots copy the base texture, so they follow it when it really changes.
function element:InvalidateTexture(frame)
    frame.state.textureFinal = false
    self:RefreshTexture(frame)
    local args = frame.auraArgs
    if args and args.spellTexture ~= sources:GetTexture(frame.source) then
        self:ApplyAuras(frame, args.node, args.look, args.texts)
    end
end

element.PREVIEW_LOOP = 12

local function readPreview(frame)
    local state = frame.state
    state.duration = frame.source.type == 'aura' and sources.ZERO_DURATION or frame.previewDuration
    state.onCooldown = frame.source.type ~= 'aura'
    state.usable = true
    state.count = '2'
    return state
end

-- Sample values while the item is selected in options; the preview ticker restarts them.
function element:RestartPreview(frame)
    local now = GetTime()
    frame.previewDuration:SetTimeFromStart(now, self.PREVIEW_LOOP, 1)
    frame.previewAuraDuration:SetTimeFromStart(now, self.PREVIEW_LOOP, 1)
    auras:RestartPreview(frame)
    self:Refresh(frame)
end

function element:SetPreview(frame, enabled)
    if (frame.previewing or false) == enabled then
        return
    end
    frame.previewing = enabled
    if enabled then
        frame.previewDuration = frame.previewDuration or C_DurationUtil.CreateDuration()
        frame.previewAuraDuration = frame.previewAuraDuration or C_DurationUtil.CreateDuration()
        local now = GetTime()
        frame.previewDuration:SetTimeFromStart(now, self.PREVIEW_LOOP, 1)
        frame.previewAuraDuration:SetTimeFromStart(now, self.PREVIEW_LOOP, 1)
    end
    auras:SyncPreview(frame)
    self:Refresh(frame)
end

-- Previews always show their aura slots, so they count as taken over.
local function takenOver(frame)
    for _, spellIDs in ipairs(frame.takeovers or {}) do
        if frame.previewing or EXUI:GetModule('cdm-bridge'):IsActive(spellIDs) == true then
            return true
        end
    end
    return false
end

function element:Refresh(frame, trustGCD)
    local state = frame.previewing and readPreview(frame) or sources:Read(frame.state, frame.source, trustGCD)
    self:RefreshTexture(frame)
    -- Not cleared on zero: clearing cancels the "bling when ready" of a cooldown that just finished.
    frame.Cooldown:SetCooldownFromDurationObject(state.duration, false)
    -- A taking-over aura covers the item by layering; when Blizzard's Cooldown Manager says it is up, the item's
    -- own texts and bar are hidden too, so nothing shows past or through the aura.
    local covered = takenOver(frame)
    frame.Overlay:SetAlpha(covered and 0 or 1)
    if frame.isBar then
        frame.Bar:SetTimerDuration(state.duration, Enum.StatusBarInterpolation.Immediate,
            Enum.StatusBarTimerDirection.RemainingTime)
        frame.Bar:SetAlpha(covered and 0 or 1)
        frame.BarBackground:SetShown(not covered)
        frame.BarReady:SetShown(not covered and frame.look.fillWhenReady and not state.onCooldown
            and not state.recharging and frame.source.type ~= 'aura')
        EXUI.barGradient:SetShown(frame.BarReady, frame.BarReady:IsShown())
    end
    self:ApplyResolved(frame, state)

    for _, entry in ipairs(frame.Texts) do
        local config = entry.config
        if config then
            if config.kind == 'cooldown' and entry.Binding then
                entry.Binding:SetDuration(state.duration)
            elseif config.kind == 'charges' then
                entry.FontString:SetText(state.count)
            elseif config.kind == 'name' then
                entry.FontString:SetText(sources:GetName(frame.source))
            end
        end
    end
    return state
end

function element:Reset(frame)
    frame.liveCurves = {}
    frame.alphaLive = false
    updateTicker(frame)
    for _, holder in ipairs(frame.RuleOverlays) do
        clearOverlay(holder)
        holder.candidate = nil
        holder:Hide()
    end
    frame.plan = nil
    frame.soundActive = nil
    frame.soundPrimed = false
    frame.takeovers = nil
    frame.Overlay:SetAlpha(1)
    frame.Bar:SetAlpha(1)
    frame.previewing = false
    frame.placeholderAlpha = nil
    auras:ClearPreview(frame)
    auras:Clear(frame)
    frame.auraWatches = nil
    frame.auraArgs = nil
    frame:UnregisterAllEvents()
    frame:SetScript('OnEvent', nil)
    releaseTexts(frame, 1)
    frame.Cooldown:Clear()
    frame:Hide()
    frame:ClearAllPoints()
    frame.state = {}
    frame.source = nil
end
