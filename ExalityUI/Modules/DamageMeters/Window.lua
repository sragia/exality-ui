---@class ExalityUI
local EXUI = select(2, ...)

local L = EXUI.L

---@class EXUIDamageMetersViews
local views = EXUI:GetModule('damage-meters-views')

---@class EXUIDamageMetersData
local meterData = EXUI:GetModule('damage-meters-data')

---@class EXUIDamageMetersBars
local bars = EXUI:GetModule('damage-meters-bars')

---@class EXUIDamageMetersSpellTooltip
local spellTooltip = EXUI:GetModule('damage-meters-spell-tooltip')

---@class EXUIDamageMetersModule
local meters = EXUI:GetModule('damage-meters')

---@class EXUIDamageMetersDefaults
local defaults = EXUI:GetModule('damage-meters-defaults')

---@class EXUIDamageMetersWindow
local windowMod = EXUI:GetModule('damage-meters-window')

local EXFrames = EXUI.EXFrames

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

---@class EXUIUnitFramesElementsShape
local ufShape = EXUI:GetModule('uf-element-shape')
local HEADER_HEIGHT = 22
local SESSION_ICON_SIZE = 14
local FAVORITE_COLUMNS = 2
local FAVORITE_SLOT_HEIGHT = 28
local FAVORITE_PAD = 6
local FAVORITE_GAP = 4
local FAVORITE_PLUS_SIZE = 14

local function colorRGBA(color, fallback)
    color = color or fallback
    if not color then
        return 0, 0, 0, 1
    end
    return color.r or 0, color.g or 0, color.b or 0, color.a or 1
end

local function colorKey(color)
    local r, g, b, a = colorRGBA(color)
    return string.format('%.3f,%.3f,%.3f,%.3f', r, g, b, a)
end

local function layoutKey(frame, db)
    return table.concat({
        db.width or 240,
        db.height or 180,
        colorKey(db.backdropColor or defaults.WINDOW.backdropColor),
        colorKey(db.borderColor or defaults.WINDOW.borderColor),
        db.anchorPoint or 'TOPLEFT',
        db.relativePoint or 'TOPLEFT',
        db.XOff or 200,
        db.YOff or -240,
        db.headerHeight or HEADER_HEIGHT,
        db.showTimer ~= false and 1 or 0,
        db.showTitle ~= false and 1 or 0,
        db.font or '',
        db.fontSize or '',
        db.fontFlag or '',
        db.fontShadow and 1 or 0,
        db.fontShadowX or '',
        db.fontShadowY or '',
        db.fontShadowColor and colorKey(db.fontShadowColor) or '',
        db.clickThrough and 1 or 0,
        string.format('%.4f', frame:GetEffectiveScale()),
        tostring(db.windowStyle),
        styles:GetVersion(),
    }, '|')
end

local function ensureWindowShape(frame)
    if frame.meterShape then
        return frame.meterShape
    end
    local mask = frame:CreateMaskTexture()
    mask:SetAllPoints(frame)
    local background = frame:CreateTexture(nil, 'BACKGROUND', nil, -8)
    background:SetAllPoints(frame)
    background:AddMaskTexture(mask)
    background:Hide()
    local overlay = CreateFrame('Frame', nil, frame)
    overlay:SetAllPoints(frame)
    local border = overlay:CreateTexture(nil, 'OVERLAY')
    border:SetAllPoints(frame)
    border:Hide()
    frame.meterShape = { Mask = mask, Background = background, Border = border, Overlay = overlay, masked = {} }
    return frame.meterShape
end

-- Returns true when the window style replaces the backdrop and pixel border.
local function applyWindowShape(frame, styleID, backdrop, border)
    if not frame.meterShape and not styles:IsStyle(styleID) then
        return false
    end
    local state = ensureWindowShape(frame)
    local enabled = ufShape:SelectStyle(state, styleID)
    ufShape:SetMasked(state, frame.header.bg, enabled)
    if frame.favoriteOverlay then
        ufShape:SetMasked(state, frame.favoriteOverlay.bg, enabled)
    end
    state.Background:SetShown(enabled)
    state.Border:SetShown(enabled)
    if not enabled then
        return false
    end
    state.Overlay:SetFrameLevel(frame.body:GetFrameLevel() + 30)
    state.Background:SetColorTexture(colorRGBA(backdrop))
    state.Border:SetVertexColor(colorRGBA(border))
    return true
end

local function applyButtonTexture(button, color)
    button.bg = button.bg or button:CreateTexture(nil, 'BACKGROUND')
    button.bg:SetAllPoints()
    button.bg:SetColorTexture(color[1], color[2], color[3], color[4] or 1)
end

function windowMod:Create(frame)
    if frame.meterReady then
        return frame
    end

    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag('LeftButton')

    EXUI:ApplySolidBorder(frame, 1, EXUI.const.theme.border, { 0.05, 0.04, 0.03, 0.75 })
    EXUI:RegisterSnapFrame(frame)

    local header = CreateFrame('Button', nil, frame)
    header:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    header:RegisterForDrag('LeftButton')
    applyButtonTexture(header, EXUI.const.theme.backgroundDeep)
    frame.header = header

    local timer = header:CreateFontString(nil, 'OVERLAY')
    timer:SetJustifyH('RIGHT')
    frame.timer = timer

    local sessionButton = CreateFrame('Button', nil, header)
    sessionButton:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    sessionButton.icon = sessionButton:CreateTexture(nil, 'ARTWORK')
    sessionButton.icon:SetAllPoints()
    sessionButton.icon:SetTexture(EXUI.const.textures.frame.icons.alignRight)
    frame.sessionButton = sessionButton

    local viewButton = CreateFrame('Button', nil, header)
    viewButton:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    viewButton.label = viewButton:CreateFontString(nil, 'OVERLAY')
    viewButton.label:SetAllPoints()
    viewButton.label:SetJustifyH('LEFT')
    viewButton.label:SetWordWrap(false)
    frame.viewButton = viewButton

    local body = CreateFrame('Button', nil, frame)
    body:RegisterForClicks('RightButtonUp')
    frame.body = body

    local scroll = EXFrames:GetFrame('smooth-scroll-frame'):Create()
    scroll.hideScrollbar = true
    if scroll.scrollBar then
        scroll.scrollBar:Hide()
    end
    scroll:SetParent(body)
    scroll:ClearAllPoints()
    scroll:SetPoint('TOPLEFT', 0, 0)
    scroll:SetPoint('BOTTOMRIGHT', 0, 0)
    frame.scroll = scroll
    frame.scrollChild = scroll.child

    frame.emptyText = body:CreateFontString(nil, 'OVERLAY')
    frame.emptyText:SetPoint('CENTER')
    frame.emptyText:SetJustifyH('CENTER')
    frame.emptyText:SetWidth(200)

    frame.rows = {}
    frame.meterReady = true

    self:EnsurePinnedSelf(frame)
    self:BindScripts(frame)
    return frame
end

function windowMod:BindScripts(frame)
    local function savePosition()
        local point, _, relativePoint, xOfs, yOfs = frame:GetPoint(1)
        if frame.ID then
            meters:UpdateValue(frame.ID, 'anchorPoint', point)
            meters:UpdateValue(frame.ID, 'relativePoint', relativePoint)
            meters:UpdateValue(frame.ID, 'XOff', xOfs)
            meters:UpdateValue(frame.ID, 'YOff', yOfs)
        end
    end

    local function canDrag()
        local db = frame.db
        return db and not db.locked and not db.clickThrough
    end

    local function wasDragged()
        return frame.dragStopAt and (GetTime() - frame.dragStopAt) < 0.2
    end

    local function openFavoritesOnRightClick()
        return function(_, button)
            if button == 'RightButton' and not wasDragged() and (not frame.db or not frame.db.clickThrough) then
                self:ToggleFavoriteOverlay(frame)
            end
        end
    end

    local function bindRightClick(widget)
        if not widget then
            return
        end
        widget:EnableMouse(true)
        if widget.RegisterForClicks then
            widget:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
        end
        widget:SetScript('OnMouseUp', openFavoritesOnRightClick())
    end

    local function bindDrag(widget)
        if not widget then
            return
        end
        widget:RegisterForDrag('LeftButton')
        widget:SetScript('OnDragStart', function()
            if canDrag() then
                frame:SetMovable(true)
                frame.isDragging = true
                frame:StartMoving()
            end
        end)
        widget:SetScript('OnDragStop', function()
            if not frame.isDragging then
                return
            end
            frame:StopMovingOrSizing()
            frame.isDragging = false
            frame.dragStopAt = GetTime()
            savePosition()
        end)
    end

    bindDrag(frame)
    bindDrag(frame.header)
    bindDrag(frame.viewButton)
    bindDrag(frame.sessionButton)
    bindDrag(frame.body)
    bindDrag(frame.pinnedSelf)

    frame.header:SetScript('OnClick', function(_, button)
        if button == 'RightButton' and not wasDragged() then
            self:OpenViewMenu(frame, frame.header)
        end
    end)

    frame.viewButton:SetScript('OnClick', function(_, button)
        if wasDragged() then
            return
        end
        self:OpenViewMenu(frame, frame.viewButton)
    end)

    frame.sessionButton:SetScript('OnClick', function(_, button)
        if wasDragged() then
            return
        end
        GameTooltip:Hide()
        if button == 'RightButton' then
            self:OpenViewMenu(frame, frame.header)
            return
        end
        self:OpenSessionMenu(frame, frame.sessionButton)
    end)

    bindRightClick(frame)
    bindRightClick(frame.scroll)
    bindRightClick(frame.scroll and frame.scroll.content)
    bindRightClick(frame.scrollChild)

    frame.sessionButton:SetScript('OnEnter', function(btn)
        if not frame.db or frame.db.clickThrough then
            return
        end
        local text = EXUI.const.theme.text
        btn.icon:SetVertexColor(text[1], text[2], text[3], 1)
        GameTooltip:SetOwner(btn, 'ANCHOR_TOP')
        GameTooltip:SetText(views:GetSessionName(frame.db.sessionType, frame.db.sessionID))
        GameTooltip:Show()
    end)
    frame.sessionButton:SetScript('OnLeave', function(btn)
        local text = EXUI.const.theme.text
        btn.icon:SetVertexColor(text[1], text[2], text[3], 0.85)
        GameTooltip:Hide()
    end)

    local function forwardScroll(_, delta)
        if frame.scroll and frame.scroll.HandleMouseWheel then
            frame.scroll:HandleMouseWheel(delta)
        end
    end

    frame.body:EnableMouseWheel(true)
    frame.body:SetScript('OnMouseWheel', forwardScroll)
    frame.body:SetScript('OnClick', openFavoritesOnRightClick())

    frame:SetScript('OnHide', function()
        if spellTooltip.owner and (spellTooltip.owner:GetParent() == frame.scrollChild or spellTooltip.owner == frame.pinnedSelf) then
            spellTooltip:Hide()
        end
        self:HidePinnedSelf(frame)
        self:HideFavoriteOverlay(frame)
    end)

    if frame.scroll then
        frame.scroll.onScroll = function()
            self:UpdatePinnedSelf(frame)
        end
    end
end

function windowMod:BindRow(frame, row)
    row:SetScript('OnEnter', function(btn)
        if frame.db and not frame.db.clickThrough then
            spellTooltip:ShowForSource(btn, frame.db, frame, btn.source)
        end
    end)
    row:SetScript('OnLeave', function()
        spellTooltip:Hide()
    end)
    row:SetScript('OnClick', function(btn, button)
        if button == 'RightButton' then
            if frame.dragStopAt and (GetTime() - frame.dragStopAt) < 0.2 then
                return
            end
            if not frame.db or not frame.db.clickThrough then
                self:ToggleFavoriteOverlay(frame)
            end
            return
        end
        local source = btn.source
        if source and source.deathRecapID and source.deathRecapID ~= 0 and OpenDeathRecapUI then
            OpenDeathRecapUI(source.deathRecapID)
        end
    end)
    row:EnableMouseWheel(true)
    row:SetScript('OnMouseWheel', function(_, delta)
        if frame.scroll and frame.scroll.HandleMouseWheel then
            frame.scroll:HandleMouseWheel(delta)
        end
    end)
end

function windowMod:EnsurePinnedSelf(frame)
    if frame.pinnedSelf then
        return frame.pinnedSelf
    end

    local row = bars:CreateRow(frame.body)
    row:SetFrameLevel(frame.body:GetFrameLevel() + 8)
    row:Hide()
    frame.pinnedSelf = row
    self:BindRow(frame, row)
    return row
end

function windowMod:ApplyListBottomInset(frame, inset)
    frame.listBottomInset = inset or 0
    local scroll = frame.scroll
    if not scroll or not frame.body then
        return
    end
    scroll:ClearAllPoints()
    EXUI:SetPoint(scroll, 'TOPLEFT', frame.body, 'TOPLEFT', 0, 0)
    EXUI:SetPoint(scroll, 'BOTTOMRIGHT', frame.body, 'BOTTOMRIGHT', 0, frame.listBottomInset)
end

function windowMod:HidePinnedSelf(frame)
    if frame.listBottomInset and frame.listBottomInset ~= 0 then
        self:ApplyListBottomInset(frame, 0)
    end
    if frame.pinnedSelf then
        frame.pinnedSelf:Hide()
        frame.pinnedSelf.source = nil
    end
end

function windowMod:GetVisibleRankRange(frame, db, count)
    if count <= 0 then
        return 1, 0
    end

    local barHeight = db.barHeight or 18
    local spacing = db.barSpacing or 1
    local stride = barHeight + spacing
    if stride <= 0 then
        return 1, count
    end

    local offset = 0
    if frame.scroll and frame.scroll.GetVerticalScroll then
        offset = frame.scroll:GetVerticalScroll() or 0
    end
    -- Body height, not the scroll frame. The scroll shrinks while the self row is slotted in.
    local viewport = 0
    if frame.body then
        viewport = frame.body:GetHeight() or 0
    end
    if viewport <= 0 and frame.scroll and frame.scroll.content then
        viewport = frame.scroll.content:GetHeight() or 0
    end

    local first = math.floor(offset / stride) + 1
    local last = math.ceil((offset + viewport) / stride)
    first = math.max(1, math.min(count, first))
    last = math.max(first, math.min(count, last))
    return first, last
end

function windowMod:UpdatePinnedSelf(frame)
    local db = frame.db
    local row = frame.pinnedSelf
    if not row then
        return
    end
    if not db or db.alwaysShowSelf == false or not frame:IsShown() then
        self:HidePinnedSelf(frame)
        return
    end

    local index = frame.localPlayerIndex
    local source = frame.localPlayerSource
    local count = frame.sourceCount or 0
    if not index or not source or count <= 0 then
        self:HidePinnedSelf(frame)
        return
    end

    local _, lastVisible = self:GetVisibleRankRange(frame, db, count)
    if index <= lastVisible then
        self:HidePinnedSelf(frame)
        return
    end

    source.maxAmount = frame.sessionMaxAmount
    source.sessionTotalAmount = frame.sessionTotalAmount
    bars:UpdateRow(row, source, db, db.damageMeterType, index)

    local barHeight = db.barHeight or 18
    local spacing = db.barSpacing or 1
    self:ApplyListBottomInset(frame, barHeight + spacing)
    row:ClearAllPoints()
    EXUI:SetPoint(row, 'BOTTOMLEFT', frame.body, 'BOTTOMLEFT', 0, 0)
    EXUI:SetPoint(row, 'BOTTOMRIGHT', frame.body, 'BOTTOMRIGHT', 0, 0)
    EXUI:SetHeight(row, barHeight)
    row:Show()
end

function windowMod:EnsureRows(frame, count)
    while #frame.rows < count do
        local row = bars:CreateRow(frame.scrollChild)
        local index = #frame.rows + 1
        row:SetFrameLevel(frame.scrollChild:GetFrameLevel() + 2)
        frame.rows[index] = row
        self:BindRow(frame, row)
        if frame.db and frame.db.clickThrough then
            row:EnableMouse(false)
            row:EnableMouseWheel(false)
        end
    end
end

function windowMod:ApplyFonts(frame, db)
    local fontPath, fontSize, fontFlag = bars:GetFont(db)
    frame.viewButton.label:SetFont(fontPath, fontSize, fontFlag)
    frame.timer:SetFont(fontPath, fontSize, fontFlag)
    frame.emptyText:SetFont(fontPath, fontSize, fontFlag)
    bars:ApplyFontShadow(frame.viewButton.label, db)
    bars:ApplyFontShadow(frame.timer, db)
    bars:ApplyFontShadow(frame.emptyText, db)

    local text = EXUI.const.theme.text
    frame.viewButton.label:SetTextColor(text[1], text[2], text[3], 1)
    frame.sessionButton.icon:SetVertexColor(text[1], text[2], text[3], 0.85)
    frame.timer:SetTextColor(text[1], text[2], text[3], 0.8)
    frame.emptyText:SetTextColor(unpack(EXUI.const.theme.textMuted))
end

function windowMod:ShouldShow(frame, db)
    if not meters.enabled or not db or not db.enable then
        return false
    end
    if meters.editorShowing then
        return true
    end
    if meters.optionsItemID == frame.ID or meters:IsShowingTestBars(frame.ID) then
        return true
    end

    local visibility = db.visibility or 'always'
    if visibility == 'hidden' then
        return false
    end
    if visibility == 'combat' then
        return UnitAffectingCombat('player')
    end
    if visibility == 'group' then
        return IsInGroup()
    end
    return true
end

function windowMod:ApplyClickThrough(frame, db)
    local enabled = not db.clickThrough
    frame:EnableMouse(enabled)
    frame.header:EnableMouse(enabled)
    frame.body:EnableMouse(enabled)
    frame.viewButton:EnableMouse(enabled)
    frame.sessionButton:EnableMouse(enabled)
    for _, row in ipairs(frame.rows) do
        row:EnableMouse(enabled)
        row:EnableMouseWheel(enabled)
    end
    if frame.pinnedSelf then
        frame.pinnedSelf:EnableMouse(enabled)
        frame.pinnedSelf:EnableMouseWheel(enabled)
    end
    frame.body:EnableMouseWheel(enabled)
    if frame.scroll then
        frame.scroll:EnableMouse(enabled)
        frame.scroll:EnableMouseWheel(enabled)
        if frame.scroll.content then
            frame.scroll.content:EnableMouse(enabled)
        end
        if frame.scroll.scrollBar then
            frame.scroll.scrollBar:EnableMouse(enabled)
        end
    end
    if frame.scrollChild then
        frame.scrollChild:EnableMouse(enabled)
    end
    if not enabled then
        self:HideFavoriteOverlay(frame)
        spellTooltip:Hide()
        GameTooltip:Hide()
    end
end

function windowMod:LayoutChrome(frame, db)
    local inset = EXUI:GetBorderInset(frame, 1)
    local headerHeight = db.headerHeight or HEADER_HEIGHT
    local gap = EXUI:ScalePixel(1, frame)

    EXUI:SetHeight(frame.header, headerHeight)
    frame.header:ClearAllPoints()
    EXUI:SetPoint(frame.header, 'TOPLEFT', frame, 'TOPLEFT', inset, -inset)
    EXUI:SetPoint(frame.header, 'TOPRIGHT', frame, 'TOPRIGHT', -inset, -inset)

    frame.body:ClearAllPoints()
    EXUI:SetPoint(frame.body, 'TOPLEFT', frame.header, 'BOTTOMLEFT', 0, -gap)
    EXUI:SetPoint(frame.body, 'BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -inset, inset)

    EXUI:SetSize(frame.sessionButton, SESSION_ICON_SIZE, SESSION_ICON_SIZE)
    frame.sessionButton:ClearAllPoints()
    EXUI:SetPoint(frame.sessionButton, 'RIGHT', frame.header, 'RIGHT', -4, 0)

    local showTimer = db.showTimer ~= false
    frame.timer:SetShown(showTimer)
    frame.timer:ClearAllPoints()
    if showTimer then
        EXUI:SetPoint(frame.timer, 'RIGHT', frame.sessionButton, 'LEFT', -4, 0)
    end

    local showTitle = db.showTitle ~= false
    frame.viewButton:SetShown(showTitle)
    if showTitle then
        local titleRight = showTimer and frame.timer or frame.sessionButton
        EXUI:SetHeight(frame.viewButton, 18)
        frame.viewButton:ClearAllPoints()
        EXUI:SetPoint(frame.viewButton, 'LEFT', frame.header, 'LEFT', 4, 0)
        EXUI:SetPoint(frame.viewButton, 'RIGHT', titleRight, 'LEFT', -6, 0)
    end

    if frame.scroll then
        self:ApplyListBottomInset(frame, frame.listBottomInset or 0)
    end
end

function windowMod:Layout(frame, db)
    EXUI.utils.applyFrameStrata(frame, db.frameStrata, db.frameLevel)
    local key = layoutKey(frame, db)
    if frame._layoutKey == key then
        return
    end
    frame._layoutKey = key

    local width = db.width or 240
    local height = db.height or 180

    EXUI:SetSize(frame, width, height)

    local backdrop = db.backdropColor or defaults.WINDOW.backdropColor
    local border = db.borderColor or defaults.WINDOW.borderColor
    local shaped = applyWindowShape(frame, db.windowStyle, backdrop, border)
    local br, bg, bb, ba = colorRGBA(backdrop)
    frame:SetBackdropColor(br, bg, bb, shaped and 0 or ba)
    if frame.header.bg then
        frame.header.bg:SetColorTexture(br, bg, bb, ba)
    end

    local cr, cg, cb, ca = colorRGBA(border)
    if frame.PPBorder then
        frame.PPBorder:SetBorderColor(cr, cg, cb, ca)
        if shaped or ca <= 0 then
            frame.PPBorder:Hide()
        else
            frame.PPBorder:Show()
        end
    end

    if not frame.isDragging then
        local posKey = table.concat({
            db.anchorPoint or 'TOPLEFT',
            db.relativePoint or 'TOPLEFT',
            tostring(db.XOff or 200),
            tostring(db.YOff or -240),
        }, ':')
        if frame._posKey ~= posKey then
            EXUI:SetPoint(frame, db.anchorPoint or 'TOPLEFT', UIParent, db.relativePoint or 'TOPLEFT', db.XOff or 200, db.YOff or -240)
            frame._posKey = posKey
        end
        EXUI:SnapFrameToPixels(frame)
    end

    self:LayoutChrome(frame, db)
    if frame.PPBorder then
        frame.PPBorder:SetBorderThickness(1)
    end

    self:ApplyFonts(frame, db)
    self:ApplyClickThrough(frame, db)
end

function windowMod:LayoutRows(frame, db, count)
    local barHeight = db.barHeight or 18
    local spacing = db.barSpacing or 1
    local key = string.format('%s:%s:%s', tostring(count), tostring(barHeight), tostring(spacing))
    if frame._rowLayoutKey == key then
        return
    end
    frame._rowLayoutKey = key

    local previous
    for i = 1, count do
        local row = frame.rows[i]
        row:ClearAllPoints()
        EXUI:SetPoint(row, 'LEFT', frame.scrollChild, 'LEFT', 0, 0)
        EXUI:SetPoint(row, 'RIGHT', frame.scrollChild, 'RIGHT', 0, 0)
        if previous then
            EXUI:SetPoint(row, 'TOP', previous, 'BOTTOM', 0, -spacing)
        else
            EXUI:SetPoint(row, 'TOP', frame.scrollChild, 'TOP', 0, 0)
        end
        EXUI:SetHeight(row, barHeight)
        previous = row
    end

    local contentHeight = 1
    if count > 0 then
        contentHeight = count * barHeight + math.max(0, count - 1) * spacing
    end
    frame.scroll:UpdateScrollChild(nil, contentHeight)
end

function windowMod:GetHeldSession(frame, db)
    local function usable(session, sessionID)
        if not sessionID or sessionID <= 0 then
            return false
        end
        if not session or meterData:IsSessionEmpty(session) then
            return false
        end
        return not meterData:IsOverallLike(session, db.damageMeterType)
    end

    local committedID = meters.committedSessionID
    if committedID then
        local historic = meterData:GetSession(nil, committedID, db.damageMeterType)
        if usable(historic, committedID) then
            return historic, committedID
        end
    end

    local lookupID = frame.lookupSessionID
    if lookupID then
        local held = meterData:GetSession(nil, lookupID, db.damageMeterType)
        if usable(held, lookupID) then
            return held, lookupID
        end
    end

    return nil
end

function windowMod:GetCombatSession(frame, db)
    frame.heldDuration = nil
    if meters:IsShowingTestBars(frame.ID) then
        frame.lookupSessionType = db.sessionType
        frame.lookupSessionID = db.sessionID
        return meterData:GetDummySession(), true
    end

    if db.sessionType == views.Session.Current then
        if meters:IsKeyOverallMode() and not meters:TryLeaveKeyOverall() then
            frame.lookupSessionType = views.Session.Overall
            frame.lookupSessionID = nil
            return meterData:GetSession(views.Session.Overall, nil, db.damageMeterType), false
        end

        if meters:IsEncounterMode() then
            local current = meterData:GetSession(views.Session.Current, nil, db.damageMeterType)
            if current and not meterData:IsSessionEmpty(current) then
                if db.damageMeterType == views.Type.DamageDone then
                    meters.liveCurrentHasSources = true
                end
                frame.lookupSessionType = views.Session.Current
                frame.lookupSessionID = nil
                return current, false
            end
            local held, heldID = self:GetHeldSession(frame, db)
            if held then
                frame.heldDuration = held.durationSeconds
                frame.lookupSessionType = nil
                frame.lookupSessionID = heldID
                return held, false
            end
            frame.lookupSessionType = views.Session.Current
            frame.lookupSessionID = nil
            return current, false
        end

        if meters:ShouldAdoptLiveCurrent(db.damageMeterType) then
            frame.lookupSessionType = db.sessionType
            frame.lookupSessionID = nil
            return meterData:GetSession(db.sessionType, nil, db.damageMeterType), false
        end

        local held, heldID = self:GetHeldSession(frame, db)
        if held then
            frame.heldDuration = held.durationSeconds
            frame.lookupSessionType = nil
            frame.lookupSessionID = heldID
            return held, false
        end

        frame.lookupSessionType = db.sessionType
        frame.lookupSessionID = nil
        return nil, false
    end

    frame.lookupSessionType = db.sessionType
    frame.lookupSessionID = db.sessionID
    return meterData:GetSession(db.sessionType, db.sessionID, db.damageMeterType), false
end

function windowMod:UpdateHeader(frame, db, session, isDummy)
    local title = views:GetTypeName(db.damageMeterType)
    if db.titleUseWindowName and db.name and db.name ~= '' then
        title = db.name
    end
    if frame._titleText ~= title then
        frame._titleText = title
        frame.viewButton.label:SetText(title)
    end

    local duration = nil
    if not isDummy then
        local durationType = frame.lookupSessionType or db.sessionType
        local useLiveDuration = durationType ~= nil and not frame.lookupSessionID
        if useLiveDuration then
            duration = meterData:GetSessionDuration(durationType)
        end
        if duration == nil and session then
            duration = session.durationSeconds
        end
        if duration == nil and frame.lookupSessionID then
            duration = frame.heldDuration
        end
    elseif session then
        duration = session.durationSeconds
    end

    local clock = meterData:FormatDuration(duration) or ''
    if frame._clockText ~= clock then
        frame._clockText = clock
        frame.timer:SetText(clock)
    end
end

function windowMod:Refresh(frame)
    local db = frame.db
    if not db then
        self:HidePinnedSelf(frame)
        frame:Hide()
        return
    end

    self:Layout(frame, db)

    if not self:ShouldShow(frame, db) then
        self:HidePinnedSelf(frame)
        frame:Hide()
        return
    end

    frame:Show()

    local available, failureReason = meterData:IsAvailable()
    if not available and meters.optionsItemID ~= frame.ID then
        for _, row in ipairs(frame.rows) do
            row:Hide()
        end
        self:LayoutRows(frame, db, 0)
        frame.emptyText:SetText(failureReason or 'Damage meter unavailable')
        frame.emptyText:Show()
        self:UpdateHeader(frame, db, nil, false)
        frame.localPlayerIndex = nil
        frame.localPlayerSource = nil
        frame.sourceCount = 0
        self:HidePinnedSelf(frame)
        return
    end

    local session, isDummy = self:GetCombatSession(frame, db)
    self:UpdateHeader(frame, db, session, isDummy)

    local sources = session and session.combatSources or {}
    if views:IsDeaths(db.damageMeterType) and #sources > 1 then
        local reversed = {}
        for i = #sources, 1, -1 do
            reversed[#reversed + 1] = sources[i]
        end
        sources = reversed
        if isDummy then
            local playerIndex
            for i, source in ipairs(sources) do
                if source.isLocalPlayer then
                    playerIndex = i
                    break
                end
            end
            if playerIndex then
                local player = table.remove(sources, playerIndex)
                table.insert(sources, math.max(1, #sources - 2), player)
            end
        end
    end
    local maxAmount = session and session.maxAmount or 0
    local totalAmount = session and session.totalAmount or 0
    local meterType = db.damageMeterType
    local shown = #sources
    frame.sourceCount = shown
    frame.sessionMaxAmount = maxAmount
    frame.sessionTotalAmount = totalAmount
    frame.localPlayerIndex = nil
    frame.localPlayerSource = nil

    self:EnsureRows(frame, shown)
    local styleKey = bars:BuildStyleKey(db)
    for i, source in ipairs(sources) do
        source.maxAmount = maxAmount
        source.sessionTotalAmount = totalAmount
        if source.isLocalPlayer and not frame.localPlayerIndex then
            frame.localPlayerIndex = i
            frame.localPlayerSource = source
        end
        bars:UpdateRow(frame.rows[i], source, db, meterType, i, styleKey)
    end

    for i = shown + 1, #frame.rows do
        frame.rows[i]:Hide()
        frame.rows[i].source = nil
    end

    self:LayoutRows(frame, db, shown)
    self:UpdatePinnedSelf(frame)

    if shown == 0 then
        if views:IsDeaths(meterType) then
            frame.emptyText:SetText(L['No deaths'])
        elseif meterType == views.Type.AvoidableDamageTaken then
            frame.emptyText:SetText(_G.DAMAGE_METER_AVOIDABLE_DAMAGE_NOT_ACTIVE or 'Avoidable damage is not active')
        else
            frame.emptyText:SetText(L['No data'])
        end
        frame.emptyText:Show()
    else
        frame.emptyText:Hide()
    end

    if frame.favoriteOverlay and frame.favoriteOverlay:IsShown() then
        self:RefreshFavoriteOverlay(frame)
    end
end

function windowMod:PaintFavoriteSlot(slot)
    local theme = EXUI.const.theme
    local bg = theme.backgroundLight
    if slot.hovered then
        slot.bg:SetColorTexture(56 / 255, 46 / 255, 40 / 255, 1)
    else
        slot.bg:SetColorTexture(bg[1], bg[2], bg[3], bg[4] or 1)
    end

    local text = slot.selected and theme.accent or theme.text
    slot.label:SetTextColor(text[1], text[2], text[3], text[4] or 1)

    local plus = slot.hovered and theme.text or theme.textMuted
    slot.plus:SetVertexColor(plus[1], plus[2], plus[3], 1)
end

function windowMod:EnsureFavoriteOverlay(frame)
    if frame.favoriteOverlay then
        return frame.favoriteOverlay
    end

    local overlay = CreateFrame('Frame', nil, frame.body)
    overlay:SetAllPoints()
    overlay:EnableMouse(true)
    overlay:EnableMouseWheel(true)
    overlay:Hide()

    overlay.bg = overlay:CreateTexture(nil, 'BACKGROUND')
    overlay.bg:SetAllPoints()
    local deep = EXUI.const.theme.backgroundDeep
    overlay.bg:SetColorTexture(deep[1], deep[2], deep[3], 0.94)

    overlay:SetScript('OnMouseUp', function(_, button)
        if button == 'RightButton' then
            self:HideFavoriteOverlay(frame)
        end
    end)
    overlay:SetScript('OnMouseWheel', function(_, delta)
        if overlay.scroll and overlay.scroll.HandleMouseWheel then
            overlay.scroll:HandleMouseWheel(delta)
        end
    end)
    overlay:SetScript('OnKeyDown', function(selfOverlay, key)
        if key ~= 'ESCAPE' then
            if not InCombatLockdown() then
                selfOverlay:SetPropagateKeyboardInput(true)
            end
            return
        end
        if not InCombatLockdown() then
            selfOverlay:SetPropagateKeyboardInput(false)
        end
        self:HideFavoriteOverlay(frame)
    end)
    overlay:SetScript('OnShow', function(selfOverlay)
        selfOverlay:EnableKeyboard(true)
        selfOverlay:SetFrameLevel(frame.body:GetFrameLevel() + 20)
    end)
    overlay:SetScript('OnHide', function(selfOverlay)
        selfOverlay:EnableKeyboard(false)
    end)

    local scroll = EXFrames:GetFrame('smooth-scroll-frame'):Create()
    scroll.hideScrollbar = true
    if scroll.scrollBar then
        scroll.scrollBar:Hide()
    end
    scroll:SetParent(overlay)
    scroll:SetAllPoints()
    overlay.scroll = scroll

    local function forwardWheel(_, delta)
        if scroll.HandleMouseWheel then
            scroll:HandleMouseWheel(delta)
        end
    end

    overlay.slots = {}
    local child = scroll.child
    for i = 1, defaults.FAVORITE_SLOT_COUNT do
        local slot = CreateFrame('Button', nil, child)
        slot:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
        slot:EnableMouseWheel(true)
        slot.slotIndex = i
        slot.bg = slot:CreateTexture(nil, 'BACKGROUND')
        slot.bg:SetAllPoints()
        slot.content = CreateFrame('Frame', nil, slot)
        slot.content:SetPoint('CENTER')
        slot.typeIcon = slot.content:CreateTexture(nil, 'ARTWORK')
        slot.typeIcon:SetPoint('LEFT', slot.content, 'LEFT', 0, 0)
        slot.typeIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        slot.label = slot.content:CreateFontString(nil, 'OVERLAY')
        slot.label:SetPoint('LEFT', slot.typeIcon, 'RIGHT', 4, 0)
        slot.label:SetJustifyH('LEFT')
        slot.label:SetWordWrap(false)
        slot.plus = slot:CreateTexture(nil, 'ARTWORK')
        slot.plus:SetTexture(EXUI.const.textures.frame.icons.plus)
        slot.plus:SetPoint('CENTER')
        slot:SetScript('OnMouseWheel', forwardWheel)
        slot:SetScript('OnEnter', function(btn)
            btn.hovered = true
            self:PaintFavoriteSlot(btn)
        end)
        slot:SetScript('OnLeave', function(btn)
            btn.hovered = false
            self:PaintFavoriteSlot(btn)
        end)
        slot:SetScript('OnClick', function(btn, button)
            local meterType = btn.meterType
            if type(meterType) == 'number' and button == 'LeftButton' then
                meters:UpdateValue(frame.ID, 'damageMeterType', meterType)
                self:Refresh(frame)
                self:HideFavoriteOverlay(frame)
                return
            end
            self:OpenSlotMenu(frame, btn.slotIndex, btn)
        end)
        overlay.slots[i] = slot
    end

    frame.favoriteOverlay = overlay
    local shape = frame.meterShape
    if shape and shape.Background:IsShown() then
        ufShape:SetMasked(shape, overlay.bg, true)
    end
    return overlay
end

function windowMod:RefreshFavoriteOverlay(frame)
    local overlay = frame.favoriteOverlay
    if not overlay or not overlay:IsShown() then
        return
    end
    if frame.body then
        overlay:SetFrameLevel(frame.body:GetFrameLevel() + 20)
    end

    local db = frame.db
    local scroll = overlay.scroll
    if not db or not scroll then
        return
    end

    local width = scroll:GetWidth()
    if width < 1 and frame.body then
        width = frame.body:GetWidth()
    end
    if width < 1 then
        return
    end

    local pad = EXUI:ScalePixel(FAVORITE_PAD, frame)
    local gap = EXUI:ScalePixel(FAVORITE_GAP, frame)
    local slotHeight = EXUI:ScalePixel(FAVORITE_SLOT_HEIGHT, frame)
    local plusSize = EXUI:ScalePixel(FAVORITE_PLUS_SIZE, frame)
    local slotWidth = (width - pad * 2 - gap * (FAVORITE_COLUMNS - 1)) / FAVORITE_COLUMNS
    if slotWidth < 1 then
        return
    end

    local fontPath, fontSize, fontFlag = bars:GetFont(db)
    local saved = meters:GetFavoriteSlots()
    local current = db.damageMeterType
    local count = defaults.FAVORITE_SLOT_COUNT
    local signature = {}
    for i = 1, count do
        signature[i] = tostring(saved[i])
    end
    local layoutKey = table.concat(signature, ',')
        .. '|' .. tostring(current)
        .. '|' .. tostring(math.floor(width))
        .. '|' .. tostring(fontPath)
        .. '|' .. tostring(fontSize)
        .. '|' .. tostring(fontFlag)
    if overlay.layoutKey == layoutKey then
        return
    end
    overlay.layoutKey = layoutKey

    local child = scroll.child
    for i = 1, count do
        local slot = overlay.slots[i]
        local col = (i - 1) % FAVORITE_COLUMNS
        local row = math.floor((i - 1) / FAVORITE_COLUMNS)
        local meterType = saved[i]
        local filled = type(meterType) == 'number'
        slot.meterType = filled and meterType or nil
        slot.selected = filled and meterType == current
        slot:ClearAllPoints()
        slot:SetSize(slotWidth, slotHeight)
        slot:SetPoint(
            'TOPLEFT',
            child,
            'TOPLEFT',
            pad + col * (slotWidth + gap),
            -(pad + row * (slotHeight + gap))
        )
        slot.label:SetFont(fontPath, fontSize, fontFlag)
        slot.plus:SetSize(plusSize, plusSize)
        slot.typeIcon:SetSize(plusSize, plusSize)
        if filled then
            local iconGap = EXUI:ScalePixel(4, frame)
            slot.label:SetText(views:GetTypeName(meterType))
            slot.typeIcon:SetTexture(views:GetTypeIcon(meterType))
            local textWidth = slot.label:GetStringWidth()
            local maxText = math.max(1, slotWidth - plusSize - iconGap - EXUI:ScalePixel(8, frame))
            if textWidth > maxText then
                textWidth = maxText
            end
            slot.label:SetWidth(textWidth)
            slot.content:SetSize(plusSize + iconGap + textWidth, slotHeight)
            slot.content:Show()
            slot.typeIcon:Show()
            slot.label:Show()
            slot.plus:Hide()
        else
            slot.label:SetText('')
            slot.content:Hide()
            slot.plus:Show()
        end
        self:PaintFavoriteSlot(slot)
        slot:Show()
    end

    local rows = math.ceil(count / FAVORITE_COLUMNS)
    local contentHeight = pad * 2 + rows * slotHeight + math.max(0, rows - 1) * gap
    scroll:UpdateScrollChild(width, math.max(contentHeight, 1))
end

function windowMod:HideFavoriteOverlay(frame)
    local overlay = frame.favoriteOverlay
    if not overlay then
        return
    end
    overlay.layoutKey = nil
    overlay:Hide()
end

function windowMod:ShowFavoriteOverlay(frame)
    if not frame.db or frame.db.clickThrough then
        return
    end
    local overlay = self:EnsureFavoriteOverlay(frame)
    EXFrames:GetFrame('list-menu-frame'):Hide()
    overlay.layoutKey = nil
    overlay:Show()
    self:RefreshFavoriteOverlay(frame)
end

function windowMod:ToggleFavoriteOverlay(frame)
    if frame.favoriteOverlay and frame.favoriteOverlay:IsShown() then
        self:HideFavoriteOverlay(frame)
        return
    end
    self:ShowFavoriteOverlay(frame)
end

function windowMod:BuildViewMenu(frame, slotIndex)
    local db = frame.db
    local slots = meters:GetFavoriteSlots()
    local entries = {}
    local current = db.damageMeterType
    if slotIndex then
        current = slots[slotIndex]
    end

    local function addView(meterType)
        table.insert(entries, {
            text = views:GetTypeName(meterType),
            icon = views:GetTypeIcon(meterType),
            color = current == meterType and EXUI.const.theme.accent or nil,
            onClick = function()
                if slotIndex then
                    meters:SetFavoriteSlot(slotIndex, meterType)
                    self:RefreshFavoriteOverlay(frame)
                    return
                end
                meters:UpdateValue(frame.ID, 'damageMeterType', meterType)
                self:Refresh(frame)
                self:HideFavoriteOverlay(frame)
            end,
        })
    end

    for _, category in ipairs(views:GetCategories()) do
        table.insert(entries, { text = category.name, isHeader = true })
        for _, meterType in ipairs(category.types) do
            addView(meterType)
        end
    end

    if slotIndex then
        if type(slots[slotIndex]) == 'number' then
            table.insert(entries, {
                text = 'Clear',
                color = EXUI.const.theme.danger,
                onClick = function()
                    meters:SetFavoriteSlot(slotIndex, false)
                    self:RefreshFavoriteOverlay(frame)
                end,
            })
        end
    else
        table.insert(entries, { text = 'Reset All Sessions', color = EXUI.const.theme.danger, onClick = function()
            meterData:ResetAllSessions()
        end })
    end

    return entries
end

function windowMod:OpenViewMenu(frame, anchor)
    self:HideFavoriteOverlay(frame)
    EXFrames:GetFrame('list-menu-frame'):ToggleAt(anchor or frame.viewButton, self:BuildViewMenu(frame), 'drawer')
end

function windowMod:OpenSlotMenu(frame, slotIndex, anchor)
    EXFrames:GetFrame('list-menu-frame'):ShowAt(anchor or frame.header, self:BuildViewMenu(frame, slotIndex), 'drawer')
end

function windowMod:BuildSessionMenu(frame)
    local db = frame.db
    local entries = {}

    local function isSelected(sessionType, sessionID)
        if sessionType ~= nil then
            return db.sessionType == sessionType and db.sessionID == nil
        end
        return db.sessionType == nil and db.sessionID == sessionID
    end

    local function selectSession(sessionType, sessionID)
        meters:SetWindowSession(frame.ID, sessionType, sessionID)
        meters:UpdateById(frame.ID)
    end

    for _, available in ipairs(meterData:GetHistoricSessions(db.damageMeterType)) do
        local name = available.name
        if not name or name == '' then
            name = views:GetSessionName(nil, available.sessionID)
        end
        local duration = meterData:FormatDuration(available.durationSeconds)
        if duration and duration ~= '' then
            name = string.format('%s [%s]', name, duration)
        end
        table.insert(entries, {
            text = name,
            color = isSelected(nil, available.sessionID) and EXUI.const.theme.accent or nil,
            onClick = function()
                selectSession(nil, available.sessionID)
            end,
        })
    end

    table.insert(entries, {
        text = views:GetSessionName(views.Session.Current),
        color = isSelected(views.Session.Current, nil) and EXUI.const.theme.accent or nil,
        onClick = function()
            selectSession(views.Session.Current, nil)
        end,
    })
    table.insert(entries, {
        text = views:GetSessionName(views.Session.Overall),
        color = isSelected(views.Session.Overall, nil) and EXUI.const.theme.accent or nil,
        onClick = function()
            selectSession(views.Session.Overall, nil)
        end,
    })

    return entries
end

function windowMod:OpenSessionMenu(frame, anchor)
    EXFrames:GetFrame('list-menu-frame'):ToggleAt(anchor or frame.sessionButton, self:BuildSessionMenu(frame), 'drawer')
end
