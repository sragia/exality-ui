---@class ExalityUI

local EXUI = select(2, ...)



---@class EXUIOptionsController

local optionsController = EXUI:GetModule('options-controller')



---@class EXUIOptionsFields

local optionsFields = EXUI:GetModule('options-fields')



---@class EXUIData

local data = EXUI:GetModule('data')



---@class EXUIOptionsEditor

local editor = EXUI:GetModule('editor')



---@class EXUIResourceDisplaysDefaults

local defaults = EXUI:GetModule('resource-displays-defaults')



---@class EXUIResourceDisplaysLoadConditions

local loadConditions = EXUI:GetModule('resource-displays-load-conditions')



---@class EXUIResourceDisplaysVisibility

local visibility = EXUI:GetModule('resource-displays-visibility')



---@class EXUIResourceDisplaysHelpers

local helpers = EXUI:GetModule('resource-displays-helpers')



---@class EXUIResourceDisplaysPreview

local preview = EXUI:GetModule('resource-displays-preview')



---@class EXUIResourceDisplaysGeneralOptions

local generalOptions = EXUI:GetModule('resource-displays-general-options')



---@class EXUIResourceDisplaysDisplayOptions

local displayOptions = EXUI:GetModule('resource-displays-display-options')



---@class EXUIResourceDisplaysLoadOptions

local loadOptions = EXUI:GetModule('resource-displays-load-options')



---@class EXUIResourceDisplaysCore

local core = EXUI:GetModule('resource-displays-core')

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

---@class EXUIUnitFramesElementsShape
local ufShape = EXUI:GetModule('uf-element-shape')



core.powerTypes = {}

core.pendingRecreates = {}

core.useSplitView = true

core.useTabs = false

core.useInnerTabs = true

core.frames = {}

core.hosts = {}



core.GENERIC_RESOURCE_TYPES = {

    Energy = true,

    Mana = true,

    Rage = true,

    Focus = true,

    ['Runic Power'] = true,

    Fury = true,

    Insanity = true,

    ['Astral Power'] = true,

    ['Arcane Charges'] = true,

}



core.splitViewExtraButton = {

    icon = 'plus',

    text = 'Create New Display',

    color = { 249 / 255, 95 / 255, 9 / 255, 1 },

    onClick = function()

        core:CreateNewDisplay()

        core:InitFrames()

        optionsFields:Refresh()

    end,

}



core.eventHandler = CreateFrame('Frame')

core.eventHandler:RegisterEvent('PLAYER_ENTERING_WORLD')

core.eventHandler:SetScript('OnEvent', function()

    core:InitFrames()

end)



core.Init = function(self)

    self:EnsureDB()

    visibility:Init()

    preview:Init()

    optionsController:RegisterModule(self)

    styles:RegisterCallback(function()
        self:RefreshAllFrames()
    end)
    styles:RegisterTarget('resource-displays', {
        label = 'Resource Displays',
        order = 25,
        get = function() return self:GetSharedStyle() end,
        set = function(styleID)
            for displayID, display in pairs(self:GetDB()) do
                if self:IsDisplayEntry(displayID, display) then
                    self:UpdateValueForDisplay(displayID, 'style', styleID)
                end
            end
            self:RefreshAllFrames()
        end,
    })

end

-- The style every display uses, or nil when they differ
core.GetSharedStyle = function(self)
    local shared
    for displayID, display in pairs(self:GetDB()) do
        if self:IsDisplayEntry(displayID, display) then
            local style = display.style or styles.NONE
            if shared and shared ~= style then
                return nil
            end
            shared = style
        end
    end
    return shared
end



core.GetDB = function(self)

    return data:GetDataByKey('resource-displays')

end



core.EnsureDB = function(self)

    local db = self:GetDB()

    if db.__exuiDefaultsVersion == defaults.SCHEMA_VERSION then

        return db

    end

    defaults:MergeIntoDB(db)

    data:SetDataByKey('resource-displays', db)

    return db

end



core.IsDisplayEntry = function(self, displayID, display)

    if defaults:IsMetadataKey(displayID) then

        return false

    end

    return type(display) == 'table'

end



core.GetName = function(self)

    return 'Resource Displays'

end



core.GetOrder = function(self)

    return 40

end

core.GetProfileExportSpec = function(self)
    return { id = 'resource-displays', keys = { 'resource-displays' } }
end

core.IsGenericResourceType = function(self, resourceType)

    return resourceType and self.GENERIC_RESOURCE_TYPES[resourceType] or false

end



core.GetSplitViewItems = function(self)

    self:EnsureDB()

    local displayDB = self:GetDB()

    local items = {}

    local icons = EXUI.const.textures.frame.icons



    for displayID, display in EXUI.utils.spairs(displayDB, function(t, a, b)

        local aDisplay = t[a]

        local bDisplay = t[b]

        if type(aDisplay) ~= 'table' or type(bDisplay) ~= 'table' then

            return tostring(a) < tostring(b)

        end

        return (aDisplay.createdAt or 0) < (bDisplay.createdAt or 0)

    end) do

        if self:IsDisplayEntry(displayID, display) then

            table.insert(items, {

                label = display.name or displayID,

                ID = displayID,

                preview = {

                    enabled = preview:IsToggled(displayID),

                    iconOn = icons.eye,

                    iconOff = icons.eyeOff,

                    onToggle = function(itemID, enabled)

                        preview:SetToggled(itemID, enabled, true)

                    end,

                },

                contextMenuItems = {

                    {

                        label = 'Duplicate',

                        color = { 2 / 255, 145 / 255, 227 / 255, 1 },

                        onClick = function(itemID)

                            local newID = self:DuplicateDisplay(itemID)

                            optionsFields:Refresh()

                            optionsFields:SetItemID(newID)

                        end,

                    },

                    {

                        label = 'Delete',

                        color = EXUI.EXFrames.Theme.danger,

                        onClick = function(itemID)

                            self:DeleteDisplay(itemID)

                            optionsFields:Refresh()

                        end,

                    },

                },

            })

        end

    end



    return items

end



core.GetSectionTabs = function(self, itemId)

    if not itemId then

        return {}

    end

    local db = self:GetDB()

    if not self:IsDisplayEntry(itemId, db and db[itemId]) then

        return {}

    end

    return {

        { ID = 'general', label = 'General' },

        { ID = 'display', label = 'Display' },

        { ID = 'load', label = 'Load' },

    }

end



core.GetOptions = function(self, currTabID, currItemID)

    if not currItemID then

        local items = self:GetSplitViewItems()

        currItemID = items[1] and items[1].ID

    end

    if not currItemID then

        return {}

    end



    self:EnsureDB()



    local currentItem = self:GetDBByDisplayID(currItemID)

    if not currentItem or next(currentItem) == nil then

        return {}

    end



    local section = currTabID or 'general'

    if section == 'general' then

        return generalOptions:GetOptions(currItemID)

    elseif section == 'display' then

        return displayOptions:GetOptions(currItemID)

    elseif section == 'load' then

        return loadOptions:GetOptions(currItemID)

    end



    return {}

end



core.GetPowerTypes = function(self)

    local options = {}

    for _, powerType in ipairs(self.powerTypes) do

        options[powerType.name] = powerType.name

    end

    return options

end



core.CreateNewDisplay = function(self, resourceType)

    self:EnsureDB()

    local display = defaults:BuildNewDisplay(resourceType)

    self:SetDisplayToDB(display)

    return display.ID

end



core.GetSegmentGroupSize = function(self, segmentWidth, segmentHeight, count, spacing, layout)

    if count <= 0 then

        return 0, segmentHeight

    end

    if layout == 'vertical' then

        return segmentWidth, segmentHeight * count + spacing * (count - 1)

    end

    return segmentWidth * count + spacing * (count - 1), segmentHeight

end



core.RefreshSegmentFrame = function(self, segmentFrame)

    EXUI:SnapFrameToPixels(segmentFrame)

    if segmentFrame.PPBorder then

        segmentFrame.PPBorder:SetBorderThickness(1)

    end

    if segmentFrame.StatusBar then

        EXUI:GetModule('resource-displays-elements-status-bar'):ApplyInsets(segmentFrame.StatusBar, segmentFrame)

    end

end



core.RefreshSegmentFrames = function(self, frame)

    if not frame.ActiveFrames then

        return

    end

    EXUI:SnapFrameToPixels(frame)

    for _, segmentFrame in ipairs(frame.ActiveFrames) do

        self:RefreshSegmentFrame(segmentFrame)

    end

end



core.ClearDisplayChrome = function(self, frame)

    frame:SetBackdrop(nil)

    if frame.PPBorder then

        frame.PPBorder.Top:Hide()

        frame.PPBorder.Bottom:Hide()

        frame.PPBorder.Left:Hide()

        frame.PPBorder.Right:Hide()

    end

end



local function EnsureShape(frame)
    if frame.exuiShape then
        return frame.exuiShape
    end
    local mask = frame:CreateMaskTexture()
    mask:SetAllPoints(frame)
    local background = frame:CreateTexture(nil, 'BACKGROUND')
    background:SetAllPoints(frame)
    background:AddMaskTexture(mask)
    background:Hide()
    local overlay = frame.ElementFrame
    if not overlay then
        overlay = CreateFrame('Frame', nil, frame)
        overlay:SetAllPoints()
        overlay:SetFrameLevel((frame.StatusBar or frame):GetFrameLevel() + 1)
        frame.ShapeOverlay = overlay
    end
    local border = overlay:CreateTexture(nil, 'OVERLAY', nil, -8)
    border:SetAllPoints(frame)
    border:Hide()
    frame.exuiShape = { Mask = mask, Background = background, Border = border, masked = {} }
    return frame.exuiShape
end

-- Returns true when the style replaced the backdrop and pixel border
core.ApplyShape = function(self, frame, styleID, bgColor, borderColor)
    if not frame.exuiShape and not styles:IsStyle(styleID) then
        return false
    end
    local state = EnsureShape(frame)
    local enabled = ufShape:SelectStyle(state, styleID)
    state.enabled = enabled
    ufShape:SetBarMasked(state, frame.StatusBar, enabled)
    ufShape:SetBarMasked(state, frame.CostBar, enabled)
    ufShape:SetMasked(state, frame.ReadyGlow, enabled)
    for _, line in ipairs(frame.TickLines or {}) do
        ufShape:SetMasked(state, line, enabled)
    end
    state.Background:SetShown(enabled)
    state.Border:SetShown(enabled)
    if not enabled then
        return false
    end
    frame:SetBackdrop(nil)
    if frame.PPBorder then
        frame.PPBorder:Hide()
    end
    state.Background:SetColorTexture(bgColor.r or 0, bgColor.g or 0, bgColor.b or 0, bgColor.a or 0)
    state.Border:SetVertexColor(borderColor.r or 0, borderColor.g or 0, borderColor.b or 0, borderColor.a or 0)
    return true
end

local DISPLAY_BACKGROUND = { r = 0, g = 0, b = 0, a = 0.5 }
local DISPLAY_BORDER = { r = 0, g = 0, b = 0, a = 1 }

core.ApplyDisplayChrome = function(self, frame, resourceType)

    resourceType = resourceType or (frame.db and frame.db.resourceType)

    if resourceType and self:IsSelfControlledSize(resourceType) then

        self:ClearDisplayChrome(frame)

        return

    end

    if self:ApplyShape(frame, frame.db and frame.db.style, DISPLAY_BACKGROUND, DISPLAY_BORDER) then
        return
    end

    frame:SetBackdrop(EXUI.const.backdrop.backgroundOnly)

    frame:SetBackdropColor(0, 0, 0, 0.5)

    if not frame.PPBorder then

        frame.PPBorder = EXUI:AddPixelPerfectBorder(frame, 1)

    else

        frame.PPBorder:SetBorderThickness(1)

        frame.PPBorder.Top:Show()

        frame.PPBorder.Bottom:Show()

        frame.PPBorder.Left:Show()

        frame.PPBorder.Right:Show()

    end

    frame.PPBorder:SetBorderColor(0, 0, 0, 1)

end



core.ApplySegmentChrome = function(self, segmentFrame, bgColor, borderColor, styleID)

    local bgR = bgColor and bgColor.r or 0

    local bgG = bgColor and bgColor.g or 0

    local bgB = bgColor and bgColor.b or 0

    local bgA = bgColor and bgColor.a or 0

    local borderR = borderColor and borderColor.r or 0

    local borderG = borderColor and borderColor.g or 0

    local borderB = borderColor and borderColor.b or 0

    local borderA = borderColor and borderColor.a or 0

    local chromeSig = table.concat({ bgR, bgG, bgB, bgA, borderR, borderG, borderB, borderA,
        tostring(styleID), styles:GetVersion() }, ':')

    if segmentFrame._exuiChromeSig == chromeSig and (segmentFrame.PPBorder or segmentFrame.exuiShape) then

        return

    end

    segmentFrame._exuiChromeSig = chromeSig

    local shapeBg = { r = bgR, g = bgG, b = bgB, a = bgA }
    local shapeBorder = { r = borderR, g = borderG, b = borderB, a = borderA }
    if self:ApplyShape(segmentFrame, styleID, shapeBg, shapeBorder) then
        return
    end



    segmentFrame:SetBackdrop(EXUI.const.backdrop.backgroundOnly)

    if bgColor then

        segmentFrame:SetBackdropColor(bgR, bgG, bgB, bgA)

    end

    if not segmentFrame.PPBorder then

        segmentFrame.PPBorder = EXUI:AddPixelPerfectBorder(segmentFrame, 1, { register = false })

    else

        segmentFrame.PPBorder:SetBorderThickness(1)

        segmentFrame.PPBorder.Top:Show()

        segmentFrame.PPBorder.Bottom:Show()

        segmentFrame.PPBorder.Left:Show()

        segmentFrame.PPBorder.Right:Show()

    end

    if borderColor then

        segmentFrame.PPBorder:SetBorderColor(borderR, borderG, borderB, borderA)

    end

end



core.ApplyContentInsets = function(self, frame)

    if frame.StatusBar then

        EXUI:GetModule('resource-displays-elements-status-bar'):ApplyInsets(frame.StatusBar, frame)

    end

end



core.EnsurePlaceholder = function(self, frame)

    if not frame.Placeholder then

        frame.Placeholder = frame:CreateFontString(nil, 'OVERLAY')

        frame.Placeholder:SetFont(EXUI.const.fonts.DEFAULT, 11, 'OUTLINE')

        frame.Placeholder:SetTextColor(1, 1, 1, 0.5)

        frame.Placeholder:SetPoint('CENTER')

    end

end



core.UpdatePlaceholder = function(self, frame, show)

    self:EnsurePlaceholder(frame)

    if show then

        frame.Placeholder:SetText(frame.db and frame.db.name or 'Resource Display')

        frame.Placeholder:Show()

        frame:SetAlpha(0.35)

    else

        frame.Placeholder:Hide()

    end

end



core.ApplyFramePresentation = function(self, frame, displayDB)

    local scale = displayDB.scale or 1

    frame:SetScale(scale)

    local host = self.hosts[frame.displayID]
    if host then
        frame:SetFrameStrata(host.frame:GetFrameStrata())
        frame:SetFrameLevel(host.frame:GetFrameLevel() + 1)
        return
    end

    frame:SetFrameStrata(displayDB.frameStrata or 'MEDIUM')

    frame:SetFrameLevel(displayDB.frameLevel or 100)

end

-- A host (a Cooldown Manager slot) positions the display instead of its saved position and the editor.
core.SetDisplayHost = function(self, displayID, host)
    self.hosts[displayID] = host
    self:RefreshDisplayByID(displayID)
end

core.ClearDisplayHost = function(self, displayID, hostFrame)
    local host = self.hosts[displayID]
    if host and host.frame == hostFrame then
        self.hosts[displayID] = nil
        self:RefreshDisplayByID(displayID)
    end
end

core.GetDisplayHost = function(self, displayID)
    return self.hosts[displayID]
end

core.NotifyHost = function(self, displayID)
    local host = displayID and self.hosts[displayID]
    if host then
        host.onChange()
    end
end

core.ApplyHostParent = function(self, frame)
    local host = self.hosts[frame.displayID]
    if host then
        frame:SetParent(host.frame)
        if editor:IsFrameRegistered(frame) then
            editor:UnregisterFrameForEditor(frame)
            frame.editing = nil
        end
        if frame.editor then
            frame.editor:Hide()
        end
    elseif frame:GetParent() ~= UIParent then
        frame:SetParent(UIParent)
        frame:ClearAllPoints()
    end
    return host
end



-- Displays that hide themselves stay visible in Edit Mode.
core.SetEditing = function(self, frame, editing)
    frame.editing = editing
    if frame.KeepsAlpha and frame.rdShouldShow and frame.Update then
        UIFrameFadeRemoveFrame(frame)
        frame:Update()
    end
end

core.ApplyFrameAlpha = function(self, frame, displayDB)

    -- Displays that hide themselves already set their alpha in Update.
    if frame.KeepsAlpha and frame:KeepsAlpha() then
        return
    end

    local from = frame:GetAlpha()
    if displayDB.fadeOnHide and not issecretvalue(from) then

        UIFrameFadeIn(frame, 0.15, from, 1)

    else

        frame:SetAlpha(1)

    end

end



core.Create = function(self, resourceType)

    local frame = CreateFrame('Frame', nil, UIParent, 'BackdropTemplate')

    local control = self:GetPowerTypeControl(resourceType)



    local elementFrame = CreateFrame('Frame', nil, frame)

    elementFrame:SetAllPoints()

    elementFrame:SetFrameLevel(frame:GetFrameLevel() + 50)

    elementFrame:Show()

    frame.ElementFrame = elementFrame



    if control then

        control:Create(frame)

    end



    self:ApplyDisplayChrome(frame, resourceType)

    EXUI:RegisterSnapFrame(frame)

    frame:HookScript('OnSizeChanged', function(self)
        core:NotifyHost(self.displayID)
    end)

    frame.ApplyContentInsets = function()

        if frame.db and core:IsSelfControlledSize(frame.db.resourceType) then

            core:RefreshSegmentFrames(frame)

        else

            core:ApplyContentInsets(frame)

        end

    end



    return frame

end



-- Free static previews by resource type; frames register for pixel snapping, so they are reused, never dropped.
core.staticPreviews = {}

-- A copy of a display drawn with sample values for other modules' previews: no events, Edit Mode or host.
-- Give it back with ReleaseStaticPreview.
core.BuildStaticPreview = function(self, parent, displayID)
    local display = self:GetDB()[displayID]
    local control = self:IsDisplayEntry(displayID, display) and self:GetPowerTypeControl(display.resourceType)
    if not control then
        return nil
    end
    local frame = table.remove(self.staticPreviews[display.resourceType] or {})
    if not frame then
        frame = self:Create(display.resourceType)
        frame.staticPreview = true
        frame.previewType = display.resourceType
    end
    frame.released = nil
    frame.db = display
    frame:SetParent(parent)
    frame:SetFrameStrata(parent:GetFrameStrata())
    frame:SetFrameLevel(parent:GetFrameLevel() + 1)
    frame:SetScale(display.scale or 1)
    frame:ClearAllPoints()
    frame:SetPoint('CENTER', parent)
    local selfSized = self:IsSelfControlledSize(display.resourceType)
    if not selfSized then
        EXUI:SetSize(frame, display.width, display.height)
    end
    self:ApplyDisplayChrome(frame)
    self:ApplyContentInsets(frame)
    control.Update(frame)
    if selfSized then
        self:RefreshSegmentFrames(frame)
    end
    self:UpdateFrame(frame)
    frame:SetAlpha(1)
    frame:Show()
    return frame
end

core.ReleaseStaticPreview = function(self, frame)
    if frame.released then
        return
    end
    frame.released = true
    frame:Hide()
    frame:ClearAllPoints()
    local pool = self.staticPreviews[frame.previewType] or {}
    self.staticPreviews[frame.previewType] = pool
    pool[#pool + 1] = frame
end

core.InitFrames = function(self)

    self:EnsureDB()

    local displayDB = self:GetDB()

    for displayID, display in pairs(displayDB) do

        if self:IsDisplayEntry(displayID, display) then

            self:UpdateDefaultByPowerType(displayID, display.resourceType)

            if not display.createdAt then

                self:UpdateValueForDisplay(displayID, 'createdAt', time())

            end

            if not self.frames[displayID] then

                local frame = self:Create(display.resourceType)

                self.frames[displayID] = frame

                frame.displayID = displayID

                frame.db = display

            end

        end

    end



    self:RefreshAllFrames()

end



core.ClearFrame = function(self, frame)

    frame:Hide()

    if frame.Disable then

        frame:Disable()

    else

        frame:SetScript('OnEvent', nil)

        frame:UnregisterAllEvents()

    end

    frame:ClearAllPoints()

    frame:SetParent(UIParent)

end



core.RecreateFrame = function(self, displayID)

    if InCombatLockdown() then

        self.pendingRecreates[displayID] = true

        return

    end



    local display = self:GetDBByDisplayID(displayID)

    if self.frames[displayID] then

        local old = self.frames[displayID]
        if editor:IsFrameRegistered(old) then
            editor:UnregisterFrameForEditor(old)
        end
        if old.editor then
            old.editor:Hide()
        end
        self:ClearFrame(old)

        local frame = self:Create(display.resourceType)

        frame.displayID = displayID

        frame.db = display

        self.frames[displayID] = frame

        self:UpdateDefaultByPowerType(displayID, display.resourceType)

    end



    self:RefreshDisplayByID(displayID)

end



core.RefreshAllFrames = function(self)

    for displayID in pairs(self.frames) do

        self:RefreshDisplayByID(displayID)

    end

end



core.RefreshFramesForVisibility = function(self, combatChanged, targetChanged)

    if not combatChanged and not targetChanged then

        return

    end



    for displayID in pairs(self.frames) do

        local displayDB = self:GetDBByDisplayID(displayID)

        if visibility:DisplayNeedsVisibilityRefresh(displayDB, combatChanged, targetChanged) then

            self:RefreshDisplayByID(displayID)

        end

    end

end



core.RefreshFramesForShapeshift = function(self)

    for displayID, frame in pairs(self.frames) do

        if self:ShouldShowDisplay(displayID, frame) ~= frame.rdShouldShow then

            self:RefreshDisplayByID(displayID)

        end

    end

end



EXUI:RegisterEventHandler('PLAYER_SPECIALIZATION_CHANGED', 'resource-displays-core', function()

    core:RefreshAllFrames()

end)



EXUI:RegisterEventHandler('UPDATE_SHAPESHIFT_FORM', 'resource-displays-core', function()

    core:RefreshFramesForShapeshift()

end)



EXUI:RegisterEventHandler('PLAYER_REGEN_ENABLED', 'resource-displays-core', function()

    for displayID in pairs(core.pendingRecreates) do

        core.pendingRecreates[displayID] = nil

        core:RecreateFrame(displayID)

    end

    core:RefreshAllFrames()

end)



core.UpdateFrame = function(self, frame)

    if frame.StatusBar then

        EXUI:GetModule('resource-displays-elements-status-bar'):Update(frame)

    end

    if frame.Text then

        EXUI:GetModule('resource-displays-elements-text'):Update(frame)

    end

end



core.ShouldShowDisplay = function(self, displayID, frame)

    local displayDB = self:GetDBByDisplayID(displayID)

    if not displayDB.enable then

        return false

    end

    -- While configuring RD, only show displays explicitly toggled for preview.
    if preview:HasActivePreviews() then
        return preview:IsToggled(displayID)
    end

    if not self:CheckLoadConditions(displayID) then

        return false

    end

    if not visibility:ShouldShowDisplay(displayDB) then

        return false

    end

    if frame.IsActive and not frame:IsActive() then
        return false
    end

    return true
end



core.RefreshDisplayByID = function(self, displayID)

    local frame = self.frames[displayID]

    if not frame then

        return

    end



    local displayDB = self:GetDBByDisplayID(displayID)

    frame.db = displayDB

    if preview:IsToggled(displayID) then
        preview.scenario = 'mid'
    end



    local shouldShow = self:ShouldShowDisplay(displayID, frame)

    frame.rdShouldShow = shouldShow

    local host = self:ApplyHostParent(frame)

    local inEditor = not preview:HasActivePreviews() and (editor.activeFrame == frame or (frame.editor and frame.editor:IsShown()))



    if not shouldShow and not inEditor then

        frame:Hide()

        if frame.editor then

            frame.editor:Hide()

        end

        if frame.Disable then

            frame:Disable()

        end

        self:UpdatePlaceholder(frame, false)

        self:NotifyHost(displayID)

        return

    end



    if frame.Enable then

        frame:Enable()

    end



    if host then

        frame:ClearAllPoints()

    elseif not editor:IsFrameRegistered(frame) then

        editor:RegisterFrameForEditor(frame, displayDB.name, function()

            local point, _, relativePoint, xOfs, yOfs = frame:GetPoint(1)

            self:UpdateValueForDisplay(displayID, 'anchorPoint', point)

            self:UpdateValueForDisplay(displayID, 'relativeAnchorPoint', relativePoint)

            self:UpdateValueForDisplay(displayID, 'XOff', xOfs)

            self:UpdateValueForDisplay(displayID, 'YOff', yOfs)

            -- Persist only while editing: RefreshDisplayByID re-applies SetPoint +
            -- SnapFrameToPixels and can cancel 1px nudges.
        end, function()
            core:SetEditing(frame, true)
        end, function()
            core:SetEditing(frame, nil)
        end)

    else

        editor:UpdateFrameLabel(frame, displayDB.name or 'Resource Display')

    end



    frame:Show()

    self:ApplyFramePresentation(frame, displayDB)



    if not self:IsSelfControlledSize(displayDB.resourceType) then

        EXUI:SetSize(frame, displayDB.width, displayDB.height)

    end



    if host then

        frame:SetPoint('TOPLEFT', host.frame, 'TOPLEFT')

    else

        EXUI:SetPoint(frame, displayDB.anchorPoint, UIParent, displayDB.relativeAnchorPoint, displayDB.XOff, displayDB.YOff)

        EXUI:SnapFrameToPixels(frame)

    end

    self:ApplyDisplayChrome(frame)

    self:ApplyContentInsets(frame)



    if not frame.Update then

        frame.Update = function(self)

            local control = core:GetPowerTypeControl(self.db.resourceType)

            if control then

                control.Update(self)

            end

        end

    end

    frame:Update()



    if self:IsSelfControlledSize(displayDB.resourceType) then

        self:RefreshSegmentFrames(frame)

    end



    self:UpdateFrame(frame)



    if not shouldShow and inEditor then

        self:UpdatePlaceholder(frame, true)

    else

        self:UpdatePlaceholder(frame, false)

        self:ApplyFrameAlpha(frame, displayDB)

    end

    self:NotifyHost(displayID)

end



core.CheckLoadConditions = function(self, ID)

    local db = self:GetDBByDisplayID(ID)

    return loadConditions:ShouldLoad(db)

end



core.RegisterPowerType = function(self, powerType)

    table.insert(self.powerTypes, powerType)

end



core.GetPowerTypeMeta = function(self, powerTypeName)

    for _, powerType in ipairs(self.powerTypes) do

        if powerType.name == powerTypeName then

            return powerType

        end

    end

    return nil

end



core.UpdateDefaultByPowerType = function(self, displayID, powerTypeName)

    local powerTypeControl = self:GetPowerTypeControl(powerTypeName)

    self:UpdateDefaultValuesForDisplay(displayID, defaults:GetDisplayDefaults())

    if powerTypeControl then

        powerTypeControl:UpdateDefault(displayID)

    end

end



-- For a new display or resource type: fills its defaults, using the global font and bar texture for the keys it adds.
core.FillNewDefaults = function(self, displayID, powerTypeName)

    local display = self:GetDBByDisplayID(displayID)

    local existing = {}

    for key in pairs(display) do

        existing[key] = true

    end

    self:UpdateDefaultByPowerType(displayID, powerTypeName)

    local added = {}

    for key, value in pairs(display) do

        if not existing[key] then

            added[key] = value

        end

    end

    EXUI:GetModule('styles-typography'):ApplyGlobalTo(added)

    for key, value in pairs(added) do

        display[key] = value

    end

end



core.GetPowerTypeControl = function(self, powerTypeName)

    for _, powerType in ipairs(self.powerTypes) do

        if powerType.name == powerTypeName then

            return powerType.control

        end

    end

    return nil

end



core.IsSelfControlledSize = function(self, powerTypeName)

    for _, powerType in ipairs(self.powerTypes) do

        if powerType.name == powerTypeName then

            return powerType.selfControlledSize

        end

    end

    return nil

end



----------------------------

------------ DB ------------

----------------------------



core.GetDBByDisplayID = function(self, displayID)

    local displayDB = data:GetDataByKey('resource-displays')

    if not displayDB then

        displayDB = {}

        data:SetDataByKey('resource-displays', displayDB)

    end

    displayDB[displayID] = displayDB[displayID] or {}

    return displayDB[displayID]

end



core.SetDisplayToDB = function(self, display)

    local displayDB = data:GetDataByKey('resource-displays')

    displayDB[display.ID] = display

    data:SetDataByKey('resource-displays', displayDB)

end



core.UpdateValueForDisplay = function(self, displayID, key, value)

    local displayDB = data:GetDataByKey('resource-displays')

    displayDB[displayID] = displayDB[displayID] or {}

    displayDB[displayID][key] = value

    if key == 'resourceColorCurve'
        or key == 'resourceColorCurveEnabled'
        or key == 'barColor'
        or key == 'useClassColor'
        or key == 'lowResourceColor' then
        helpers:InvalidateResourceColorCurveCache(displayDB[displayID])
    end

    data:SetDataByKey('resource-displays', displayDB)

end



core.UpdateDefaultValuesForDisplay = function(self, displayID, defaultValues)

    local displayDB = data:GetDataByKey('resource-displays')

    local display = displayDB[displayID] or {}

    for key, value in pairs(defaultValues) do

        if display[key] == nil then

            display[key] = value

        end

    end

    displayDB[displayID] = display

    data:SetDataByKey('resource-displays', displayDB)

end



core.GetValueForDisplay = function(self, displayID, key)

    local db = self:GetDBByDisplayID(displayID)

    return db[key]

end



core.DeleteDisplay = function(self, displayID)

    local displayDB = data:GetDataByKey('resource-displays')

    displayDB[displayID] = nil

    data:SetDataByKey('resource-displays', displayDB)

    if self.frames[displayID] then

        if editor:IsFrameRegistered(self.frames[displayID]) then

            editor:UnregisterFrameForEditor(self.frames[displayID])

        end

        self:ClearFrame(self.frames[displayID])

        self.frames[displayID] = nil

    end

    self:NotifyHost(displayID)

    self.hosts[displayID] = nil

end



core.previewButton = nil

core.previewDisplayID = nil



core.TeardownOptionsChrome = function(self)

    if self.previewButton then

        self.previewButton:Hide()

        self.previewButton:SetParent(nil)

        self.previewButton = nil

    end

    self.previewDisplayID = nil

end



core.EnsurePreviewButton = function(self, parent)

    if not self.previewButton then

        local EXFrames = EXUI.EXFrames

        local previewButton = CreateFrame('Button', nil, parent)

        previewButton:SetSize(140, 24)

        previewButton:SetPoint('RIGHT', parent, 'RIGHT', -10, 0)

        previewButton:SetAlpha(0.7)



        local previewIcon = previewButton:CreateTexture(nil, 'BACKGROUND')

        previewIcon:SetTexture(EXUI.const.textures.frame.previewIcon)

        previewIcon:SetSize(40 * 15 / 24, 15)

        previewIcon:SetPoint('RIGHT')



        local previewText = previewButton:CreateFontString(nil, 'OVERLAY')

        previewText:SetFont(EXFrames.assets.font.default(), 11, 'OUTLINE')

        previewText:SetText('Toggle Preview')

        previewText:SetWidth(0)

        previewText:SetPoint('RIGHT', previewIcon, 'LEFT', -5, 0)

        previewText:SetJustifyH('RIGHT')



        previewButton:SetScript('OnEnter', function()

            previewButton:SetAlpha(1)

        end)

        previewButton:SetScript('OnLeave', function()

            previewButton:SetAlpha(0.7)

        end)



        previewButton:SetScript('OnClick', function()

            core:TogglePreview()

        end)



        self.previewButton = previewButton

    else

        self.previewButton:SetParent(parent)

        self.previewButton:ClearAllPoints()

        self.previewButton:SetPoint('RIGHT', parent, 'RIGHT', -10, 0)

    end

end



core.UpdatePreviewButton = function(self)

    local button = self.previewButton

    if not button then

        return

    end

    if preview.enabled then

        button:SetAlpha(1)

    else

        button:SetAlpha(0.7)

    end

end



core.TogglePreview = function(self)

    local displayID = optionsFields.currItemID

    if not displayID then

        return

    end

    if self.previewDisplayID ~= displayID then

        preview:SetEnabled(false)

        self.previewDisplayID = displayID

    end

    preview:SetActiveDisplay(displayID)

    preview:SetEnabled(not preview.enabled)

    self:UpdatePreviewButton()

end



core.UpdateOptionsChrome = function(self, optionsFieldsRef)

    self:TeardownOptionsChrome()

end



core.DuplicateDisplay = function(self, displayID)

    local newID = EXUI.utils.generateRandomString(10)

    local db = data:GetDataByKey('resource-displays')

    db[newID] = EXUI.utils.deepCloneTable(db[displayID])

    db[newID].ID = newID

    db[newID].name = db[newID].name .. ' (Copy)'

    db[newID].createdAt = time()

    db[newID].XOff = (db[newID].XOff or 0) + 20

    db[newID].YOff = (db[newID].YOff or 0) - 20

    data:SetDataByKey('resource-displays', db)

    local display = db[newID]

    local frame = self:Create(display.resourceType)

    self.frames[newID] = frame

    frame.displayID = newID

    frame.db = display

    self:RefreshDisplayByID(newID)

    return newID

end



----------------------------


