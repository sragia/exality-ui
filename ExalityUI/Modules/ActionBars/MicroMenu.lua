---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIOptionsEditor
local editor = EXUI:GetModule('editor')

---@class EXUIActionBarsMicroMenu
local microMenu = EXUI:GetModule('action-bars-micro-menu')

---@class EXUIActionBarsManager
local manager = EXUI:GetModule('action-bars-manager')

microMenu.initialized = false
microMenu.eyeAlphaSet = false

local function applyFramePosition(frame, config, defaults)
    if not frame then
        return
    end

    local point = config.anchorPoint or defaults.point
    local relativePoint = config.relativeAnchor or defaults.relativePoint
    local x = config.xOffset
    if x == nil then
        x = defaults.x
    end
    local y = config.yOffset
    if y == nil then
        y = defaults.y
    end

    if frame.ClearAllPointsBase then
        frame:ClearAllPointsBase()
        frame:SetPointBase(point, UIParent, relativePoint, EXUI:ScalePixel(x, frame), EXUI:ScalePixel(y, frame))
    else
        frame:ClearAllPoints()
        EXUI:SetPoint(frame, point, UIParent, relativePoint, x, y)
    end
end

local function isEditorActive(frame)
    return frame and frame.editor and frame.editor:IsShown()
end

local function hookHoverTarget(frame, onEnter, onLeave)
    if not frame or frame.__exuiHoverHooked then
        return
    end
    frame.__exuiHoverHooked = true
    frame:HookScript('OnEnter', onEnter)
    frame:HookScript('OnLeave', function()
        C_Timer.After(0.05, onLeave)
    end)
end

microMenu.ApplyOrientation = function(self, config)
    if not MicroMenu then
        return
    end

    local isVertical = config.orientation == 'vertical'
    MicroMenu.isHorizontal = not isVertical

    if isVertical then
        MicroMenu.stride = MicroMenu.numButtons or 1
    else
        MicroMenu.stride = MicroMenu.numButtons or 12
    end

    local reversed = config.order == 'reverse'
    if reversed then
        MicroMenu.layoutFramesGoingRight = false
        MicroMenu.layoutFramesGoingUp = true
    else
        MicroMenu.layoutFramesGoingRight = true
        MicroMenu.layoutFramesGoingUp = false
    end

    MicroMenu.alwaysUpdateLayout = true
end

microMenu.GetHolder = function(self)
    if not self.holder then
        self.holder = CreateFrame('Frame', nil, MicroMenuContainer)
        self.holder:SetAllPoints(MicroMenuContainer)
    end
    return self.holder
end

-- MicroMenu lives in our holder so Blizzard's MicroMenuContainer:Layout() bails out
-- before its SetSize, which gets blocked in combat once our writes taint MicroMenu.
microMenu.ApplyLayout = function(self)
    if not MicroMenu or not MicroMenuContainer then
        return
    end

    local holder = self:GetHolder()
    if MicroMenu:GetParent() ~= holder then
        MicroMenu:SetParent(holder)
    end

    MicroMenu:Layout()
    MicroMenu:ClearAllPoints()
    MicroMenu:SetPoint('TOPLEFT', holder, 'TOPLEFT')

    local scale = MicroMenu:GetScale()
    MicroMenuContainer:SetSize(math.max(MicroMenu:GetWidth() * scale, 1), math.max(MicroMenu:GetHeight() * scale, 1))

    MicroMenu.alwaysUpdateLayout = nil
end

local function eyeFollowsMenu()
    if not manager.enabled or not QueueStatusButton or not MicroMenu then
        return false
    end
    local config = manager:GetDB().microMenu
    return (not config or config.enable ~= false) and QueueStatusButton:IsInDefaultPosition()
end

-- Same placement Retail uses when MicroMenu sits in its own container. Forever's menu art sticks out up to 22px on the sides.
local function getEyeAnchor(quadrant, isHorizontal)
    local Q = FrameUtilQuadrantEnum
    if isHorizontal then
        local gap = EXUI.IsForever() and 3 + 22 * MicroMenuContainer:GetScale() * MicroMenu:GetScale() or 15
        if quadrant == Q.BottomLeft then return 'BOTTOMLEFT', 'BOTTOMRIGHT', gap, 12 end
        if quadrant == Q.BottomRight then return 'BOTTOMRIGHT', 'BOTTOMLEFT', -gap, 12 end
        if quadrant == Q.TopLeft then return 'TOPLEFT', 'TOPRIGHT', gap, -12 end
        return 'TOPRIGHT', 'TOPLEFT', -gap, -12
    end
    if quadrant == Q.BottomLeft then return 'BOTTOMLEFT', 'TOPLEFT', 0, 18 end
    if quadrant == Q.BottomRight then return 'BOTTOMRIGHT', 'TOPRIGHT', 0, 18 end
    if quadrant == Q.TopLeft then return 'TOPLEFT', 'BOTTOMLEFT', 0, -18 end
    return 'TOPRIGHT', 'BOTTOMRIGHT', 0, -18
end

microMenu.AnchorQueueEye = function(self)
    if not eyeFollowsMenu() then
        if self.eyeAlphaSet then
            self.eyeAlphaSet = false
            QueueStatusButton:SetAlpha(1)
            if EXUI.IsForever() then
                QueueStatusButton:UpdateDefaultAnchor()
            end
        end
        return
    end

    local point, relativePoint, x, y = getEyeAnchor(FrameUtil.GetScreenQuadrant(MicroMenuContainer),
        MicroMenu.isHorizontal)
    local scale = QueueStatusButton:GetScale()
    QueueStatusButton:ClearAllPoints()
    QueueStatusButton:SetPointBase(point, MicroMenu, relativePoint, x / scale, y / scale)
end

microMenu.UpdateMicroVisibilityAlpha = function(self, config, isHovering)
    if not MicroMenuContainer then
        return
    end

    local shouldShow = config.visibility ~= 'hidden'
    if MicroMenuContainer:IsShown() ~= shouldShow and not InCombatLockdown() then
        MicroMenuContainer:SetShown(shouldShow)
    end

    local alpha = 1
    if not shouldShow then
        alpha = 0
    elseif not isEditorActive(MicroMenuContainer) and config.visibility == 'hover' then
        alpha = isHovering and 1 or 0
    end

    if shouldShow then
        MicroMenuContainer:SetAlpha(alpha)
    end
    if eyeFollowsMenu() then
        self.eyeAlphaSet = true
        QueueStatusButton:SetAlpha(EditModeManagerFrame:IsEditModeActive() and 1 or alpha)
    end
end

microMenu.UpdateBagsVisibilityAlpha = function(self, config, isHovering)
    if not BagsBar then
        return
    end

    local shouldShow = config.enable ~= false and config.visibility ~= 'hidden'
    if BagsBar:IsShown() ~= shouldShow and not InCombatLockdown() then
        BagsBar:SetShown(shouldShow)
    end
    if not shouldShow then
        return
    end

    if isEditorActive(BagsBar) then
        BagsBar:SetAlpha(1)
    elseif config.visibility == 'hover' then
        BagsBar:SetAlpha(isHovering and 1 or 0)
    else
        BagsBar:SetAlpha(1)
    end
end

microMenu.ConfigureMicroMouse = function(self, config)
    if not MicroMenuContainer then
        return
    end

    local hoverMode = config.visibility == 'hover'
    MicroMenuContainer:EnableMouse(hoverMode)
    MicroMenuContainer:SetPropagateMouseClicks(not hoverMode)

    if MicroMenu then
        MicroMenu:EnableMouse(hoverMode)
    end
end

microMenu.ConfigureBagsMouse = function(self, config)
    if not BagsBar then
        return
    end

    local hoverMode = config.enable ~= false and config.visibility == 'hover'
    BagsBar:EnableMouse(hoverMode)
    BagsBar:SetPropagateMouseClicks(not hoverMode)
end

microMenu.ApplyBags = function(self, db)
    if not BagsBar then
        return
    end

    local bagsConfig = db.bags or {}

    if bagsConfig.enable == false then
        BagsBar:Hide()
        return
    end

    applyFramePosition(BagsBar, bagsConfig, {
        point = 'BOTTOMRIGHT',
        relativePoint = 'BOTTOMRIGHT',
        x = -6,
        y = 39,
    })

    BagsBar:SetScale(bagsConfig.scale or 1)
    BagsBar.exuiBagsConfig = bagsConfig
    self:ConfigureBagsMouse(bagsConfig)
    self:UpdateBagsVisibilityAlpha(bagsConfig, BagsBar.isHovering)

    if not self.bagsEditorRegistered then
        local actionBars = EXUI:GetModule('action-bars')
        editor:RegisterFrameForEditor(BagsBar, 'Bag Bar', function(movedFrame)
            if movedFrame:GetNumPoints() == 0 then
                return
            end
            local point, _, relativePoint, xOfs, yOfs = movedFrame:GetPoint(1)
            if not point then
                return
            end
            xOfs = xOfs or 0
            yOfs = yOfs or 0
            local currentDb = actionBars:GetDB()
            currentDb.bags.anchorPoint = point
            currentDb.bags.relativeAnchor = relativePoint
            currentDb.bags.xOffset = xOfs
            currentDb.bags.yOffset = yOfs
            actionBars.Data:SetDB(currentDb)
            if not editor.enabled then
                self:ApplyBags(currentDb)
            end
        end, function()
            if BagsBar.Layout then
                BagsBar:Layout()
            end
            BagsBar.editor:SetEditorAsMovable()
        end, function()
            BagsBar.editorMoveOverride = nil
            self:ConfigureBagsMouse(actionBars:GetDB().bags or {})
            if BagsBar.Layout then
                BagsBar:Layout()
            end
        end, actionBars:GetEditorMeta(function(currentDb) return currentDb.bags or {} end))
        self.bagsEditorRegistered = true
    end
end

microMenu.Apply = function(self, db)
    if not MicroMenuContainer then
        return
    end

    if InCombatLockdown() then
        self.pendingApply = true
        return
    end
    self.pendingApply = false

    local config = db.microMenu or {}

    if MicroButtonAndBagsBar then
        MicroButtonAndBagsBar:Hide()
    end

    if config.enable == false then
        MicroMenuContainer.exuiMicroConfig = nil
        MicroMenuContainer:Hide()
    else
        applyFramePosition(MicroMenuContainer, config, {
            point = 'BOTTOMRIGHT',
            relativePoint = 'BOTTOMRIGHT',
            x = -4,
            y = 4,
        })

        self:ApplyOrientation(config)
        self:ApplyLayout()
        self:ConfigureMicroMouse(config)

        MicroMenuContainer:SetScale(config.scale or 1)
        MicroMenuContainer.exuiMicroConfig = config
        self:UpdateMicroVisibilityAlpha(config, MicroMenuContainer.isHovering)
    end

    self:AnchorQueueEye()

    self:ApplyBags(db)

    if not self.editorRegistered and config.enable ~= false then
        local actionBars = EXUI:GetModule('action-bars')
        editor:RegisterFrameForEditor(MicroMenuContainer, 'Micro Menu', function(movedFrame)
            if movedFrame:GetNumPoints() == 0 then
                return
            end
            local point, _, relativePoint, xOfs, yOfs = movedFrame:GetPoint(1)
            if not point then
                return
            end
            xOfs = xOfs or 0
            yOfs = yOfs or 0
            local currentDb = actionBars:GetDB()
            currentDb.microMenu.anchorPoint = point
            currentDb.microMenu.relativeAnchor = relativePoint
            currentDb.microMenu.xOffset = xOfs
            currentDb.microMenu.yOffset = yOfs
            actionBars.Data:SetDB(currentDb)
            if not editor.enabled then
                self:Apply(currentDb)
            end
        end, function()
            self:ApplyLayout()
            MicroMenuContainer.editor:SetEditorAsMovable()
        end, function()
            MicroMenuContainer.editorMoveOverride = nil
            self:ConfigureMicroMouse(actionBars:GetDB().microMenu or {})
            self:ApplyLayout()
        end, actionBars:GetEditorMeta(function(currentDb) return currentDb.microMenu or {} end))
        self.editorRegistered = true
    end
end

microMenu.SetupHover = function(self, db)
    if not MicroMenuContainer or self.hoverHooked then
        return
    end
    self.hoverHooked = true

    local actionBars = EXUI:GetModule('action-bars')
    MicroMenuContainer.isHovering = false
    if BagsBar then
        BagsBar.isHovering = false
    end

    local function microTargetsMouseOver()
        if MicroMenuContainer:IsMouseOver() then
            return true
        end
        if MicroMenu and MicroMenu:IsMouseOver() then
            return true
        end
        if QueueStatusButton and QueueStatusButton:IsMouseOver() then
            return true
        end
        if MicroMenu then
            for _, child in ipairs({ MicroMenu:GetChildren() }) do
                if child:IsMouseOver() then
                    return true
                end
            end
        end
        return false
    end

    local function bagsTargetsMouseOver()
        if not BagsBar then
            return false
        end
        if BagsBar:IsMouseOver() then
            return true
        end
        for _, child in ipairs({ BagsBar:GetChildren() }) do
            if child:IsMouseOver() then
                return true
            end
        end
        return false
    end

    local function setMicroHover(state)
        if isEditorActive(MicroMenuContainer) then
            return
        end
        MicroMenuContainer.isHovering = state
        local cfg = MicroMenuContainer.exuiMicroConfig
        if cfg then
            self:UpdateMicroVisibilityAlpha(cfg, state)
        end
    end

    local function setBagsHover(state)
        if isEditorActive(BagsBar) then
            return
        end
        if BagsBar then
            BagsBar.isHovering = state
        end
        local cfg = BagsBar and BagsBar.exuiBagsConfig
        if cfg then
            self:UpdateBagsVisibilityAlpha(cfg, state)
        end
    end

    local function onMicroEnter()
        setMicroHover(true)
    end

    local function onMicroLeave()
        if not microTargetsMouseOver() then
            setMicroHover(false)
        end
    end

    local function onBagsEnter()
        setBagsHover(true)
    end

    local function onBagsLeave()
        if not bagsTargetsMouseOver() then
            setBagsHover(false)
        end
    end

    hookHoverTarget(MicroMenuContainer, onMicroEnter, onMicroLeave)
    if MicroMenu then
        hookHoverTarget(MicroMenu, onMicroEnter, onMicroLeave)
        for _, child in ipairs({ MicroMenu:GetChildren() }) do
            hookHoverTarget(child, onMicroEnter, onMicroLeave)
        end
    end
    if QueueStatusButton then
        hookHoverTarget(QueueStatusButton, onMicroEnter, onMicroLeave)
    end

    if BagsBar then
        hookHoverTarget(BagsBar, onBagsEnter, onBagsLeave)
        for _, child in ipairs({ BagsBar:GetChildren() }) do
            hookHoverTarget(child, onBagsEnter, onBagsLeave)
        end
    end
end

microMenu.InitHousingHook = function(self)
    if self.housingHooked or not EventRegistry then
        return
    end
    self.housingHooked = true
    EventRegistry:RegisterCallback('HouseEditor.StateUpdated', function(_, active)
        if microMenu.housingActive == active then
            return
        end
        microMenu.housingActive = active
        if not active then
            local mod = EXUI:GetModule('action-bars')
            if mod.enabled then
                manager:RefreshAll()
            end
        end
    end)
end

-- Not named Init so EXUI:InitModules leaves it alone; only an enabled manager sets it up.
microMenu.Setup = function(self)
    self:InitHousingHook()

    if self.deferredApplyRegistered then
        return
    end
    self.deferredApplyRegistered = true

    local function reapply()
        if manager.enabled then
            self:Apply(manager:GetDB())
        end
    end

    EXUI:RegisterEventHandler('PLAYER_ENTERING_WORLD', 'action-bars-micro-menu-reapply', function()
        C_Timer.After(0, reapply)
    end)

    EXUI:RegisterEventHandler('PLAYER_REGEN_ENABLED', 'action-bars-micro-menu-pending', function()
        if self.pendingApply then
            reapply()
        end
    end)

    -- Vehicle exit puts MicroMenu back into Blizzard's container, reclaim it
    if MicroMenu and MicroMenu.ResetMicroMenuPosition then
        hooksecurefunc(MicroMenu, 'ResetMicroMenuPosition', function()
            if manager.enabled then
                C_Timer.After(0, reapply)
            end
        end)
    end

    -- The eye is its own Edit Mode system on UIParent. Retail only places it beside MicroMenu inside its container,
    -- Forever places it on the minimap.
    if QueueStatusButton then
        local function anchorEye()
            self:AnchorQueueEye()
        end
        hooksecurefunc(QueueStatusButton, 'UpdateDefaultAnchor', anchorEye)
        -- Minimap scale changes call the original UpdateDefaultAnchor through an EventRegistry callback.
        hooksecurefunc(MinimapCluster, 'SetEditModeScale', anchorEye)

        local function refreshEyeAlpha()
            if manager.enabled and MicroMenuContainer.exuiMicroConfig then
                self:UpdateMicroVisibilityAlpha(MicroMenuContainer.exuiMicroConfig, MicroMenuContainer.isHovering)
            end
        end
        EventRegistry:RegisterCallback('EditMode.Enter', refreshEyeAlpha, self)
        EventRegistry:RegisterCallback('EditMode.Exit', refreshEyeAlpha, self)
    end

    if EditModeManagerFrame then
        hooksecurefunc(EditModeManagerFrame, 'UpdateSystems', function()
            if manager.enabled then
                C_Timer.After(0, reapply)
            end
        end)
    end
end
