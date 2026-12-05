---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIOptionsController
local optionsController = EXUI:GetModule('options-controller')

---@class EXUIOptionsEditor
local editor = EXUI:GetModule('editor')

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUIData
local data = EXUI:GetModule('data')

local LSM = LibStub('LibSharedMedia-3.0')

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

---@class EXUIUnitFramesElementsShape
local shape = EXUI:GetModule('uf-element-shape')

---@class EXUINotifications
local notifications = EXUI:GetModule('notifications')

notifications.active = {}
notifications.frames = {}
notifications.leaving = {}
notifications.pool = nil
notifications.anchor = nil
notifications.previewActive = false

local BACKGROUND_TEXTURE = [[Interface/Addons/ExalityUI/Assets/Images/Notification/bg.png]]
local BACKGROUND_PADDING = 6
local BACKGROUND_TAIL = 60
local TEXT_GAP = 6
local SLIDE_DISTANCE = 24
local MOVE_SPEED = 14
local FADE_IN_SPEED = 10
local FADE_OUT_SPEED = 14
local DEFAULT_GLOW_BAND = 14
local DEFAULT_GLOW_SLICE = 16
local GLOW_WIDTH, GLOW_HEIGHT = 512, 96

notifications.Init = function(self)
    optionsController:RegisterModule(self)
    self.pool = CreateFramePool('Frame', UIParent)

    self.Data:UpdateDefaults({
        enable = false,
        anchor = 'TOP',
        relativeAnchor = 'TOP',
        XOff = 0,
        YOff = -300,
        spacing = 2,
        font = 'DMSans',
        fontSize = 16,
        fontFlag = 'OUTLINE',
        iconSize = 30,
        iconZoom = 10,
        iconStyle = styles.NONE,
        iconBorder = true,
        iconBorderColor = { r = 0, g = 0, b = 0, a = 1 },
        iconShadow = true,
        iconShadowColor = { r = 0, g = 0, b = 0, a = 0.8 },
        iconShadowSize = 6,
        background = true,
        backgroundColor = { r = 0, g = 0, b = 0, a = 0.6 },
        backgroundQualityColor = true,
    })

    styles:RegisterTarget('notifications', {
        label = 'Notification Icons',
        order = 80,
        get = function() return self.Data:GetValue('iconStyle') end,
        set = function(styleID)
            self.Data:SetValue('iconStyle', styleID)
            self:UpdateActiveStyles()
        end,
    })
    styles:RegisterCallback(function()
        self:UpdateActiveStyles()
    end)

    if (self.Data:GetValue('enable')) then
        self:Enable()
    else
        self:Disable()
    end
end

notifications.Data = data:GetControlsForKey('notifications')

notifications.GetName = function(self)
    return 'Notifications'
end

notifications.GetCategory = function(self)
    return 'Quality of Life'
end

notifications.GetOrder = function(self)
    return 80
end

notifications.GetProfileExportSpec = function(self)
    return { id = 'notifications', keys = { 'notifications' } }
end

notifications.GetOptions = function(self)
    local function enabled()
        return self.Data:GetValue('enable')
    end
    local function styleToggle(label, key, parentKey)
        return {
            type = 'toggle',
            label = label,
            name = key,
            depends = function()
                return enabled() and (not parentKey or self.Data:GetValue(parentKey))
            end,
            currentValue = function()
                return self.Data:GetValue(key)
            end,
            onChange = function(value)
                self.Data:SetValue(key, value)
                self:UpdateActiveStyles()
                optionsFields:RefreshOptions()
            end,
            width = 25,
        }
    end
    local function styleColor(label, key, parentKey)
        return {
            type = 'color-picker',
            label = label,
            name = key,
            depends = function()
                return enabled() and self.Data:GetValue(parentKey)
            end,
            currentValue = function()
                return self.Data:GetValue(key)
            end,
            onChange = function(value)
                self.Data:SetValue(key, value)
                self:UpdateActiveStyles()
            end,
            width = 25,
        }
    end

    local strataFields = EXUI.utils.frameStrataFields(function(key)
        return self.Data:GetValue(key)
    end, function(key, value)
        self.Data:SetValue(key, value)
        self:ApplyFrameStrata()
    end, {
        depends = function()
            return self.Data:GetValue('enable')
        end,
    })
    local fields = {
        {
            type = 'toggle',
            label = 'Enable',
            name = 'enable',
            onChange = function(value)
                self.Data:SetValue('enable', value)
                if (value) then
                    self:Enable()
                    self:Add({
                        id = 'enabled-notifications',
                        message = 'Notifications are enabled',
                        duration = 5,
                        icon = EXUI.const.textures.logo,
                    })
                else
                    self:Disable()
                end

                optionsFields:RefreshOptions()
            end,
            currentValue = function()
                return self.Data:GetValue('enable')
            end,
            width = 100,
        },
        {
            type = 'description',
            width = 100,
            label =
            'These options only control how Notifications will look, or if they are enabled at all. Actual notifications come from other settings that you can enable.'
        },
        {
            type = 'button',
            label = 'Toggle Preview',
            name = 'preview',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            onClick = function()
                self:Preview()
            end,
            color = EXUI.const.colors.accent,
            width = 20,
        },
        {
            type = 'title',
            label = 'Position',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            width = 100,
        },
        {
            type = 'anchor-point',
            label = 'Anchor Point',
            name = 'anchor',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('anchor')
            end,
            onChange = function(value)
                self.Data:SetValue('anchor', value)
                self:UpdatePosition()
            end,
            width = 23,
        },
        {
            type = 'anchor-point',
            label = 'Relative Anchor Point',
            name = 'relativeAnchor',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('relativeAnchor')
            end,
            onChange = function(value)
                self.Data:SetValue('relativeAnchor', value)
                self:UpdatePosition()
            end,
            width = 23,
        },
        {
            type = 'spacer',
            width = 54,
        },
        {
            type = 'range',
            label = 'X Offset',
            name = 'XOff',
            min = -1000,
            max = 1000,
            step = 1,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('XOff')
            end,
            onChange = function(value)
                self.Data:SetValue('XOff', value)
                self:UpdatePosition()
            end,
            width = 23,
        },
        {
            type = 'range',
            label = 'Y Offset',
            name = 'YOff',
            min = -1000,
            max = 1000,
            step = 1,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('YOff')
            end,
            onChange = function(value)
                self.Data:SetValue('YOff', value)
                self:UpdatePosition()
            end,
            width = 23,
        },
        {
            type = 'spacer',
            width = 54,
        },
        {
            type = 'range',
            label = 'Spacing',
            name = 'spacing',
            min = 0,
            max = 100,
            step = 1,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('spacing')
            end,
            onChange = function(value)
                self.Data:SetValue('spacing', value)
                self:Refresh()
            end,
            width = 23,
        },
        strataFields[1],
        strataFields[2],
        {
            type = 'title',
            label = 'Style',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            width = 100,
        },
        {
            type = 'dropdown',
            label = 'Font',
            name = 'font',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            getOptions = function()
                local fonts = LSM:List('font')
                local options = {}
                for _, font in ipairs(fonts) do
                    options[font] = font
                end
                return options
            end,
            isFontDropdown = true,
            currentValue = function()
                return self.Data:GetValue('font')
            end,
            onChange = function(value)
                self.Data:SetValue('font', value)
                self:UpdateActiveStyles()
            end,
            width = 25,
        },
        {
            type = 'dropdown',
            label = 'Font Flag',
            name = 'fontFlag',
            depends = function()
                return self.Data:GetValue('enable')
            end,
            getOptions = function()
                return EXUI.const.fontFlags
            end,
            currentValue = function()
                return self.Data:GetValue('fontFlag')
            end,
            onChange = function(value)
                self.Data:SetValue('fontFlag', value)
                self:UpdateActiveStyles()
            end,
            width = 25,
        },
        {
            type = 'range',
            label = 'Font Size',
            name = 'fontSize',
            min = 1,
            max = 40,
            step = 1,
            depends = function()
                return self.Data:GetValue('enable')
            end,
            currentValue = function()
                return self.Data:GetValue('fontSize')
            end,
            onChange = function(value)
                self.Data:SetValue('fontSize', value)
                self:UpdateActiveStyles()
            end,
            width = 25,
        },
    }
    EXUI.utils.append(fields, EXUI.utils.fontShadowFields(
        'font',
        function(key)
            return self.Data:GetValue(key)
        end,
        function(key, value)
            self.Data:SetValue(key, value)
            self:UpdateActiveStyles()
        end,
        25,
        function()
            optionsFields:RefreshOptions()
        end,
        { depends = enabled }
    ))
    return EXUI.utils.append(fields, {
        {
            type = 'title',
            label = 'Background',
            depends = enabled,
            width = 100,
        },
        styleToggle('Show Background', 'background'),
        styleColor('Background Color', 'backgroundColor', 'background'),
        styleToggle('Color by Item Quality', 'backgroundQualityColor', 'background'),
        {
            type = 'spacer',
            width = 25,
        },
        {
            type = 'title',
            label = 'Icon',
            depends = enabled,
            width = 100,
        },
        {
            type = 'range',
            label = 'Icon Size',
            name = 'iconSize',
            depends = enabled,
            min = 1,
            max = 100,
            step = 1,
            currentValue = function()
                return self.Data:GetValue('iconSize')
            end,
            onChange = function(value)
                self.Data:SetValue('iconSize', value)
                self:UpdateActiveStyles()
            end,
            width = 25,
        },
        {
            type = 'range',
            label = 'Icon Zoom',
            name = 'iconZoom',
            depends = enabled,
            min = 0,
            max = 50,
            step = 1,
            currentValue = function()
                return self.Data:GetValue('iconZoom')
            end,
            onChange = function(value)
                self.Data:SetValue('iconZoom', value)
                self:UpdateActiveStyles()
            end,
            width = 25,
        },
        {
            type = 'dropdown',
            label = 'Icon Style',
            name = 'iconStyle',
            depends = enabled,
            getOptions = function()
                return styles:GetDropdownOptions()
            end,
            currentValue = function()
                return self.Data:GetValue('iconStyle')
            end,
            onChange = function(value)
                self.Data:SetValue('iconStyle', value)
                self:UpdateActiveStyles()
            end,
            width = 25,
        },
        {
            type = 'spacer',
            width = 25,
        },
        styleToggle('Show Icon Border', 'iconBorder'),
        styleColor('Icon Border Color', 'iconBorderColor', 'iconBorder'),
        styleToggle('Show Icon Shadow', 'iconShadow'),
        styleColor('Icon Shadow Color', 'iconShadowColor', 'iconShadow'),
        {
            type = 'range',
            label = 'Icon Shadow Size',
            name = 'iconShadowSize',
            depends = function()
                return enabled() and self.Data:GetValue('iconShadow')
            end,
            min = 1,
            max = 14,
            step = 1,
            currentValue = function()
                return self.Data:GetValue('iconShadowSize')
            end,
            onChange = function(value)
                self.Data:SetValue('iconShadowSize', value)
                self:UpdateActiveStyles()
            end,
            width = 25,
        },
    })
end

--- Add New notification to show
---@param notification { id: string, message: string, duration: number, icon?: string|number, color?: { r: number, g: number, b: number }, tooltip?: fun(tooltip: GameTooltip) }
notifications.Add = function(self, notification)
    if (not self.Data:GetValue('enable')) then return end

    table.insert(self.active, notification)
    self:Refresh()
end

local function StartTimer(self, notification, seconds)
    if (notification.timer) then
        notification.timer:Cancel()
    end
    notification.expiresAt = GetTime() + seconds
    notification.timer = C_Timer.NewTimer(seconds, function()
        self:Remove(notification.id)
    end)
end

notifications.Remove = function(self, id)
    for i, notification in ipairs(self.active) do
        if (notification.id == id) then
            table.remove(self.active, i)
            notification.removed = true
            if (notification.timer) then
                notification.timer:Cancel()
            end

            for idx, f in ipairs(self.frames) do
                if (f.data.id == id) then
                    if (GameTooltip:IsOwned(f)) then
                        GameTooltip:Hide()
                    end
                    f:SetMouseMotionEnabled(false)
                    table.remove(self.frames, idx)
                    table.insert(self.leaving, f)
                    break
                end
            end
            break
        end
    end
    self:Refresh()
end

notifications.UpdateMessage = function(self, id, message)
    for _, notification in ipairs(self.active) do
        if (notification.id == id) then
            notification.message = message
            if (notification.paused) then
                notification.remaining = notification.duration
            elseif (notification.timer) then
                StartTimer(self, notification, notification.duration)
            end
            for _, f in ipairs(self.frames) do
                if (f.data.id == id) then
                    f.text:SetText(message)
                    self:LayoutRow(f)
                    self:Layout()
                    break
                end
            end
            break
        end
    end
end

notifications.IsActive = function(self, id)
    for _, notification in ipairs(self.active) do
        if (notification.id == id) then
            return true
        end
    end
    return false
end

notifications.GetQualityColor = function(self, quality)
    if (not quality) then return nil end
    local r, g, b = C_Item.GetItemQualityColor(quality)
    return { r = r, g = g, b = b }
end

-- Shadow reuses the style's glow art, so it follows the icon shape
local function GetShadowArt(styleID)
    local glow, band = styles:GetGlow(styleID)
    if (glow) then
        local _, _, margins = styles:GetArt(styleID)
        return glow, band, margins
    end
    local margin = DEFAULT_GLOW_SLICE - DEFAULT_GLOW_BAND
    return EXUI.const.textures.nameplates.glow, DEFAULT_GLOW_BAND, { margin, margin, margin, margin }
end

-- Built from plain textures since nine-slice caps ignore UI scale. The art is cut into a 5x5 grid:
-- band strips are drawn at `size`, the shape's corner strips 1:1 so the cutout matches the icon mask.
local function LayoutShadow(pieces, host, glow, band, margins, size)
    -- Mask slices are physical pixels
    local mL, mT = EXUI:ScalePixels(margins[1], host), EXUI:ScalePixels(margins[2], host)
    local mR, mB = EXUI:ScalePixels(margins[3], host), EXUI:ScalePixels(margins[4], host)
    local xs = {
        { 'LEFT', -size }, { 'LEFT', 0 }, { 'LEFT', mL },
        { 'RIGHT', -mR }, { 'RIGHT', 0 }, { 'RIGHT', size },
    }
    local ys = {
        { 'TOP', size }, { 'TOP', 0 }, { 'TOP', -mT },
        { 'BOTTOM', mB }, { 'BOTTOM', 0 }, { 'BOTTOM', -size },
    }
    local us = { 0, band, band + margins[1], GLOW_WIDTH - band - margins[3], GLOW_WIDTH - band, GLOW_WIDTH }
    local vs = { 0, band, band + margins[2], GLOW_HEIGHT - band - margins[4], GLOW_HEIGHT - band, GLOW_HEIGHT }

    for _, piece in ipairs(pieces) do
        local col, row, tex = piece.col, piece.row, piece.texture
        tex:SetTexture(glow)
        tex:ClearAllPoints()
        tex:SetPoint('TOPLEFT', host, ys[row][1] .. xs[col][1], xs[col][2], ys[row][2])
        tex:SetPoint('BOTTOMRIGHT', host, ys[row + 1][1] .. xs[col + 1][1], xs[col + 1][2], ys[row + 1][2])
        tex:SetTexCoord(us[col] / GLOW_WIDTH, us[col + 1] / GLOW_WIDTH, vs[row] / GLOW_HEIGHT, vs[row + 1] / GLOW_HEIGHT)
    end
end

-- Hovering pauses the hide timer, leaving resumes it with the time that was left
local function RowOnEnter(f)
    local notification = f.data
    if (not notification or notification.removed) then return end

    if (notification.timer) then
        notification.timer:Cancel()
        notification.timer = nil
        notification.remaining = notification.expiresAt - GetTime()
        notification.paused = true
    end

    if (notification.tooltip) then
        GameTooltip:SetOwner(f, 'ANCHOR_RIGHT')
        notification.tooltip(GameTooltip)
        GameTooltip:Show()
    end
end

local function RowOnLeave(f)
    if (GameTooltip:IsOwned(f)) then
        GameTooltip:Hide()
    end

    local notification = f.data
    if (not notification or not notification.paused) then return end
    notification.paused = false
    if (not notification.removed) then
        StartTimer(notifications, notification, math.max(notification.remaining, 1))
    end
end

local function ConfigureRow(f)
    if (f.configured) then return end

    local bg = f:CreateTexture(nil, 'BACKGROUND')
    bg:SetTexture(BACKGROUND_TEXTURE)
    bg:SetAllPoints()
    f.bg = bg

    local holder = CreateFrame('Frame', nil, f)
    f.iconHolder = holder

    local shadow = {}
    for row = 1, 5 do
        for col = 1, 5 do
            if (row ~= 3 or col ~= 3) then
                table.insert(shadow, { row = row, col = col, texture = holder:CreateTexture(nil, 'BACKGROUND') })
            end
        end
    end
    f.shadow = shadow

    local icon = holder:CreateTexture(nil, 'ARTWORK')
    icon:SetAllPoints()
    f.icon = icon

    local mask = holder:CreateMaskTexture()
    mask:SetAllPoints()
    local border = holder:CreateTexture(nil, 'OVERLAY', nil, 1)
    border:SetAllPoints()
    f.shape = { Mask = mask, Border = border, masked = {}, isIcon = true }
    f.ppBorder = EXUI:AddPixelPerfectBorder(holder, 1, { layer = 'OVERLAY', register = false })

    f.text = f:CreateFontString(nil, 'OVERLAY')

    -- Hover only, clicks pass through
    f:SetMouseClickEnabled(false)
    f:SetScript('OnEnter', RowOnEnter)
    f:SetScript('OnLeave', RowOnLeave)

    f.configured = true
end

notifications.LayoutRow = function(self, f)
    local showBg = self.Data:GetValue('background')
    local pad = showBg and BACKGROUND_PADDING or 0
    local hasIcon = f.data.icon ~= nil
    local size = self.Data:GetValue('iconSize')

    f.iconHolder:ClearAllPoints()
    f.iconHolder:SetPoint('LEFT', pad, 0)
    f.iconHolder:SetShown(hasIcon)
    f.text:ClearAllPoints()
    if (hasIcon) then
        f.text:SetPoint('LEFT', f.iconHolder, 'RIGHT', TEXT_GAP, 0)
    else
        f.text:SetPoint('LEFT', pad, 0)
    end

    local iconWidth = hasIcon and (size + TEXT_GAP) or 0
    local tail = showBg and BACKGROUND_TAIL or 0
    f:SetSize(pad + iconWidth + f.text:GetUnboundedStringWidth() + tail,
        math.max(hasIcon and size or 0, f.text:GetStringHeight()) + pad * 2)
end

notifications.ApplyStyle = function(self, f)
    local db = self.Data
    local entry = f.data
    f.text:SetFont(LSM:Fetch('font', db:GetValue('font')), db:GetValue('fontSize'), db:GetValue('fontFlag'))
    EXUI.utils.applyFontShadowFrom(f.text, db:GetDB(), 'font')
    f.text:SetText(entry.message)

    local size = db:GetValue('iconSize')
    f.iconHolder:SetSize(size, size)
    f.icon:SetTexture(entry.icon)
    f.icon:SetTexCoord(EXUI.utils.getTexCoords(size, size, db:GetValue('iconZoom')))

    local styleID = db:GetValue('iconStyle')
    local shaped = shape:SelectStyle(f.shape, styleID)
    shape:SetMasked(f.shape, f.icon, shaped)

    local showBorder = db:GetValue('iconBorder')
    local borderColor = db:GetValue('iconBorderColor')
    f.shape.Border:SetVertexColor(borderColor.r, borderColor.g, borderColor.b, borderColor.a)
    f.shape.Border:SetShown(shaped and showBorder)
    f.ppBorder:SetBorderColor(borderColor.r, borderColor.g, borderColor.b, borderColor.a)
    if (showBorder and not shaped) then
        f.ppBorder:Show()
    else
        f.ppBorder:Hide()
    end

    local glow, band, margins = GetShadowArt(styleID)
    LayoutShadow(f.shadow, f.iconHolder, glow, band, margins, db:GetValue('iconShadowSize'))
    local shadowColor = db:GetValue('iconShadowColor')
    local showShadow = db:GetValue('iconShadow')
    for _, piece in ipairs(f.shadow) do
        piece.texture:SetVertexColor(shadowColor.r, shadowColor.g, shadowColor.b, shadowColor.a)
        piece.texture:SetShown(showShadow)
    end

    local showBg = db:GetValue('background')
    f.bg:SetShown(showBg)
    if (showBg) then
        local bgColor = db:GetValue('backgroundColor')
        local tint = db:GetValue('backgroundQualityColor') and entry.color or bgColor
        f.bg:SetVertexColor(tint.r, tint.g, tint.b, bgColor.a)
    end

    self:LayoutRow(f)
end

notifications.UpdateActiveStyles = function(self)
    for _, f in ipairs(self.frames) do
        self:ApplyStyle(f)
    end

    self:Refresh()
end

local function Approach(current, target, factor, epsilon)
    current = current + (target - current) * factor
    if (math.abs(target - current) < epsilon) then
        return target
    end
    return current
end

-- Returns true while the row still has somewhere to go
local function StepRow(f, anchor, elapsed, targetX, targetY, targetAlpha, fadeSpeed)
    local move = math.min(1, elapsed * MOVE_SPEED)
    f.x = Approach(f.x, targetX, move, 0.1)
    f.y = Approach(f.y, targetY, move, 0.1)
    f.alpha = Approach(f.alpha, targetAlpha, math.min(1, elapsed * fadeSpeed), 0.01)
    f:SetAlpha(f.alpha)
    f:ClearAllPoints()
    f:SetPoint('TOPLEFT', anchor, 'TOPLEFT', f.x, f.y)
    return f.x ~= targetX or f.y ~= targetY or f.alpha ~= targetAlpha
end

notifications.Animate = function(self, elapsed)
    local busy = false
    for _, f in ipairs(self.frames) do
        if (StepRow(f, self.anchor, elapsed, 0, f.targetY, 1, FADE_IN_SPEED)) then
            busy = true
        end
    end
    for i = #self.leaving, 1, -1 do
        local f = self.leaving[i]
        if (StepRow(f, self.anchor, elapsed, SLIDE_DISTANCE, f.y, 0, FADE_OUT_SPEED)) then
            busy = true
        else
            table.remove(self.leaving, i)
            self.pool:Release(f)
        end
    end
    if (not busy) then
        self.anchor:SetScript('OnUpdate', nil)
    end
end

local function AnimateOnUpdate(_, elapsed)
    notifications:Animate(elapsed)
end

notifications.Layout = function(self)
    local spacing = self.Data:GetValue('spacing')
    local y = -spacing
    for _, f in ipairs(self.frames) do
        f.targetY = y
        f.y = f.y or y
        y = y - f:GetHeight() - spacing
    end
    if (#self.frames > 0 or #self.leaving > 0) then
        self.anchor:SetScript('OnUpdate', AnimateOnUpdate)
    end
end

notifications.Refresh = function(self)
    if (not self.Data:GetValue('enable') or not self.anchor) then return end

    for _, notification in ipairs(self.active) do
        if (not notification.isActive) then
            notification.isActive = true
            local f = self.pool:Acquire()
            ConfigureRow(f)
            f.data = notification
            f:SetMouseMotionEnabled(true)
            f:SetParent(self.anchor)
            self:ApplyStyle(f)
            f.x = -SLIDE_DISTANCE
            f.y = nil
            f.alpha = 0
            f:SetAlpha(0)
            f:Show()
            table.insert(self.frames, f)

            if (not notification.timer and notification.duration and notification.duration > 0) then
                StartTimer(self, notification, notification.duration)
            end
        end
    end

    self:Layout()
end

notifications.Preview = function(self)
    if (not self.previewActive) then
        self.previewActive = true
        self:Add({
            id = 'preview',
            message = 'Notifications are enabled',
            duration = 3,
            icon = 236550,
        })

        self:Add({
            id = 'preview2',
            message = 'Preview Message',
            duration = 3,
            icon = 134709,
            color = self:GetQualityColor(Enum.ItemQuality.Epic),
        })
        self:Add({
            id = 'preview3',
            message = 'Preview Message 2',
            icon = 606552,
            color = self:GetQualityColor(Enum.ItemQuality.Rare),
        })
        self:Add({
            id = 'preview4',
            message = 'Preview Message 3',
            icon = 1385244,
        })
        self:Add({
            id = 'preview5',
            message = 'Preview Message 4',
        })
    else
        self:Remove('preview')
        self:Remove('preview2')
        self:Remove('preview3')
        self:Remove('preview4')
        self:Remove('preview5')
        self.previewActive = false
    end
end

notifications.UpdatePosition = function(self)
    if (not self.anchor) then return end
    if editor:IsEditorEnabled() then return end
    self.anchor:ClearAllPoints()
    self.anchor:SetPoint(
        self.Data:GetValue('anchor'),
        UIParent,
        self.Data:GetValue('relativeAnchor'),
        self.Data:GetValue('XOff'),
        self.Data:GetValue('YOff')
    )
end

notifications.ApplyFrameStrata = function(self)
    if not self.anchor then return end
    EXUI.utils.applyFrameStrata(self.anchor, self.Data:GetValue('frameStrata'), self.Data:GetValue('frameLevel'))
end

notifications.Enable = function(self)
    if (self.anchor) then
        self.anchor:Show()
    else
        self.anchor = CreateFrame('Frame', nil, UIParent)
        self.anchor:SetSize(100, 40)
    end

    self:UpdatePosition()
    self:ApplyFrameStrata()

    if (not editor:IsFrameRegistered(self.anchor)) then
        editor:RegisterFrameForEditor(self.anchor, 'Notifications', function(f)
            editor:PersistAnchoredPosition(f, function(point, relativePoint, xOff, yOff)
                self.Data:SetValue('anchor', point)
                self.Data:SetValue('relativeAnchor', relativePoint)
                self.Data:SetValue('XOff', xOff)
                self.Data:SetValue('YOff', yOff)
            end, function()
                self:UpdatePosition()
            end)
        end)
    end

    self:Refresh()
end

notifications.Disable = function(self)
    for _, notification in ipairs(self.active) do
        if (notification.timer) then
            notification.timer:Cancel()
        end
        notification.removed = true
    end
    for _, f in ipairs(self.frames) do
        if (GameTooltip:IsOwned(f)) then
            GameTooltip:Hide()
        end
    end
    self.active = {}
    self.frames = {}
    self.leaving = {}
    self.previewActive = false
    self.pool:ReleaseAll()
    if (self.anchor) then
        self.anchor:SetScript('OnUpdate', nil)
        self.anchor:Hide()
        editor:UnregisterFrameForEditor(self.anchor)
    end
end
