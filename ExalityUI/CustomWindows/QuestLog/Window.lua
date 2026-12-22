---@class ExalityUI
local EXUI = select(2, ...)

---@class ExalityFrames
local EXFrames = EXUI.EXFrames

---@class ExalityFramesSmoothScrollFrame
local scrollConstruct = EXFrames:GetFrame('smooth-scroll-frame')

---@class ExalityFramesSimpleButton
local simpleButton = EXFrames:GetFrame('simple-button')

---@class EXUICustomWindows
local customWindows = EXUI:GetModule('custom-windows')

---@class EXUIQuestLogWindow
local questLog = EXUI:GetModule('quest-log-window')

questLog.enabled = false
questLog.isCreated = false
questLog.suppressHook = false
questLog.selectedQuestID = nil
-- Header title -> collapsed. Other addons (e.g. RXPGuides) expand all headers, so the list follows this instead.
questLog.collapsedHeaders = {}

local MAP_HEIGHT_DEFAULT = 533
local MAP_HEIGHT_MIN = 400
local MAP_HEIGHT_MAX = 1100
questLog.mapHeightDefault = MAP_HEIGHT_DEFAULT
questLog.mapHeightMin = MAP_HEIGHT_MIN
questLog.mapHeightMax = MAP_HEIGHT_MAX
local QUEST_WIDTH = 300
local DETAIL_WIDTH = 300
local GAP = 5
local PAD = 10
local HEADER_HEIGHT = 28
local CAMPAIGN_HEADER_HEIGHT = 51
local ROW_GAP = 4
local TITLE_SIZE = 13
local DETAIL_TITLE_SIZE = 16
local LINE_SIZE = 12
local REWARD_ROW_HEIGHT = 26
local REWARD_ROW_GAP = 4
local COMPLETE_GLOW_ALPHA = 0.25
local QUEST_ROW_PAD = 5
local QUEST_POI_SIZE = 20
local QUEST_ROW_MIN = QUEST_POI_SIZE + QUEST_ROW_PAD * 2
local LEVEL_TAG_HEIGHT = 14
local LEVEL_TAG_SIZE = 10
local LEVEL_TAG_BG_ALPHA = 0.2
local LEVEL_TAG_BORDER_ALPHA = 0.6
local TAG_BG_TEXTURE = [[Interface/Addons/ExalityUI/Assets/Images/Tag/bg.png]]
local TAG_BORDER_TEXTURE = [[Interface/Addons/ExalityUI/Assets/Images/Tag/border.png]]
local TAG_SHADOW = 7
local BINDING_COMMANDS = { 'TOGGLEWORLDMAP', 'TOGGLEQUESTLOG' }

local function MapHeight()
    local height = customWindows.Data:GetValue('QuestLogMapHeight')
    if (type(height) ~= 'number') then
        return MAP_HEIGHT_DEFAULT
    end
    if (height < MAP_HEIGHT_MIN) then
        return MAP_HEIGHT_MIN
    end
    if (height > MAP_HEIGHT_MAX) then
        return MAP_HEIGHT_MAX
    end
    return height
end

local function MapWidth()
    return math.floor(MapHeight() * 3 / 2 + 0.5)
end

local PANEL_MASK = [[Interface/Addons/ExalityUI/Assets/Images/Map/panel-bg.png]]
local COMPLETE_GLOW_TEXTURE = [[Interface/Addons/ExalityUI/Assets/Images/Map/completed-glow.png]]
local MAP_ZOOM_WHEEL_FACTOR = 1.15
local CLOSE_TEXTURE = [[Interface/Addons/ExalityUI/Assets/Images/Map/close-icon.png]]
local HOME_TEXTURE = [[Interface/Addons/ExalityUI/Assets/Images/Map/home-icon.png]]
local CAMPAIGN_MASK = [[Interface/Addons/ExalityUI/Assets/Images/Map/campaign-header.png]]
local SEARCH_TEXTURE = [[Interface/Addons/ExalityUI/Assets/Images/Talents/search-icon.png]]
local SEARCH_MASK = [[Interface/Addons/ExalityUI/Assets/Images/Talents/talent-mask.png]]
local SEARCH_ICON = 18
local SEARCH_BOX_WIDTH = 160
local SEARCH_GAP = 6
local SEARCH_COLLAPSED = SEARCH_ICON
local SEARCH_EXPANDED = SEARCH_ICON + SEARCH_GAP + SEARCH_BOX_WIDTH
local QUEST_COUNT_HEIGHT = 20
local QUEST_COUNT_SIZE = 10
local ABOVE_PANEL_GAP = 3

local ATLAS_W, ATLAS_H = 472, 329
local SLICE = 4
local RECTS = {
    eyeOff = { 1, 1, 52, 52 },
    eye = { 55, 5, 112, 48 },
    chevronUp = { 226, 14, 263, 39 },
    chevronDown = { 266, 15, 303, 40 },
    simpleBg = { 6, 117, 199, 140 },
    simpleBorderOff = { 6, 144, 199, 167 },
    simpleGlowOff = { 6, 171, 135, 194 },
    simpleGlowOn = { 6, 225, 135, 248 },
}

local hookedGlobals = {}

local function Theme()
    return EXUI.const.theme
end

local function FontPath()
    return EXFrames.assets.font.default()
end

local function IsReadable(value)
    if (value == nil) then
        return false
    end
    if (issecretvalue and issecretvalue(value)) then
        return false
    end
    if (canaccessvalue and not canaccessvalue(value)) then
        return false
    end
    return true
end

local function SameID(a, b)
    if (not IsReadable(a) or not IsReadable(b)) then
        return false
    end
    return a == b
end

local function SetLineText(fontString, text)
    local ok = pcall(fontString.SetText, fontString, text or '')
    if (not ok) then
        fontString:SetText('')
    end
end

local function StringHeight(fontString, fallback)
    local ok, height = pcall(fontString.GetStringHeight, fontString)
    if (ok and type(height) == 'number' and height > 1) then
        return height
    end
    return fallback
end

local function ApplyAtlas(tex, key, sliced)
    local rect = RECTS[key]
    if (not rect) then
        return
    end
    local left, top, right, bottom = rect[1], rect[2], rect[3], rect[4]
    tex:SetTexture(EXFrames.assets.textures.splitOptions.atlas)
    if (sliced and EXFrames.utils and EXFrames.utils.texture and EXFrames.utils.texture.applySlice) then
        EXFrames.utils.texture.applySlice(tex, SLICE, tex:GetParent(), Enum.UITextureSliceMode.Stretched)
    elseif (sliced) then
        tex:SetTextureSliceMargins(SLICE, SLICE, SLICE, SLICE)
        tex:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    end
    tex:SetTexCoord(left / ATLAS_W, (right + 1) / ATLAS_W, top / ATLAS_H, (bottom + 1) / ATLAS_H)
end

local function SetAtlasIcon(tex, key, height)
    ApplyAtlas(tex, key, false)
    local rect = RECTS[key]
    local sourceWidth = rect[3] - rect[1] + 1
    local sourceHeight = rect[4] - rect[2] + 1
    tex:SetSize(height * (sourceWidth / sourceHeight), height)
end

local OPEN_POINT = { 'TOPLEFT', 'TOPLEFT', 20, -150 }
local QUEST_BG_ALPHA = 0.88
local CANVAS_CORNER = 6

local function PanelMask(frame, slice)
    local mask = frame:CreateMaskTexture()
    mask:SetAllPoints()
    mask:SetTexture(PANEL_MASK, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
    if (slice) then
        mask:SetTextureSliceMargins(slice, slice, slice, slice)
        mask:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    end
    return mask
end

local function ApplyMapChrome(frame)
    local fill = frame:CreateTexture(nil, 'BACKGROUND')
    fill:SetAllPoints()
    fill:SetColorTexture(0, 0, 0, 1)
    fill:AddMaskTexture(PanelMask(frame, CANVAS_CORNER))
end

local function CreateCloseButton(parent, onClick)
    local theme = Theme()
    local close = CreateFrame('Button', nil, parent)
    close:SetSize(18, 18)
    close:SetFrameLevel(parent:GetFrameLevel() + 20)
    local icon = close:CreateTexture(nil, 'ARTWORK')
    icon:SetAllPoints()
    icon:SetTexture(CLOSE_TEXTURE)
    icon:SetVertexColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
    close:SetScript('OnEnter', function()
        icon:SetVertexColor(theme.dangerHover[1], theme.dangerHover[2], theme.dangerHover[3], 1)
    end)
    close:SetScript('OnLeave', function()
        icon:SetVertexColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
    end)
    close:SetScript('OnClick', onClick)
    return close
end

local function ApplyQuestChrome(frame)
    local theme = Theme()
    local fill = frame:CreateTexture(nil, 'BACKGROUND')
    fill:SetAllPoints()
    fill:SetColorTexture(theme.backgroundDeep[1], theme.backgroundDeep[2], theme.backgroundDeep[3], QUEST_BG_ALPHA)
    fill:AddMaskTexture(PanelMask(frame, CANVAS_CORNER))
end

local function AddPinLevel(manager, name, range)
    if (range == nil) then
        manager:AddFrameLevel(name)
    else
        manager:AddFrameLevel(name, range)
    end
end

local PROVIDER_MIXINS = {
    'MapExplorationDataProviderMixin',
    'MapHighlightDataProviderMixin',
    'WorldMap_EventOverlayDataProviderMixin',
    'QuestOfferDataProviderMixin',
    'BattlefieldFlagDataProviderMixin',
    'BonusObjectiveDataProviderMixin',
    'VehicleDataProviderMixin',
    'EncounterJournalDataProviderMixin',
    'FogOfWarDataProviderMixin',
    'DeathMapDataProviderMixin',
    'QuestBlobDataProviderMixin',
    'ScenarioDataProviderMixin',
    'VignetteDataProviderMixin',
    'QuestDataProviderMixin',
    'ContentTrackingDataProviderMixin',
    'InvasionDataProviderMixin',
    'GossipDataProviderMixin',
    'FlightPointDataProviderMixin',
    'PetTamerDataProviderMixin',
    'DigSiteDataProviderMixin',
    'GarrisonPlotDataProviderMixin',
    'DungeonEntranceDataProviderMixin',
    'DelveEntranceDataProviderMixin',
    'BannerDataProvider',
    'ContributionCollectorDataProviderMixin',
    'MapLinkDataProviderMixin',
    'SelectableGraveyardDataProviderMixin',
    'AreaPOIDataProviderMixin',
    'AreaPOIEventDataProviderMixin',
    'QuestSessionDataProviderMixin',
    'WaypointLocationDataProviderMixin',
    'DragonridingRaceDataProviderMixin',
    'SuperTrackWaypointDataProviderMixin',
    'NeighborhoodMapDataProviderMixin',
}

local function GuardCombatMethod(owner, methodName)
    if (not owner or type(owner[methodName]) ~= 'function') then
        return
    end
    local original = owner[methodName]
    local function guarded(self, ...)
        if (InCombatLockdown()) then
            return
        end
        return original(self, ...)
    end
    owner[methodName] = guarded
    for _, value in pairs(_G) do
        if (type(value) == 'table') then
            local ok, method = pcall(function()
                return value[methodName]
            end)
            if (ok and method == original) then
                value[methodName] = guarded
            end
        end
    end
end

local function AddProvider(canvas, mixin, configure)
    if (not mixin) then
        return
    end
    local ok, provider = pcall(CreateFromMixins, mixin)
    if (not ok or not provider) then
        return
    end
    if (configure) then
        pcall(configure, provider)
    end
    pcall(canvas.AddDataProvider, canvas, provider)
end

local function InstallPinLevels(canvas)
    local manager = canvas:GetPinFrameLevelsManager()
    if (not manager) then
        return
    end

    local names = {
        'PIN_FRAME_LEVEL_WOW_LABS_AREA',
        'PIN_FRAME_LEVEL_MAP_EXPLORATION',
        'PIN_FRAME_LEVEL_PLUNDERSTORM_CIRCLE',
        'PIN_FRAME_LEVEL_EVENT_OVERLAY',
        'PIN_FRAME_LEVEL_GARRISON_PLOT',
        'PIN_FRAME_LEVEL_FOG_OF_WAR',
        'PIN_FRAME_LEVEL_QUEST_BLOB',
        'PIN_FRAME_LEVEL_SCENARIO_BLOB',
        'PIN_FRAME_LEVEL_MAP_HIGHLIGHT',
    }
    for _, name in ipairs(names) do
        AddPinLevel(manager, name)
    end
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_DEBUG', 4)

    local afterDebug = {
        'PIN_FRAME_LEVEL_DIG_SITE',
        'PIN_FRAME_LEVEL_DUNGEON_ENTRANCE',
        'PIN_FRAME_LEVEL_DELVE_ENTRANCE',
        'PIN_FRAME_LEVEL_FLIGHT_POINT',
        'PIN_FRAME_LEVEL_NEIGHBORHOOD_MAP_OBJECTS',
        'PIN_FRAME_LEVEL_INVASION',
        'PIN_FRAME_LEVEL_PET_TAMER',
        'PIN_FRAME_LEVEL_SELECTABLE_GRAVEYARD',
        'PIN_FRAME_LEVEL_DRAGONRIDING_RACE',
        'PIN_FRAME_LEVEL_AREA_POI',
        'PIN_FRAME_LEVEL_GOSSIP',
        'PIN_FRAME_LEVEL_MAP_LINK',
        'PIN_FRAME_LEVEL_ENCOUNTER',
        'PIN_FRAME_LEVEL_CONTRIBUTION_COLLECTOR',
    }
    for _, name in ipairs(afterDebug) do
        AddPinLevel(manager, name)
    end

    AddPinLevel(manager, 'PIN_FRAME_LEVEL_VIGNETTE', 200)
    local offerRange = QuestOfferDataProviderMixin and QuestOfferDataProviderMixin.PIN_LEVEL_RANGE
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_QUEST_OFFER', offerRange)
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_SCENARIO')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_BONUS_OBJECTIVE')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_WORLD_QUEST', 500)
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_AREA_POI_EVENT')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_QUEST_PING')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_TRACKED_CONTENT')

    local questRange = 35
    if (C_QuestLog.GetMaxNumQuests) then
        local ok, maxQuests = pcall(C_QuestLog.GetMaxNumQuests)
        if (ok and type(maxQuests) == 'number') then
            questRange = maxQuests
        end
    end
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_ACTIVE_QUEST', questRange)
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_SUPER_TRACKED_CONTENT')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_SUPER_TRACKED_QUEST')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_VEHICLE_BELOW_GROUP_MEMBER')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_BATTLEFIELD_FLAG')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_WAYPOINT_LOCATION')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_GROUP_MEMBER')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_VEHICLE_ABOVE_GROUP_MEMBER')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_CORPSE')
    AddPinLevel(manager, 'PIN_FRAME_LEVEL_AREA_POI_BANNER')
end

local function InstallProviders(canvas)
    if (C_GameRules and C_GameRules.IsGameRuleActive(Enum.GameRule.MapPlunderstormCircle)) then
        AddProvider(canvas, PlunderstormCircleDataProviderMixin)
    end

    for _, name in ipairs(PROVIDER_MIXINS) do
        AddProvider(canvas, _G[name])
    end

    if (WoWLabsAreaDataProviderMixin and C_GameRules and C_GameRules.IsGameRuleActive(Enum.GameRule.PlunderstormAreaSelection)) then
        AddProvider(canvas, WoWLabsAreaDataProviderMixin)
    end

    AddProvider(canvas, AreaLabelDataProviderMixin)
    AddProvider(canvas, GroupMembersDataProviderMixin)
    AddProvider(canvas, WorldMap_WorldQuestDataProviderMixin, function(provider)
        provider:SetMatchWorldMapFilters(true)
        provider:SetUsesSpellEffect(true)
        provider:SetCheckBounties(true)
    end)
end

local function AddWidgetLine(tooltip, text)
    if (IsReadable(text)) then
        if (text == '') then
            return
        end
        pcall(GameTooltip_AddNormalLine, tooltip, text, true)
        return
    end
    if (issecretvalue and issecretvalue(text)) then
        pcall(GameTooltip_AddNormalLine, tooltip, text, true)
    end
end

local function AppendBulletLines(tooltip, lines)
    pcall(function()
        for _, line in ipairs(lines) do
            AddWidgetLine(tooltip, line)
        end
    end)
end

local function AppendOneWidget(tooltip, widget, vis)
    local widgetID = widget.widgetID
    local widgetType = widget.widgetType
    if (widgetType == vis.TextWithState) then
        local infoOk, info = pcall(C_UIWidgetManager.GetTextWithStateWidgetVisualizationInfo, widgetID)
        if (infoOk and info) then
            AddWidgetLine(tooltip, info.text)
        end
    elseif (widgetType == vis.TextWithSubtext) then
        local infoOk, info = pcall(C_UIWidgetManager.GetTextWithSubtextWidgetVisualizationInfo, widgetID)
        if (infoOk and info) then
            AddWidgetLine(tooltip, info.text)
            AddWidgetLine(tooltip, info.subText)
        end
    elseif (widgetType == vis.IconAndText) then
        local infoOk, info = pcall(C_UIWidgetManager.GetIconAndTextWidgetVisualizationInfo, widgetID)
        if (infoOk and info) then
            AddWidgetLine(tooltip, info.text)
        end
    elseif (widgetType == vis.BulletTextList) then
        local infoOk, info = pcall(C_UIWidgetManager.GetBulletTextListWidgetVisualizationInfo, widgetID)
        if (infoOk and info) then
            AppendBulletLines(tooltip, info.lines)
        end
    end
end

local function TooltipOwnerIsOurMap(tooltip)
    local canvas = questLog.canvas
    if (not canvas or not tooltip or not tooltip.GetOwner) then
        return false
    end
    local ok, owner = pcall(tooltip.GetOwner, tooltip)
    if (not ok or not owner) then
        return false
    end
    if (owner == canvas) then
        return true
    end
    if (owner.GetMap) then
        local mapOk, map = pcall(owner.GetMap, owner)
        if (mapOk and map == canvas) then
            return true
        end
    end
    local parent = owner
    for _ = 1, 15 do
        if (not parent.GetParent) then
            return false
        end
        local parentOk, nextParent = pcall(parent.GetParent, parent)
        if (not parentOk or not nextParent) then
            return false
        end
        if (nextParent == canvas) then
            return true
        end
        parent = nextParent
    end
    return false
end

local function AppendWidgetLines(tooltip, widgetSetID)
    if (tooltip.widgetContainer) then
        tooltip.widgetContainer:Hide()
    end
    if (not IsReadable(widgetSetID) or not C_UIWidgetManager or not C_UIWidgetManager.GetAllWidgetsBySetID) then
        return
    end
    local ok, widgets = pcall(C_UIWidgetManager.GetAllWidgetsBySetID, widgetSetID)
    if (not ok or not IsReadable(widgets)) then
        return
    end
    local vis = Enum and Enum.UIWidgetVisualizationType
    if (not vis) then
        return
    end
    pcall(function()
        for _, widget in ipairs(widgets) do
            pcall(AppendOneWidget, tooltip, widget, vis)
        end
    end)
end

local function InstallWidgetTooltip()
    if (questLog.widgetTooltipWrapped or type(GameTooltip_AddWidgetSet) ~= 'function') then
        return
    end
    questLog.widgetTooltipWrapped = true
    local original = GameTooltip_AddWidgetSet
    GameTooltip_AddWidgetSet = function(tooltip, widgetSetID, verticalPadding)
        if (TooltipOwnerIsOurMap(tooltip)) then
            pcall(AppendWidgetLines, tooltip, widgetSetID)
            return
        end
        return original(tooltip, widgetSetID, verticalPadding)
    end
end

-- Map art files are padded to a power of two.
local function InsetTexCoords(size)
    local pixels = Round(size)
    local fileSize = 16
    while (fileSize < pixels) do
        fileSize = fileSize * 2
    end
    return 0.5 / fileSize, (pixels - 0.5) / fileSize
end

-- Masked map art samples past its edges and shows seams, so clamp it, skip mipmaps and inset it by half a texel.
-- Blizzard loads both the map tiles and the explored areas as TRILINEAR.
local function SetMapArtTexture(texture, asset, wrapHorizontal, wrapVertical, filter)
    if (filter == 'TRILINEAR') then
        local left, right = InsetTexCoords(texture:GetWidth())
        local top, bottom = InsetTexCoords(texture:GetHeight())
        texture:SetTexCoord(left, right, top, bottom)
        wrapHorizontal, wrapVertical, filter = 'CLAMP', 'CLAMP', 'LINEAR'
    end
    return texture.exuiSetTexture(texture, asset, wrapHorizontal, wrapVertical, filter)
end

questLog.CreateMap = function(self, host)
    local canvas = CreateFrame('Frame', nil, host)
    canvas:SetAllPoints()
    canvas:Hide()
    self.canvas = canvas

    local border = CreateFrame('Frame', nil, canvas)
    border:SetAllPoints()
    border:EnableMouse(false)
    border:EnableMouseWheel(false)
    canvas.BorderFrame = border

    local scroll = CreateFrame('ScrollFrame', nil, canvas, 'MapCanvasFrameScrollContainerTemplate')
    canvas.ScrollContainer = canvas.ScrollContainer or scroll
    scroll:ClearAllPoints()
    scroll:SetAllPoints(canvas)
    scroll:HookScript('OnMouseDown', function(self, button)
        if (button == 'LeftButton' and not (self.CanPan and self:CanPan())) then
            self.windowDragWatch = true
        end
    end)
    scroll:HookScript('OnMouseUp', function(self, button)
        if (button ~= 'LeftButton') then
            return
        end
        self.windowDragWatch = false
        if (self.draggingWindow) then
            self.draggingWindow = false
            if (questLog.window) then
                questLog.window:StopMovingOrSizing()
            end
        end
    end)
    scroll:HookScript('OnUpdate', function(self)
        local info = self.mouseButtonInfo and self.mouseButtonInfo.LeftButton
        if (self.draggingWindow) then
            if (not IsMouseButtonDown('LeftButton')) then
                self.draggingWindow = false
                self.windowDragWatch = false
                if (info) then
                    info.down = false
                end
                if (questLog.window) then
                    questLog.window:StopMovingOrSizing()
                end
            end
            return
        end
        if (not self.windowDragWatch or not info or not info.down) then
            return
        end
        if ((self.CanPan and self:CanPan()) or not IsMouseButtonDown('LeftButton')) then
            self.windowDragWatch = false
            return
        end
        local x, y = self:GetCursorPosition()
        if (not self:WouldCursorPositionBeClick('LeftButton', x, y) and questLog.window) then
            self.windowDragWatch = false
            self.draggingWindow = true
            questLog.window:StartMoving()
        end
    end)

    Mixin(canvas, MapCanvasMixin)
    canvas:OnLoad()
    if (not questLog.pinCombatGuarded) then
        questLog.pinCombatGuarded = true
        GuardCombatMethod(MapCanvasPinMixin, 'CheckMouseButtonPassthrough')
        GuardCombatMethod(SuperTrackablePinMixin, 'UpdateMousePropagation')
    end

    canvas:SetScript('OnEvent', function(self, event, ...)
        MapCanvasMixin.OnEvent(self, event, ...)
    end)
    canvas:SetScript('OnUpdate', function(self)
        MapCanvasMixin.OnUpdate(self)
    end)
    canvas:SetScript('OnShow', function(self)
        MapCanvasMixin.OnShow(self)
    end)
    canvas:SetScript('OnHide', function(self)
        MapCanvasMixin.OnHide(self)
    end)
    canvas:SetScript('OnSizeChanged', function(self)
        if (self.OnFrameSizeChanged) then
            self:OnFrameSizeChanged()
        end
    end)

    canvas.SetMapID = function(self, mapID)
        if (mapID and C_QuestLog.SetMapForQuestPOIs) then
            pcall(C_QuestLog.SetMapForQuestPOIs, mapID)
        end
        MapCanvasMixin.SetMapID(self, mapID)
        questLog:UpdateReturnButton()
    end

    canvas.OnMapChanged = function(self)
        MapCanvasMixin.OnMapChanged(self)
    end

    canvas.AcquirePin = function(self, pinTemplate, ...)
        local pin = MapCanvasMixin.AcquirePin(self, pinTemplate, ...)
        if (pinTemplate == 'QuestPinTemplate' and pin and not pin.exuiClickHooked) then
            pin.exuiClickHooked = true
            hooksecurefunc(pin, 'OnMouseClickAction', function(clicked, button)
                questLog:OnQuestPinClick(clicked, button)
            end)
        end
        return pin
    end

    canvas.AddMaskableTexture = function(self, texture)
        MapCanvasMixin.AddMaskableTexture(self, texture)
        if (not texture.exuiSetTexture) then
            texture.exuiSetTexture = texture.SetTexture
            texture.SetTexture = SetMapArtTexture
        end
    end

    -- Mask slices scale with the zoomed textures, so counter the zoom to keep the corner size fixed.
    canvas.OnCanvasScaleChanged = function(self)
        MapCanvasMixin.OnCanvasScaleChanged(self)
        local corner = CANVAS_CORNER / self.ScrollContainer:GetCanvasScale()
        self:GetMaskTexture():SetTextureSliceMargins(corner, corner, corner, corner)
    end

    canvas:SetShouldZoomInOnClick(false)
    canvas:SetShouldPanOnClick(false)
    canvas:SetShouldNavigateOnClick(true)
    canvas:SetShouldZoomInstantly(true)

    scroll:SetScalingMode('SCALING_MODE_LINEAR')
    scroll.normalizedZoomLerpAmount = 0.2
    scroll.normalizedPanXLerpAmount = 0.2
    scroll.normalizedPanYLerpAmount = 0.2
    if (MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_NONE) then
        scroll:SetMouseWheelZoomMode(MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_NONE)
    end
    scroll:SetScript('OnMouseWheel', function(self, delta)
        if (not self:HasZoomLevels() or not delta or delta == 0) then
            return
        end
        local currentScale = self:GetCanvasScale()
        local minScale = self:GetScaleForMinZoom()
        local maxScale = self:GetScaleForMaxZoom()
        local nextScale = Clamp((self.targetScale or currentScale) * (MAP_ZOOM_WHEEL_FACTOR ^ delta), minScale, maxScale)
        if (nextScale == (self.targetScale or currentScale)) then
            return
        end

        local cursorX, cursorY = self:GetCursorPosition()
        local childLeft = self.Child and self.Child:GetLeft()
        local childTop = self.Child and self.Child:GetTop()
        if (not cursorX or not childLeft or not childTop or currentScale == 0) then
            self:SetZoomTarget(nextScale)
            return
        end

        local normalizedCursorX = self:NormalizeHorizontalSize(cursorX / currentScale - childLeft)
        local normalizedCursorY = self:NormalizeVerticalSize(childTop - cursorY / currentScale)
        local scaleRatio = currentScale / nextScale
        local panX = Lerp(normalizedCursorX, self:GetCurrentScrollX() or 0.5, scaleRatio)
        local panY = Lerp(normalizedCursorY, self:GetCurrentScrollY() or 0.5, scaleRatio)
        local minX, maxX, minY, maxY = self:CalculateScrollExtentsAtScale(nextScale)
        self:SetZoomTarget(nextScale)
        self:SetPanTarget(Clamp(panX, minX, maxX), Clamp(panY, minY, maxY))
    end)

    InstallPinLevels(canvas)
    InstallProviders(canvas)

    -- Mask before the first SetMapID so detail tiles pick it up.
    local mask = scroll:CreateMaskTexture()
    mask:SetAllPoints(scroll)
    mask:SetTexture(PANEL_MASK, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
    mask:SetTextureSliceMargins(CANVAS_CORNER, CANVAS_CORNER, CANVAS_CORNER, CANVAS_CORNER)
    mask:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    canvas:SetMaskTexture(mask)
    canvas:SetUseMaskTexture(true)

    canvas:Hide()
    self.canvas = canvas
    InstallWidgetTooltip()
end

local function HandyNotesProvider()
    local addon = _G.HandyNotes
    if (type(addon) ~= 'table') then
        return nil
    end
    return addon.WorldMapDataProvider
end

questLog.AttachHandyNotes = function(self)
    local provider = HandyNotesProvider()
    local canvas = self.canvas
    if (not provider or not canvas or not canvas.AddDataProvider) then
        return
    end
    local owner = provider.GetMap and provider:GetMap()
    if (owner == canvas) then
        return
    end
    if (owner and owner.RemoveDataProvider) then
        self.handyNotesRestore = (owner == WorldMapFrame)
        local removed = pcall(owner.RemoveDataProvider, owner, provider)
        if (not removed) then
            return
        end
    else
        self.handyNotesRestore = false
    end
    local added = pcall(canvas.AddDataProvider, canvas, provider)
    if (added and provider.RefreshAllData) then
        pcall(provider.RefreshAllData, provider)
    end
end

questLog.DetachHandyNotes = function(self)
    local provider = HandyNotesProvider()
    local canvas = self.canvas
    if (provider and canvas and canvas.RemoveDataProvider and provider.GetMap and provider:GetMap() == canvas) then
        pcall(canvas.RemoveDataProvider, canvas, provider)
    end
    if (self.handyNotesRestore and provider and WorldMapFrame and WorldMapFrame.AddDataProvider) then
        local onBlizzard = WorldMapFrame.dataProviders and WorldMapFrame.dataProviders[provider]
        if (not onBlizzard) then
            pcall(WorldMapFrame.AddDataProvider, WorldMapFrame, provider)
        end
    end
    self.handyNotesRestore = false
end

-- Questie ships a HereBeDragons fork with its own provider and pin template. Newer versions keep it
-- as a QuestieLoader module instead of a LibStub library.
-- Its RefreshAllData skips work while the map ID is unchanged, so moving it needs forceUpdate.
local PIN_LIBS = {
    { key = 'hbd',     lib = 'HereBeDragons-Pins-2.0',        template = 'HereBeDragonsPinsTemplate' },
    { key = 'questie', lib = 'HereBeDragonsQuestie-Pins-2.0', template = 'HereBeDragonsPinsTemplateQuestie', questieModule = 'HBDPins', forceUpdate = true },
}

local function PinLib(spec)
    if (spec.questieModule and type(QuestieLoader) == 'table' and type(QuestieLoader._modules) == 'table') then
        local module = QuestieLoader._modules[spec.questieModule]
        if (type(module) == 'table' and module.worldmapProvider) then
            return module
        end
    end
    if (not LibStub) then
        return nil
    end
    local ok, lib = pcall(LibStub, spec.lib, true)
    if (not ok or type(lib) ~= 'table') then
        return nil
    end
    return lib
end

local function PinTemplate(spec, lib)
    return (lib and lib.worldmapPinTemplate) or spec.template
end

local function RefreshPinProvider(spec, provider)
    if (spec.forceUpdate) then
        provider.forceUpdate = true
    end
    if (provider.RefreshAllData) then
        pcall(provider.RefreshAllData, provider)
    end
end

local function RestorePinPool(state, pool)
    if (state.createFunc) then
        pool.createFunc = state.createFunc
        pool.creationFunc = state.createFunc
        pool.parent = state.poolParent
        state.createFunc = nil
        state.poolParent = nil
    end
end

questLog.AttachPinLib = function(self, spec)
    local lib = PinLib(spec)
    local canvas = self.canvas
    local provider = lib and lib.worldmapProvider
    local pool = lib and lib.worldmapPinsPool
    if (not provider or not pool or not canvas or not canvas.AddDataProvider or not canvas.GetCanvas) then
        return
    end
    local pinParent = canvas:GetCanvas()
    if (not pinParent) then
        return
    end
    self.pinLibState = self.pinLibState or {}
    local state = self.pinLibState[spec.key] or {}
    self.pinLibState[spec.key] = state

    if (not state.createFunc) then
        state.createFunc = pool.createFunc
        state.poolParent = pool.parent
    end
    local original = state.createFunc
    pool.parent = pinParent
    pool.createFunc = function()
        local frame = original()
        local parent = questLog.canvas and questLog.canvas.GetCanvas and questLog.canvas:GetCanvas()
        if (frame and parent) then
            frame:SetParent(parent)
        end
        return frame
    end
    pool.creationFunc = pool.createFunc
    local template = PinTemplate(spec, lib)
    canvas.pinPools[template] = pool

    local owner = provider.GetMap and provider:GetMap()
    if (owner == canvas) then
        RefreshPinProvider(spec, provider)
        return
    end
    if (owner and owner.RemoveDataProvider) then
        state.restore = (owner == WorldMapFrame)
        local removed = pcall(owner.RemoveDataProvider, owner, provider)
        if (not removed) then
            RestorePinPool(state, pool)
            canvas.pinPools[template] = nil
            return
        end
    else
        state.restore = false
    end
    local added = pcall(canvas.AddDataProvider, canvas, provider)
    if (added) then
        RefreshPinProvider(spec, provider)
    end
end

questLog.DetachPinLib = function(self, spec)
    local lib = PinLib(spec)
    local canvas = self.canvas
    local provider = lib and lib.worldmapProvider
    local pool = lib and lib.worldmapPinsPool
    local state = self.pinLibState and self.pinLibState[spec.key]
    if (provider and canvas and canvas.RemoveDataProvider and provider.GetMap and provider:GetMap() == canvas) then
        pcall(canvas.RemoveDataProvider, canvas, provider)
    end
    if (canvas and canvas.pinPools) then
        canvas.pinPools[PinTemplate(spec, lib)] = nil
    end
    if (not state) then
        return
    end
    if (pool) then
        RestorePinPool(state, pool)
    end
    if (state.restore and provider and WorldMapFrame and WorldMapFrame.AddDataProvider) then
        local onBlizzard = WorldMapFrame.dataProviders and WorldMapFrame.dataProviders[provider]
        if (not onBlizzard) then
            pcall(WorldMapFrame.AddDataProvider, WorldMapFrame, provider)
        end
        if (WorldMapFrame:IsShown()) then
            RefreshPinProvider(spec, provider)
        elseif (spec.forceUpdate) then
            provider.forceUpdate = true
        end
    end
    state.restore = false
end

questLog.AttachHereBeDragons = function(self)
    for _, spec in ipairs(PIN_LIBS) do
        self:AttachPinLib(spec)
    end
end

questLog.DetachHereBeDragons = function(self)
    for _, spec in ipairs(PIN_LIBS) do
        self:DetachPinLib(spec)
    end
end

local function QuestMapID(questID)
    if (type(GetQuestUiMapID) == 'function') then
        local ok, mapID = pcall(GetQuestUiMapID, questID)
        if (ok and IsReadable(mapID) and mapID ~= 0) then
            return mapID
        end
    end
    if (C_QuestLog.GetNextWaypoint) then
        local ok, mapID = pcall(C_QuestLog.GetNextWaypoint, questID)
        if (ok and IsReadable(mapID) and mapID ~= 0) then
            return mapID
        end
    end
end

questLog.UpdateReturnButton = function(self)
    local button = self.returnButton
    if (not button) then
        return
    end
    local viewing = nil
    if (self.canvas and self.canvas.GetMapID) then
        viewing = self.canvas:GetMapID()
    end
    local here = self:PlayerMapID()
    local away = IsReadable(viewing) and IsReadable(here) and here ~= 0 and not SameID(viewing, here)
    button:SetShown(away and true or false)
end

questLog.ShowMap = function(self, mapID)
    if (not self.canvas or not mapID) then
        return
    end
    self.canvas:SetMapID(mapID)
end

questLog.PlayerMapID = function(self)
    if (MapUtil and MapUtil.GetDisplayableMapForPlayer) then
        local mapID = MapUtil.GetDisplayableMapForPlayer()
        if (IsReadable(mapID) and mapID ~= 0) then
            return mapID
        end
    end
    if (C_Map.GetBestMapForUnit) then
        return C_Map.GetBestMapForUnit('player')
    end
end

-- Records the player's map; returns it only when it differs from the last one seen.
questLog.TrackPlayerMap = function(self)
    local mapID = self:PlayerMapID()
    if (not IsReadable(mapID) or mapID == 0 or SameID(mapID, self.playerMapID)) then
        return nil
    end
    self.playerMapID = mapID
    return mapID
end

questLog.ApplyPendingMap = function(self, resetToPlayer)
    local mapID = self.pendingMapID
    self.pendingMapID = nil
    local moved = self:TrackPlayerMap()
    if (not mapID) then
        if (not resetToPlayer and self.canvas and self.canvas.mapID and not moved) then
            return
        end
        mapID = moved or self:PlayerMapID()
    end
    self:ShowMap(mapID)
end

questLog.FollowPlayerMap = function(self)
    self:TrackPlayerMap()
    self:UpdateReturnButton()
end

questLog.PingQuest = function(self, questID)
    if (not questID or not EventRegistry) then
        return
    end
    C_Timer.After(0, function()
        if (questLog.window and questLog.window:IsShown() and SameID(questLog.selectedQuestID, questID)) then
            EventRegistry:TriggerEvent('MapCanvas.PingQuestID', questID)
        end
    end)
end

local function HookGlobal(name)
    local target = _G[name]
    if (type(target) ~= 'function' or hookedGlobals[name] == target) then
        return
    end
    hooksecurefunc(name, function(...)
        questLog:OnBlizzardOpen(...)
    end)
    hookedGlobals[name] = target
end

questLog.InstallHooks = function(self)
    if (not C_AddOns.IsAddOnLoaded('Blizzard_WorldMap')) then
        return
    end
    HookGlobal('ToggleWorldMap')
    HookGlobal('ToggleQuestLog')
    HookGlobal('OpenWorldMap')
    HookGlobal('OpenQuestLog')
end

questLog.OnBlizzardOpen = function(self, mapID)
    if (not self.enabled or self.suppressHook) then
        return
    end
    if (InCombatLockdown() and WorldMapFrame and WorldMapFrame:IsShown()) then
        return
    end
    if (IsReadable(mapID) and mapID ~= 0) then
        self.pendingMapID = mapID
    end
    self:Show()
end

questLog.HideBlizzardMap = function(self)
    if (InCombatLockdown() or self.suppressHook) then
        return
    end
    if (WorldMapFrame and WorldMapFrame:IsShown()) then
        self.suppressHook = true
        HideUIPanel(WorldMapFrame)
        self.suppressHook = false
    end
end

questLog.EnsureBindingButton = function(self)
    if (self.bindingButton) then
        return
    end
    local button = CreateFrame('Button', 'EXUIQuestLogBindingButton', UIParent)
    button:SetSize(1, 1)
    button:SetPoint('TOPLEFT', UIParent, 'TOPLEFT', 0, 0)
    button:SetAlpha(0)
    button:EnableMouse(false)
    button:SetScript('OnClick', function()
        questLog:Toggle()
    end)
    button:Show()
    self.bindingButton = button
end

questLog.ApplyBindings = function(self)
    if (not self.bindingButton) then
        return
    end
    if (InCombatLockdown()) then
        self.bindingsDirty = true
        return
    end
    self.bindingsDirty = false
    ClearOverrideBindings(self.bindingButton)
    if (not self.enabled) then
        return
    end
    for _, command in ipairs(BINDING_COMMANDS) do
        local keys = { GetBindingKey(command) }
        for _, key in ipairs(keys) do
            if (key) then
                SetOverrideBindingClick(self.bindingButton, true, key, 'EXUIQuestLogBindingButton')
            end
        end
    end
end

questLog.ShouldShowQuest = function(self, info)
    if (info.isHidden or info.isInternalOnly or info.isTask) then
        return false
    end
    if (info.isBounty) then
        local ok, complete = pcall(C_QuestLog.IsComplete, info.questID)
        if (not ok or not IsReadable(complete)) then
            return true
        end
        return complete and true or false
    end
    return true
end

local IsCampaignHeader

local function HeaderKey(info)
    if (info and IsReadable(info.title)) then
        return info.title
    end
end

local function IsHeaderCollapsed(info)
    local key = HeaderKey(info)
    local collapsed = key and questLog.collapsedHeaders[key]
    if (collapsed ~= nil) then
        return collapsed
    end
    return info.isCollapsed and true or false
end

questLog.SetHeaderCollapsed = function(self, info, collapsed)
    local key = HeaderKey(info)
    if (key) then
        self.collapsedHeaders[key] = collapsed
    end
    if (collapsed) then
        CollapseQuestHeader(info.questLogIndex)
    else
        ExpandQuestHeader(info.questLogIndex)
    end
end

local function ContainsText(value, text)
    return IsReadable(value) and type(value) == 'string' and value:lower():find(text, 1, true) ~= nil
end

local function QuestMatchesSearch(info, text)
    if (ContainsText(info.title, text)) then
        return true
    end
    local ok, objectives = pcall(C_QuestLog.GetQuestObjectives, info.questID)
    if (ok and objectives and IsReadable(objectives)) then
        for _, objective in ipairs(objectives) do
            if (ContainsText(objective.text, text)) then
                return true
            end
        end
    end
    local textOk, _, logText = pcall(GetQuestLogQuestText, info.questLogIndex)
    return textOk and ContainsText(logText, text)
end

questLog.SetSearchText = function(self, text)
    local value = text and strtrim(text) or ''
    value = value ~= '' and value:lower() or nil
    if (value == self.searchText) then
        return
    end
    self.searchText = value
    self:Refresh()
end

questLog.BuildEntries = function(self)
    local entries = {}
    local numEntries = C_QuestLog.GetNumQuestLogEntries()
    local pendingHeader = nil
    local pendingIndex = nil
    local headerShown = false
    local search = self.searchText

    local function FlushHeader()
        if (pendingHeader and not headerShown and not search and IsCampaignHeader(pendingHeader)) then
            entries[#entries + 1] = { info = pendingHeader, isHeader = true, logIndex = pendingIndex }
        end
        pendingHeader = nil
        pendingIndex = nil
        headerShown = false
    end

    for index = 1, numEntries do
        local info = C_QuestLog.GetInfo(index)
        if (info and info.isHeader) then
            FlushHeader()
            pendingHeader = info
            pendingIndex = index
        elseif (info and pendingHeader and self:ShouldShowQuest(info) and (not search or QuestMatchesSearch(info, search))) then
            if (not headerShown) then
                entries[#entries + 1] = { info = pendingHeader, isHeader = true, logIndex = pendingIndex }
                headerShown = true
            end
            if (search or not IsHeaderCollapsed(pendingHeader)) then
                entries[#entries + 1] = { info = info, isHeader = false }
            end
        end
    end

    FlushHeader()
    return entries
end

IsCampaignHeader = function(info)
    if (not info or not info.isHeader or info.useMinimalHeader) then
        return false
    end
    if (Enum and Enum.QuestClassification and info.questClassification == Enum.QuestClassification.Campaign) then
        return info.campaignID ~= nil
    end
    return info.campaignID ~= nil and info.campaignID ~= 0
end

local function CampaignObject(info)
    local campaignID = info and info.campaignID
    if (campaignID == nil) then
        return nil
    end
    if (CampaignCache and CampaignCache.Get) then
        local ok, campaign = pcall(CampaignCache.Get, CampaignCache, campaignID)
        if (ok and campaign) then
            return campaign
        end
    end
    if (C_CampaignInfo and C_CampaignInfo.GetCampaignInfo) then
        local ok, campaignInfo = pcall(C_CampaignInfo.GetCampaignInfo, campaignID)
        if (ok and campaignInfo) then
            campaignInfo.campaignID = campaignID
            return campaignInfo
        end
    end
end

local function QuestComplete(questID)
    local ok, isComplete = pcall(C_QuestLog.IsComplete, questID)
    return ok and IsReadable(isComplete) and isComplete and true or false
end

local function QuestWatched(questID)
    local ok, watchType = pcall(C_QuestLog.GetQuestWatchType, questID)
    return ok and IsReadable(watchType) and true or false
end

local function QuestLevel(info)
    local level = info and info.level
    if (EXUI.IsForever() and IsReadable(level) and level > 0) then
        return level
    end
end

local function QuestTitleText(info)
    local title = info and info.title
    local level = QuestLevel(info)
    if (level and IsReadable(title)) then
        return string.format('[%s] %s', level, title)
    end
    return title
end

local function QuestDifficultyColor(questID)
    local r, g, b = 1, 0.82, 0
    if (C_PlayerInfo and C_PlayerInfo.GetContentDifficultyQuestForPlayer and GetDifficultyColor) then
        local ok, difficulty = pcall(C_PlayerInfo.GetContentDifficultyQuestForPlayer, questID)
        if (ok and IsReadable(difficulty)) then
            local colorOk, color = pcall(GetDifficultyColor, difficulty)
            if (colorOk and color and IsReadable(color.r) and IsReadable(color.g) and IsReadable(color.b)) then
                r, g, b = color.r, color.g, color.b
            end
        end
    end
    return r, g, b
end

local function ApplyQuestTitleColor(fontString, questID)
    fontString:SetTextColor(QuestDifficultyColor(questID))
end

local function QuestPOIStyle(questID)
    if (not POIButtonUtil or not POIButtonUtil.Style) then
        return nil
    end
    if (C_QuestLog.IsWorldQuest) then
        local ok, isWorld = pcall(C_QuestLog.IsWorldQuest, questID)
        if (ok and IsReadable(isWorld) and isWorld and POIButtonUtil.Style.WorldQuest) then
            return POIButtonUtil.Style.WorldQuest
        end
    end
    if (QuestComplete(questID)) then
        return POIButtonUtil.Style.QuestComplete
    end
    return POIButtonUtil.Style.QuestInProgress
end

questLog.EnsurePOIPool = function(self)
    if (self.poiPool or not POIButtonUtil) then
        return
    end
    local template = 'ObjectiveTrackerPOIButtonTemplate'
    if (C_XMLUtil and C_XMLUtil.GetTemplateInfo and not C_XMLUtil.GetTemplateInfo(template)) then
        template = 'POIButtonTemplate'
    end
    if (C_XMLUtil and C_XMLUtil.GetTemplateInfo and not C_XMLUtil.GetTemplateInfo(template)) then
        return
    end
    local ok, pool = pcall(CreateFramePool, 'Button', UIParent, template)
    if (ok) then
        self.poiPool = pool
    end
end

questLog.ReleasePOI = function(self, row)
    if (row.poiButton and self.poiPool) then
        self.poiPool:Release(row.poiButton)
    end
    row.poiButton = nil
    row.poiQuestID = nil
    row.poiStyle = nil
end

questLog.AttachPOI = function(self, row, questID, style, selected)
    if (not style) then
        self:ReleasePOI(row)
        return
    end
    self:EnsurePOIPool()
    if (not self.poiPool) then
        return
    end
    if (row.poiButton and SameID(row.poiQuestID, questID)) then
        if (row.poiStyle ~= style) then
            row.poiButton:SetStyle(style)
            row.poiStyle = style
        end
        row.poiButton:SetSelected(selected)
        row.poiButton:UpdateButtonStyle()
        row.poiButton:Show()
        return
    end

    self:ReleasePOI(row)
    local poi = self.poiPool:Acquire()
    poi:SetParent(row)
    poi:SetFrameLevel(row:GetFrameLevel() + 2)
    poi:ClearAllPoints()
    poi:SetPoint('TOPLEFT', row, 'TOPLEFT', 4, -QUEST_ROW_PAD)
    poi:SetQuestID(questID)
    poi:SetStyle(style)
    poi:SetSelected(selected)
    if (style == POIButtonUtil.Style.WorldQuest and poi.SetPingWorldMap) then
        poi:SetPingWorldMap(true)
    end
    poi:UpdateButtonStyle()
    poi:Show()
    row.poiButton = poi
    row.poiQuestID = questID
    row.poiStyle = style
end

questLog.ToggleWatch = function(self, questID)
    questID = questID or self.selectedQuestID
    if (not questID) then
        return
    end
    if (C_QuestLog.GetQuestWatchType(questID)) then
        if (QuestUtil and QuestUtil.CanRemoveQuestWatch and not QuestUtil.CanRemoveQuestWatch()) then
            return
        end
        C_QuestLog.RemoveQuestWatch(questID)
    else
        local maxWatches = Constants and Constants.QuestWatchConsts and Constants.QuestWatchConsts.MAX_QUEST_WATCHES
        local count = C_QuestLog.GetNumQuestWatches()
        if (maxWatches and IsReadable(count) and count >= maxWatches) then
            if (UIErrorsFrame and OBJECTIVES_WATCH_TOO_MANY) then
                UIErrorsFrame:AddMessage(OBJECTIVES_WATCH_TOO_MANY, 1, 0.1, 0.1)
            end
            return
        end
        C_QuestLog.AddQuestWatch(questID)
    end
end

local function ConfigureHeader(row)
    row:SetHeight(HEADER_HEIGHT)

    local bg = row:CreateTexture(nil, 'BACKGROUND')
    bg:SetAllPoints()
    row.bg = bg

    local glow = row:CreateTexture(nil, 'ARTWORK')
    glow:SetAllPoints()
    glow:SetAlpha(0.65)
    glow:Hide()
    row.glow = glow

    local border = row:CreateTexture(nil, 'OVERLAY')
    border:SetAllPoints()
    row.border = border

    local art = row:CreateTexture(nil, 'BACKGROUND', nil, 1)
    art:SetAllPoints()
    art:Hide()
    row.campaignArt = art

    local mask = row:CreateMaskTexture()
    mask:SetAllPoints(art)
    mask:SetTexture(CAMPAIGN_MASK, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
    row.campaignMask = mask
    art:AddMaskTexture(mask)

    local title = row:CreateFontString(nil, 'OVERLAY')
    title:SetFont(FontPath(), TITLE_SIZE, 'OUTLINE')
    title:SetJustifyH('LEFT')
    title:SetWordWrap(false)
    row.label = title

    local progress = row:CreateFontString(nil, 'OVERLAY')
    progress:SetFont(FontPath(), LINE_SIZE, 'OUTLINE')
    progress:SetJustifyH('LEFT')
    progress:SetWordWrap(false)
    progress:Hide()
    row.progress = progress

    local nextObjective = CreateFrame('Button', nil, row)
    nextObjective:Hide()
    local nextText = nextObjective:CreateFontString(nil, 'OVERLAY')
    nextText:SetFont(FontPath(), LINE_SIZE, 'OUTLINE')
    nextText:SetJustifyH('LEFT')
    nextText:SetJustifyV('TOP')
    nextText:SetWordWrap(true)
    nextText:SetPoint('TOPLEFT')
    nextObjective.text = nextText
    nextObjective:SetScript('OnEnter', function(self)
        if (HIGHLIGHT_FONT_COLOR and HIGHLIGHT_FONT_COLOR.GetRGB) then
            self.text:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
        end
    end)
    nextObjective:SetScript('OnLeave', function(self)
        if (NORMAL_FONT_COLOR and NORMAL_FONT_COLOR.GetRGB) then
            self.text:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
        end
    end)
    nextObjective:SetScript('OnClick', function(self)
        local campaignID = self.campaignID
        if (not campaignID or not C_CampaignInfo or not C_CampaignInfo.GetFailureReason) then
            return
        end
        local ok, reason = pcall(C_CampaignInfo.GetFailureReason, campaignID)
        if (not ok or not reason) then
            return
        end
        if (reason.mapID) then
            questLog:ShowMap(reason.mapID)
        end
        if (reason.questID) then
            questLog.selectedQuestID = reason.questID
            questLog:PingQuest(reason.questID)
        end
    end)
    row.nextObjective = nextObjective

    local chevron = row:CreateTexture(nil, 'OVERLAY', nil, 1)
    chevron:SetSize(14, 10)
    chevron:SetPoint('RIGHT', -8, 0)
    row.chevron = chevron

    row:RegisterForClicks('LeftButtonUp')
    row:SetScript('OnEnter', function(self)
        if (self.usesSimpleChrome) then
            ApplyAtlas(self.glow, 'simpleGlowOn', true)
            self.glow:SetAlpha(0.8)
        end
    end)
    row:SetScript('OnLeave', function(self)
        if (self.usesSimpleChrome) then
            ApplyAtlas(self.glow, 'simpleGlowOff', true)
            self.glow:SetAlpha(0.65)
        end
    end)
    row:SetScript('OnClick', function(self)
        local index = self.logIndex
        if (not index) then
            return
        end
        local info = C_QuestLog.GetInfo(index)
        if (not info or not info.isHeader) then
            return
        end
        info.questLogIndex = index
        questLog:SetHeaderCollapsed(info, not IsHeaderCollapsed(info))
        questLog:RefreshList()
    end)
end

local function CampaignStallText(campaign, collapsed)
    if (collapsed or not campaign or not C_CampaignInfo or not C_CampaignInfo.GetState) then
        return nil
    end
    local campaignID = campaign.campaignID
    if (campaign.GetID) then
        local ok, id = pcall(campaign.GetID, campaign)
        if (ok and id) then
            campaignID = id
        end
    end
    if (not campaignID) then
        return nil
    end
    local stalled = false
    pcall(function()
        stalled = C_CampaignInfo.GetState(campaignID) == Enum.CampaignState.Stalled
    end)
    if (not stalled or not C_CampaignInfo.GetFailureReason) then
        return nil
    end
    local ok, reason = pcall(C_CampaignInfo.GetFailureReason, campaignID)
    if (ok and reason) then
        return reason.text, true
    end
    return nil, false
end

local function ApplyCampaignArt(row, campaign)
    local kit = campaign and campaign.uiTextureKit
    if (kit == nil or kit == '') then
        row.campaignArt:Hide()
        return false
    end
    row.Background = row.campaignArt
    local applied = false
    if (SetupTextureKitOnRegions) then
        applied = pcall(SetupTextureKitOnRegions, kit, row, { Background = 'Campaign_%s' }, false, false)
    end
    local atlasApplied = pcall(function()
        row.campaignArt:SetAtlas('Campaign_' .. kit, false)
    end)
    applied = applied or atlasApplied
    if (not applied) then
        row.campaignArt:Hide()
        return false
    end
    row.campaignArt:ClearAllPoints()
    row.campaignArt:SetPoint('TOPLEFT', row, 'TOPLEFT', 0, 0)
    row.campaignArt:SetPoint('TOPRIGHT', row, 'TOPRIGHT', 0, 0)
    row.campaignArt:SetHeight(CAMPAIGN_HEADER_HEIGHT)
    if (row.campaignMask) then
        pcall(row.campaignArt.RemoveMaskTexture, row.campaignArt, row.campaignMask)
        row.campaignArt:AddMaskTexture(row.campaignMask)
    end
    local complete = false
    if (campaign.IsComplete) then
        local ok, isComplete = pcall(campaign.IsComplete, campaign)
        if (ok and IsReadable(isComplete)) then
            complete = isComplete and true or false
        end
    end
    row.campaignArt:SetDesaturated(complete)
    row.campaignArt:Show()
    return true
end

local function CampaignProgress(campaign)
    if (not campaign) then
        return ''
    end
    if (campaign.IsContainerCampaign) then
        local ok, container = pcall(campaign.IsContainerCampaign, campaign)
        if (ok and IsReadable(container) and container) then
            return CONTAINER_CAMPAIGN_PROGRESS or ''
        end
    end
    if (CampaignUtil and CampaignUtil.BuildChapterProgressText) then
        local ok, text = pcall(CampaignUtil.BuildChapterProgressText, campaign)
        if (ok) then
            return text
        end
    end
    return ''
end

questLog.AcquireHeader = function(self, index)
    self.headerRows = self.headerRows or {}
    local row = self.headerRows[index]
    if (not row) then
        row = CreateFrame('Button', nil, self.listScroll.child)
        row:EnableMouse(true)
        ConfigureHeader(row)
        self.headerRows[index] = row
    end
    row:Show()
    return row
end

questLog.BindHeader = function(self, row, info, logIndex)
    local theme = Theme()
    row.entryInfo = info
    row.logIndex = logIndex or info.questLogIndex
    row.questLogIndex = row.logIndex
    local campaign = IsCampaignHeader(info) and CampaignObject(info) or nil
    local showArt = campaign and ApplyCampaignArt(row, campaign)
    local collapsed = IsHeaderCollapsed(info)
    ApplyAtlas(row.chevron, collapsed and 'chevronDown' or 'chevronUp', false)
    row.usesSimpleChrome = not showArt
    row.glow:SetShown(not showArt)
    if (not showArt) then
        ApplyAtlas(row.glow, 'simpleGlowOff', true)
        row.glow:SetAlpha(0.65)
    end

    if (showArt) then
        local nextText, hasNext = CampaignStallText(campaign, collapsed)
        local extra = 0
        row.chevron:ClearAllPoints()
        row.chevron:SetPoint('RIGHT', row, 'TOPRIGHT', -8, -(CAMPAIGN_HEADER_HEIGHT / 2))
        if (hasNext) then
            local textWidth = QUEST_WIDTH - (PAD * 2) - 20
            local campaignID = campaign.campaignID
            if (not campaignID and campaign.GetID) then
                local idOk, id = pcall(campaign.GetID, campaign)
                if (idOk) then
                    campaignID = id
                end
            end
            row.nextObjective.campaignID = campaignID
            row.nextObjective:ClearAllPoints()
            row.nextObjective:SetPoint('TOPLEFT', 12, -(CAMPAIGN_HEADER_HEIGHT + 4))
            row.nextObjective:SetPoint('RIGHT', row, 'RIGHT', -8, 0)
            row.nextObjective.text:SetWidth(textWidth)
            SetLineText(row.nextObjective.text, nextText)
            if (NORMAL_FONT_COLOR and NORMAL_FONT_COLOR.GetRGB) then
                row.nextObjective.text:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
            else
                row.nextObjective.text:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
            end
            extra = StringHeight(row.nextObjective.text, LINE_SIZE) + 8
            row.nextObjective:SetHeight(math.max(extra - 8, LINE_SIZE))
            row.nextObjective:Show()
        else
            row.nextObjective.campaignID = nil
            row.nextObjective:Hide()
        end
        row:SetHeight(CAMPAIGN_HEADER_HEIGHT + extra)
        row.bg:Hide()
        row.border:Hide()
        row.label:SetFont(FontPath(), TITLE_SIZE, 'OUTLINE')
        SetLineText(row.label, IsReadable(campaign.name) and campaign.name or info.title)
        if (NORMAL_FONT_COLOR and NORMAL_FONT_COLOR.GetRGB) then
            row.label:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
        else
            row.label:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
        end

        local progress = CampaignProgress(campaign)
        local progressShown = not IsReadable(progress) or progress ~= ''
        row.progress:SetFont(FontPath(), 10, 'OUTLINE')
        SetLineText(row.progress, progress)
        if (HIGHLIGHT_FONT_COLOR and HIGHLIGHT_FONT_COLOR.GetRGB) then
            row.progress:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
        else
            row.progress:SetTextColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
        end
        row.progress:SetShown(progressShown)

        local gap = 1
        local blockHeight = StringHeight(row.label, TITLE_SIZE)
        if (progressShown) then
            blockHeight = blockHeight + gap + StringHeight(row.progress, 10)
        end
        local top = (CAMPAIGN_HEADER_HEIGHT - blockHeight) / 2
        row.label:ClearAllPoints()
        row.label:SetPoint('TOPLEFT', row, 'TOPLEFT', 12, -top)
        row.label:SetPoint('RIGHT', row.chevron, 'LEFT', -8, 0)
        row.progress:ClearAllPoints()
        row.progress:SetPoint('TOPLEFT', row.label, 'BOTTOMLEFT', 0, -gap)
        row.progress:SetPoint('RIGHT', row.chevron, 'LEFT', -8, 0)
    else
        row:SetHeight(HEADER_HEIGHT)
        row.campaignArt:Hide()
        row.nextObjective:Hide()
        row.chevron:ClearAllPoints()
        row.chevron:SetPoint('RIGHT', -8, 0)
        row.bg:Show()
        row.border:Show()
        ApplyAtlas(row.bg, 'simpleBg', true)
        ApplyAtlas(row.border, 'simpleBorderOff', true)
        row.label:ClearAllPoints()
        row.label:SetPoint('LEFT', 8, 0)
        row.label:SetPoint('RIGHT', row.chevron, 'LEFT', -6, 0)
        SetLineText(row.label, info.title)
        row.label:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
        row.progress:Hide()
    end
end

local function ConfigureQuest(row)
    row:SetHeight(QUEST_ROW_MIN)

    local hover = row:CreateTexture(nil, 'BACKGROUND')
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.06)
    hover:Hide()
    row.hover = hover

    local success = Theme().success
    local completeGlow = row:CreateTexture(nil, 'BACKGROUND', nil, -1)
    completeGlow:SetAllPoints()
    completeGlow:SetTexture(COMPLETE_GLOW_TEXTURE)
    completeGlow:SetVertexColor(success[1], success[2], success[3], COMPLETE_GLOW_ALPHA)
    completeGlow:AddMaskTexture(PanelMask(row, CANVAS_CORNER))
    completeGlow:Hide()
    row.completeGlow = completeGlow

    local title = row:CreateFontString(nil, 'OVERLAY')
    title:SetFont(FontPath(), TITLE_SIZE, 'OUTLINE')
    title:SetJustifyH('LEFT')
    title:SetJustifyV('TOP')
    title:SetWordWrap(false)
    row.label = title

    local eye = CreateFrame('Button', nil, row)
    eye:SetSize(18, 16)
    eye:SetPoint('TOPRIGHT', -6, -4)
    local eyeIcon = eye:CreateTexture(nil, 'ARTWORK')
    eyeIcon:SetPoint('CENTER')
    eye.icon = eyeIcon
    eye:SetScript('OnClick', function(self)
        if (self:GetParent().questID) then
            questLog:ToggleWatch(self:GetParent().questID)
        end
    end)
    row.eye = eye

    local levelTag = CreateFrame('Frame', nil, row)
    levelTag:SetHeight(LEVEL_TAG_HEIGHT)
    levelTag:SetPoint('RIGHT', eye, 'LEFT', -4, 0)
    local levelBg = levelTag:CreateTexture(nil, 'BACKGROUND')
    levelBg:SetTexture(TAG_BG_TEXTURE)
    levelBg:SetTextureSliceMargins(TAG_SHADOW + 3, TAG_SHADOW + 3, TAG_SHADOW + 3, TAG_SHADOW + 3)
    levelBg:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    levelBg:SetPoint('TOPLEFT', -TAG_SHADOW, TAG_SHADOW)
    levelBg:SetPoint('BOTTOMRIGHT', TAG_SHADOW, -TAG_SHADOW)
    levelTag.bg = levelBg
    local levelBorder = levelTag:CreateTexture(nil, 'BORDER')
    levelBorder:SetTexture(TAG_BORDER_TEXTURE)
    levelBorder:SetTextureSliceMargins(4, 4, 4, 4)
    levelBorder:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    levelBorder:SetPoint('TOPLEFT', -1, 1)
    levelBorder:SetPoint('BOTTOMRIGHT', 1, -1)
    levelTag.border = levelBorder
    local levelText = levelTag:CreateFontString(nil, 'OVERLAY')
    levelText:SetFont(FontPath(), LEVEL_TAG_SIZE, 'OUTLINE')
    levelText:SetPoint('CENTER', 0, 0)
    levelTag.text = levelText
    levelTag:Hide()
    row.levelTag = levelTag
    row.lines = {}

    row:SetScript('OnEnter', function(self)
        self.hover:Show()
    end)
    row:SetScript('OnLeave', function(self)
        self.hover:SetShown(self.isSelected)
    end)
    row:SetScript('OnClick', function(self)
        if (self.questID) then
            questLog:SelectQuest(self.questID)
        end
    end)
end

questLog.AcquireQuest = function(self, index)
    self.questRows = self.questRows or {}
    local row = self.questRows[index]
    if (not row) then
        row = CreateFrame('Button', nil, self.listScroll.child)
        ConfigureQuest(row)
        self.questRows[index] = row
    end
    row:Show()
    return row
end

local function AcquireObjectiveLine(row, index, cursor)
    local line = row.lines[index]
    if (not line) then
        line = row:CreateFontString(nil, 'OVERLAY')
        line:SetFont(FontPath(), LINE_SIZE, 'OUTLINE')
        line:SetJustifyH('LEFT')
        line:SetJustifyV('TOP')
        row.lines[index] = line
    end
    line:ClearAllPoints()
    line:SetPoint('TOPLEFT', 28, -cursor)
    line:SetPoint('RIGHT', -8, 0)
    return line
end

questLog.BindQuest = function(self, row, info, superID)
    local theme = Theme()
    local questID = info.questID
    row.questID = questID
    row.isSelected = SameID(self.selectedQuestID, questID)
    local superTracked = SameID(superID, questID)

    self:AttachPOI(row, questID, QuestPOIStyle(questID), superTracked)
    SetAtlasIcon(row.eye.icon, QuestWatched(questID) and 'eye' or 'eyeOff', 14)

    local level = QuestLevel(info)
    local levelTag = row.levelTag
    if (level) then
        local r, g, b = QuestDifficultyColor(questID)
        levelTag.text:SetText(level)
        levelTag.text:SetTextColor(r, g, b, 1)
        levelTag.bg:SetVertexColor(r, g, b, LEVEL_TAG_BG_ALPHA)
        levelTag.border:SetVertexColor(r, g, b, LEVEL_TAG_BORDER_ALPHA)
        local width = 12
        local widthOk, measured = pcall(levelTag.text.GetStringWidth, levelTag.text)
        if (widthOk and type(measured) == 'number' and measured > 1) then
            width = measured
        end
        levelTag:SetWidth(math.ceil(width) + 8)
        levelTag:Show()
    else
        levelTag:Hide()
    end

    row.label:ClearAllPoints()
    row.label:SetPoint('TOPLEFT', 28, -(QUEST_ROW_PAD + 2))
    row.label:SetPoint('RIGHT', level and levelTag or row.eye, 'LEFT', -4, 0)
    SetLineText(row.label, info.title)
    ApplyQuestTitleColor(row.label, questID)

    local cursor = QUEST_ROW_PAD + 2 + StringHeight(row.label, TITLE_SIZE) + 2
    local objectives = nil
    local ok, result = pcall(C_QuestLog.GetQuestObjectives, questID)
    if (ok and result and IsReadable(result)) then
        objectives = result
    end

    local count = 0
    if (objectives) then
        for _, objective in ipairs(objectives) do
            count = count + 1
            local line = AcquireObjectiveLine(row, count, cursor)
            SetLineText(line, objective.text)
            local finished = IsReadable(objective.finished) and objective.finished
            if (finished) then
                line:SetTextColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
            else
                line:SetTextColor(0.8, 0.8, 0.8, 1)
            end
            line:Show()
            cursor = cursor + StringHeight(line, LINE_SIZE) + 2
        end
    end

    local requiredMoney = C_QuestLog.GetRequiredMoney(questID)
    if (requiredMoney > 0) then
        count = count + 1
        local playerMoney = math.min(GetMoney(), requiredMoney)
        local line = AcquireObjectiveLine(row, count, cursor)
        SetLineText(line, GetMoneyString(playerMoney) .. ' / ' .. GetMoneyString(requiredMoney))
        if (playerMoney >= requiredMoney) then
            line:SetTextColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
        else
            line:SetTextColor(0.8, 0.8, 0.8, 1)
        end
        line:Show()
        cursor = cursor + StringHeight(line, LINE_SIZE) + 2
    end

    local failedOk, failed = pcall(C_QuestLog.IsFailed, questID)
    if (failedOk and IsReadable(failed) and failed) then
        count = count + 1
        local line = AcquireObjectiveLine(row, count, cursor)
        SetLineText(line, FAILED)
        line:SetTextColor(RED_FONT_COLOR:GetRGB())
        line:Show()
        cursor = cursor + StringHeight(line, LINE_SIZE) + 2
    end

    for index = count + 1, #row.lines do
        row.lines[index]:Hide()
    end

    row.hover:SetShown(row.isSelected)
    row.completeGlow:SetShown(QuestComplete(questID))
    row:SetHeight(math.max(cursor + QUEST_ROW_PAD, QUEST_ROW_MIN))
end

questLog.RefreshList = function(self)
    if (not self.listScroll) then
        return
    end
    local entries = self:BuildEntries()
    local superID = C_SuperTrack.GetSuperTrackedQuestID()
    local child = self.listScroll.child
    local y = 0
    local headerCount = 0
    local questCount = 0

    for _, entry in ipairs(entries) do
        local row
        if (entry.isHeader) then
            headerCount = headerCount + 1
            row = self:AcquireHeader(headerCount)
            self:BindHeader(row, entry.info, entry.logIndex)
        else
            questCount = questCount + 1
            row = self:AcquireQuest(questCount)
            self:BindQuest(row, entry.info, superID)
        end
        row:ClearAllPoints()
        row:SetPoint('TOPLEFT', child, 'TOPLEFT', 0, -y)
        row:SetPoint('RIGHT', child, 'RIGHT', 0, 0)
        row.listOffset = y
        y = y + row:GetHeight() + ROW_GAP
    end

    if (self.headerRows) then
        for index = headerCount + 1, #self.headerRows do
            self.headerRows[index]:Hide()
        end
    end
    if (self.questRows) then
        for index = questCount + 1, #self.questRows do
            local row = self.questRows[index]
            self:ReleasePOI(row)
            row:Hide()
        end
    end

    self.emptyText:SetText(self.searchText and 'No matching quests' or 'No quests')
    self:UpdateQuestCount()
    self.emptyText:SetShown(#entries == 0)
    child:SetHeight(math.max(y, 1))
    if (self.listScroll.UpdateScrollbar) then
        self.listScroll:UpdateScrollbar()
    end
end

questLog.Refresh = function(self)
    if (self.refreshing or not self.isCreated) then
        return
    end
    self.refreshing = true
    local ok, err = pcall(self.RefreshList, self)
    if (self.RefreshDetails) then
        local detailsOk, detailsErr = pcall(self.RefreshDetails, self)
        if (not detailsOk) then
            ok, err = detailsOk, detailsErr
        end
    end
    self.refreshing = false
    if (not ok and geterrorhandler) then
        geterrorhandler()(err)
    end
end

questLog.SelectQuest = function(self, questID, keepMap)
    self.selectedQuestID = questID
    self.refreshing = true
    pcall(C_QuestLog.SetSelectedQuest, questID)
    self.refreshing = false
    local mapID = not keepMap and QuestMapID(questID)
    if (mapID) then
        self:ShowMap(mapID)
    end
    self:Layout()
    self:Refresh()
    self:PingQuest(questID)
end

questLog.ExpandQuestHeader = function(self, questID)
    local logIndex = C_QuestLog.GetLogIndexForQuestID(questID)
    if (not logIndex) then
        return
    end
    for index = logIndex - 1, 1, -1 do
        local info = C_QuestLog.GetInfo(index)
        if (info and info.isHeader) then
            if (IsHeaderCollapsed(info)) then
                self:SetHeaderCollapsed(info, false)
            end
            return
        end
    end
end

questLog.ScrollToQuest = function(self, questID)
    local scroll = self.listScroll
    if (not scroll or not self.questRows) then
        return
    end
    for _, row in ipairs(self.questRows) do
        if (row:IsShown() and row.listOffset and SameID(row.questID, questID)) then
            local current = scroll:GetVerticalScroll() or 0
            local viewport = scroll:GetHeight() or 0
            local top = row.listOffset
            local bottom = top + row:GetHeight()
            if (top < current) then
                scroll:SmoothScrollTo(top)
            elseif (bottom > current + viewport) then
                scroll:SmoothScrollTo(bottom - viewport)
            end
            return
        end
    end
end

questLog.OnQuestPinClick = function(self, pin, button)
    if (button ~= 'LeftButton' or IsShiftKeyDown() or not self.window or not self.window:IsShown()) then
        return
    end
    local questID = pin.GetQuestID and pin:GetQuestID()
    if (not IsReadable(questID) or not C_QuestLog.GetLogIndexForQuestID(questID)) then
        return
    end
    self:ExpandQuestHeader(questID)
    self:SelectQuest(questID, true)
    self:ScrollToQuest(questID)
end

questLog.ShowQuest = function(self, questID)
    self.pendingQuestID = questID
    self:Show()
end

questLog.GetSide = function(self)
    local side = customWindows.Data:GetValue('QuestLogSide')
    if (side == 'left') then
        return 'left'
    end
    return 'right'
end

questLog.Layout = function(self)
    local window = self.window
    if (not window or not self.mapHost or not self.questPanel) then
        return
    end
    local showDetails = self.detailPanel and self.selectedQuestID ~= nil
    local mapWidth = MapWidth()
    local mapHeight = MapHeight()
    local width = mapWidth + GAP + QUEST_WIDTH
    if (showDetails) then
        width = width + GAP + DETAIL_WIDTH
    end
    window:SetSize(width, mapHeight)
    self.mapHost:ClearAllPoints()
    self.questPanel:ClearAllPoints()
    if (self:GetSide() == 'left') then
        self.questPanel:SetPoint('TOPLEFT', window, 'TOPLEFT', 0, 0)
        self.mapHost:SetPoint('TOPLEFT', self.questPanel, 'TOPRIGHT', GAP, 0)
    else
        self.mapHost:SetPoint('TOPLEFT', window, 'TOPLEFT', 0, 0)
        self.questPanel:SetPoint('TOPLEFT', self.mapHost, 'TOPRIGHT', GAP, 0)
    end
    local hostWidth, hostHeight = self.mapHost:GetSize()
    self.mapHost:SetSize(mapWidth, mapHeight)
    self.questPanel:SetSize(QUEST_WIDTH, mapHeight)
    if (self.detailPanel) then
        self.detailPanel:ClearAllPoints()
        self.detailPanel:SetShown(showDetails)
        if (showDetails) then
            local anchor = self:GetSide() == 'left' and self.mapHost or self.questPanel
            self.detailPanel:SetPoint('TOPLEFT', anchor, 'TOPRIGHT', GAP, 0)
            self.detailPanel:SetSize(DETAIL_WIDTH, mapHeight)
        end
    end
    if (self.canvas and self.canvas.OnFrameSizeChanged and (hostWidth ~= mapWidth or hostHeight ~= mapHeight)) then
        self.canvas:OnFrameSizeChanged()
    end
end

local function SetActionEnabled(button, enabled)
    button:SetEnabled(enabled)
    button:SetAlpha(enabled and 1 or 0.45)
end

local function AcquireReward(pool, parent, index)
    local row = pool[index]
    if (not row) then
        local theme = Theme()
        row = CreateFrame('Button', nil, parent)
        row:SetHeight(REWARD_ROW_HEIGHT)
        local bg = row:CreateTexture(nil, 'BACKGROUND')
        bg:SetAllPoints()
        row.bg = bg
        local glow = row:CreateTexture(nil, 'BACKGROUND', nil, 1)
        glow:SetAllPoints()
        glow:SetAlpha(0.65)
        row.glow = glow
        local border = row:CreateTexture(nil, 'OVERLAY')
        border:SetAllPoints()
        row.border = border
        local icon = row:CreateTexture(nil, 'ARTWORK')
        icon:SetSize(16, 16)
        icon:SetPoint('LEFT', 6, 0)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.icon = icon
        local iconMask = row:CreateMaskTexture()
        iconMask:SetAllPoints(icon)
        iconMask:SetTexture(EXUI.const.textures.bags.slotMask, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
        row.iconMask = iconMask
        local iconBorder = row:CreateTexture(nil, 'OVERLAY', nil, 1)
        iconBorder:SetPoint('TOPLEFT', icon, 'TOPLEFT', -1, 1)
        iconBorder:SetPoint('BOTTOMRIGHT', icon, 'BOTTOMRIGHT', 1, -1)
        iconBorder:SetTexture(EXUI.const.textures.bags.slotBorder)
        row.iconBorder = iconBorder
        local count = row:CreateFontString(nil, 'OVERLAY')
        count:SetFont(FontPath(), LINE_SIZE, 'OUTLINE')
        count:SetPoint('RIGHT', -8, 0)
        count:SetJustifyH('RIGHT')
        count:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
        row.count = count
        local name = row:CreateFontString(nil, 'OVERLAY')
        name:SetFont(FontPath(), LINE_SIZE, 'OUTLINE')
        name:SetJustifyH('LEFT')
        name:SetWordWrap(false)
        name:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
        row.name = name
        row:SetScript('OnEnter', function(self)
            ApplyAtlas(self.glow, 'simpleGlowOn', true)
            self.glow:SetAlpha(self.glowHoverAlpha)
            if (not self.itemID and not self.currencyID and not self.spellID) then
                return
            end
            GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
            pcall(function()
                if (self.itemID) then
                    GameTooltip:SetItemByID(self.itemID)
                elseif (self.currencyID and GameTooltip.SetCurrencyByID) then
                    GameTooltip:SetCurrencyByID(self.currencyID, self.currencyAmount)
                elseif (self.spellID) then
                    GameTooltip:SetSpellByID(self.spellID)
                end
            end)
            GameTooltip:Show()
        end)
        row:SetScript('OnLeave', function(self)
            ApplyAtlas(self.glow, 'simpleGlowOff', true)
            self.glow:SetAlpha(self.glowAlpha)
            GameTooltip:Hide()
        end)
        pool[index] = row
    end
    ApplyAtlas(row.bg, 'simpleBg', true)
    ApplyAtlas(row.glow, 'simpleGlowOff', true)
    row.glowAlpha = 0.65
    row.glowHoverAlpha = 0.8
    row.glow:SetAlpha(row.glowAlpha)
    row.glow:SetVertexColor(1, 1, 1)
    if (row.iconMasked) then
        row.icon:RemoveMaskTexture(row.iconMask)
        row.iconMasked = false
    end
    row.iconBorder:Hide()
    ApplyAtlas(row.border, 'simpleBorderOff', true)
    row.itemID = nil
    row.currencyID = nil
    row.spellID = nil
    row.currencyAmount = nil
    row:Show()
    return row
end

questLog.CreateDetailPanel = function(self, window)
    local theme = Theme()
    local panel = CreateFrame('Frame', nil, window)
    panel:SetSize(DETAIL_WIDTH, MapHeight())
    ApplyQuestChrome(panel)
    panel:EnableMouse(true)
    panel:RegisterForDrag('LeftButton')
    panel:SetScript('OnDragStart', function()
        window:StartMoving()
    end)
    panel:SetScript('OnDragStop', function()
        window:StopMovingOrSizing()
    end)
    panel:Hide()
    self.detailPanel = panel

    local close = CreateCloseButton(panel, function()
        questLog.selectedQuestID = nil
        questLog:Layout()
        questLog:Refresh()
    end)
    close:SetPoint('TOPRIGHT', panel, 'TOPRIGHT', -12, -12)
    self.detailCloseButton = close

    local title = panel:CreateFontString(nil, 'OVERLAY')
    title:SetFont(FontPath(), DETAIL_TITLE_SIZE, 'OUTLINE')
    title:SetPoint('TOPLEFT', PAD, -12)
    title:SetPoint('TOPRIGHT', close, 'TOPLEFT', -6, 0)
    title:SetJustifyH('LEFT')
    title:SetJustifyV('TOP')
    title:SetWordWrap(true)
    self.detailTitle = title

    local function ActionButton(text, onClick)
        local button = simpleButton:Create(panel)
        button:SetOptionData({
            label = text,
            onClick = onClick,
        })
        return button
    end

    local share = ActionButton('Share', function()
        questLog:ShareSelected()
    end)
    local abandon = ActionButton('Abandon', function()
        questLog:AbandonSelected()
    end)
    local watch = ActionButton('Untrack', function()
        questLog:ToggleWatch()
    end)
    local buttonGap = 4
    local buttonWidth = (DETAIL_WIDTH - PAD * 2 - buttonGap * 2) / 3
    share:SetSize(buttonWidth, 26)
    abandon:SetSize(buttonWidth, 26)
    watch:SetSize(buttonWidth, 26)
    share:SetPoint('BOTTOMLEFT', panel, 'BOTTOMLEFT', PAD, PAD)
    abandon:SetPoint('BOTTOMLEFT', share, 'BOTTOMRIGHT', buttonGap, 0)
    watch:SetPoint('BOTTOMLEFT', abandon, 'BOTTOMRIGHT', buttonGap, 0)
    self.shareButton = share
    self.abandonButton = abandon
    self.watchButton = watch

    local detailScroll = scrollConstruct:Create()
    detailScroll:SetParent(panel)
    detailScroll:SetPoint('TOPLEFT', title, 'BOTTOMLEFT', 0, -8)
    detailScroll:SetPoint('BOTTOMRIGHT', panel, 'BOTTOMRIGHT', -PAD, PAD + 32)
    self.detailScroll = detailScroll

    local description = detailScroll.child:CreateFontString(nil, 'OVERLAY')
    description:SetFont(FontPath(), LINE_SIZE, 'OUTLINE')
    description:SetJustifyH('LEFT')
    description:SetJustifyV('TOP')
    description:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
    self.detailDescription = description

    local rewardsLabel = detailScroll.child:CreateFontString(nil, 'OVERLAY')
    rewardsLabel:SetFont(FontPath(), LINE_SIZE, 'OUTLINE')
    rewardsLabel:SetText('Rewards')
    rewardsLabel:SetTextColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
    rewardsLabel:Hide()
    self.rewardsLabel = rewardsLabel

    local objectivesLabel = detailScroll.child:CreateFontString(nil, 'OVERLAY')
    objectivesLabel:SetFont(FontPath(), LINE_SIZE, 'OUTLINE')
    objectivesLabel:SetText('Objectives')
    objectivesLabel:SetTextColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
    objectivesLabel:Hide()
    self.objectivesLabel = objectivesLabel

    local function SubLabel(text)
        local label = detailScroll.child:CreateFontString(nil, 'OVERLAY')
        label:SetFont(FontPath(), LINE_SIZE - 2, 'OUTLINE')
        label:SetText(text)
        label:SetTextColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 0.8)
        label:Hide()
        return label
    end
    self.rewardChoiceLabel = SubLabel('Choose one of:')
    self.rewardAlsoLabel = SubLabel('You will also receive:')

    self.rewardButtons = {}
end

questLog.AddRewardIcon = function(self, name, texture, count, kind, id)
    self.rewardCount = (self.rewardCount or 0) + 1
    local row = AcquireReward(self.rewardButtons, self.detailScroll.child, self.rewardCount)
    row.icon:SetTexture(texture)
    SetLineText(row.name, name)
    if (kind == 'item') then
        row.itemID = id
    elseif (kind == 'currency') then
        row.currencyID = id
        row.currencyAmount = count
    elseif (kind == 'spell') then
        row.spellID = id
    end
    row.name:ClearAllPoints()
    row.name:SetPoint('LEFT', row.icon, 'RIGHT', 6, 0)
    if (IsReadable(count)) then
        SetLineText(row.count, count)
        row.count:Show()
        row.name:SetPoint('RIGHT', row.count, 'LEFT', -6, 0)
    else
        row.count:Hide()
        row.name:SetPoint('RIGHT', -8, 0)
    end
    return row
end

local OBJECTIVE_DONE_COLOR = GREEN_FONT_COLOR

-- Progress moves to the right column, so drop it from the text ("3/8 Boars" or "Boars: 3/8")
local function ObjectiveName(text)
    if (not IsReadable(text) or type(text) ~= 'string') then
        return text
    end
    local name = text:gsub('^[%d,%.]+/[%d,%.]+%s+', ''):gsub(':?%s*[%d,%.]+/[%d,%.]+$', '')
    return name ~= '' and name or text
end

questLog.AddObjectiveRow = function(self, name, progress, finished)
    self.objectiveCount = self.objectiveCount + 1
    local row = AcquireReward(self.objectiveButtons, self.detailScroll.child, self.objectiveCount)
    local theme = Theme()
    row.icon:Hide()
    SetLineText(row.name, name)
    row.name:ClearAllPoints()
    row.name:SetPoint('LEFT', 8, 0)
    if (progress) then
        SetLineText(row.count, progress)
        row.count:Show()
        row.name:SetPoint('RIGHT', row.count, 'LEFT', -6, 0)
    else
        row.count:Hide()
        row.name:SetPoint('RIGHT', -8, 0)
    end
    local r, g, b = theme.text[1], theme.text[2], theme.text[3]
    if (finished) then
        r, g, b = OBJECTIVE_DONE_COLOR:GetRGB()
    end
    row.name:SetTextColor(r, g, b, 1)
    row.count:SetTextColor(r, g, b, 1)
    if (finished) then
        row.glow:SetVertexColor(0.3, 0.9, 0.3)
        row.glowAlpha = 0.85
        row.glowHoverAlpha = 1
        row.glow:SetAlpha(row.glowAlpha)
    end
end

questLog.LayoutDetailObjectives = function(self, questID, y)
    self.objectiveButtons = self.objectiveButtons or {}
    self.objectiveCount = 0

    local ok, objectives = pcall(C_QuestLog.GetQuestObjectives, questID)
    if (ok and objectives and IsReadable(objectives)) then
        for _, objective in ipairs(objectives) do
            -- Same filtering as Blizzard's QuestInfo objectives
            local objectiveType = objective.type
            if (objectiveType ~= 'log' and objectiveType ~= 'spell') then
                local finished = IsReadable(objective.finished) and objective.finished or false
                local text = objective.text
                if (IsReadable(text) and text == '') then
                    text = objectiveType
                end
                local progress = nil
                if (objectiveType == 'progressbar') then
                    local percent = finished and 100 or GetQuestProgressBarPercent(questID)
                    progress = percent and (math.floor(percent) .. '%') or nil
                elseif (IsReadable(objective.numRequired) and IsReadable(objective.numFulfilled) and objective.numRequired > 1) then
                    progress = objective.numFulfilled .. '/' .. objective.numRequired
                    text = ObjectiveName(text)
                end
                self:AddObjectiveRow(text, progress, finished)
            end
        end
    end

    local requiredMoney = C_QuestLog.GetRequiredMoney(questID)
    if (requiredMoney > 0) then
        local playerMoney = math.min(GetMoney(), requiredMoney)
        self:AddObjectiveRow('Gold', GetMoneyString(playerMoney) .. ' / ' .. GetMoneyString(requiredMoney),
            playerMoney >= requiredMoney)
    end

    for index = self.objectiveCount + 1, #self.objectiveButtons do
        self.objectiveButtons[index]:Hide()
    end

    if (self.objectiveCount == 0) then
        self.objectivesLabel:Hide()
        return y
    end

    local child = self.detailScroll.child
    self.objectivesLabel:Show()
    self.objectivesLabel:ClearAllPoints()
    self.objectivesLabel:SetPoint('TOPLEFT', child, 'TOPLEFT', 0, -y)
    y = y + 16
    for index = 1, self.objectiveCount do
        local row = self.objectiveButtons[index]
        row:ClearAllPoints()
        row:SetPoint('TOPLEFT', child, 'TOPLEFT', 0, -y)
        row:SetPoint('TOPRIGHT', child, 'TOPRIGHT', 0, -y)
        y = y + REWARD_ROW_HEIGHT + REWARD_ROW_GAP
    end
    return y + 6
end

questLog.ShareSelected = function(self)
    local questID = self.selectedQuestID
    if (not questID) then
        return
    end
    if (QuestMapQuestOptions_ShareQuest) then
        QuestMapQuestOptions_ShareQuest(questID)
        return
    end
    local index = C_QuestLog.GetLogIndexForQuestID(questID)
    if (index and QuestLogPushQuest) then
        QuestLogPushQuest(index)
    end
end

questLog.AbandonSelected = function(self)
    local questID = self.selectedQuestID
    if (not questID) then
        return
    end
    if (QuestMapQuestOptions_AbandonQuest) then
        QuestMapQuestOptions_AbandonQuest(questID)
        return
    end
    C_QuestLog.SetSelectedQuest(questID)
    C_QuestLog.SetAbandonQuest()
    local title = ''
    local index = C_QuestLog.GetLogIndexForQuestID(questID)
    local info = index and C_QuestLog.GetInfo(index)
    if (info and IsReadable(info.title)) then
        title = info.title
    end
    StaticPopup_Show('ABANDON_QUEST', title)
end

questLog.RefreshDetails = function(self)
    if (not self.detailPanel) then
        return
    end
    local questID = self.selectedQuestID
    local info = nil
    if (questID) then
        local index = C_QuestLog.GetLogIndexForQuestID(questID)
        if (index) then
            info = C_QuestLog.GetInfo(index)
        end
    end
    if (not info or info.isHeader) then
        if (self.selectedQuestID) then
            self.selectedQuestID = nil
            self:Layout()
        end
        return
    end

    local theme = Theme()
    SetLineText(self.detailTitle, QuestTitleText(info))
    ApplyQuestTitleColor(self.detailTitle, questID)
    self.detailTitle:SetHeight(StringHeight(self.detailTitle, DETAIL_TITLE_SIZE))

    local watched = QuestWatched(questID)
    self.watchButton:SetText(watched and 'Untrack' or 'Track')
    local pushable = false
    local pushOk, isPushable = pcall(C_QuestLog.IsPushableQuest, questID)
    if (pushOk and IsReadable(isPushable)) then
        pushable = isPushable and true or false
    end
    SetActionEnabled(self.shareButton, pushable)
    local canAbandon = true
    local abandonOk, abandonable = pcall(C_QuestLog.CanAbandonQuest, questID)
    if (abandonOk and IsReadable(abandonable)) then
        canAbandon = abandonable and true or false
    end
    SetActionEnabled(self.abandonButton, canAbandon)

    local description = ''
    local logIndex = info.questLogIndex or C_QuestLog.GetLogIndexForQuestID(questID)
    if (logIndex and GetQuestLogQuestText) then
        local textOk, text = pcall(GetQuestLogQuestText, logIndex)
        if (textOk and text) then
            description = text
        end
    end

    local child = self.detailScroll.child
    local width = DETAIL_WIDTH - (PAD * 2)
    child:SetWidth(width)
    SetLineText(self.detailDescription, description)
    self.detailDescription:SetWidth(width - 4)
    local y = 0
    local descriptionEmpty = IsReadable(description) and description == ''
    local descHeight = StringHeight(self.detailDescription, LINE_SIZE)
    if (descriptionEmpty or descHeight < 2) then
        self.detailDescription:Hide()
    else
        self.detailDescription:Show()
        self.detailDescription:ClearAllPoints()
        self.detailDescription:SetPoint('TOPLEFT', child, 'TOPLEFT', 0, 0)
        y = descHeight + 10
    end

    y = self:LayoutDetailObjectives(questID, y)

    self.rewardButtons = self.rewardButtons or {}
    self.rewardCount = 0

    local function RefreshWhenItemLoads(itemID)
        local item = Item:CreateFromItemID(itemID)
        if (item:IsItemEmpty() or item:IsItemDataCached()) then
            return
        end
        item:ContinueOnItemLoad(function()
            if (self.rewardRefreshQueued) then
                return
            end
            self.rewardRefreshQueued = true
            C_Timer.After(0, function()
                self.rewardRefreshQueued = false
                if (self.selectedQuestID == questID and self.window and self.window:IsShown()) then
                    self:RefreshDetails()
                end
            end)
        end)
    end

    -- Uncached rewards (usually gear) come back without name/texture until the item loads
    -- Retail returns item level from the getter; Forever doesn't, so read it from the reward link
    local function RewardItemLevel(linkType, itemIndex, itemID, itemLevel)
        if (type(itemLevel) == 'number' and itemLevel > 0) then
            return itemLevel
        end
        if (GetQuestLogItemLink and C_Item.GetDetailedItemLevelInfo) then
            local ok, link = pcall(GetQuestLogItemLink, linkType, itemIndex)
            if (ok and link) then
                local level = C_Item.GetDetailedItemLevelInfo(link)
                if (level and level > 0) then
                    return level
                end
            end
        end
        local level = C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(itemID)
        return level and level > 0 and level or nil
    end

    local function AddItemRewards(count, getter, linkType)
        if (not count or count < 1 or not getter) then
            return
        end
        for itemIndex = 1, count do
            local results = { pcall(getter, itemIndex, questID) }
            if (not results[1]) then
                break
            end
            local name = results[2]
            local texture = results[3]
            local numItems = results[4]
            local itemID = results[7]
            if (itemID and (not texture or not name)) then
                texture = texture or C_Item.GetItemIconByID(itemID)
                name = name or C_Item.GetItemNameByID(itemID)
                RefreshWhenItemLoads(itemID)
            end
            local rightText = numItems and numItems > 1 and numItems or nil
            local isGear = itemID and C_Item.IsEquippableItem and C_Item.IsEquippableItem(itemID)
            if (isGear) then
                rightText = RewardItemLevel(linkType, itemIndex, itemID, results[8]) or rightText
            end
            if (texture) then
                local row = self:AddRewardIcon(name or '', texture, rightText, 'item', itemID)
                local quality = results[5]
                if ((type(quality) ~= 'number' or quality < 0) and itemID) then
                    quality = C_Item.GetItemQualityByID(itemID)
                end
                local color = quality and ITEM_QUALITY_COLORS[quality]
                if (color) then
                    row.glow:SetVertexColor(color.r, color.g, color.b)
                    row.glowAlpha = 0.85
                    row.glowHoverAlpha = 1
                    row.glow:SetAlpha(row.glowAlpha)
                end
                if (isGear) then
                    row.icon:AddMaskTexture(row.iconMask)
                    row.iconMasked = true
                    row.iconBorder:SetVertexColor(color and color.r or 1, color and color.g or 1, color and color.b or 1)
                    row.iconBorder:Show()
                end
            end
        end
    end

    if (GetNumQuestLogChoices and GetQuestLogChoiceInfo) then
        local ok, count = pcall(GetNumQuestLogChoices, questID)
        if (ok) then
            AddItemRewards(count, GetQuestLogChoiceInfo, 'choice')
        end
    end
    local choiceCount = self.rewardCount
    if (GetNumQuestLogRewards and GetQuestLogRewardInfo) then
        local ok, count = pcall(GetNumQuestLogRewards, questID)
        if (ok) then
            AddItemRewards(count, GetQuestLogRewardInfo, 'reward')
        end
    end
    if (C_QuestLog.GetQuestRewardCurrencies) then
        local ok, currencies = pcall(C_QuestLog.GetQuestRewardCurrencies, questID)
        if (ok and currencies) then
            for _, currency in ipairs(currencies) do
                self:AddRewardIcon(currency.name, currency.texture, currency.totalRewardAmount, 'currency', currency.currencyID)
            end
        end
    end
    if (C_QuestInfoSystem and C_QuestInfoSystem.GetQuestRewardSpells) then
        local ok, spells = pcall(C_QuestInfoSystem.GetQuestRewardSpells, questID)
        if (ok and spells) then
            for _, spellID in ipairs(spells) do
                local infoOk, spellInfo = pcall(C_QuestInfoSystem.GetQuestRewardSpellInfo, questID, spellID)
                if (infoOk and spellInfo and spellInfo.texture) then
                    self:AddRewardIcon(spellInfo.name, spellInfo.texture, nil, 'spell', spellID)
                end
            end
        end
    end
    if (GetQuestLogRewardXP) then
        local ok, xp = pcall(GetQuestLogRewardXP, questID)
        if (ok and IsReadable(xp) and type(xp) == 'number' and xp > 0) then
            self:AddRewardIcon(BreakUpLargeNumbers(xp) .. ' Experience', [[Interface\Icons\XP_Icon]], nil, 'xp')
        end
    end
    if (GetQuestLogRewardMoney and GetMoneyString) then
        local ok, money = pcall(GetQuestLogRewardMoney)
        if (ok and IsReadable(money) and money > 0) then
            self:AddRewardIcon(GetMoneyString(money, false, true), [[Interface\Icons\inv_misc_coin_01]], nil, 'money')
        end
    end
    for index = self.rewardCount + 1, #self.rewardButtons do
        self.rewardButtons[index]:Hide()
    end

    if (self.rewardCount > 0) then
        y = y + 4
        self.rewardsLabel:Show()
        self.rewardsLabel:ClearAllPoints()
        self.rewardsLabel:SetPoint('TOPLEFT', child, 'TOPLEFT', 0, -y)
        y = y + 16
        local function PlaceSubLabel(label)
            label:Show()
            label:ClearAllPoints()
            label:SetPoint('TOPLEFT', child, 'TOPLEFT', 0, -y)
            y = y + 14
        end
        self.rewardChoiceLabel:Hide()
        self.rewardAlsoLabel:Hide()
        for index = 1, self.rewardCount do
            if (choiceCount > 0 and index == 1) then
                PlaceSubLabel(self.rewardChoiceLabel)
            elseif (choiceCount > 0 and index == choiceCount + 1) then
                y = y + 4
                PlaceSubLabel(self.rewardAlsoLabel)
            end
            local reward = self.rewardButtons[index]
            reward:ClearAllPoints()
            reward:SetPoint('TOPLEFT', child, 'TOPLEFT', 0, -y)
            reward:SetPoint('TOPRIGHT', child, 'TOPRIGHT', 0, -y)
            y = y + REWARD_ROW_HEIGHT + REWARD_ROW_GAP
        end
    else
        self.rewardsLabel:Hide()
        self.rewardChoiceLabel:Hide()
        self.rewardAlsoLabel:Hide()
    end

    child:SetHeight(math.max(y + 8, 1))
    if (self.detailScroll.UpdateScrollbar) then
        self.detailScroll:UpdateScrollbar()
    end
end

questLog.CreateQuestList = function(self, panel)
    local theme = Theme()
    local listScroll = scrollConstruct:Create()
    listScroll:SetParent(panel)
    listScroll:SetPoint('TOPLEFT', PAD, -PAD)
    listScroll:SetPoint('BOTTOMRIGHT', -PAD, PAD)
    self.listScroll = listScroll

    local emptyList = panel:CreateFontString(nil, 'OVERLAY')
    emptyList:SetFont(FontPath(), LINE_SIZE, 'OUTLINE')
    emptyList:SetPoint('TOPLEFT', PAD + 4, -(PAD + 4))
    emptyList:SetText('No quests')
    emptyList:SetTextColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
    emptyList:Hide()
    self.emptyText = emptyList
end

local COORDS_WIDTH = 140
local COORDS_HEIGHT = 40
local COORDS_UPDATE_INTERVAL = 0.1

local function FormatCoords(x, y)
    if (type(x) ~= 'number' or type(y) ~= 'number') then
        return '-'
    end
    return string.format('%.1f, %.1f', x * 100, y * 100)
end

questLog.UpdateCoordinates = function(self)
    local coords = self.coordsFrame
    if (not coords) then
        return
    end
    local canvas = self.canvas
    local mapID = canvas and canvas:GetMapID()
    local playerX, playerY
    if (mapID) then
        -- nil inside instances
        local position = C_Map.GetPlayerMapPosition(mapID, 'player')
        if (position) then
            playerX, playerY = position:GetXY()
        end
    end
    local cursorX, cursorY
    if (canvas and canvas.ScrollContainer:IsMouseOver()) then
        cursorX, cursorY = canvas:GetNormalizedCursorPosition()
    end
    coords.player:SetText('Player: ' .. FormatCoords(playerX, playerY))
    coords.cursor:SetText('Cursor: ' .. FormatCoords(cursorX, cursorY))
end

questLog.AnimateSearch = function(self, expand)
    local search = self.searchFrame
    search.expanded = expand
    search.animFrom = search:GetWidth()
    search.animTo = expand and SEARCH_EXPANDED or SEARCH_COLLAPSED
    search.animTime = 0
    if (expand) then
        self.searchBox:Show()
    end
    search:SetScript('OnUpdate', function(frame, elapsed)
        frame.animTime = frame.animTime + elapsed
        local t = math.min(frame.animTime / 0.18, 1)
        frame:SetWidth(frame.animFrom + (frame.animTo - frame.animFrom) * t)
        if (t >= 1) then
            frame:SetScript('OnUpdate', nil)
            frame:SetWidth(frame.animTo)
            if (not frame.expanded) then
                questLog.searchBox:Hide()
            else
                questLog.searchBox:SetFocus()
            end
        end
    end)
end

questLog.CollapseSearch = function(self)
    local search = self.searchFrame
    if (not search) then
        return
    end
    search.expanded = false
    self.searchBox:ClearFocus()
    self.searchBox:SetText('')
    self:SetSearchText(nil)
    search:SetScript('OnUpdate', nil)
    if (search:GetWidth() > SEARCH_COLLAPSED + 0.5) then
        self:AnimateSearch(false)
    else
        search:SetWidth(SEARCH_COLLAPSED)
        self.searchBox:Hide()
    end
end

questLog.CreateSearch = function(self, panel)
    local search = CreateFrame('Frame', nil, self.window)
    search:SetSize(SEARCH_COLLAPSED, SEARCH_ICON)
    search:SetPoint('BOTTOMLEFT', panel, 'TOPLEFT', 0, ABOVE_PANEL_GAP)
    search:SetClipsChildren(true)
    search:SetFrameLevel(self.window:GetFrameLevel() + 100)
    self.searchFrame = search

    local searchBox = CreateFrame('EditBox', nil, search)
    searchBox:SetAutoFocus(false)
    searchBox:SetFont(FontPath(), 12, 'OUTLINE')
    searchBox:SetTextColor(1, 1, 1, 1)
    searchBox:SetSize(SEARCH_BOX_WIDTH, SEARCH_ICON)
    searchBox:SetPoint('LEFT', SEARCH_ICON + SEARCH_GAP, 0)
    searchBox:SetTextInsets(6, 6, 0, 0)
    searchBox:SetMaxLetters(50)
    searchBox:Hide()
    local searchBg = searchBox:CreateTexture(nil, 'BACKGROUND')
    searchBg:SetAllPoints()
    searchBg:SetColorTexture(0, 0, 0, 0.5)
    local searchMask = searchBox:CreateMaskTexture()
    searchMask:SetAllPoints()
    searchMask:SetTexture(SEARCH_MASK, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
    searchMask:SetTextureSliceMargins(10, 10, 10, 10)
    searchMask:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    searchBg:AddMaskTexture(searchMask)
    searchBox:SetScript('OnTextChanged', function(box)
        questLog:SetSearchText(box:GetText())
    end)
    searchBox:SetScript('OnEscapePressed', function()
        questLog:CollapseSearch()
    end)
    searchBox:SetScript('OnEnterPressed', function(box)
        box:ClearFocus()
    end)
    self.searchBox = searchBox

    local searchButton = CreateFrame('Button', nil, search)
    searchButton:SetSize(SEARCH_ICON, SEARCH_ICON)
    searchButton:SetPoint('LEFT', 0, 0)
    local searchIcon = searchButton:CreateTexture(nil, 'ARTWORK')
    searchIcon:SetAllPoints()
    searchIcon:SetTexture(SEARCH_TEXTURE)
    searchIcon:SetAlpha(0.85)
    searchButton:SetScript('OnEnter', function()
        searchIcon:SetAlpha(1)
    end)
    searchButton:SetScript('OnLeave', function()
        searchIcon:SetAlpha(0.85)
    end)
    searchButton:SetScript('OnClick', function()
        if (search.expanded) then
            questLog:CollapseSearch()
        else
            questLog:AnimateSearch(true)
        end
    end)
end

local function CountedQuests()
    local _, numQuests = C_QuestLog.GetNumQuestLogEntries()
    if (EXUI.IsForever()) then
        return numQuests
    end
    local count = 0
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if (info and not info.isHeader and not info.isHidden and not info.isTask and not info.isBounty and not info.isInternalOnly) then
            count = count + 1
        end
    end
    return count
end

questLog.UpdateQuestCount = function(self)
    local frame = self.questCountFrame
    if (not frame) then
        return
    end
    local count = CountedQuests()
    local max = C_QuestLog.GetMaxNumQuestsCanAccept()
    if (not IsReadable(count) or not IsReadable(max)) then
        frame:Hide()
        return
    end
    local theme = Theme()
    frame.text:SetFormattedText('%d/%d', count, max)
    if (count >= max) then
        frame.text:SetTextColor(RED_FONT_COLOR:GetRGB())
    else
        frame.text:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
    end
    local width = 30
    local ok, measured = pcall(frame.text.GetStringWidth, frame.text)
    if (ok and type(measured) == 'number' and measured > 1) then
        width = measured
    end
    frame:SetWidth(math.ceil(width) + PAD * 2)
    frame:Show()
end

questLog.CreateQuestCount = function(self, panel)
    local frame = CreateFrame('Frame', nil, self.window)
    frame:SetHeight(QUEST_COUNT_HEIGHT)
    frame:SetPoint('BOTTOMRIGHT', panel, 'TOPRIGHT', 0, ABOVE_PANEL_GAP)
    ApplyQuestChrome(frame)
    local text = frame:CreateFontString(nil, 'OVERLAY')
    text:SetFont(FontPath(), QUEST_COUNT_SIZE, 'OUTLINE')
    text:SetPoint('CENTER')
    frame.text = text
    self.questCountFrame = frame
end

questLog.ApplyCoordinatesSetting = function(self)
    if (self.coordsFrame) then
        self.coordsFrame:SetShown(self.canvas ~= nil and customWindows.Data:GetValue('QuestLogCoordinates') ~= false)
    end
end

questLog.CreateCoordinates = function(self, mapHost)
    local theme = Theme()
    local coords = CreateFrame('Frame', nil, self.window)
    coords:SetSize(COORDS_WIDTH, COORDS_HEIGHT)
    coords:SetPoint('TOPRIGHT', mapHost, 'BOTTOMRIGHT', 0, -GAP)
    ApplyQuestChrome(coords)

    local function Line(offsetY)
        local text = coords:CreateFontString(nil, 'OVERLAY')
        text:SetFont(FontPath(), LINE_SIZE - 1, 'OUTLINE')
        text:SetPoint('RIGHT', coords, 'RIGHT', -PAD, offsetY)
        text:SetJustifyH('RIGHT')
        text:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
        return text
    end
    coords.player = Line(7)
    coords.cursor = Line(-7)

    local elapsed = 0
    coords:SetScript('OnUpdate', function(_, delta)
        elapsed = elapsed + delta
        if (elapsed < COORDS_UPDATE_INTERVAL) then
            return
        end
        elapsed = 0
        questLog:UpdateCoordinates()
    end)
    coords:SetScript('OnShow', function()
        elapsed = 0
        questLog:UpdateCoordinates()
    end)
    self.coordsFrame = coords
    self:ApplyCoordinatesSetting()
end

questLog.Create = function(self)
    if (self.isCreated) then
        return
    end
    self.isCreated = true

    local theme = Theme()
    local window = CreateFrame('Frame', 'EXUIMapQuestFrame', UIParent)
    window:SetFrameStrata('HIGH')
    window:SetSize(MapWidth() + GAP + QUEST_WIDTH, MapHeight())
    window:SetPoint(OPEN_POINT[1], UIParent, OPEN_POINT[2], OPEN_POINT[3], OPEN_POINT[4])
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:EnableMouse(false)
    window:Hide()
    self.window = window
    tinsert(UISpecialFrames, 'EXUIMapQuestFrame')

    local mapHost = CreateFrame('Frame', nil, window)
    mapHost:SetSize(MapWidth(), MapHeight())
    ApplyMapChrome(mapHost)
    self.mapHost = mapHost

    local panel = CreateFrame('Frame', nil, window)
    panel:SetSize(QUEST_WIDTH, MapHeight())
    ApplyQuestChrome(panel)
    panel:EnableMouse(true)
    panel:RegisterForDrag('LeftButton')
    panel:SetScript('OnDragStart', function()
        window:StartMoving()
    end)
    panel:SetScript('OnDragStop', function()
        window:StopMovingOrSizing()
    end)
    self.questPanel = panel
    self:CreateDetailPanel(window)
    self:Layout()

    local loaded = C_AddOns.LoadAddOn('Blizzard_WorldMap')
    if (loaded) then
        local ok = pcall(function()
            self:CreateMap(mapHost)
        end)
        if (not ok and self.canvas) then
            self.canvas:Hide()
            self.canvas = nil
        end
    end

    if (not self.canvas) then
        local unavailable = mapHost:CreateFontString(nil, 'OVERLAY')
        unavailable:SetFont(FontPath(), TITLE_SIZE, 'OUTLINE')
        unavailable:SetPoint('CENTER')
        unavailable:SetText('Map could not be created')
        unavailable:SetTextColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
    end

    local close = CreateCloseButton(window, function()
        window:Hide()
    end)
    close:SetSize(24, 24)
    close:SetPoint('TOPRIGHT', mapHost, 'TOPRIGHT', -14, -14)
    close:SetFrameLevel(window:GetFrameLevel() + 100)
    self.closeButton = close

    local returnButton = CreateFrame('Button', nil, window)
    returnButton:SetFrameLevel(window:GetFrameLevel() + 100)
    returnButton:SetHeight(29)
    returnButton:SetPoint('BOTTOMLEFT', mapHost, 'BOTTOMLEFT', 14, 14)
    local returnIcon = returnButton:CreateTexture(nil, 'ARTWORK')
    returnIcon:SetSize(28, 29)
    returnIcon:SetTexture(HOME_TEXTURE)
    returnIcon:SetPoint('LEFT', 0, 0)
    local returnLabel = returnButton:CreateFontString(nil, 'OVERLAY')
    returnLabel:SetFont(FontPath(), 12, 'OUTLINE')
    returnLabel:SetText('Return')
    returnLabel:SetTextColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
    returnLabel:SetPoint('LEFT', returnIcon, 'RIGHT', 4, 0)
    local returnWidth = 40
    local widthOk, measured = pcall(returnLabel.GetStringWidth, returnLabel)
    if (widthOk and type(measured) == 'number' and measured > 1) then
        returnWidth = measured
    end
    returnButton:SetWidth(returnWidth + 4 + 28)
    returnButton:SetScript('OnEnter', function()
        returnLabel:SetTextColor(theme.text[1], theme.text[2], theme.text[3], 1)
    end)
    returnButton:SetScript('OnLeave', function()
        returnLabel:SetTextColor(theme.textMuted[1], theme.textMuted[2], theme.textMuted[3], 1)
    end)
    returnButton:SetScript('OnClick', function()
        local mapID = questLog:PlayerMapID()
        if (IsReadable(mapID) and mapID ~= 0) then
            questLog:ShowMap(mapID)
        end
    end)
    returnButton:Hide()
    self.returnButton = returnButton
    self:UpdateReturnButton()

    self:CreateCoordinates(mapHost)
    self:CreateQuestList(panel)
    self:CreateSearch(panel)
    self:CreateQuestCount(panel)

    window:HookScript('OnHide', function()
        questLog:CollapseSearch()
        questLog:DetachHandyNotes()
        questLog:DetachHereBeDragons()
        if (C_Map.CloseWorldMapInteraction) then
            C_Map.CloseWorldMapInteraction()
        end
        if (SOUNDKIT) then
            PlaySound(SOUNDKIT.IG_QUEST_LOG_CLOSE)
        end
    end)
end

-- Same as Blizzard's quest log: headers for the shown map's zone open up.
questLog.ExpandMapHeaders = function(self)
    for index = C_QuestLog.GetNumQuestLogEntries(), 1, -1 do
        local info = C_QuestLog.GetInfo(index)
        if (info and info.isHeader and info.isOnMap) then
            local key = HeaderKey(info)
            if (key) then
                self.collapsedHeaders[key] = nil
            end
            if (info.isCollapsed) then
                ExpandQuestHeader(index, true)
            end
        end
    end
end

questLog.Show = function(self)
    if (not self.enabled) then
        return
    end
    self:Create()
    self:HideBlizzardMap()
    local wasShown = self.window:IsShown()
    if (not wasShown) then
        self.window:ClearAllPoints()
        self.window:SetPoint(OPEN_POINT[1], UIParent, OPEN_POINT[2], OPEN_POINT[3], OPEN_POINT[4])
        self:ApplyPendingMap(true)
        self:ExpandMapHeaders()
        self.window:Show()
        if (self.canvas) then
            self.canvas:Show()
            C_Timer.After(0, function()
                if (questLog.canvas and questLog.canvas:IsShown() and questLog.canvas.OnFrameSizeChanged) then
                    questLog.canvas:OnFrameSizeChanged()
                end
            end)
        end
        if (SOUNDKIT) then
            PlaySound(SOUNDKIT.IG_QUEST_LOG_OPEN)
        end
    else
        self:ApplyPendingMap()
    end
    if (self.pendingQuestID) then
        local questID = self.pendingQuestID
        self.pendingQuestID = nil
        self:SelectQuest(questID)
    else
        self:Refresh()
    end
    self:AttachHandyNotes()
    self:AttachHereBeDragons()
    self:UpdateReturnButton()
    C_Timer.After(0, function()
        if (questLog.window and questLog.window:IsShown()) then
            questLog:Refresh()
        end
    end)
end

questLog.Toggle = function(self)
    if (not self.enabled) then
        return
    end
    self:Create()
    if (self.window:IsShown()) then
        self.window:Hide()
    else
        self:Show()
    end
end

questLog.Enable = function(self)
    if (not EXUI.IsRetail() and not EXUI.IsForever()) then
        return
    end
    self.enabled = true
    C_AddOns.LoadAddOn('Blizzard_WorldMap')
    self:EnsureBindingButton()
    self:InstallHooks()
    self:ApplyBindings()
end

questLog.Disable = function(self)
    self.enabled = false
    if (self.window and self.window:IsShown()) then
        self.window:Hide()
    end
    self:ApplyBindings()
end

questLog.Init = function(self)
    if (not EXUI.IsRetail() and not EXUI.IsForever()) then
        return
    end

    EXUI:RegisterEventHandler('ADDON_LOADED', 'quest-log-window-hooks', function(_, addon)
        if (addon == 'Blizzard_WorldMap' or addon == 'Blizzard_UIPanels_Game') then
            questLog:InstallHooks()
        end
        if ((addon == 'HandyNotes' or addon == 'TomTom' or addon == 'Questie') and questLog.window and questLog.window:IsShown()) then
            C_Timer.After(0, function()
                if (questLog.window and questLog.window:IsShown()) then
                    questLog:AttachHandyNotes()
                    questLog:AttachHereBeDragons()
                end
            end)
        end
    end)

    EXUI:RegisterEventHandler({ 'UPDATE_BINDINGS', 'PLAYER_REGEN_ENABLED' }, 'quest-log-window-bindings', function()
        if (questLog.enabled or questLog.bindingsDirty) then
            questLog:ApplyBindings()
        end
    end)

    EXUI:RegisterEventHandler({
        'ZONE_CHANGED',
        'ZONE_CHANGED_INDOORS',
        'ZONE_CHANGED_NEW_AREA',
        'NEW_WMO_CHUNK',
        'PLAYER_MAP_CHANGED',
    }, 'quest-log-window-return', function()
        if (questLog.enabled and questLog.window and questLog.window:IsShown()) then
            questLog:FollowPlayerMap()
        end
    end)

    EXUI:RegisterEventHandler({
        'QUEST_LOG_UPDATE',
        'QUEST_WATCH_LIST_CHANGED',
        'SUPER_TRACKING_CHANGED',
        'PLAYER_MONEY',
    }, 'quest-log-window-refresh', function()
        if (questLog.enabled and questLog.window and questLog.window:IsShown()) then
            questLog:Refresh()
        end
    end)

    if (customWindows.Data:GetValue('QuestLogEnabled') == true) then
        self:Enable()
    end
end
