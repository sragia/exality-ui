---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIObjectiveTrackerModule
local objectiveTracker = EXUI:GetModule('objective-tracker')

---@class EXUIObjectiveTrackerDefaults
local defaults = EXUI:GetModule('objective-tracker-defaults')

---@class EXUIObjectiveTrackerData
local trackerData = EXUI:GetModule('objective-tracker-data')

local LSM = LibStub('LibSharedMedia-3.0', true)

---@class EXUIObjectiveTrackerDisplay
local display = EXUI:GetModule('objective-tracker-display')

---@class EXUIQuestLogWindow
local questLogWindow = EXUI:GetModule('quest-log-window')

display.frame = nil
display.chipButtons = {}
display.categoryFrames = {}
display.blockFrames = {}
display.lineFrames = {}
display.progressBarFrames = {}
display.challengeModeBlockFrames = {}
display.scenarioHeaderTimerFrames = {}
display.questTimerFrames = {}
display.SCENARIO_CATEGORY_ID = 'scenario'
display.inEncounter = false

local DELVE_DISABLED_COLOR = { r = 0.5, g = 0.5, b = 0.5, a = 1 }
local DELVE_SPELL_ICON_SIZE = 26
local FONT_SHADOW_PREFIXES = { 'containerFont', 'moduleHeaderFont', 'blockHeaderFont', 'lineFont' }

display.categoryPool = CreateFramePool('Frame', UIParent, 'BackdropTemplate')
display.blockPool = CreateFramePool('Frame', UIParent, 'BackdropTemplate')
display.linePool = CreateFramePool('Frame', UIParent)
display.progressBarPool = CreateFramePool('Frame', UIParent)
display.subHeaderPool = CreateFramePool('Button', UIParent)
display.subHeaderFrames = {}
display.poiPool = nil
display.scrollTarget = nil
display.updateScheduled = false
display.emptyCategories = {}
display.colorCodeCache = {}

display.POI_TEMPLATE = 'ObjectiveTrackerPOIButtonTemplate'
display.POI_ICON_OFFSET = 22
display.POI_EDGE_INSET = 4
display.SCROLL_LEFT_INSET = 12
display.SCROLL_RIGHT_INSET = 12
display.PROGRESS_BAR_TEXTURE = 'ExalityUI Noisy'
display.FRAME_EDGE_INSET = 4
display.PANEL_CONTENT_INSET = 4

display.COLLAPSE_ICON_MINUS = [[Interface/Addons/ExalityUI/Assets/Images/ObjectiveTracker/minus.png]]
display.COLLAPSE_ICON_PLUS = [[Interface/Addons/ExalityUI/Assets/Images/ObjectiveTracker/plus.png]]
display.COLLAPSE_BUTTON_SIZE = 16
display.COLLAPSE_ICON_SIZE = 10
display.COLLAPSE_BUTTON_RIGHT_INSET = 2
display.SCROLL_WHEEL_STEP = 48
display.SCROLL_SMOOTH_SPEED = 18
display.AUTO_QUEST_POPUP_PAD = 6

display.EVENTS = {
    'PLAYER_ENTERING_WORLD',
    'ZONE_CHANGED',
    'ZONE_CHANGED_NEW_AREA',
    'QUEST_LOG_UPDATE',
    'QUEST_WATCH_LIST_CHANGED',
    'QUEST_ACCEPTED',
    'QUEST_AUTOCOMPLETE',
    'QUEST_TURNED_IN',
    'QUEST_REMOVED',
    'QUEST_POI_UPDATE',
    'TASK_PROGRESS_UPDATE',
    'CONTENT_TRACKING_UPDATE',
    'TRACKED_ACHIEVEMENT_LIST_CHANGED',
    'TRACKED_ACHIEVEMENT_UPDATE',
    'TRACKED_RECIPE_UPDATE',
    'BAG_UPDATE_DELAYED',
    'CURRENCY_DISPLAY_UPDATE',
    'SCENARIO_UPDATE',
    'SCENARIO_CRITERIA_UPDATE',
    'SCENARIO_SPELL_UPDATE',
    'UPDATE_UI_WIDGET',
    'DISPLAY_EVENT_TOASTS',
    'SPELL_TEXT_UPDATE',
    'ACTIVE_DELVE_DATA_UPDATE',
    'CHALLENGE_MODE_START',
    'CHALLENGE_MODE_COMPLETED',
    'CHALLENGE_MODE_RESET',
    'WORLD_STATE_TIMER_START',
    'WORLD_STATE_TIMER_STOP',
    'PERKS_ACTIVITIES_TRACKED_LIST_CHANGED',
    'PERKS_ACTIVITIES_TRACKED_UPDATED',
    'SUPER_TRACKING_CHANGED',
    'SUPER_TRACKING_PATH_UPDATED',
    'ENCOUNTER_START',
    'ENCOUNTER_END',
}

function display:OpenBlockDetails(blockData)
    if not blockData then
        return
    end

    if blockData.untrackType == 'quest' and blockData.untrackId then
        if ChatFrameUtil and ChatFrameUtil.TryInsertQuestLinkForQuestID then
            if ChatFrameUtil.TryInsertQuestLinkForQuestID(blockData.untrackId) then
                return
            end
        end
        if (questLogWindow.enabled and questLogWindow.ShowQuest) then
            questLogWindow:ShowQuest(blockData.untrackId)
            return
        end
        if QuestMapFrame_OpenToQuestDetails then
            QuestMapFrame_OpenToQuestDetails(blockData.untrackId)
        end
        return
    end

    if blockData.untrackType == 'achievement' and blockData.untrackId then
        if not AchievementFrame then
            AchievementFrame_LoadUI()
        end
        if AchievementFrame_SelectAchievement then
            AchievementFrame_SelectAchievement(blockData.untrackId)
            AchievementFrame:Show()
        end
    end
end

function display:HandleAutoQuestClick(blockData)
    local questID = blockData.untrackId
    if not questID then
        return false
    end

    if blockData.isAutoQuestPopUp then
        if blockData.autoQuestPopUpType == 'OFFER' then
            if ShowQuestOffer then
                ShowQuestOffer(questID)
            end
        elseif ShowQuestComplete then
            ShowQuestComplete(questID)
        end
        if RemoveAutoQuestPopUp then
            RemoveAutoQuestPopUp(questID)
        end
        self:RequestUpdate()
        return true
    end

    if blockData.untrackType == 'quest' and blockData.isComplete and blockData.isAutoComplete then
        if RemoveAutoQuestPopUp then
            RemoveAutoQuestPopUp(questID)
        end
        if ShowQuestComplete then
            ShowQuestComplete(questID)
        end
        self:RequestUpdate()
        return true
    end

    return false
end

function display:HandleBlockTitleClick(blockData, mouseButton)
    if not blockData then
        return
    end

    if mouseButton == 'MiddleButton' then
        if blockData.canUntrack then
            trackerData:UntrackBlock(blockData)
            objectiveTracker:Update()
        end
        return
    end

    if self:HandleAutoQuestClick(blockData) then
        return
    end

    if blockData.untrackType ~= 'quest' and blockData.untrackType ~= 'achievement' then
        return
    end

    if InCombatLockdown() then
        local customQuest = questLogWindow.enabled and blockData.untrackType == 'quest'
        if not customQuest then
            return
        end
    end

    self:OpenBlockDetails(blockData)
end

function display:GetTextAlign(db)
    if db.textAlign == 'RIGHT' then
        return 'RIGHT'
    end
    return 'LEFT'
end

function display:ApplyHeaderTitleLayout(title, header, db, padX, padY, minimizeButton, hideCollapseButton)
    local align = self:GetTextAlign(db)
    title:ClearAllPoints()
    title:SetPoint('TOP', header, 'TOP', 0, -padY)
    title:SetPoint('BOTTOM', header, 'BOTTOM', 0, padY)
    title:SetPoint('LEFT', header, 'LEFT', padX, 0)
    if hideCollapseButton or not minimizeButton or not minimizeButton:IsShown() then
        title:SetPoint('RIGHT', header, 'RIGHT', -padX, 0)
    else
        title:SetPoint('RIGHT', minimizeButton, 'LEFT', -4, 0)
    end
    title:SetJustifyH(align)
end

function display:GetCategoryCollapseButtonRightInset(db, padX)
    if db.customHeaderStyle then
        return padX
    end
    return self.COLLAPSE_BUTTON_RIGHT_INSET
end

function display:GetMaxScroll()
    if not self.frame then
        return 0
    end
    local scroll = self.frame.scroll
    local content = self.frame.content
    return math.max(0, content:GetHeight() - scroll:GetHeight())
end

function display:ClampScroll(value)
    return math.max(0, math.min(self:GetMaxScroll(), value or 0))
end

function display:GetScrollPosition()
    if not self.frame then
        return 0
    end
    return self.frame.scroll:GetVerticalScroll()
end

function display:StopSmoothScroll()
    if self.frame and self.frame.scroll then
        self.frame.scroll:SetScript('OnUpdate', nil)
    end
end

function display:StartSmoothScroll()
    local scroll = self.frame.scroll
    if scroll:GetScript('OnUpdate') then
        return
    end
    scroll:SetScript('OnUpdate', function(_, elapsed)
        display:UpdateSmoothScroll(elapsed)
    end)
end

function display:UpdateSmoothScroll(elapsed)
    local scroll = self.frame.scroll
    local target = self:ClampScroll(self.scrollTarget)
    self.scrollTarget = target
    local current = scroll:GetVerticalScroll()
    if math.abs(current - target) < 0.5 then
        scroll:SetVerticalScroll(target)
        self:StopSmoothScroll()
        return
    end
    scroll:SetVerticalScroll(current + (target - current) * math.min(1, elapsed * self.SCROLL_SMOOTH_SPEED))
end

function display:SetScrollPosition(value, immediate)
    if not self.frame then
        return
    end
    local scroll = self.frame.scroll
    local target = self:ClampScroll(value)
    self.scrollTarget = target
    if immediate or math.abs(scroll:GetVerticalScroll() - target) < 0.5 then
        scroll:SetVerticalScroll(target)
        self:StopSmoothScroll()
        return
    end
    self:StartSmoothScroll()
end

function display:ScrollBy(delta)
    local current = self.scrollTarget
    if current == nil then
        current = self:GetScrollPosition()
    end
    self:SetScrollPosition(current + delta)
end

function display:BindScrollWheel(frame)
    frame:EnableMouseWheel(true)
    frame:SetScript('OnMouseWheel', function(_, delta)
        display:ScrollBy(-delta * display.SCROLL_WHEEL_STEP)
    end)
end

function display:GetFont(name, size, flag)
    local path = LSM and LSM:Fetch('font', name) or ''
    return path, size, flag
end

function display:ApplyFontShadow(fontString, db, prefix)
    EXUI.utils.applyFontShadowFrom(fontString, db, prefix)
end

function display:GetSpacing(db)
    return defaults.SPACING_DEFAULTS
end

function display:GetCategorySpacing(db)
    local spacing = db.categorySpacing
    if spacing ~= nil then
        return spacing
    end
    return self:GetSpacing(db).moduleSpacing
end

function display:GetCategoryHeaderHeight(db, fontSize, fontFlag)
    local spacing = self:GetSpacing(db)
    local padY = spacing.headerPaddingY or 2
    local outlineExtra = fontFlag and fontFlag:find('OUTLINE', 1, true) and 2 or 0
    return math.max(spacing.headerHeight, fontSize + padY * 2 + outlineExtra)
end

function display:GetColor(db, key)
    local colors = db.colors or defaults.DEFAULT_COLORS
    local color = colors[key]
    if not color then
        if key == 'CategoryHeader' or key == 'BlockHeader' then
            color = colors.Header
        elseif key == 'CategoryHeaderHighlight' or key == 'BlockHeaderHighlight' then
            color = colors.HeaderHighlight
        end
    end
    return color or defaults.DEFAULT_COLORS[key] or defaults.DEFAULT_COLORS.Normal
end

local signatureParts = {}

function display:BeginPassCaches(db)
    self.layoutScale = self.frame and EXUI:GetLayoutScale(self.frame) or EXUI:GetLayoutScale(UIParent)
    self.passHeaderLineHeight = nil
    self.passProgressBarSettings = nil
    self.passDefaultProgressBarColors = nil
    self.passDb = db
end

function display:LayoutScalePixel(value, minPixels)
    if self.layoutScale then
        return EXUI:ScalePixelWithScale(value, self.layoutScale, minPixels)
    end
    return EXUI:ScalePixel(value, self.frame or UIParent, minPixels)
end

function display:FinishSignature()
    for i = 1, #signatureParts do
        local value = signatureParts[i]
        local valueType = type(value)
        if valueType ~= 'string' and valueType ~= 'number' then
            signatureParts[i] = value == nil and '' or tostring(value)
        end
    end
    local signature = table.concat(signatureParts, '\31')
    wipe(signatureParts)
    return signature
end

function display:GetSettingsSignature(db)
    signatureParts[#signatureParts + 1] = db.width
    signatureParts[#signatureParts + 1] = db.maxHeight
    signatureParts[#signatureParts + 1] = db.textAlign
    signatureParts[#signatureParts + 1] = db.activeFilter
    signatureParts[#signatureParts + 1] = db.containerCollapsed
    signatureParts[#signatureParts + 1] = db.hideContainerHeader
    signatureParts[#signatureParts + 1] = db.hideCollapseButtons
    signatureParts[#signatureParts + 1] = db.hideModuleMinimizeButtons
    signatureParts[#signatureParts + 1] = db.showCategoryChips
    signatureParts[#signatureParts + 1] = db.showQuestLevel
    signatureParts[#signatureParts + 1] = db.hideQuestPOI
    signatureParts[#signatureParts + 1] = db.showCategoryHeaderLine
    signatureParts[#signatureParts + 1] = db.categoryHeaderLineThickness
    local lineColor = db.categoryHeaderLineColor
    if lineColor then
        signatureParts[#signatureParts + 1] = lineColor.r
        signatureParts[#signatureParts + 1] = lineColor.g
        signatureParts[#signatureParts + 1] = lineColor.b
        signatureParts[#signatureParts + 1] = lineColor.a
    end
    signatureParts[#signatureParts + 1] = db.showQuestGroupLine
    signatureParts[#signatureParts + 1] = db.questGroupLineThickness
    local groupLineColor = db.questGroupLineColor
    if groupLineColor then
        signatureParts[#signatureParts + 1] = groupLineColor.r
        signatureParts[#signatureParts + 1] = groupLineColor.g
        signatureParts[#signatureParts + 1] = groupLineColor.b
        signatureParts[#signatureParts + 1] = groupLineColor.a
    end
    signatureParts[#signatureParts + 1] = db.categorySpacing
    signatureParts[#signatureParts + 1] = db.customHeaderStyle
    signatureParts[#signatureParts + 1] = db.blockHeaderFont
    signatureParts[#signatureParts + 1] = db.blockHeaderFontSize
    signatureParts[#signatureParts + 1] = db.blockHeaderFontFlag
    signatureParts[#signatureParts + 1] = db.lineFont
    signatureParts[#signatureParts + 1] = db.lineFontSize
    signatureParts[#signatureParts + 1] = db.lineFontFlag
    signatureParts[#signatureParts + 1] = db.moduleHeaderFont
    signatureParts[#signatureParts + 1] = db.moduleHeaderFontSize
    signatureParts[#signatureParts + 1] = db.moduleHeaderFontFlag
    signatureParts[#signatureParts + 1] = db.containerFont
    signatureParts[#signatureParts + 1] = db.containerFontSize
    signatureParts[#signatureParts + 1] = db.containerFontFlag
    for _, prefix in ipairs(FONT_SHADOW_PREFIXES) do
        signatureParts[#signatureParts + 1] = db[prefix .. 'Shadow']
        signatureParts[#signatureParts + 1] = db[prefix .. 'ShadowX']
        signatureParts[#signatureParts + 1] = db[prefix .. 'ShadowY']
        local shadowColor = db[prefix .. 'ShadowColor']
        if shadowColor then
            signatureParts[#signatureParts + 1] = shadowColor.r
            signatureParts[#signatureParts + 1] = shadowColor.g
            signatureParts[#signatureParts + 1] = shadowColor.b
            signatureParts[#signatureParts + 1] = shadowColor.a
        end
    end
    signatureParts[#signatureParts + 1] = db.progressBarHeight
    signatureParts[#signatureParts + 1] = db.progressBarBorderThickness
    signatureParts[#signatureParts + 1] = db.hideOnEncounter or db.hideInCombat
    signatureParts[#signatureParts + 1] = db.hideInMythicPlus
    signatureParts[#signatureParts + 1] = db.autoHideWhenEmpty
    if db.collapsedModules then
        local collapsedIds = {}
        for categoryId, collapsed in pairs(db.collapsedModules) do
            if collapsed then
                collapsedIds[#collapsedIds + 1] = categoryId
            end
        end
        table.sort(collapsedIds)
        for i = 1, #collapsedIds do
            signatureParts[#signatureParts + 1] = collapsedIds[i]
        end
    end
    local colors = db.colors
    if colors then
        local colorKeys = {}
        for key in pairs(colors) do
            colorKeys[#colorKeys + 1] = key
        end
        table.sort(colorKeys)
        for i = 1, #colorKeys do
            local color = colors[colorKeys[i]]
            signatureParts[#signatureParts + 1] = colorKeys[i]
            if color then
                signatureParts[#signatureParts + 1] = color.r
                signatureParts[#signatureParts + 1] = color.g
                signatureParts[#signatureParts + 1] = color.b
                signatureParts[#signatureParts + 1] = color.a
            end
        end
    end
    return self:FinishSignature()
end

function display:GetStructureKey(categories, db)
    for _, category in ipairs(categories) do
        signatureParts[#signatureParts + 1] = category.id
        signatureParts[#signatureParts + 1] = self:IsCategoryCollapsed(category.id, db) and '1' or '0'
        for _, block in ipairs(category.blocks) do
            signatureParts[#signatureParts + 1] = block.id
            signatureParts[#signatureParts + 1] = block.collapsed and '1' or '0'
            local textCount, barCount = 0, 0
            for _, objective in ipairs(block.objectives or {}) do
                if objective.text and objective.text ~= '' then
                    textCount = textCount + 1
                end
                if objective.showProgressBar then
                    barCount = barCount + 1
                end
            end
            local stage = block.stage
            local showStage = stage and stage.total and stage.total > 1
            local hasTimer = stage and stage.headerTimer and stage.headerTimer.widgetID
            local delve = block.delve
            local delveCount = 0
            local spellCount = 0
            local hasTier = false
            local hasHeader = false
            local hasReward = false
            if delve then
                if delve.currencies then
                    delveCount = #delve.currencies
                end
                if delve.spells then
                    spellCount = #delve.spells
                end
                hasTier = delve.tierText and delve.tierText ~= ''
                local headerText = delve.headerText
                hasHeader = headerText and headerText ~= '' and headerText ~= block.title
                hasReward = delve.reward ~= nil
            end
            signatureParts[#signatureParts + 1] = textCount
            signatureParts[#signatureParts + 1] = barCount
            signatureParts[#signatureParts + 1] = showStage and '1' or '0'
            signatureParts[#signatureParts + 1] = hasTimer and '1' or '0'
            signatureParts[#signatureParts + 1] = (stage and stage.description and stage.description ~= '') and '1' or
            '0'
            signatureParts[#signatureParts + 1] = (stage and stage.weightedProgress ~= nil) and '1' or '0'
            signatureParts[#signatureParts + 1] = delveCount
            signatureParts[#signatureParts + 1] = hasTier and '1' or '0'
            signatureParts[#signatureParts + 1] = hasHeader and '1' or '0'
            signatureParts[#signatureParts + 1] = spellCount
            signatureParts[#signatureParts + 1] = hasReward and '1' or '0'
            signatureParts[#signatureParts + 1] = block.challengeMode and '1' or '0'
            signatureParts[#signatureParts + 1] = block.questTimer and '1' or '0'
            signatureParts[#signatureParts + 1] = block.isAutoQuestPopUp and '1' or '0'
            signatureParts[#signatureParts + 1] = (block.untrackType == 'quest' and not block.isAutoQuestPopUp) and '1' or
            '0'
        end
    end
    return self:FinishSignature()
end

function display:GetContentSignature(categories)
    for _, category in ipairs(categories) do
        signatureParts[#signatureParts + 1] = category.id
        signatureParts[#signatureParts + 1] = category.label
        for _, block in ipairs(category.blocks) do
            signatureParts[#signatureParts + 1] = block.id
            signatureParts[#signatureParts + 1] = block.title
            signatureParts[#signatureParts + 1] = block.isComplete
            signatureParts[#signatureParts + 1] = block.isSuperTracked
            signatureParts[#signatureParts + 1] = block.isAutoQuestPopUp
            signatureParts[#signatureParts + 1] = block.questTimer and block.questTimer.duration
            for _, objective in ipairs(block.objectives or {}) do
                signatureParts[#signatureParts + 1] = objective.text
                signatureParts[#signatureParts + 1] = objective.finished
                signatureParts[#signatureParts + 1] = objective.failed
                signatureParts[#signatureParts + 1] = objective.colorKey
                signatureParts[#signatureParts + 1] = objective.showProgressBar
                signatureParts[#signatureParts + 1] = objective.progressPercent
            end
            local stage = block.stage
            if stage then
                signatureParts[#signatureParts + 1] = stage.current
                signatureParts[#signatureParts + 1] = stage.total
                signatureParts[#signatureParts + 1] = stage.title
                signatureParts[#signatureParts + 1] = stage.description
                signatureParts[#signatureParts + 1] = stage.weightedProgress
                signatureParts[#signatureParts + 1] = stage.headerTimer and stage.headerTimer.widgetID
            end
            local delve = block.delve
            if delve then
                signatureParts[#signatureParts + 1] = delve.tierText
                signatureParts[#signatureParts + 1] = delve.headerText
                for _, currency in ipairs(delve.currencies or {}) do
                    signatureParts[#signatureParts + 1] = currency.text
                    signatureParts[#signatureParts + 1] = currency.leadingText
                    signatureParts[#signatureParts + 1] = currency.iconFileID
                    signatureParts[#signatureParts + 1] = currency.isCurrencyMaxed
                end
                for _, spell in ipairs(delve.spells or {}) do
                    signatureParts[#signatureParts + 1] = spell.spellID
                    signatureParts[#signatureParts + 1] = spell.name
                    signatureParts[#signatureParts + 1] = spell.text
                    signatureParts[#signatureParts + 1] = spell.textShown
                    signatureParts[#signatureParts + 1] = spell.stackDisplay
                    signatureParts[#signatureParts + 1] = spell.icon
                    signatureParts[#signatureParts + 1] = spell.showAsEarned
                    signatureParts[#signatureParts + 1] = spell.disabled
                    signatureParts[#signatureParts + 1] = spell.tooltip
                end
                local reward = delve.reward
                if reward then
                    signatureParts[#signatureParts + 1] = reward.earned
                    signatureParts[#signatureParts + 1] = reward.atlas
                    signatureParts[#signatureParts + 1] = reward.earnedTooltip
                    signatureParts[#signatureParts + 1] = reward.unearnedTooltip
                end
            end
            local challengeMode = block.challengeMode
            if challengeMode then
                signatureParts[#signatureParts + 1] = challengeMode.levelText
                signatureParts[#signatureParts + 1] = challengeMode.timeLimit
                signatureParts[#signatureParts + 1] = challengeMode.timerID
            end
        end
    end
    return self:FinishSignature()
end

function display:TrackOwnedRow(parent, child)
    parent.ownedRows = parent.ownedRows or {}
    parent.ownedRows[#parent.ownedRows + 1] = child
    return child
end

function display:IsShownDelveSpell(spellID)
    if not spellID then
        return false
    end
    for _, blockFrame in ipairs(self.blockFrames) do
        local spells = blockFrame.blockData and blockFrame.blockData.delve and blockFrame.blockData.delve.spells
        if spells then
            for _, spell in ipairs(spells) do
                if spell.spellID == spellID then
                    return true
                end
            end
        end
    end
    return false
end

function display:RefreshDelveSpellStacks(delve)
    if not delve or not delve.widgetID or not delve.spells then
        return
    end

    local fresh = trackerData:GetScenarioHeaderDelvesInfoByWidgetID(delve.widgetID)
    if not fresh or not fresh.spells then
        if fresh then
            trackerData:ReleaseDelve(fresh)
        end
        return
    end

    local stacks = {}
    for _, spell in ipairs(fresh.spells) do
        if spell.spellID then
            stacks[spell.spellID] = spell.stackDisplay
        end
    end
    trackerData:ReleaseDelve(fresh)

    for _, spell in ipairs(delve.spells) do
        if spell.spellID and stacks[spell.spellID] ~= nil then
            spell.stackDisplay = stacks[spell.spellID]
        end
    end
end

function display:UpdateDelveSpellCounts()
    for _, blockFrame in ipairs(self.blockFrames) do
        local line = blockFrame.ownedDelveSpellLine
        local delve = blockFrame.blockData and blockFrame.blockData.delve
        local spells = delve and delve.spells
        if line and line.spellButtons and spells then
            self:RefreshDelveSpellStacks(delve)
            local index = 0
            for _, spell in ipairs(spells) do
                if self:FormatDelveSpellIcon(spell) then
                    index = index + 1
                    local button = line.spellButtons[index]
                    if button then
                        self:SetDelveSpellAmount(button, self:GetDelveSpellCountText(spell),
                            line.delveTextureKit or delve.frameTextureKit, DELVE_SPELL_ICON_SIZE)
                    end
                end
            end
        end
    end
end

function display:HasDelveSpellButtons()
    for _, blockFrame in ipairs(self.blockFrames) do
        local buttons = blockFrame.ownedDelveSpellLine and blockFrame.ownedDelveSpellLine.spellButtons
        if buttons and #buttons > 0 then
            return true
        end
    end
    return false
end

function display:QueueDelveSpellCountRefresh()
    if not self:HasDelveSpellButtons() then
        return
    end
    self:UpdateDelveSpellCounts()
    if self.delveSpellCountRefreshQueued then
        return
    end
    self.delveSpellCountRefreshQueued = true
    C_Timer.After(0.25, function()
        display.delveSpellCountRefreshQueued = false
        if objectiveTracker.enabled then
            display:UpdateDelveSpellCounts()
        end
    end)
end

function display:StartDelveSpellCountWatch()
    local hasSpells = false
    for _, blockFrame in ipairs(self.blockFrames) do
        if blockFrame.ownedDelveSpellLine and blockFrame.ownedDelveSpellLine.spellButtons and #blockFrame.ownedDelveSpellLine.spellButtons > 0 then
            hasSpells = true
            break
        end
    end
    if not hasSpells then
        self:StopDelveSpellCountWatch()
        return
    end
    if self.delveSpellCountTicker then
        self:UpdateDelveSpellCounts()
        return
    end
    self.delveSpellCountTicker = C_Timer.NewTicker(0.5, function()
        display:UpdateDelveSpellCounts()
    end)
    self:UpdateDelveSpellCounts()
end

function display:StopDelveSpellCountWatch()
    if self.delveSpellCountTicker then
        self.delveSpellCountTicker:Cancel()
        self.delveSpellCountTicker = nil
    end
end

function display:ReleaseLayout()
    self:StopChallengeModeTimerWatch()
    self:StopQuestTimerWatch()
    self:StopScenarioHeaderTimerWatch()
    self:StopDelveSpellCountWatch()

    for _, frame in ipairs(self.progressBarFrames) do
        self.progressBarPool:Release(frame)
    end
    for _, frame in ipairs(self.lineFrames) do
        self:ReleaseDelveSpellButtons(frame)
        frame:EnableMouse(false)
        frame.delveTooltip = nil
        frame.delveSpellID = nil
        frame.delveSpellTips = nil
        self.linePool:Release(frame)
    end
    for _, frame in ipairs(self.blockFrames) do
        frame.challengeModeTimer = nil
        frame.scenarioHeaderTimer = nil
        frame.questTimer = nil
        frame.ownedRows = nil
        frame.ownedStageLine = nil
        frame.ownedDescLine = nil
        frame.ownedDelveLines = nil
        frame.ownedDelveSpellLine = nil
        frame.ownedDelveRewardLine = nil
        frame.ownedTextLines = nil
        frame.ownedProgressBars = nil
        frame.challengeLevelLine = nil
        self:ReleaseBlockPOI(frame)
        self:ClearAutoQuestPopUpStyle(frame)
        self.blockPool:Release(frame)
    end
    for _, frame in ipairs(self.subHeaderFrames) do
        frame.blockData = nil
        self.subHeaderPool:Release(frame)
    end
    for _, frame in ipairs(self.categoryFrames) do
        frame.ownedBlockFrames = nil
        self.categoryPool:Release(frame)
    end
    wipe(self.subHeaderFrames)
    wipe(self.lineFrames)
    wipe(self.progressBarFrames)
    wipe(self.blockFrames)
    wipe(self.categoryFrames)
    wipe(self.challengeModeBlockFrames)
    wipe(self.scenarioHeaderTimerFrames)
    wipe(self.questTimerFrames)
    self.lastContentSignature = nil
    self.lastStructureKey = nil
    self.lastSettingsSignature = nil
end

function display:EnsurePOIPool()
    if self.poiPool then
        return
    end
    local template = self.POI_TEMPLATE
    if C_XMLUtil and C_XMLUtil.GetTemplateInfo and not C_XMLUtil.GetTemplateInfo(template) then
        template = 'POIButtonTemplate'
    end
    self.poiPool = CreateFramePool('Button', UIParent, template)
end

function display:ShouldShowQuestPOI(db)
    if db.hideQuestPOI then
        return false
    end
    return GetCVarBool('questPOI')
end

function display:ReleaseBlockPOI(frame)
    if frame.poiButton and self.poiPool then
        self.poiPool:Release(frame.poiButton)
        frame.poiButton = nil
    end
    frame.poiQuestID = nil
    frame.poiStyle = nil
end

function display:GetQuestPOIStyle(block)
    if block.isWorldQuest then
        return POIButtonUtil.Style.WorldQuest
    elseif block.isComplete then
        return POIButtonUtil.Style.QuestComplete
    end
    return POIButtonUtil.Style.QuestInProgress
end

function display:AttachQuestPOI(frame, block, db)
    if block.isAutoQuestPopUp or block.untrackType ~= 'quest' or not self:ShouldShowQuestPOI(db) then
        self:ReleaseBlockPOI(frame)
        return 0
    end
    if not POIButtonUtil then
        self:ReleaseBlockPOI(frame)
        return 0
    end

    local style = self:GetQuestPOIStyle(block)
    local questID = block.untrackId
    if frame.poiButton and frame.poiQuestID == questID then
        if frame.poiStyle ~= style then
            frame.poiButton:SetStyle(style)
            frame.poiStyle = style
        end
        frame.poiButton:SetSelected(block.isSuperTracked)
        if block.isWorldQuest and frame.poiButton.SetPingWorldMap then
            frame.poiButton:SetPingWorldMap(true)
        end
        frame.poiButton:UpdateButtonStyle()
        frame.poiButton:Show()
        return self.POI_ICON_OFFSET
    end

    self:ReleaseBlockPOI(frame)
    self:EnsurePOIPool()
    local poiButton = self.poiPool:Acquire()
    poiButton:SetParent(frame)
    poiButton:SetFrameLevel(frame:GetFrameLevel() + 2)
    poiButton:SetQuestID(questID)
    poiButton:SetStyle(style)
    poiButton:SetSelected(block.isSuperTracked)
    if block.isWorldQuest and poiButton.SetPingWorldMap then
        poiButton:SetPingWorldMap(true)
    end
    poiButton:UpdateButtonStyle()
    poiButton:Show()
    frame.poiButton = poiButton
    frame.poiQuestID = questID
    frame.poiStyle = style
    return self.POI_ICON_OFFSET
end

-- Same as Blizzard's tracker: quest titles take the quest's difficulty color.
function display:GetQuestDifficultyColors(block, db)
    if not db.questDifficultyColor or not block or block.untrackType ~= 'quest' or block.isWorldQuest
        or block.isAutoQuestPopUp then
        return nil
    end
    return GetDifficultyColor(C_PlayerInfo.GetContentDifficultyQuestForPlayer(block.untrackId))
end

function display:GetBlockTitle(block, db)
    local title = block.title or ''
    if not db.showQuestLevel or block.untrackType ~= 'quest' or block.isWorldQuest or block.isAutoQuestPopUp then
        return title
    end
    local level = C_QuestLog.GetQuestDifficultyLevel(block.untrackId)
    if level <= 0 then
        return title
    end
    return '[' .. level .. '] ' .. title
end

function display:GetBlockTitleColor(block, db)
    if block.isSuperTracked then
        return db.superTrackColor
    end
    return self:GetQuestDifficultyColors(block, db) or self:GetColor(db, 'BlockHeader')
end

function display:GetBlockTitleHighlightColor(block, db)
    local _, highlight = self:GetQuestDifficultyColors(block, db)
    return highlight or self:GetColor(db, 'BlockHeaderHighlight')
end

function display:SetBlockTitleColor(frame, block, db)
    local color = self:GetBlockTitleColor(block, db)
    frame.title:SetTextColor(color.r, color.g, color.b)
end

function display:ApplyAutoQuestPopUpStyle(frame, hovered)
    if not frame then
        return
    end

    local theme = EXUI.const.theme
    local accent = theme.accent
    local bg = theme.backgroundLight
    local deep = theme.backgroundDeep
    local borderAlpha = hovered and 1 or 0.8

    frame:SetBackdrop({
        edgeFile = [[Interface\Buttons\WHITE8x8]],
        edgeSize = 1,
    })
    frame:SetBackdropBorderColor(accent[1], accent[2], accent[3], borderAlpha)

    local gradient = frame.autoQuestGradient
    if not gradient then
        gradient = frame:CreateTexture(nil, 'BACKGROUND')
        gradient:SetTexture([[Interface\Buttons\WHITE8x8]])
        frame.autoQuestGradient = gradient
    end
    gradient:ClearAllPoints()
    gradient:SetPoint('TOPLEFT', frame, 'TOPLEFT', 1, -1)
    gradient:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -1, 1)
    gradient:Show()

    local topMix = hovered and 0.55 or 0.4
    local top = CreateColor(
        accent[1] * topMix + bg[1] * (1 - topMix),
        accent[2] * topMix + bg[2] * (1 - topMix),
        accent[3] * topMix + bg[3] * (1 - topMix),
        hovered and 0.72 or 0.55
    )
    local bottom = CreateColor(deep[1], deep[2], deep[3], hovered and 0.35 or 0.22)
    gradient:SetGradient('VERTICAL', bottom, top)
end

function display:ClearAutoQuestPopUpStyle(frame)
    if not frame then
        return
    end
    frame:SetBackdrop(nil)
    if frame.autoQuestGradient then
        frame.autoQuestGradient:Hide()
    end
end

function display:GetProgressBarTexture()
    if LSM then
        return LSM:Fetch('statusbar', self.PROGRESS_BAR_TEXTURE) or EXUI.const.textures.frame.solidBg
    end
    return [[Interface/Addons/ExalityUI/Assets/Images/StatusBar/noisy.tga]]
end

function display:GetDefaultProgressBarColors()
    if self.passDefaultProgressBarColors then
        return self.passDefaultProgressBarColors
    end
    local theme = EXUI.const.theme
    local colors = {
        fillColor = {
            r = theme.accent[1],
            g = theme.accent[2],
            b = theme.accent[3],
            a = theme.accent[4] or 1,
        },
        backgroundColor = {
            r = theme.backgroundDeep[1],
            g = theme.backgroundDeep[2],
            b = theme.backgroundDeep[3],
            a = theme.backgroundDeep[4] or 1,
        },
        borderColor = {
            r = theme.border[1],
            g = theme.border[2],
            b = theme.border[3],
            a = theme.border[4] or 1,
        },
    }
    self.passDefaultProgressBarColors = colors
    return colors
end

function display:GetProgressBarSettings(db)
    if self.passProgressBarSettings then
        return self.passProgressBarSettings
    end
    local themeColors = self:GetDefaultProgressBarColors()
    local settings = {
        height = db.progressBarHeight or 12,
        borderThickness = db.progressBarBorderThickness or 1,
        fillColor = db.progressBarFillColor or themeColors.fillColor,
        backgroundColor = db.progressBarBackgroundColor or themeColors.backgroundColor,
        borderColor = db.progressBarBorderColor or themeColors.borderColor,
    }
    self.passProgressBarSettings = settings
    return settings
end

function display:GetProgressBarFrameHeight(db, region)
    local settings = self:GetProgressBarSettings(db)
    local borderThickness = math.max(0, settings.borderThickness)
    if self.layoutScale then
        return EXUI:ScalePixelWithScale(settings.height + borderThickness * 2, self.layoutScale)
    end
    return EXUI:ScalePixels(settings.height + borderThickness * 2, region)
end

function display:ApplyProgressBarContentInsets(progressFrame, db)
    local settings = self:GetProgressBarSettings(db)
    local border = progressFrame.border
    local borderThickness = math.max(0, settings.borderThickness)
    local contentInset = borderThickness > 0 and EXUI:GetBorderInset(border, borderThickness) or 0

    progressFrame.bar:ClearAllPoints()
    progressFrame.bar:SetPoint('TOPLEFT', border, 'TOPLEFT', contentInset, -contentInset)
    progressFrame.bar:SetPoint('BOTTOMRIGHT', border, 'BOTTOMRIGHT', -contentInset, 0)
end

function display:FinalizeProgressBarLayout(progressFrame, db)
    if not progressFrame.border then
        return
    end

    local settings = self:GetProgressBarSettings(db)
    local borderThickness = math.max(0, settings.borderThickness)

    EXUI:SnapFrameToPixels(progressFrame)
    EXUI:SnapFrameToPixels(progressFrame.border)

    if progressFrame.border.PPBorder and borderThickness > 0 then
        progressFrame.border.PPBorder:SetBorderThickness(borderThickness)
    end

    self:ApplyProgressBarContentInsets(progressFrame, db)
end

function display:GetQuestProgressPercent(questID)
    if not questID then
        return 0
    end
    if GetQuestProgressBarPercent then
        return GetQuestProgressBarPercent(questID) or 0
    end
    if C_TaskQuest and C_TaskQuest.GetQuestProgressBarInfo then
        local progress = C_TaskQuest.GetQuestProgressBarInfo(questID)
        if progress then
            if progress <= 1 then
                return progress * 100
            end
            return progress
        end
    end
    return 0
end

function display:AcquireProgressBar(parent, width, indent, isRightAlign, db)
    local settings = self:GetProgressBarSettings(db)
    local borderThickness = math.max(0, settings.borderThickness)
    local totalLogicalHeight = settings.height + borderThickness * 2

    local frame = self.progressBarPool:Acquire()
    frame:SetParent(parent)
    frame:Show()
    frame:SetWidth(width)
    if self.layoutScale then
        frame:SetHeight(EXUI:ScalePixelWithScale(totalLogicalHeight, self.layoutScale))
    else
        EXUI:SetHeight(frame, totalLogicalHeight)
    end

    if not frame.border then
        frame.border = CreateFrame('Frame', nil, frame)
        frame.border.bg = frame.border:CreateTexture(nil, 'BACKGROUND')
        frame.border.bg:SetTexture(EXUI.const.textures.frame.solidBg)
        frame.border.bg:SetAllPoints()
    end
    frame.border:SetParent(frame)
    frame.border:ClearAllPoints()
    local scale = self.layoutScale or EXUI:GetLayoutScale(frame)
    if isRightAlign then
        EXUI:SetPointWithScale(frame.border, scale, 'TOPLEFT', frame, 'TOPLEFT', 0, 0)
        EXUI:SetPointWithScale(frame.border, scale, 'BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -indent, 0)
    else
        EXUI:SetPointWithScale(frame.border, scale, 'TOPLEFT', frame, 'TOPLEFT', indent, 0)
        EXUI:SetPointWithScale(frame.border, scale, 'BOTTOMRIGHT', frame, 'BOTTOMRIGHT', 0, 0)
    end

    local bg = settings.backgroundColor
    frame.border.bg:SetVertexColor(bg.r, bg.g, bg.b, bg.a or 1)

    if borderThickness > 0 then
        if not frame.border.PPBorder then
            frame.border.PPBorder = EXUI:AddPixelPerfectBorder(frame.border, borderThickness, { register = false })
        end
        local borderColor = settings.borderColor
        frame.border.PPBorder:SetBorderColor(borderColor.r, borderColor.g, borderColor.b, borderColor.a or 1)
        frame.border.PPBorder.Top:Show()
        frame.border.PPBorder.Bottom:Show()
        frame.border.PPBorder.Left:Show()
        frame.border.PPBorder.Right:Show()
    elseif frame.border.PPBorder then
        frame.border.PPBorder.Top:Hide()
        frame.border.PPBorder.Bottom:Hide()
        frame.border.PPBorder.Left:Hide()
        frame.border.PPBorder.Right:Hide()
    end

    frame.bar = frame.bar or CreateFrame('StatusBar', nil, frame.border)
    frame.bar:SetParent(frame.border)
    frame.bar:SetMinMaxValues(0, 100)
    frame.bar:SetStatusBarTexture(self:GetProgressBarTexture())
    local fill = settings.fillColor
    frame.bar:SetStatusBarColor(fill.r, fill.g, fill.b, fill.a or 1)

    frame.label = frame.label or frame.bar:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
    frame.label:SetParent(frame.bar)
    frame.label:ClearAllPoints()
    local align = self:GetTextAlign(db)
    local labelPad = self:LayoutScalePixel(4)
    frame.label:SetJustifyH(align)
    frame.label:SetPoint('TOP', frame.bar, 'TOP', 0, 0)
    frame.label:SetPoint('BOTTOM', frame.bar, 'BOTTOM', 0, 0)
    frame.label:SetPoint('LEFT', frame.bar, 'LEFT', labelPad, 0)
    frame.label:SetPoint('RIGHT', frame.bar, 'RIGHT', -labelPad, 0)
    local lineFontPath, lineFontSize, lineFontFlag = self:GetFont(db.lineFont, db.lineFontSize, db.lineFontFlag)
    frame.label:SetFont(lineFontPath, lineFontSize, lineFontFlag)
    self:ApplyFontShadow(frame.label, db, 'lineFont')
    local labelColor = self:GetColor(db, 'Normal')
    frame.label:SetTextColor(labelColor.r, labelColor.g, labelColor.b)

    return frame
end

function display:SetProgressBarPercent(progressFrame, percent, labelText)
    percent = math.max(0, math.min(100, percent or 0))
    progressFrame.bar:SetValue(percent)
    if labelText then
        progressFrame.label:SetText(labelText)
    else
        progressFrame.label:SetFormattedText(PERCENTAGE_STRING or '%d%%', percent)
    end
end

function display:AppendBlockRow(frame, element, blockHeight, spacing, db)
    element:ClearAllPoints()
    local yOffset = blockHeight + spacing.lineSpacing
    local scale = self.layoutScale or EXUI:GetLayoutScale(frame)
    EXUI:SetPointWithScale(element, scale, 'TOPLEFT', frame, 'TOPLEFT', 0, -yOffset)
    EXUI:SetPointWithScale(element, scale, 'TOPRIGHT', frame, 'TOPRIGHT', 0, -yOffset)

    if element.border and element.bar and db then
        self:FinalizeProgressBarLayout(element, db)
    end

    return blockHeight + spacing.lineSpacing + element:GetHeight()
end

function display:FormatColorCode(color)
    self.colorCodeCache = self.colorCodeCache or {}
    local key = (color.r or 0) .. ',' .. (color.g or 0) .. ',' .. (color.b or 0) .. ',' .. (color.a or 1)
    local cached = self.colorCodeCache[key]
    if cached then
        return cached
    end
    cached = CreateColor(color.r, color.g, color.b, color.a or 1)
    self.colorCodeCache[key] = cached
    return cached
end

function display:GetScenarioHeaderTimeRemaining(headerTimer)
    if not headerTimer or not headerTimer.widgetID
        or not C_UIWidgetManager
        or not C_UIWidgetManager.GetScenarioHeaderTimerWidgetVisualizationInfo
        or not Enum
        or not Enum.WidgetShownState then
        return nil
    end

    local info = C_UIWidgetManager.GetScenarioHeaderTimerWidgetVisualizationInfo(headerTimer.widgetID)
    if not info or info.shownState == Enum.WidgetShownState.Hidden then
        return nil
    end

    local timerValue = math.max(info.timerMin, math.min(info.timerMax, info.timerValue))
    return math.max(0, timerValue - info.timerMin)
end

function display:SetScenarioStageLineText(stageLine, stageLabel, timeRemaining, db, tierText, headerText)
    if not stageLine or not stageLine.text then
        return
    end

    local stageColor = self:GetColor(db, 'BlockHeader')
    local white = self:GetColor(db, 'NormalHighlight')
    local hasHeader = headerText and headerText ~= ''
    local hasTier = tierText and tierText ~= ''
    local hasStage = stageLabel and stageLabel ~= ''

    local parts = {}
    if hasHeader then
        parts[#parts + 1] = self:FormatColorCode(stageColor):WrapTextInColorCode(headerText)
    end
    if hasTier then
        parts[#parts + 1] = self:FormatColorCode(white):WrapTextInColorCode(tierText)
    end
    if hasStage then
        parts[#parts + 1] = self:FormatColorCode(stageColor):WrapTextInColorCode(stageLabel)
    end
    local label = table.concat(parts, ' - ')

    if timeRemaining == nil then
        stageLine.text:SetText(label)
        stageLine.text:SetTextColor(1, 1, 1)
        return
    end

    local timerColor = self:GetColor(db, 'NormalHighlight')
    local timerText = SecondsToClock(timeRemaining)
    if label ~= '' then
        stageLine.text:SetText(self:FormatColorCode(timerColor):WrapTextInColorCode(timerText) .. ' ' .. label)
    else
        stageLine.text:SetText(self:FormatColorCode(timerColor):WrapTextInColorCode(timerText))
    end
    stageLine.text:SetTextColor(1, 1, 1)
end

function display:FormatDelveCurrencyText(currency, iconSize)
    if not currency then
        return nil
    end

    local parts = {}
    if currency.leadingText and currency.leadingText ~= '' then
        parts[#parts + 1] = currency.leadingText
    end
    if currency.iconFileID and currency.iconFileID ~= 0 then
        iconSize = iconSize or 14
        if CreateTextureMarkup then
            parts[#parts + 1] = CreateTextureMarkup(currency.iconFileID, 64, 64, iconSize, iconSize, 0, 1, 0, 1)
        else
            parts[#parts + 1] = string.format('|T%d:%d:%d|t', currency.iconFileID, iconSize, iconSize)
        end
    end
    if currency.text and currency.text ~= '' then
        parts[#parts + 1] = currency.text
    end
    if #parts == 0 then
        return nil
    end

    return table.concat(parts, ' ')
end

function display:GetDelveHeaderText(block)
    local headerText = block and block.delve and block.delve.headerText
    if not headerText or headerText == '' or headerText == block.title then
        return nil
    end
    return headerText
end

function display:GetDelveSpellTooltipCount(spell)
    local spellID = spell and spell.spellID
    if not spellID or not C_TooltipInfo or not C_TooltipInfo.GetSpellByID then
        return nil
    end

    local data = C_TooltipInfo.GetSpellByID(spellID, false, true)
    if not data or not data.lines then
        return nil
    end

    for _, line in ipairs(data.lines) do
        local text = line.leftText
        if type(text) == 'string' and text ~= '' then
            local plain = text:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')
            local current = plain:match('(%d+)%s*/%s*%d+')
            if current then
                return current
            end
        end
    end

    return nil
end

function display:GetDelveSpellCountText(spell)
    if not spell then
        return nil
    end

    if spell.stackDisplay and spell.stackDisplay > 0 then
        return tostring(spell.stackDisplay)
    end

    local widgetText = spell.text
    if spell.textShown and widgetText and widgetText ~= '' and widgetText ~= spell.name and widgetText:match('^%d+$') then
        return widgetText
    end

    local description = spell.spellID and C_Spell and C_Spell.GetSpellDescription and
    C_Spell.GetSpellDescription(spell.spellID)
    if type(description) == 'string' and description ~= '' then
        local plain = description:gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '')
        local current = plain:match('(%d+)%s*/%s*%d+')
        if current then
            return current
        end
    end

    return self:GetDelveSpellTooltipCount(spell)
end

function display:FormatDelveSpellIcon(spell, iconSize)
    if not spell or not spell.icon or spell.icon == 0 then
        return nil
    end

    iconSize = iconSize or 14
    if CreateTextureMarkup then
        return CreateTextureMarkup(spell.icon, 64, 64, iconSize, iconSize, 0, 1, 0, 1)
    end
    return string.format('|T%d:%d:%d|t', spell.icon, iconSize, iconSize)
end

function display:FormatDelveSpellText(spell, iconSize, db)
    local icon = self:FormatDelveSpellIcon(spell, iconSize)
    if not icon then
        return nil
    end

    local countText = self:GetDelveSpellCountText(spell)
    if not countText then
        return icon
    end

    if db then
        countText = self:FormatColorCode(self:GetDelveSpellColor(db, spell)):WrapTextInColorCode(countText)
    end
    return icon .. ' ' .. countText
end

function display:FormatDelveSpellRow(spells, iconSize, db)
    if not spells or #spells == 0 then
        return nil
    end

    local parts = {}
    for _, spell in ipairs(spells) do
        local piece = self:FormatDelveSpellText(spell, iconSize, db)
        if piece then
            parts[#parts + 1] = piece
        end
    end
    if #parts == 0 then
        return nil
    end
    return table.concat(parts, '  ')
end

function display:GetDelveSpellColor(db, spell)
    if spell and spell.showAsEarned then
        return self:GetColor(db, 'Complete')
    end
    if spell and spell.disabled then
        return DELVE_DISABLED_COLOR
    end
    return self:GetColor(db, 'BlockHeader')
end

function display:GetDelveSpellTooltip(spell)
    if spell and spell.tooltip and spell.tooltip ~= '' then
        return spell.tooltip
    end
    return nil
end

function display:FormatDelveRewardText(reward, iconSize)
    if not reward or not reward.atlas or reward.atlas == '' then
        return nil
    end

    iconSize = iconSize or 14
    if CreateAtlasMarkup then
        return CreateAtlasMarkup(reward.atlas, iconSize, iconSize)
    end
    return string.format('|A:%s:%d:%d|a', reward.atlas, iconSize, iconSize)
end

function display:GetDelveRewardTooltip(reward)
    if not reward then
        return nil
    end
    local tooltip = reward.earned and reward.earnedTooltip or reward.unearnedTooltip
    if not tooltip or tooltip == '' then
        return nil
    end
    return tooltip
end

function display:EnsureDelveLineTooltip(line)
    if line.delveTooltipHooked then
        return
    end
    line.delveTooltipHooked = true
    line:SetScript('OnEnter', function(row)
        local tips = row.delveSpellTips
        if tips and #tips > 0 then
            GameTooltip:SetOwner(row, 'ANCHOR_RIGHT')
            if #tips == 1 and (not tips[1].tooltip or tips[1].tooltip == '') and tips[1].spellID then
                GameTooltip:SetSpellByID(tips[1].spellID)
                GameTooltip:Show()
                return
            end
            local shown = false
            for _, tip in ipairs(tips) do
                local title = tip.name
                local body = tip.tooltip
                if title and title ~= '' then
                    if not shown then
                        GameTooltip:SetText(title, 1, 0.82, 0, 1, true)
                    else
                        GameTooltip:AddLine(title, 1, 0.82, 0, true)
                    end
                    shown = true
                    if body and body ~= '' and body ~= title then
                        GameTooltip:AddLine(body, 1, 1, 1, true)
                    end
                elseif body and body ~= '' then
                    if not shown then
                        GameTooltip:SetText(body, 1, 1, 1, 1, true)
                    else
                        GameTooltip:AddLine(body, 1, 1, 1, true)
                    end
                    shown = true
                end
            end
            if shown then
                GameTooltip:Show()
            end
            return
        end
        if (not row.delveTooltip or row.delveTooltip == '') and not row.delveSpellID then
            return
        end
        GameTooltip:SetOwner(row, 'ANCHOR_RIGHT')
        if row.delveTooltip and row.delveTooltip ~= '' then
            GameTooltip:SetText(row.delveTooltip, 1, 1, 1, 1, true)
        else
            GameTooltip:SetSpellByID(row.delveSpellID)
        end
        GameTooltip:Show()
    end)
    line:SetScript('OnLeave', function()
        GameTooltip:Hide()
    end)
end

function display:SetDelveLineTooltip(line, tooltipText, spellID)
    line.delveSpellTips = nil
    line.delveTooltip = tooltipText
    line.delveSpellID = spellID
    if (tooltipText and tooltipText ~= '') or spellID then
        line:EnableMouse(true)
        self:EnsureDelveLineTooltip(line)
    else
        line:EnableMouse(false)
    end
end

function display:SetDelveSpellRowTooltip(line, spells)
    line.delveTooltip = nil
    line.delveSpellID = nil
    local tips = line.delveSpellTips
    if tips then
        wipe(tips)
    else
        tips = {}
        line.delveSpellTips = tips
    end
    for _, spell in ipairs(spells or {}) do
        if self:FormatDelveSpellIcon(spell) then
            local tip = {}
            tip.name = spell.name
            tip.tooltip = self:GetDelveSpellTooltip(spell)
            tip.spellID = spell.spellID
            tips[#tips + 1] = tip
        end
    end
    if #tips > 0 then
        line:EnableMouse(true)
        self:EnsureDelveLineTooltip(line)
    else
        line.delveSpellTips = nil
        line:EnableMouse(false)
    end
end

function display:PrepareTrackerLine(line, parent, blockWidth, lineIndent, isRightAlign, fontPath, fontSize, fontFlag)
    line:SetParent(parent)
    line:Show()
    line:SetWidth(blockWidth)
    line.text = line.text or line:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    line.text:SetParent(line)
    line.text:ClearAllPoints()
    if isRightAlign then
        line.text:SetPoint('TOPLEFT', line, 'TOPLEFT', 0, 0)
        line.text:SetPoint('TOPRIGHT', line, 'TOPRIGHT', -lineIndent, 0)
    else
        line.text:SetPoint('TOPLEFT', line, 'TOPLEFT', lineIndent, 0)
        line.text:SetPoint('TOPRIGHT', line, 'TOPRIGHT', 0, 0)
    end
    line.text:SetJustifyH(isRightAlign and 'RIGHT' or 'LEFT')
    line.text:SetWordWrap(false)
    line.text:SetFont(fontPath, fontSize, fontFlag)
    return line
end

function display:GetDelveSpellButtonPool()
    if not self.delveSpellButtonPool then
        self.delveSpellButtonPool = CreateFramePool('Button', UIParent)
    end
    return self.delveSpellButtonPool
end

function display:ReleaseDelveSpellButtons(line)
    if not line or not line.spellButtons then
        return
    end
    local pool = self.delveSpellButtonPool
    for i = 1, #line.spellButtons do
        local button = line.spellButtons[i]
        button.spellID = nil
        button:Hide()
        button:ClearAllPoints()
        if pool then
            pool:Release(button)
        end
        line.spellButtons[i] = nil
    end
end

function display:ConfigureDelveSpellButton(button)
    if not button.icon then
        button.icon = button:CreateTexture(nil, 'ARTWORK')
        button:SetScript('OnEnter', function(self)
            display:ShowDelveSpellTooltip(self)
        end)
        button:SetScript('OnLeave', function()
            display:HideDelveSpellTooltip()
        end)
    end
    if not button.amount then
        button.amount = button:CreateTexture(nil, 'OVERLAY')
    end
    if not button.count then
        button.count = button:CreateFontString(nil, 'OVERLAY', 'NumberFontNormal')
        button.count:SetJustifyH('CENTER')
        button.count:SetJustifyV('MIDDLE')
        local font, size = button.count:GetFont()
        if font then
            button.count:SetFont(font, size or 12, 'OUTLINE')
        end
    end
end

function display:SetDelveSpellAmount(button, countText, textureKit, iconSize)
    iconSize = iconSize or DELVE_SPELL_ICON_SIZE
    button.icon:ClearAllPoints()
    button.icon:SetPoint('TOPLEFT', button, 'TOPLEFT', 0, 0)
    button.icon:SetSize(iconSize, iconSize)
    button:SetSize(iconSize, iconSize)
    if button.amount then
        button.amount:Hide()
    end
    button.count:ClearAllPoints()
    button.count:SetPoint('TOPLEFT', button.icon, 'TOPLEFT', -1, 2)

    if not countText then
        button.count:Hide()
        return iconSize
    end

    button.count:SetText(countText)
    button.count:Show()
    return iconSize
end

function display:ShowDelveSpellTooltip(button)
    local spellID = button and button.spellID
    if not spellID then
        return
    end
    local tooltip = EmbeddedItemTooltip or GameTooltip
    if not tooltip or not tooltip.SetSpellByID then
        return
    end
    tooltip:SetOwner(button, 'ANCHOR_RIGHT')
    tooltip:SetSpellByID(spellID, false, true)
    tooltip:Show()
end

function display:HideDelveSpellTooltip()
    if EmbeddedItemTooltip then
        EmbeddedItemTooltip:Hide()
    end
    if GameTooltip then
        GameTooltip:Hide()
    end
end

function display:ApplyDelveSpellLine(line, spells, db, iconSize, textureKit)
    self:ReleaseDelveSpellButtons(line)
    line:EnableMouse(false)
    line.delveSpellTips = nil
    line.delveTooltip = nil
    line.delveSpellID = nil
    if line.text then
        line.text:SetText('')
    end

    iconSize = iconSize or DELVE_SPELL_ICON_SIZE
    line.delveIconSize = iconSize
    line.spellButtons = line.spellButtons or {}

    local visible = {}
    for _, spell in ipairs(spells or {}) do
        if self:FormatDelveSpellIcon(spell, iconSize) then
            visible[#visible + 1] = spell
        end
    end
    if #visible == 0 then
        return false
    end

    local gap = 6
    local blockWidth = line.delveBlockWidth or line:GetWidth()
    local lineIndent = line.delveLineIndent or 0
    local pool = self:GetDelveSpellButtonPool()
    textureKit = textureKit or line.delveTextureKit
    local buttons = {}
    local widths = {}

    for index, spell in ipairs(visible) do
        local button = pool:Acquire()
        button:SetParent(line)
        self:ConfigureDelveSpellButton(button)
        button.icon:SetTexture(spell.icon)
        button.icon:SetDesaturated(spell.disabled and true or false)
        button.spellID = spell.spellID
        widths[index] = self:SetDelveSpellAmount(button, self:GetDelveSpellCountText(spell), textureKit, iconSize)
        button:SetFrameLevel(line:GetFrameLevel() + 2)
        button:Show()
        buttons[index] = button
        line.spellButtons[#line.spellButtons + 1] = button
    end

    local total = 0
    for index, width in ipairs(widths) do
        total = total + width
        if index > 1 then
            total = total + gap
        end
    end
    local x = line.delveRightAlign and (blockWidth - lineIndent - total) or lineIndent
    for index, button in ipairs(buttons) do
        button:ClearAllPoints()
        button:SetPoint('TOPLEFT', line, 'TOPLEFT', x, 0)
        x = x + widths[index] + gap
    end

    line:SetHeight(iconSize)
    return true
end

function display:ApplyDelveRewardLine(line, reward, db, iconSize)
    local rewardText = self:FormatDelveRewardText(reward, iconSize)
    if not rewardText then
        return false
    end
    line.text:SetText(rewardText)
    local color = self:GetColor(db, reward.earned and 'Complete' or 'BlockHeader')
    line.text:SetTextColor(color.r, color.g, color.b)
    self:SetDelveLineTooltip(line, self:GetDelveRewardTooltip(reward), nil)
    return true
end

function display:AppendDelveSpells(frame, block, db, blockHeight, blockWidth, lineIndent, spacing)
    local spells = block.delve and block.delve.spells
    if not spells or #spells == 0 then
        return blockHeight
    end

    local align = self:GetTextAlign(db)
    local isRightAlign = align == 'RIGHT'
    local headerFontPath, headerFontSize, headerFontFlag = self:GetFont(db.blockHeaderFont, db.blockHeaderFontSize,
        db.blockHeaderFontFlag)
    local iconSize = DELVE_SPELL_ICON_SIZE
    local spellLine = self.linePool:Acquire()
    self:PrepareTrackerLine(spellLine, frame, blockWidth, lineIndent, isRightAlign, headerFontPath, headerFontSize,
        headerFontFlag)
    self:ApplyFontShadow(spellLine.text, db, 'blockHeaderFont')
    spellLine.delveBlockWidth = blockWidth
    spellLine.delveLineIndent = lineIndent
    spellLine.delveRightAlign = isRightAlign
    spellLine.delveTextureKit = block.delve and block.delve.frameTextureKit
    if not self:ApplyDelveSpellLine(spellLine, spells, db, iconSize, spellLine.delveTextureKit) then
        spellLine:EnableMouse(false)
        spellLine.delveTooltip = nil
        spellLine.delveSpellID = nil
        spellLine.delveSpellTips = nil
        self.linePool:Release(spellLine)
        return blockHeight
    end

    spellLine:SetHeight(iconSize)
    blockHeight = self:AppendBlockRow(frame, spellLine, blockHeight, spacing)
    self.lineFrames[#self.lineFrames + 1] = spellLine
    self:TrackOwnedRow(frame, spellLine)
    frame.ownedDelveSpellLine = spellLine
    return blockHeight
end

function display:AppendDelveReward(frame, block, db, blockHeight, blockWidth, lineIndent, spacing)
    local reward = block.delve and block.delve.reward
    if not reward then
        return blockHeight
    end

    local align = self:GetTextAlign(db)
    local isRightAlign = align == 'RIGHT'
    local lineTextWidth = blockWidth - lineIndent
    local headerFontPath, headerFontSize, headerFontFlag = self:GetFont(db.blockHeaderFont, db.blockHeaderFontSize,
        db.blockHeaderFontFlag)
    local iconSize = math.max(12, headerFontSize)
    local rewardLine = self.linePool:Acquire()
    self:PrepareTrackerLine(rewardLine, frame, blockWidth, lineIndent, isRightAlign, headerFontPath, headerFontSize,
        headerFontFlag)
    self:ApplyFontShadow(rewardLine.text, db, 'blockHeaderFont')
    if not self:ApplyDelveRewardLine(rewardLine, reward, db, iconSize) then
        rewardLine:EnableMouse(false)
        rewardLine.delveTooltip = nil
        rewardLine.delveSpellID = nil
        self.linePool:Release(rewardLine)
        return blockHeight
    end

    local rewardHeight = self:MeasureFontString(rewardLine.text, headerFontSize, lineTextWidth, headerFontFlag)
    rewardLine:SetHeight(rewardHeight)
    blockHeight = self:AppendBlockRow(frame, rewardLine, blockHeight, spacing)
    self.lineFrames[#self.lineFrames + 1] = rewardLine
    self:TrackOwnedRow(frame, rewardLine)
    frame.ownedDelveRewardLine = rewardLine
    return blockHeight
end

function display:AppendDelveCurrencies(frame, block, db, blockHeight, blockWidth, lineIndent, spacing)
    local currencies = block.delve and block.delve.currencies
    if not currencies or #currencies == 0 then
        return blockHeight
    end

    local align = self:GetTextAlign(db)
    local isRightAlign = align == 'RIGHT'
    local lineTextWidth = blockWidth - lineIndent
    local headerFontPath, headerFontSize, headerFontFlag = self:GetFont(db.blockHeaderFont, db.blockHeaderFontSize,
        db.blockHeaderFontFlag)
    local iconSize = math.max(12, headerFontSize)

    for _, currency in ipairs(currencies) do
        local currencyText = self:FormatDelveCurrencyText(currency, iconSize)
        if currencyText then
            local currencyLine = self.linePool:Acquire()
            currencyLine:SetParent(frame)
            currencyLine:Show()
            currencyLine:SetWidth(blockWidth)
            currencyLine.text = currencyLine.text or currencyLine:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
            currencyLine.text:SetParent(currencyLine)
            currencyLine.text:ClearAllPoints()
            if isRightAlign then
                currencyLine.text:SetPoint('TOPLEFT', currencyLine, 'TOPLEFT', 0, 0)
                currencyLine.text:SetPoint('TOPRIGHT', currencyLine, 'TOPRIGHT', -lineIndent, 0)
            else
                currencyLine.text:SetPoint('TOPLEFT', currencyLine, 'TOPLEFT', lineIndent, 0)
                currencyLine.text:SetPoint('TOPRIGHT', currencyLine, 'TOPRIGHT', 0, 0)
            end
            currencyLine.text:SetJustifyH(align)
            currencyLine.text:SetWordWrap(false)
            currencyLine.text:SetFont(headerFontPath, headerFontSize, headerFontFlag)
            self:ApplyFontShadow(currencyLine.text, db, 'blockHeaderFont')
            currencyLine.text:SetText(currencyText)
            local colorKey = currency.isCurrencyMaxed and 'Failed' or 'BlockHeader'
            local currencyColor = self:GetColor(db, colorKey)
            currencyLine.text:SetTextColor(currencyColor.r, currencyColor.g, currencyColor.b)

            local currencyHeight = self:MeasureFontString(currencyLine.text, headerFontSize, lineTextWidth,
                headerFontFlag)
            currencyLine:SetHeight(currencyHeight)
            blockHeight = self:AppendBlockRow(frame, currencyLine, blockHeight, spacing)
            self.lineFrames[#self.lineFrames + 1] = currencyLine
            self:TrackOwnedRow(frame, currencyLine)
            frame.ownedDelveLines = frame.ownedDelveLines or {}
            frame.ownedDelveLines[#frame.ownedDelveLines + 1] = currencyLine
        end
    end

    return blockHeight
end

function display:AppendScenarioStage(frame, block, db, blockHeight, blockWidth, lineIndent, spacing)
    local stage = block.stage
    local delve = block.delve
    local hasTier = delve and delve.tierText and delve.tierText ~= ''
    local hasLives = delve and delve.currencies and #delve.currencies > 0
    local headerText = self:GetDelveHeaderText(block)
    local hasSpells = delve and delve.spells and #delve.spells > 0
    local hasReward = delve and delve.reward ~= nil
    if not stage and not hasTier and not hasLives and not headerText and not hasSpells and not hasReward then
        return blockHeight
    end

    local showStage = stage and stage.total and stage.total > 1
    local headerTimer = stage and stage.headerTimer
    local timeRemaining = headerTimer and (headerTimer.timeRemaining or self:GetScenarioHeaderTimeRemaining(headerTimer))
    local hasTimer = timeRemaining ~= nil
    local showStageLine = showStage or hasTimer or hasTier or headerText
    if not showStageLine and not hasLives and not hasSpells and not hasReward then
        return blockHeight
    end

    local align = self:GetTextAlign(db)
    local isRightAlign = align == 'RIGHT'
    local lineTextWidth = blockWidth - lineIndent

    local headerFontPath, headerFontSize, headerFontFlag = self:GetFont(db.blockHeaderFont, db.blockHeaderFontSize,
        db.blockHeaderFontFlag)
    local lineFontPath, lineFontSize, lineFontFlag = self:GetFont(db.lineFont, db.lineFontSize, db.lineFontFlag)

    local stageLabel
    if showStage then
        stageLabel = string.format('%s %d/%d', STAGE or 'Stage', stage.current or 0, stage.total)
    end
    local tierText = hasTier and delve.tierText or nil

    if showStageLine then
        local stageLine = self.linePool:Acquire()
        stageLine:SetParent(frame)
        stageLine:Show()
        stageLine:SetWidth(blockWidth)
        stageLine.text = stageLine.text or stageLine:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
        stageLine.text:SetParent(stageLine)
        stageLine.text:ClearAllPoints()
        if isRightAlign then
            stageLine.text:SetPoint('TOPLEFT', stageLine, 'TOPLEFT', 0, 0)
            stageLine.text:SetPoint('TOPRIGHT', stageLine, 'TOPRIGHT', -lineIndent, 0)
        else
            stageLine.text:SetPoint('TOPLEFT', stageLine, 'TOPLEFT', lineIndent, 0)
            stageLine.text:SetPoint('TOPRIGHT', stageLine, 'TOPRIGHT', 0, 0)
        end
        stageLine.text:SetJustifyH(align)
        stageLine.text:SetWordWrap(true)
        stageLine.text:SetMaxLines(0)
        stageLine.text:SetNonSpaceWrap(false)
        stageLine.text:SetFont(headerFontPath, headerFontSize, headerFontFlag)
        self:ApplyFontShadow(stageLine.text, db, 'blockHeaderFont')
        self:SetScenarioStageLineText(stageLine, stageLabel, hasTimer and timeRemaining or nil, db, tierText, headerText)

        local stageHeight = self:MeasureFontString(stageLine.text, headerFontSize, lineTextWidth, headerFontFlag)
        stageLine:SetHeight(stageHeight)
        blockHeight = self:AppendBlockRow(frame, stageLine, blockHeight, spacing)
        self.lineFrames[#self.lineFrames + 1] = stageLine
        self:TrackOwnedRow(frame, stageLine)
        frame.ownedStageLine = stageLine

        if hasTimer and headerTimer and headerTimer.widgetID then
            frame.scenarioHeaderTimer = {
                widgetID = headerTimer.widgetID,
                stageLabel = stageLabel,
                tierText = tierText,
                headerText = headerText,
                stageLine = stageLine,
            }
            self.scenarioHeaderTimerFrames[#self.scenarioHeaderTimerFrames + 1] = frame.scenarioHeaderTimer
        end
    end

    blockHeight = self:AppendDelveSpells(frame, block, db, blockHeight, blockWidth, lineIndent, spacing)
    blockHeight = self:AppendDelveCurrencies(frame, block, db, blockHeight, blockWidth, lineIndent, spacing)
    blockHeight = self:AppendDelveReward(frame, block, db, blockHeight, blockWidth, lineIndent, spacing)

    local description = stage and stage.description
    if (showStage or hasTimer) and description and description ~= '' then
        local descLine = self.linePool:Acquire()
        descLine:SetParent(frame)
        descLine:Show()
        descLine:SetWidth(blockWidth)
        descLine.text = descLine.text or descLine:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
        descLine.text:SetParent(descLine)
        descLine.text:ClearAllPoints()
        if isRightAlign then
            descLine.text:SetPoint('TOPLEFT', descLine, 'TOPLEFT', 0, 0)
            descLine.text:SetPoint('TOPRIGHT', descLine, 'TOPRIGHT', -lineIndent, 0)
        else
            descLine.text:SetPoint('TOPLEFT', descLine, 'TOPLEFT', lineIndent, 0)
            descLine.text:SetPoint('TOPRIGHT', descLine, 'TOPRIGHT', 0, 0)
        end
        descLine.text:SetJustifyH(align)
        descLine.text:SetWordWrap(true)
        descLine.text:SetMaxLines(0)
        descLine.text:SetNonSpaceWrap(false)
        descLine.text:SetFont(lineFontPath, lineFontSize, lineFontFlag)
        self:ApplyFontShadow(descLine.text, db, 'lineFont')
        descLine.text:SetText(description)
        local descColor = self:GetColor(db, 'Normal')
        descLine.text:SetTextColor(descColor.r, descColor.g, descColor.b)

        local descHeight = self:MeasureFontString(descLine.text, lineFontSize, lineTextWidth, lineFontFlag)
        descLine:SetHeight(descHeight)
        blockHeight = self:AppendBlockRow(frame, descLine, blockHeight, spacing)
        self.lineFrames[#self.lineFrames + 1] = descLine
        self:TrackOwnedRow(frame, descLine)
        frame.ownedDescLine = descLine
    end

    if (showStage or hasTimer) and stage and stage.weightedProgress ~= nil then
        local progressFrame = self:AcquireProgressBar(frame, blockWidth, lineIndent, isRightAlign, db)
        self:SetProgressBarPercent(progressFrame, stage.weightedProgress)
        blockHeight = self:AppendBlockRow(frame, progressFrame, blockHeight, spacing, db)
        self.progressBarFrames[#self.progressBarFrames + 1] = progressFrame
        self:TrackOwnedRow(frame, progressFrame)
        frame.ownedStageProgressBar = progressFrame
    end

    return blockHeight
end

function display:UpdateScenarioHeaderTimers()
    local db = objectiveTracker.Data:GetDB()
    local needsRebuild = false

    for _, timer in ipairs(self.scenarioHeaderTimerFrames) do
        local timeRemaining = self:GetScenarioHeaderTimeRemaining(timer)
        if timeRemaining == nil then
            needsRebuild = true
        else
            self:SetScenarioStageLineText(timer.stageLine, timer.stageLabel, timeRemaining, db, timer.tierText,
                timer.headerText)
        end
    end

    if needsRebuild then
        self:RequestUpdate('SCENARIO_UPDATE')
    end
end

function display:StartScenarioHeaderTimerWatch()
    if #self.scenarioHeaderTimerFrames == 0 then
        self:StopScenarioHeaderTimerWatch()
        return
    end

    if self.scenarioHeaderTimerTicker then
        self:UpdateScenarioHeaderTimers()
        return
    end

    self.scenarioHeaderTimerTicker = C_Timer.NewTicker(0.1, function()
        display:UpdateScenarioHeaderTimers()
    end)
    self:UpdateScenarioHeaderTimers()
end

function display:StopScenarioHeaderTimerWatch()
    if self.scenarioHeaderTimerTicker then
        self.scenarioHeaderTimerTicker:Cancel()
        self.scenarioHeaderTimerTicker = nil
    end
end

function display:GetChallengeModeTimeLeft(challengeMode)
    if not challengeMode or not challengeMode.timerID or not challengeMode.timeLimit then
        return nil
    end

    local _, elapsedTime = GetWorldElapsedTime(challengeMode.timerID)
    elapsedTime = elapsedTime or 0
    return math.max(0, challengeMode.timeLimit - math.floor(elapsedTime))
end

function display:UpdateChallengeModeTimerLabel(progressFrame, timeLeft, db)
    if not progressFrame or not progressFrame.label then
        return
    end

    timeLeft = timeLeft or 0
    progressFrame.label:SetText(SecondsToClock(timeLeft))
    local colorKey = (timeLeft == 0) and 'TimeLeft' or 'NormalHighlight'
    local color = self:GetColor(db, colorKey)
    progressFrame.label:SetTextColor(color.r, color.g, color.b)
end

function display:UpdateChallengeModeTimers()
    local db = objectiveTracker.Data:GetDB()

    for _, blockFrame in ipairs(self.challengeModeBlockFrames) do
        local timer = blockFrame.challengeModeTimer
        if timer and timer.progressFrame then
            local timeLeft = self:GetChallengeModeTimeLeft(timer)
            if timeLeft ~= nil then
                if timer.timeLimit and timer.timeLimit > 0 then
                    timer.progressFrame.bar:SetValue((timeLeft / timer.timeLimit) * 100)
                end
                self:UpdateChallengeModeTimerLabel(timer.progressFrame, timeLeft, db)
            end
        end
    end
end

function display:StartChallengeModeTimerWatch()
    if #self.challengeModeBlockFrames == 0 then
        self:StopChallengeModeTimerWatch()
        return
    end

    if self.challengeModeTicker then
        self:UpdateChallengeModeTimers()
        return
    end

    self.challengeModeTicker = C_Timer.NewTicker(0.1, function()
        display:UpdateChallengeModeTimers()
    end)
    self:UpdateChallengeModeTimers()
end

function display:StopChallengeModeTimerWatch()
    if self.challengeModeTicker then
        self.challengeModeTicker:Cancel()
        self.challengeModeTicker = nil
    end
end

function display:UpdateQuestTimer(timer, db)
    local timeRemaining = timer.duration - (GetTime() - timer.startTime)
    if timeRemaining < -1 then
        return false
    end
    timeRemaining = math.max(0, timeRemaining)
    if timer.duration > 0 then
        timer.progressFrame.bar:SetValue((timeRemaining / timer.duration) * 100)
    end
    self:UpdateChallengeModeTimerLabel(timer.progressFrame, math.floor(timeRemaining), db)
    return true
end

function display:UpdateQuestTimers()
    local db = objectiveTracker.Data:GetDB()
    local needsRebuild = false

    for _, timer in ipairs(self.questTimerFrames) do
        if not self:UpdateQuestTimer(timer, db) and not timer.expired then
            timer.expired = true
            needsRebuild = true
        end
    end

    if needsRebuild then
        self:RequestUpdate('QUEST_LOG_UPDATE')
    end
end

function display:StartQuestTimerWatch()
    if #self.questTimerFrames == 0 then
        self:StopQuestTimerWatch()
        return
    end

    if self.questTimerTicker then
        self:UpdateQuestTimers()
        return
    end

    self.questTimerTicker = C_Timer.NewTicker(0.25, function()
        display:UpdateQuestTimers()
    end)
    self:UpdateQuestTimers()
end

function display:StopQuestTimerWatch()
    if self.questTimerTicker then
        self.questTimerTicker:Cancel()
        self.questTimerTicker = nil
    end
end

function display:AppendChallengeModeSection(frame, block, db, blockHeight, blockWidth, lineIndent, spacing)
    local challengeMode = block.challengeMode
    if not challengeMode then
        return blockHeight
    end

    local align = self:GetTextAlign(db)
    local isRightAlign = align == 'RIGHT'
    local lineTextWidth = blockWidth - lineIndent
    local headerFontPath, headerFontSize, headerFontFlag = self:GetFont(db.blockHeaderFont, db.blockHeaderFontSize,
        db.blockHeaderFontFlag)
    local lineTextWidth = blockWidth - lineIndent

    local levelLine = self.linePool:Acquire()
    levelLine:SetParent(frame)
    levelLine:Show()
    levelLine:SetWidth(blockWidth)
    levelLine.text = levelLine.text or levelLine:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    levelLine.text:SetParent(levelLine)
    levelLine.text:ClearAllPoints()
    if isRightAlign then
        levelLine.text:SetPoint('TOPLEFT', levelLine, 'TOPLEFT', 0, 0)
        levelLine.text:SetPoint('TOPRIGHT', levelLine, 'TOPRIGHT', -lineIndent, 0)
    else
        levelLine.text:SetPoint('TOPLEFT', levelLine, 'TOPLEFT', lineIndent, 0)
        levelLine.text:SetPoint('TOPRIGHT', levelLine, 'TOPRIGHT', 0, 0)
    end
    levelLine.text:SetJustifyH(align)
    levelLine.text:SetWordWrap(false)
    levelLine.text:SetFont(headerFontPath, headerFontSize, headerFontFlag)
    self:ApplyFontShadow(levelLine.text, db, 'blockHeaderFont')
    levelLine.text:SetText(challengeMode.levelText or '')
    local levelColor = self:GetColor(db, 'BlockHeader')
    levelLine.text:SetTextColor(levelColor.r, levelColor.g, levelColor.b)

    local levelHeight = self:MeasureFontString(levelLine.text, headerFontSize, lineTextWidth, headerFontFlag)
    levelLine:SetHeight(levelHeight)
    blockHeight = self:AppendBlockRow(frame, levelLine, blockHeight, spacing)
    self.lineFrames[#self.lineFrames + 1] = levelLine
    self:TrackOwnedRow(frame, levelLine)
    frame.challengeLevelLine = levelLine

    local progressFrame
    if challengeMode.timeLimit and challengeMode.timeLimit > 0 then
        local timeLeft = self:GetChallengeModeTimeLeft(challengeMode)
        local displayTime = timeLeft or challengeMode.timeLimit
        progressFrame = self:AcquireProgressBar(frame, blockWidth, lineIndent, isRightAlign, db)
        progressFrame.bar:SetValue((displayTime / challengeMode.timeLimit) * 100)
        self:UpdateChallengeModeTimerLabel(progressFrame, displayTime, db)
        blockHeight = self:AppendBlockRow(frame, progressFrame, blockHeight, spacing, db)
        self.progressBarFrames[#self.progressBarFrames + 1] = progressFrame
        self:TrackOwnedRow(frame, progressFrame)
    end

    frame.challengeModeTimer = {
        timerID = challengeMode.timerID,
        timeLimit = challengeMode.timeLimit,
        progressFrame = progressFrame,
    }
    self.challengeModeBlockFrames[#self.challengeModeBlockFrames + 1] = frame

    return blockHeight
end

function display:ApplyCollapseButtonStyle(button)
    local bg = EXUI.const.theme.backgroundLight
    local border = EXUI.const.theme.border
    button:SetBackdropColor(bg[1], bg[2], bg[3], 0.9)
    button:SetBackdropBorderColor(border[1], border[2], border[3], 1)
end

function display:StyleCollapseButtonIcon(icon)
    icon:SetTexCoord(0, 1, 0, 1)
    local white = EXUI.const.theme.white
    icon:SetVertexColor(white[1], white[2], white[3], 1)
end

function display:CreateMinimizeButton(parent)
    local button = CreateFrame('Button', nil, parent, 'BackdropTemplate')
    button:RegisterForClicks('LeftButtonUp')
    button:SetSize(self.COLLAPSE_BUTTON_SIZE, self.COLLAPSE_BUTTON_SIZE)
    button:SetBackdrop({
        bgFile = [[Interface\Buttons\WHITE8x8]],
        edgeFile = [[Interface\Buttons\WHITE8x8]],
        edgeSize = 1,
    })
    self:ApplyCollapseButtonStyle(button)

    button.iconMinus = button:CreateTexture(nil, 'ARTWORK')
    button.iconMinus:SetTexture(self.COLLAPSE_ICON_MINUS)
    button.iconMinus:SetSize(self.COLLAPSE_ICON_SIZE, self.COLLAPSE_ICON_SIZE)
    button.iconMinus:SetPoint('CENTER')
    self:StyleCollapseButtonIcon(button.iconMinus)

    button.iconPlus = button:CreateTexture(nil, 'ARTWORK')
    button.iconPlus:SetTexture(self.COLLAPSE_ICON_PLUS)
    button.iconPlus:SetSize(self.COLLAPSE_ICON_SIZE, self.COLLAPSE_ICON_SIZE)
    button.iconPlus:SetPoint('CENTER')
    self:StyleCollapseButtonIcon(button.iconPlus)
    button.iconPlus:Hide()

    function button:SetCollapsedState(collapsed)
        self.iconMinus:SetShown(not collapsed)
        self.iconPlus:SetShown(collapsed)
    end

    button:SetScript('OnEnter', function(btn)
        local hover = EXUI.const.theme.accentLight
        btn:SetBackdropColor(hover[1], hover[2], hover[3], 0.85)
    end)
    button:SetScript('OnLeave', function(btn)
        display:ApplyCollapseButtonStyle(btn)
    end)
    button:SetScript('OnMouseDown', function(btn)
        local pressed = EXUI.const.theme.backgroundDeep
        btn:SetBackdropColor(pressed[1], pressed[2], pressed[3], 0.9)
    end)
    button:SetScript('OnMouseUp', function(btn)
        if btn:IsMouseOver() then
            local hover = EXUI.const.theme.accentLight
            btn:SetBackdropColor(hover[1], hover[2], hover[3], 0.85)
        else
            display:ApplyCollapseButtonStyle(btn)
        end
    end)

    return button
end

function display:IsCategoryCollapsed(categoryId, db)
    return db.collapsedModules and db.collapsedModules[categoryId] == true
end

function display:ToggleCategoryCollapsed(categoryId)
    if not categoryId then
        return
    end
    local db = objectiveTracker.Data:GetDB()
    local collapsedModules = EXUI.utils.deepCloneTable(db.collapsedModules or {})
    if collapsedModules[categoryId] then
        collapsedModules[categoryId] = nil
    else
        collapsedModules[categoryId] = true
    end
    objectiveTracker.Data:SetValue('collapsedModules', collapsedModules)
    if PlaySound then
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
    objectiveTracker:Update()
end

function display:ToggleQuestGroupCollapsed(block)
    if not block or not block.isSubHeader then
        return
    end
    trackerData:ToggleQuestGroupCollapsed(block.title)
    if PlaySound then
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
    objectiveTracker:Update()
end

function display:ToggleContainerCollapsed()
    local db = objectiveTracker.Data:GetDB()
    objectiveTracker.Data:SetValue('containerCollapsed', not db.containerCollapsed)
    if PlaySound then
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
    objectiveTracker:Update()
end

function display:GetCollapsedFrameHeight(db)
    if db then
        local _, fontSize, fontFlag = self:GetFont(db.containerFont, db.containerFontSize, db.containerFontFlag)
        return self:GetCategoryHeaderHeight(db, fontSize, fontFlag)
            + (self.FRAME_EDGE_INSET + self.PANEL_CONTENT_INSET) * 2
    end
    return 32
end

function display:ApplyFramePositionAndSize(db, frameHeight)
    local frame = self.frame
    if not frame then
        return
    end

    local prevTop = frame:GetTop()
    local scaledHeight = EXUI:ScalePixel(frameHeight, frame)
    local previousHeight = frame:GetHeight()
    local heightChanged = not previousHeight or math.abs(previousHeight - scaledHeight) > 0.01

    EXUI:SetSize(frame, db.width, frameHeight)
    EXUI:SetPoint(frame, db.anchorPoint, UIParent, db.relativeAnchor, db.xOffset, db.yOffset)

    if heightChanged and prevTop then
        local newTop = frame:GetTop()
        if newTop then
            local deltaY = prevTop - newTop
            if math.abs(deltaY) > 0.01 then
                local point, relativeTo, relativePoint, xOfs, yOfs = frame:GetPoint(1)
                yOfs = (yOfs or 0) + deltaY
                frame:ClearAllPoints()
                EXUI:SetPoint(frame, point, relativeTo or UIParent, relativePoint or point, xOfs, yOfs)
                if not objectiveTracker.editorShowing then
                    objectiveTracker.Data:SetValue('anchorPoint', point)
                    objectiveTracker.Data:SetValue('relativeAnchor', relativePoint)
                    objectiveTracker.Data:SetValue('xOffset', xOfs)
                    objectiveTracker.Data:SetValue('yOffset', yOfs)
                end
            end
        end
    end
end

function display:CreateMainFrame()
    if self.frame then
        return self.frame
    end

    local frame = CreateFrame('Frame', 'EXUIObjectiveTrackerFrame', UIParent, 'BackdropTemplate')
    frame:SetFrameStrata('LOW')

    frame.background = CreateFrame('Frame', nil, frame, 'BackdropTemplate')
    frame.background:SetFrameLevel(0)
    self:ApplyBackgroundPoints(frame)

    frame.header = CreateFrame('Frame', nil, frame, 'BackdropTemplate')
    frame.header:SetHeight(24)

    frame.title = frame.header:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    frame.title:SetPoint('LEFT', frame.header, 'LEFT', 4, 0)
    frame.title:SetJustifyH('LEFT')

    frame.minimizeButton = self:CreateMinimizeButton(frame.header)
    frame.minimizeButton:SetPoint('RIGHT', frame.header, 'RIGHT', -self.COLLAPSE_BUTTON_RIGHT_INSET, 0)
    frame.minimizeButton:SetPoint('TOP', frame.header, 'TOP', 0, 0)
    frame.minimizeButton:SetScript('OnClick', function()
        display:ToggleContainerCollapsed()
    end)
    frame.title:SetPoint('RIGHT', frame.minimizeButton, 'LEFT', -4, 0)

    frame.chipBar = CreateFrame('Frame', nil, frame)
    frame.chipBar:SetHeight(18)

    frame.scroll = CreateFrame('ScrollFrame', nil, frame, 'BackdropTemplate')
    frame.scroll:SetClipsChildren(true)

    frame.content = CreateFrame('Frame', nil, frame.scroll)
    frame.scroll:SetScrollChild(frame.content)

    self:BindScrollWheel(frame)
    self:BindScrollWheel(frame.scroll)
    EXUI:RegisterSnapFrame(frame)

    self.frame = frame
    return frame
end

function display:EnsureChipButtons()
    if self.chipButtons.all then
        return
    end

    local function createChip(parent, label, filterId, width, fullLabel)
        local button = CreateFrame('Button', nil, parent, 'BackdropTemplate')
        button:SetSize(width or 28, 16)
        button.fullLabel = fullLabel or label
        button.filterId = filterId
        button.text = button:CreateFontString(nil, 'OVERLAY', 'GameFontHighlightSmall')
        button.text:SetPoint('CENTER')
        button.text:SetText(label)
        button:SetBackdrop({
            bgFile = [[Interface\Buttons\WHITE8x8]],
            edgeFile = [[Interface\Buttons\WHITE8x8]],
            edgeSize = 1,
        })
        button:SetScript('OnClick', function()
            objectiveTracker.Data:SetValue('activeFilter', filterId)
            display:RefreshChipStates()
            objectiveTracker:Update()
        end)
        button:SetScript('OnEnter', function(btn)
            GameTooltip:SetOwner(btn, 'ANCHOR_BOTTOM')
            GameTooltip:SetText(btn.fullLabel or label, 1, 1, 1)
            GameTooltip:Show()
        end)
        button:SetScript('OnLeave', function()
            GameTooltip:Hide()
        end)
        return button
    end

    local bar = self.frame.chipBar
    self.chipButtons.all = createChip(bar, 'All', defaults.FILTER_ALL, 28, 'All Categories')
    self.chipButtons.all:SetPoint('LEFT', bar, 'LEFT', 0, 0)

    local prev = self.chipButtons.all
    for _, entry in ipairs(defaults.MODULE_ENTRIES) do
        local button = createChip(bar, entry.shortLabel or entry.label, entry.id,
            math.max(28, (#(entry.shortLabel or entry.label) * 7) + 10), entry.label)
        button:SetPoint('LEFT', prev, 'RIGHT', 2, 0)
        self.chipButtons[entry.id] = button
        prev = button
    end
end

function display:RefreshChipStates()
    local db = objectiveTracker.Data:GetDB()
    if not self.frame then
        return
    end

    self:EnsureChipButtons()

    if self:ShouldHideOnEncounter(db) then
        for _, button in pairs(self.chipButtons) do
            button:Hide()
        end
        if not db.containerCollapsed then
            local frame = self.frame
            local leftInset, rightInset = self:GetFrameContentInsets()
            frame.chipBar:Hide()
            if db.hideContainerHeader then
                frame.scroll:ClearAllPoints()
                frame.scroll:SetPoint('TOPLEFT', frame, 'TOPLEFT', leftInset, -leftInset)
                frame.scroll:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -rightInset, rightInset)
            else
                self:ApplyScrollPoints(frame, frame.header)
            end
        end
        return
    end

    if db.showCategoryChips == false then
        if db.activeFilter ~= defaults.FILTER_ALL then
            objectiveTracker.Data:SetValue('activeFilter', defaults.FILTER_ALL)
            db = objectiveTracker.Data:GetDB()
        end
        for _, button in pairs(self.chipButtons) do
            button:Hide()
        end
        if db.containerCollapsed then
            return
        end
        local frame = self.frame
        local leftInset, rightInset = self:GetFrameContentInsets()
        frame.chipBar:Hide()
        if db.hideContainerHeader then
            frame.scroll:ClearAllPoints()
            frame.scroll:SetPoint('TOPLEFT', frame, 'TOPLEFT', leftInset, -leftInset)
            frame.scroll:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -rightInset, rightInset)
        else
            self:ApplyScrollPoints(frame, frame.header)
        end
        return
    end

    local present, presentCount = trackerData:GetPresentCategoryIds()
    if db.activeFilter ~= defaults.FILTER_ALL and not present[db.activeFilter] then
        objectiveTracker.Data:SetValue('activeFilter', defaults.FILTER_ALL)
        db = objectiveTracker.Data:GetDB()
    end

    local visibleChips = {}
    if presentCount > 1 then
        local order = { defaults.FILTER_ALL }
        for _, entry in ipairs(defaults.MODULE_ENTRIES) do
            order[#order + 1] = entry.id
        end

        for _, filterId in ipairs(order) do
            local button = self.chipButtons[filterId]
            if button then
                local showChip = false
                if filterId == defaults.FILTER_ALL then
                    showChip = true
                else
                    showChip = present[filterId] and db.chipEnabled[filterId] ~= false
                end

                if showChip then
                    button:Show()
                    visibleChips[#visibleChips + 1] = button

                    local active = db.activeFilter == filterId
                    local accent = EXUI.const.theme.accent
                    local bg = EXUI.const.theme.backgroundLight
                    if active then
                        button:SetBackdropColor(accent[1], accent[2], accent[3], 0.85)
                        button:SetBackdropBorderColor(accent[1], accent[2], accent[3], 1)
                    else
                        button:SetBackdropColor(bg[1], bg[2], bg[3], 0.9)
                        button:SetBackdropBorderColor(EXUI.const.theme.border[1], EXUI.const.theme.border[2],
                            EXUI.const.theme.border[3], 1)
                    end
                else
                    button:Hide()
                end
            end
        end

        local isRightAlign = self:GetTextAlign(db) == 'RIGHT'
        local chipBar = self.frame.chipBar
        for _, button in pairs(self.chipButtons) do
            button:ClearAllPoints()
        end
        if isRightAlign then
            for index = #visibleChips, 1, -1 do
                local button = visibleChips[index]
                if index == #visibleChips then
                    button:SetPoint('RIGHT', chipBar, 'RIGHT', 0, 0)
                else
                    button:SetPoint('RIGHT', visibleChips[index + 1], 'LEFT', -2, 0)
                end
            end
        else
            for index, button in ipairs(visibleChips) do
                if index == 1 then
                    button:SetPoint('LEFT', chipBar, 'LEFT', 0, 0)
                else
                    button:SetPoint('LEFT', visibleChips[index - 1], 'RIGHT', 2, 0)
                end
            end
        end
    else
        for _, button in pairs(self.chipButtons) do
            button:Hide()
        end
    end

    if db.containerCollapsed then
        return
    end

    local frame = self.frame
    local leftInset, rightInset = self:GetFrameContentInsets()
    if #visibleChips > 0 then
        frame.chipBar:Show()
        frame.chipBar:ClearAllPoints()
        if db.hideContainerHeader then
            frame.chipBar:SetPoint('TOPLEFT', frame, 'TOPLEFT', leftInset, -leftInset)
            frame.chipBar:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', -rightInset, -leftInset)
        else
            frame.chipBar:SetPoint('TOPLEFT', frame.header, 'BOTTOMLEFT', 0, -2)
            frame.chipBar:SetPoint('TOPRIGHT', frame.header, 'BOTTOMRIGHT', 0, -2)
        end
        self:ApplyScrollPoints(frame, frame.chipBar)
    else
        frame.chipBar:Hide()
        if db.hideContainerHeader then
            frame.scroll:ClearAllPoints()
            frame.scroll:SetPoint('TOPLEFT', frame, 'TOPLEFT', leftInset, -leftInset)
            frame.scroll:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -rightInset, rightInset)
        else
            self:ApplyScrollPoints(frame, frame.header)
        end
    end
end

function display:GetFrameContentInsets()
    local inset = self.FRAME_EDGE_INSET + self.PANEL_CONTENT_INSET
    return inset, inset
end

function display:ApplyBackgroundPoints(frame)
    local edge = self.FRAME_EDGE_INSET
    frame.background:ClearAllPoints()
    frame.background:SetPoint('TOPLEFT', frame, 'TOPLEFT', edge, -edge)
    frame.background:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -edge, edge)
end

function display:ApplyPanelBackground(frame, db)
    self:ApplyBackgroundPoints(frame)

    if not db.showBackground then
        frame.background:Hide()
        return
    end

    frame.background:Show()

    local bg = db.panelBackgroundColor or { r = 0, g = 0, b = 0, a = 1 }
    local border = db.panelBorderColor or {
        r = EXUI.const.theme.border[1],
        g = EXUI.const.theme.border[2],
        b = EXUI.const.theme.border[3],
        a = 1,
    }
    local thickness = db.panelBorderThickness or 1
    local opacity = (db.backgroundOpacity or 85) / 100

    if thickness > 0 then
        frame.background:SetBackdrop({
            bgFile = [[Interface\Buttons\WHITE8x8]],
            edgeFile = [[Interface\Buttons\WHITE8x8]],
            edgeSize = thickness,
        })
        frame.background:SetBackdropBorderColor(border.r, border.g, border.b, border.a or 1)
    else
        frame.background:SetBackdrop({
            bgFile = [[Interface\Buttons\WHITE8x8]],
        })
    end
    frame.background:SetBackdropColor(bg.r, bg.g, bg.b, (bg.a or 1) * opacity)
end

function display:ApplyContainerHeaderPoints(header, parent)
    local leftInset, rightInset = self:GetFrameContentInsets()
    header:ClearAllPoints()
    header:SetPoint('TOPLEFT', parent, 'TOPLEFT', leftInset, -leftInset)
    header:SetPoint('TOPRIGHT', parent, 'TOPRIGHT', -rightInset, -leftInset)
end

function display:ApplyScrollPoints(frame, topAnchor)
    local _, rightInset = self:GetFrameContentInsets()
    frame.scroll:ClearAllPoints()
    frame.scroll:SetPoint('TOPLEFT', topAnchor, 'BOTTOMLEFT', 0, -4)
    frame.scroll:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', -rightInset, rightInset)
end

function display:GetBlockSideInsets(db)
    local spacing = self:GetSpacing(db)
    local sideInset = self.SCROLL_LEFT_INSET
    if self:GetTextAlign(db) == 'RIGHT' then
        sideInset = self.SCROLL_RIGHT_INSET
    end
    return spacing.blockOffsetX, sideInset
end

function display:GetLayoutWidths(db)
    local leftInset, rightInset = self:GetFrameContentInsets()
    local contentWidth = db.width - leftInset - rightInset
    local categoryWidth = contentWidth
    local blockOffsetX, sideInset = self:GetBlockSideInsets(db)
    local blockWidth = categoryWidth - blockOffsetX - sideInset
    return contentWidth, categoryWidth, blockWidth, 0, 0
end

function display:MeasureFontString(fontString, fallbackHeight, textWidth, fontFlag)
    if textWidth and textWidth > 0 then
        fontString:SetWidth(textWidth)
    end
    fontString:SetHeight(0)
    local height = fontString:GetStringHeight()
    if not height or height <= 0 then
        height = fontString:GetHeight()
    end
    if not height or height <= 0 then
        height = fallbackHeight
    end
    local padding = self:LayoutScalePixel(1)
    if fontFlag and fontFlag:find('OUTLINE', 1, true) then
        padding = padding + self:LayoutScalePixel(1)
    end
    return height + padding
end

function display:GetCategoryHeaderLineHeight(db)
    if self.passHeaderLineHeight ~= nil then
        return self.passHeaderLineHeight
    end
    local height = 0
    if db.showCategoryHeaderLine then
        height = self:LayoutScalePixel(db.categoryHeaderLineThickness or 1)
    end
    self.passHeaderLineHeight = height
    return height
end

function display:ApplyCategoryHeaderLine(frame, db)
    local lineHeight = self:GetCategoryHeaderLineHeight(db)
    if lineHeight <= 0 then
        if frame.headerLine then
            frame.headerLine:Hide()
        end
        return lineHeight, frame.header
    end

    frame.headerLine = frame.headerLine or frame:CreateTexture(nil, 'ARTWORK')
    frame.headerLine:SetParent(frame)
    frame.headerLine:Show()
    frame.headerLine:SetHeight(lineHeight)
    frame.headerLine:ClearAllPoints()
    frame.headerLine:SetPoint('TOPLEFT', frame.header, 'BOTTOMLEFT', 0, 0)
    frame.headerLine:SetPoint('TOPRIGHT', frame.header, 'BOTTOMRIGHT', 0, 0)

    local color = db.categoryHeaderLineColor or {
        r = EXUI.const.theme.accent[1],
        g = EXUI.const.theme.accent[2],
        b = EXUI.const.theme.accent[3],
        a = 1,
    }
    frame.headerLine:SetTexture(EXUI.const.textures.frame.gradient)
    if self:GetTextAlign(db) == 'RIGHT' then
        frame.headerLine:SetTexCoord(1, 0, 0, 1)
    else
        frame.headerLine:SetTexCoord(0, 1, 0, 1)
    end
    frame.headerLine:SetVertexColor(color.r, color.g, color.b, color.a or 1)

    return lineHeight, frame.headerLine
end

function display:CreateCategoryFrame(parent, category, db, categoryWidth)
    local spacing = self:GetSpacing(db)
    local frame = self.categoryPool:Acquire()
    frame:SetParent(parent)
    frame:Show()
    frame.categoryId = category.id
    frame.ownedBlockFrames = frame.ownedBlockFrames or {}
    wipe(frame.ownedBlockFrames)
    frame:SetWidth(categoryWidth)

    frame.header = frame.header or CreateFrame('Frame', nil, frame, 'BackdropTemplate')
    frame.header:SetParent(frame)
    frame.header:ClearAllPoints()
    frame.header:SetPoint('TOPLEFT', frame, 'TOPLEFT', 0, 0)
    frame.header:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', 0, 0)

    local padX = spacing.headerPaddingX or 4
    local padY = spacing.headerPaddingY or 2
    local fontPath, fontSize, fontFlag = self:GetFont(db.moduleHeaderFont, db.moduleHeaderFontSize,
        db.moduleHeaderFontFlag)
    local categoryHeaderHeight = self:GetCategoryHeaderHeight(db, fontSize, fontFlag)
    frame.header:SetHeight(categoryHeaderHeight)
    frame.categoryHeaderHeight = categoryHeaderHeight

    if db.customHeaderStyle then
        local bg = db.headerBackgroundColor
        local border = db.headerBorderColor
        local thickness = db.headerBorderThickness or 0
        if thickness > 0 then
            frame.header:SetBackdrop({
                bgFile = [[Interface\Buttons\WHITE8x8]],
                edgeFile = [[Interface\Buttons\WHITE8x8]],
                edgeSize = thickness,
            })
            frame.header:SetBackdropBorderColor(border.r, border.g, border.b, border.a)
        else
            frame.header:SetBackdrop({
                bgFile = [[Interface\Buttons\WHITE8x8]],
            })
        end
        frame.header:SetBackdropColor(bg.r, bg.g, bg.b, bg.a)
    else
        frame.header:SetBackdrop(nil)
    end

    if not frame.headerClick then
        frame.headerClick = CreateFrame('Button', nil, frame.header)
        frame.headerClick:SetFrameLevel(frame.header:GetFrameLevel() + 5)
        frame.headerClick:RegisterForClicks('LeftButtonUp')
        frame.headerClick:EnableMouse(true)
        frame.headerClick:SetScript('OnClick', function(btn)
            if btn.categoryId then
                display:ToggleCategoryCollapsed(btn.categoryId)
            end
        end)
    end
    frame.headerClick:SetFrameLevel(frame.header:GetFrameLevel() + 5)
    frame.headerClick:ClearAllPoints()
    frame.headerClick:SetAllPoints(frame.header)
    frame.headerClick.categoryId = category.id
    frame.headerClick:Show()

    if not frame.minimizeButton then
        frame.minimizeButton = self:CreateMinimizeButton(frame.header)
    end
    frame.minimizeButton:SetScript('OnClick', function(btn)
        if btn.categoryId then
            display:ToggleCategoryCollapsed(btn.categoryId)
        end
    end)
    frame.minimizeButton:SetFrameLevel(frame.headerClick:GetFrameLevel() + 2)
    frame.minimizeButton:ClearAllPoints()
    local collapseRightInset = self:GetCategoryCollapseButtonRightInset(db, padX)
    frame.minimizeButton:SetPoint('RIGHT', frame.header, 'RIGHT', -collapseRightInset, 0)
    frame.minimizeButton:SetPoint('CENTER', frame.header, 'RIGHT', -(collapseRightInset + self.COLLAPSE_BUTTON_SIZE / 2),
        0)
    frame.minimizeButton.categoryId = category.id

    frame.title = frame.title or frame.header:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    frame.title:SetParent(frame.header)
    if db.hideModuleMinimizeButtons then
        frame.minimizeButton:Hide()
    else
        frame.minimizeButton:Show()
    end
    self:ApplyHeaderTitleLayout(frame.title, frame.header, db, padX, padY, frame.minimizeButton,
        db.hideModuleMinimizeButtons)
    frame.title:SetText(category.label)

    frame.title:SetFont(fontPath, fontSize, fontFlag)
    self:ApplyFontShadow(frame.title, db, 'moduleHeaderFont')
    local headerColor = self:GetColor(db, 'CategoryHeader')
    frame.title:SetTextColor(headerColor.r, headerColor.g, headerColor.b)

    local collapsed = self:IsCategoryCollapsed(category.id, db)
    frame.minimizeButton:SetCollapsedState(collapsed)

    local lineHeight, blocksAnchor = self:ApplyCategoryHeaderLine(frame, db)

    frame.blocksContainer = frame.blocksContainer or CreateFrame('Frame', nil, frame)
    frame.blocksContainer:SetParent(frame)
    frame.blocksContainer:ClearAllPoints()
    local blockOffsetX, sideInset = self:GetBlockSideInsets(db)
    local isRightAlign = self:GetTextAlign(db) == 'RIGHT'
    local blockLeft = blockOffsetX + (isRightAlign and 0 or sideInset)
    local blockRight = blockOffsetX + (isRightAlign and sideInset or 0)
    frame.blocksContainer:SetPoint('TOPLEFT', blocksAnchor, 'BOTTOMLEFT', blockLeft, spacing.fromHeaderOffsetY)
    frame.blocksContainer:SetPoint('TOPRIGHT', blocksAnchor, 'BOTTOMRIGHT', -blockRight, spacing.fromHeaderOffsetY)
    frame.categoryHeaderLineHeight = lineHeight
    if collapsed then
        frame.blocksContainer:Hide()
    else
        frame.blocksContainer:Show()
    end

    self.categoryFrames[#self.categoryFrames + 1] = frame
    return frame
end

function display:LayoutSubHeaderFrame(frame, block, db, blockWidth)
    frame.blockData = block
    frame:SetWidth(blockWidth)

    local align = self:GetTextAlign(db)
    local fontPath, fontSize, fontFlag = self:GetFont(db.blockHeaderFont, db.blockHeaderFontSize, db.blockHeaderFontFlag)
    local showToggle = not db.hideModuleMinimizeButtons
    local toggleWidth = showToggle and (self.COLLAPSE_BUTTON_SIZE + 4) or 0

    frame.title:SetFont(fontPath, fontSize, fontFlag)
    self:ApplyFontShadow(frame.title, db, 'blockHeaderFont')
    frame.title:SetText(block.title or '')
    frame.title:SetJustifyH(align)
    frame.title:ClearAllPoints()
    frame.title:SetPoint('TOPLEFT', frame, 'TOPLEFT', 0, 0)
    frame.title:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', -toggleWidth, 0)
    local color = self:GetColor(db, frame:IsMouseOver() and 'QuestGroupHeaderHighlight' or 'QuestGroupHeader')
    frame.title:SetTextColor(color.r, color.g, color.b)
    local titleHeight = self:MeasureFontString(frame.title, fontSize, blockWidth - toggleWidth, fontFlag)

    frame.toggle:SetShown(showToggle)
    frame.toggle:ClearAllPoints()
    frame.toggle:SetPoint('RIGHT', frame, 'TOPRIGHT', 0, -titleHeight / 2)
    frame.toggle:SetCollapsedState(block.collapsed)

    local height = titleHeight
    local lineHeight = db.showQuestGroupLine and self:LayoutScalePixel(db.questGroupLineThickness or 1) or 0
    if lineHeight > 0 then
        local lineGap = self:LayoutScalePixel(2)
        local lineColor = db.questGroupLineColor or self:GetColor(db, 'QuestGroupHeader')
        frame.line:Show()
        frame.line:SetHeight(lineHeight)
        frame.line:ClearAllPoints()
        frame.line:SetPoint('TOPLEFT', frame, 'TOPLEFT', 0, -(titleHeight + lineGap))
        frame.line:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', 0, -(titleHeight + lineGap))
        frame.line:SetTexture(EXUI.const.textures.frame.gradient)
        if align == 'RIGHT' then
            frame.line:SetTexCoord(1, 0, 0, 1)
        else
            frame.line:SetTexCoord(0, 1, 0, 1)
        end
        frame.line:SetVertexColor(lineColor.r, lineColor.g, lineColor.b, lineColor.a or 1)
        height = height + lineGap + lineHeight
    else
        frame.line:Hide()
    end

    frame:SetHeight(height)
    return height
end

function display:CreateSubHeaderFrame(parent, block, db, blockWidth)
    local frame = self.subHeaderPool:Acquire()
    frame:SetParent(parent)
    frame:Show()
    frame.isSubHeaderFrame = true

    if not frame.title then
        frame.title = frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
        frame.title:SetWordWrap(true)
        frame.title:SetMaxLines(0)
        frame.line = frame:CreateTexture(nil, 'ARTWORK')
        frame.toggle = self:CreateMinimizeButton(frame)
        frame.toggle:SetScript('OnClick', function(btn)
            display:ToggleQuestGroupCollapsed(btn:GetParent().blockData)
        end)
        frame:RegisterForClicks('LeftButtonUp')
        frame:SetScript('OnClick', function(btn)
            display:ToggleQuestGroupCollapsed(btn.blockData)
        end)
        frame:SetScript('OnEnter', function(btn)
            local hover = display:GetColor(objectiveTracker.Data:GetDB(), 'QuestGroupHeaderHighlight')
            btn.title:SetTextColor(hover.r, hover.g, hover.b)
        end)
        frame:SetScript('OnLeave', function(btn)
            local normal = display:GetColor(objectiveTracker.Data:GetDB(), 'QuestGroupHeader')
            btn.title:SetTextColor(normal.r, normal.g, normal.b)
        end)
    end
    frame.toggle:SetFrameLevel(frame:GetFrameLevel() + 2)

    local height = self:LayoutSubHeaderFrame(frame, block, db, blockWidth)
    self.subHeaderFrames[#self.subHeaderFrames + 1] = frame
    return frame, height
end

function display:CreateBlockFrame(parent, block, db, blockWidth)
    if block.isSubHeader then
        return self:CreateSubHeaderFrame(parent, block, db, blockWidth)
    end
    local spacing = self:GetSpacing(db)
    local frame = self.blockPool:Acquire()
    frame:SetParent(parent)
    frame:Show()
    frame.blockData = block
    frame.ownedRows = frame.ownedRows or {}
    wipe(frame.ownedRows)
    frame.ownedTextLines = frame.ownedTextLines or {}
    wipe(frame.ownedTextLines)
    frame.ownedProgressBars = frame.ownedProgressBars or {}
    wipe(frame.ownedProgressBars)
    frame.ownedDelveLines = frame.ownedDelveLines or {}
    wipe(frame.ownedDelveLines)
    frame.ownedDelveSpellLine = nil
    frame.ownedDelveRewardLine = nil
    frame.ownedStageLine = nil
    frame.ownedDescLine = nil
    frame.ownedStageProgressBar = nil
    frame.challengeLevelLine = nil
    frame:SetWidth(blockWidth)

    local align = self:GetTextAlign(db)
    local isRightAlign = align == 'RIGHT'
    local poiOffset = self:AttachQuestPOI(frame, block, db)
    local poiEdgeInset = frame.poiButton and self.POI_EDGE_INSET or 0
    local poiGutter = poiOffset + poiEdgeInset
    local contentPad = block.isAutoQuestPopUp and self.AUTO_QUEST_POPUP_PAD or 0
    local titleWidth = blockWidth - poiGutter - contentPad * 2

    if block.isAutoQuestPopUp then
        self:ApplyAutoQuestPopUpStyle(frame, false)
    else
        self:ClearAutoQuestPopUpStyle(frame)
    end

    frame.title = frame.title or frame:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    frame.title:SetParent(frame)
    frame.title:ClearAllPoints()
    if isRightAlign then
        frame.title:SetPoint('TOPLEFT', frame, 'TOPLEFT', contentPad, -contentPad)
        frame.title:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', -(poiGutter + contentPad), -contentPad)
    else
        frame.title:SetPoint('TOPLEFT', frame, 'TOPLEFT', poiGutter + contentPad, -contentPad)
        frame.title:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', -contentPad, -contentPad)
    end
    frame.title:SetJustifyH(align)
    frame.title:SetWordWrap(true)
    frame.title:SetMaxLines(0)

    local fontPath, fontSize, fontFlag = self:GetFont(db.blockHeaderFont, db.blockHeaderFontSize, db.blockHeaderFontFlag)
    frame.title:SetFont(fontPath, fontSize, fontFlag)
    self:ApplyFontShadow(frame.title, db, 'blockHeaderFont')
    frame.title:SetText(self:GetBlockTitle(block, db))
    self:SetBlockTitleColor(frame, block, db)

    if frame.poiButton then
        frame.poiButton:ClearAllPoints()
        if isRightAlign then
            frame.poiButton:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', -poiEdgeInset, 0)
        else
            frame.poiButton:SetPoint('TOPLEFT', frame, 'TOPLEFT', poiEdgeInset, 0)
        end
    end

    if frame.untrack then
        frame.untrack:Hide()
    end

    frame.titleButton = frame.titleButton or CreateFrame('Button', nil, frame)
    frame.titleButton:SetParent(frame)
    frame.titleButton:ClearAllPoints()
    frame.titleButton:SetPoint('TOPLEFT', frame.title, 'TOPLEFT', -2, 2)
    frame.titleButton:SetPoint('BOTTOMRIGHT', frame.title, 'BOTTOMRIGHT', 2, -2)
    frame.titleButton:RegisterForClicks('LeftButtonUp', 'MiddleButtonUp')
    frame.titleButton:SetScript('OnEnter', function()
        local currentDb = objectiveTracker.Data:GetDB()
        local hover = display:GetBlockTitleHighlightColor(frame.blockData, currentDb)
        frame.title:SetTextColor(hover.r, hover.g, hover.b)
        if frame.blockData and frame.blockData.isAutoQuestPopUp then
            display:ApplyAutoQuestPopUpStyle(frame, true)
        end
    end)
    frame.titleButton:SetScript('OnLeave', function()
        display:SetBlockTitleColor(frame, frame.blockData, objectiveTracker.Data:GetDB())
        if frame.blockData and frame.blockData.isAutoQuestPopUp then
            display:ApplyAutoQuestPopUpStyle(frame, false)
        end
    end)
    frame.titleButton:SetScript('OnClick', function(_, mouseButton)
        display:HandleBlockTitleClick(frame.blockData, mouseButton)
    end)

    local lineFontPath, lineFontSize, lineFontFlag = self:GetFont(db.lineFont, db.lineFontSize, db.lineFontFlag)
    local blockHeight = contentPad + self:MeasureFontString(frame.title, fontSize, titleWidth, fontFlag)
    local lineIndent = poiGutter + contentPad
    local lineTextWidth = blockWidth - lineIndent - contentPad
    local questID = block.untrackId or block.id

    blockHeight = self:AppendChallengeModeSection(frame, block, db, blockHeight, blockWidth, lineIndent, spacing)
    blockHeight = self:AppendScenarioStage(frame, block, db, blockHeight, blockWidth, lineIndent, spacing)

    for lineIndex, objective in ipairs(block.objectives or {}) do
        if objective.text and objective.text ~= '' then
            local lineFrame = self.linePool:Acquire()
            lineFrame:SetParent(frame)
            lineFrame:Show()
            lineFrame:SetWidth(blockWidth)

            lineFrame.text = lineFrame.text or lineFrame:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
            lineFrame.text:SetParent(lineFrame)
            lineFrame.text:ClearAllPoints()
            if isRightAlign then
                lineFrame.text:SetPoint('TOPLEFT', lineFrame, 'TOPLEFT', contentPad, 0)
                lineFrame.text:SetPoint('TOPRIGHT', lineFrame, 'TOPRIGHT', -lineIndent, 0)
            else
                lineFrame.text:SetPoint('TOPLEFT', lineFrame, 'TOPLEFT', lineIndent, 0)
                lineFrame.text:SetPoint('TOPRIGHT', lineFrame, 'TOPRIGHT', -contentPad, 0)
            end
            lineFrame.text:SetJustifyH(align)
            lineFrame.text:SetWordWrap(true)
            lineFrame.text:SetMaxLines(0)
            lineFrame.text:SetNonSpaceWrap(false)
            lineFrame.text:SetFont(lineFontPath, lineFontSize, lineFontFlag)
            self:ApplyFontShadow(lineFrame.text, db, 'lineFont')
            lineFrame.text:SetText(objective.text)

            local colorKey = objective.colorKey or
            (objective.failed and 'Failed' or (objective.finished and 'Complete' or 'Normal'))
            local color = self:GetColor(db, colorKey)
            lineFrame.text:SetTextColor(color.r, color.g, color.b)

            local lineHeight = self:MeasureFontString(lineFrame.text, lineFontSize, lineTextWidth, lineFontFlag)
            lineFrame:SetHeight(lineHeight)
            blockHeight = self:AppendBlockRow(frame, lineFrame, blockHeight, spacing)
            self.lineFrames[#self.lineFrames + 1] = lineFrame
            self:TrackOwnedRow(frame, lineFrame)
            frame.ownedTextLines[#frame.ownedTextLines + 1] = lineFrame
        end

        if objective.showProgressBar then
            local progressFrame = self:AcquireProgressBar(frame, blockWidth, lineIndent, isRightAlign, db)
            local percent = objective.progressPercent
            if percent == nil and questID then
                percent = self:GetQuestProgressPercent(questID)
            end
            self:SetProgressBarPercent(progressFrame, percent or 0)
            blockHeight = self:AppendBlockRow(frame, progressFrame, blockHeight, spacing, db)
            self.progressBarFrames[#self.progressBarFrames + 1] = progressFrame
            self:TrackOwnedRow(frame, progressFrame)
            frame.ownedProgressBars[#frame.ownedProgressBars + 1] = progressFrame
        end
    end

    if block.questTimer then
        local progressFrame = self:AcquireProgressBar(frame, blockWidth, lineIndent, isRightAlign, db)
        frame.questTimer = {
            progressFrame = progressFrame,
            duration = block.questTimer.duration,
            startTime = block.questTimer.startTime,
        }
        self:UpdateQuestTimer(frame.questTimer, db)
        blockHeight = self:AppendBlockRow(frame, progressFrame, blockHeight, spacing, db)
        self.progressBarFrames[#self.progressBarFrames + 1] = progressFrame
        self:TrackOwnedRow(frame, progressFrame)
        self.questTimerFrames[#self.questTimerFrames + 1] = frame.questTimer
    end

    frame:SetHeight(blockHeight + contentPad)

    if block.isAutoQuestPopUp and frame.titleButton then
        frame.titleButton:ClearAllPoints()
        frame.titleButton:SetPoint('TOPLEFT', frame, 'TOPLEFT', 0, 0)
        frame.titleButton:SetPoint('BOTTOMRIGHT', frame, 'BOTTOMRIGHT', 0, 0)
        frame.titleButton:SetFrameLevel(frame:GetFrameLevel() + 5)
    end

    self.blockFrames[#self.blockFrames + 1] = frame
    return frame, blockHeight + contentPad
end

function display:LayoutCategories(categories, db)
    local spacing = self:GetSpacing(db)
    local content = self.frame.content
    local scroll = self.frame.scroll
    local contentWidth, categoryWidth, blockWidth, leftInset = self:GetLayoutWidths(db)
    local previousScroll = scroll:GetVerticalScroll()

    content:SetWidth(contentWidth)
    self:ReleaseLayout()

    local yOffset = 0
    for _, category in ipairs(categories) do
        local categoryFrame = self:CreateCategoryFrame(content, category, db, categoryWidth)
        categoryFrame:ClearAllPoints()
        categoryFrame:SetPoint('TOPLEFT', content, 'TOPLEFT', leftInset, -yOffset)

        local collapsed = self:IsCategoryCollapsed(category.id, db)
        local headerHeight = categoryFrame.categoryHeaderHeight or spacing.headerHeight
        local lineHeight = categoryFrame.categoryHeaderLineHeight or self:GetCategoryHeaderLineHeight(db)
        local categoryHeight = headerHeight + lineHeight
        if not collapsed then
            local blocksContainer = categoryFrame.blocksContainer
            blocksContainer:SetWidth(blockWidth)
            local blockYOffset = 0
            for _, block in ipairs(category.blocks) do
                local blockFrame, blockHeight = self:CreateBlockFrame(blocksContainer, block, db, blockWidth)
                blockFrame:ClearAllPoints()
                blockFrame:SetPoint('TOPLEFT', blocksContainer, 'TOPLEFT', 0, -blockYOffset)
                blockFrame:SetPoint('TOPRIGHT', blocksContainer, 'TOPRIGHT', 0, -blockYOffset)
                categoryFrame.ownedBlockFrames[#categoryFrame.ownedBlockFrames + 1] = blockFrame
                blockYOffset = blockYOffset + blockHeight + spacing.fromBlockOffsetY * -1
            end

            blocksContainer:SetHeight(math.max(1, blockYOffset))
            categoryHeight = headerHeight + lineHeight + spacing.fromHeaderOffsetY * -1 + blockYOffset
        end

        categoryFrame:SetHeight(categoryHeight)
        yOffset = yOffset + categoryHeight + self:GetCategorySpacing(db)
    end

    content:SetHeight(math.max(1, yOffset))
    local maxScroll = self:GetMaxScroll()
    self:SetScrollPosition(math.min(previousScroll, maxScroll), true)
    EXUI:SnapFrameToPixels(self.frame)
end

function display:PatchBlockFrame(frame, block, db, blockWidth)
    if not frame or (frame.isSubHeaderFrame == true) ~= (block.isSubHeader == true) then
        return nil
    end
    if block.isSubHeader then
        return self:LayoutSubHeaderFrame(frame, block, db, blockWidth)
    end
    if not frame.ownedRows then
        return nil
    end

    frame.blockData = block
    local spacing = self:GetSpacing(db)
    local poiOffset = self:AttachQuestPOI(frame, block, db)
    local poiEdgeInset = frame.poiButton and self.POI_EDGE_INSET or 0
    local poiGutter = poiOffset + poiEdgeInset
    local contentPad = block.isAutoQuestPopUp and self.AUTO_QUEST_POPUP_PAD or 0
    local titleWidth = blockWidth - poiGutter - contentPad * 2
    local lineIndent = poiGutter + contentPad
    local lineTextWidth = blockWidth - lineIndent - contentPad

    if block.isAutoQuestPopUp then
        self:ApplyAutoQuestPopUpStyle(frame, false)
    else
        self:ClearAutoQuestPopUpStyle(frame)
    end

    local fontPath, fontSize, fontFlag = self:GetFont(db.blockHeaderFont, db.blockHeaderFontSize, db.blockHeaderFontFlag)
    local lineFontPath, lineFontSize, lineFontFlag = self:GetFont(db.lineFont, db.lineFontSize, db.lineFontFlag)
    local headerFontPath, headerFontSize, headerFontFlag = fontPath, fontSize, fontFlag

    if frame.title then
        frame.title:SetFont(fontPath, fontSize, fontFlag)
        self:ApplyFontShadow(frame.title, db, 'blockHeaderFont')
        frame.title:SetText(self:GetBlockTitle(block, db))
        self:SetBlockTitleColor(frame, block, db)
    end

    if frame.challengeLevelLine and block.challengeMode then
        frame.challengeLevelLine.text:SetText(block.challengeMode.levelText or '')
        local levelColor = self:GetColor(db, 'BlockHeader')
        frame.challengeLevelLine.text:SetTextColor(levelColor.r, levelColor.g, levelColor.b)
    end

    if frame.challengeModeTimer and frame.challengeModeTimer.progressFrame and block.challengeMode then
        frame.challengeModeTimer.timerID = block.challengeMode.timerID
        frame.challengeModeTimer.timeLimit = block.challengeMode.timeLimit
        local timeLeft = self:GetChallengeModeTimeLeft(block.challengeMode)
        local displayTime = timeLeft or block.challengeMode.timeLimit or 0
        if block.challengeMode.timeLimit and block.challengeMode.timeLimit > 0 then
            frame.challengeModeTimer.progressFrame.bar:SetValue((displayTime / block.challengeMode.timeLimit) * 100)
        end
        self:UpdateChallengeModeTimerLabel(frame.challengeModeTimer.progressFrame, displayTime, db)
    end

    local stage = block.stage
    local delve = block.delve
    local showStage = stage and stage.total and stage.total > 1
    local headerTimer = stage and stage.headerTimer
    local timeRemaining = headerTimer and (headerTimer.timeRemaining or self:GetScenarioHeaderTimeRemaining(headerTimer))
    local stageLabel
    if showStage then
        stageLabel = string.format('%s %d/%d', STAGE or 'Stage', stage.current or 0, stage.total)
    end
    local tierText = delve and delve.tierText or nil
    local headerText = self:GetDelveHeaderText(block)
    local iconSize = math.max(12, headerFontSize)
    if frame.ownedStageLine then
        self:SetScenarioStageLineText(frame.ownedStageLine, stageLabel, timeRemaining, db, tierText, headerText)
        if headerTimer and headerTimer.widgetID then
            frame.scenarioHeaderTimer = frame.scenarioHeaderTimer or {}
            frame.scenarioHeaderTimer.widgetID = headerTimer.widgetID
            frame.scenarioHeaderTimer.stageLabel = stageLabel
            frame.scenarioHeaderTimer.tierText = tierText
            frame.scenarioHeaderTimer.headerText = headerText
            frame.scenarioHeaderTimer.stageLine = frame.ownedStageLine
        end
    end

    if frame.ownedDelveLines then
        local lineIndex = 1
        for _, currency in ipairs((delve and delve.currencies) or {}) do
            local currencyText = self:FormatDelveCurrencyText(currency, iconSize)
            if currencyText then
                local currencyLine = frame.ownedDelveLines[lineIndex]
                if not currencyLine then
                    return nil
                end
                currencyLine.text:SetText(currencyText)
                local colorKey = currency.isCurrencyMaxed and 'Failed' or 'BlockHeader'
                local currencyColor = self:GetColor(db, colorKey)
                currencyLine.text:SetTextColor(currencyColor.r, currencyColor.g, currencyColor.b)
                lineIndex = lineIndex + 1
            end
        end
    end

    if frame.ownedDelveSpellLine then
        if not delve then
            return nil
        end
        frame.ownedDelveSpellLine.delveTextureKit = delve.frameTextureKit
        if not self:ApplyDelveSpellLine(frame.ownedDelveSpellLine, delve.spells, db, DELVE_SPELL_ICON_SIZE, delve.frameTextureKit) then
            return nil
        end
    elseif delve and self:FormatDelveSpellRow(delve.spells, iconSize, db) then
        return nil
    end

    if frame.ownedDelveRewardLine then
        if not delve or not delve.reward or not self:ApplyDelveRewardLine(frame.ownedDelveRewardLine, delve.reward, db, iconSize) then
            return nil
        end
    elseif delve and delve.reward and self:FormatDelveRewardText(delve.reward, iconSize) then
        return nil
    end

    if frame.ownedDescLine and stage then
        frame.ownedDescLine.text:SetText(stage.description or '')
        local descColor = self:GetColor(db, 'Normal')
        frame.ownedDescLine.text:SetTextColor(descColor.r, descColor.g, descColor.b)
    end

    if frame.ownedStageProgressBar and stage and stage.weightedProgress ~= nil then
        self:SetProgressBarPercent(frame.ownedStageProgressBar, stage.weightedProgress)
    end

    local textIndex, barIndex = 1, 1
    local questID = block.untrackId or block.id
    for _, objective in ipairs(block.objectives or {}) do
        if objective.text and objective.text ~= '' then
            local lineFrame = frame.ownedTextLines[textIndex]
            if not lineFrame then
                return nil
            end
            lineFrame.text:SetFont(lineFontPath, lineFontSize, lineFontFlag)
            self:ApplyFontShadow(lineFrame.text, db, 'lineFont')
            lineFrame.text:SetText(objective.text)
            local colorKey = objective.colorKey or
            (objective.failed and 'Failed' or (objective.finished and 'Complete' or 'Normal'))
            local color = self:GetColor(db, colorKey)
            lineFrame.text:SetTextColor(color.r, color.g, color.b)
            textIndex = textIndex + 1
        end
        if objective.showProgressBar then
            local progressFrame = frame.ownedProgressBars[barIndex]
            if not progressFrame then
                return nil
            end
            local percent = objective.progressPercent
            if percent == nil and questID then
                percent = self:GetQuestProgressPercent(questID)
            end
            self:SetProgressBarPercent(progressFrame, percent or 0)
            barIndex = barIndex + 1
        end
    end

    if frame.questTimer and block.questTimer then
        frame.questTimer.duration = block.questTimer.duration
        frame.questTimer.startTime = block.questTimer.startTime
        frame.questTimer.expired = nil
        self:UpdateQuestTimer(frame.questTimer, db)
    end

    local blockHeight = contentPad + self:MeasureFontString(frame.title, fontSize, titleWidth, fontFlag)
    for _, child in ipairs(frame.ownedRows) do
        if child == frame.ownedDelveSpellLine then
            child:SetHeight(child.delveIconSize or headerFontSize)
        elseif child.text then
            local useHeader = child == frame.ownedStageLine or child == frame.challengeLevelLine or
            child == frame.ownedDelveRewardLine
            if not useHeader and frame.ownedDelveLines then
                for i = 1, #frame.ownedDelveLines do
                    if frame.ownedDelveLines[i] == child then
                        useHeader = true
                        break
                    end
                end
            end
            local usedFontSize = useHeader and headerFontSize or lineFontSize
            local usedFlag = useHeader and headerFontFlag or lineFontFlag
            child:SetHeight(self:MeasureFontString(child.text, usedFontSize, lineTextWidth, usedFlag))
        end
        blockHeight = self:AppendBlockRow(frame, child, blockHeight, spacing, db)
    end

    frame:SetHeight(blockHeight + contentPad)
    return blockHeight + contentPad
end

function display:TryPatchLayout(categories, db)
    if not self.lastStructureKey or self.lastStructureKey ~= self:GetStructureKey(categories, db) then
        return false
    end
    if #self.categoryFrames ~= #categories then
        return false
    end

    local spacing = self:GetSpacing(db)
    local content = self.frame.content
    local scroll = self.frame.scroll
    local contentWidth, categoryWidth, blockWidth, leftInset = self:GetLayoutWidths(db)
    local previousScroll = scroll:GetVerticalScroll()
    content:SetWidth(contentWidth)

    wipe(self.challengeModeBlockFrames)
    wipe(self.scenarioHeaderTimerFrames)

    local yOffset = 0
    for categoryIndex, category in ipairs(categories) do
        local categoryFrame = self.categoryFrames[categoryIndex]
        if not categoryFrame or categoryFrame.categoryId ~= category.id then
            return false
        end
        if categoryFrame.title then
            categoryFrame.title:SetText(category.label)
        end
        categoryFrame:SetWidth(categoryWidth)
        categoryFrame:ClearAllPoints()
        categoryFrame:SetPoint('TOPLEFT', content, 'TOPLEFT', leftInset, -yOffset)

        local collapsed = self:IsCategoryCollapsed(category.id, db)
        local headerHeight = categoryFrame.categoryHeaderHeight or spacing.headerHeight
        local lineHeight = categoryFrame.categoryHeaderLineHeight or self:GetCategoryHeaderLineHeight(db)
        local categoryHeight = headerHeight + lineHeight
        if collapsed then
            categoryFrame.blocksContainer:Hide()
        else
            categoryFrame.blocksContainer:Show()
            local ownedBlocks = categoryFrame.ownedBlockFrames
            if not ownedBlocks or #ownedBlocks ~= #category.blocks then
                return false
            end
            local blocksContainer = categoryFrame.blocksContainer
            blocksContainer:SetWidth(blockWidth)
            local blockYOffset = 0
            for blockIndex, block in ipairs(category.blocks) do
                local blockFrame = ownedBlocks[blockIndex]
                local blockHeight = self:PatchBlockFrame(blockFrame, block, db, blockWidth)
                if not blockHeight then
                    return false
                end
                blockFrame:ClearAllPoints()
                blockFrame:SetPoint('TOPLEFT', blocksContainer, 'TOPLEFT', 0, -blockYOffset)
                blockFrame:SetPoint('TOPRIGHT', blocksContainer, 'TOPRIGHT', 0, -blockYOffset)
                if blockFrame.challengeModeTimer then
                    self.challengeModeBlockFrames[#self.challengeModeBlockFrames + 1] = blockFrame
                end
                if blockFrame.scenarioHeaderTimer and blockFrame.scenarioHeaderTimer.widgetID then
                    self.scenarioHeaderTimerFrames[#self.scenarioHeaderTimerFrames + 1] = blockFrame.scenarioHeaderTimer
                end
                blockYOffset = blockYOffset + blockHeight + spacing.fromBlockOffsetY * -1
            end
            blocksContainer:SetHeight(math.max(1, blockYOffset))
            categoryHeight = headerHeight + lineHeight + spacing.fromHeaderOffsetY * -1 + blockYOffset
        end

        categoryFrame:SetHeight(categoryHeight)
        yOffset = yOffset + categoryHeight + self:GetCategorySpacing(db)
    end

    content:SetHeight(math.max(1, yOffset))
    local maxScroll = self:GetMaxScroll()
    self:SetScrollPosition(math.min(previousScroll, maxScroll), true)
    return true
end

function display:ScenarioStageLineNeeded(block, delve)
    local stage = block and block.stage
    local showStage = stage and stage.total and stage.total > 1
    local hasTimer = stage and stage.headerTimer and stage.headerTimer.widgetID
    local hasTier = delve and delve.tierText and delve.tierText ~= ''
    local headerText = delve and delve.headerText
    local hasHeader = headerText and headerText ~= '' and block and headerText ~= block.title
    if showStage or hasTimer or hasTier or hasHeader then
        return true
    end
    return false
end

function display:TryUpdateDelveHeaderInPlace()
    if not self.frame or not self.frame:IsShown() then
        return false
    end

    local db = objectiveTracker.Data:GetDB()
    for _, blockFrame in ipairs(self.blockFrames) do
        local block = blockFrame.blockData
        if block and block.categoryId == self.SCENARIO_CATEGORY_ID then
            local widgetID = block.delve and block.delve.widgetID
            if not widgetID then
                return false
            end

            local delve = trackerData:GetScenarioHeaderDelvesInfoByWidgetID(widgetID)
            if not delve then
                return false
            end

            local iconSize = math.max(12, db.blockHeaderFontSize or 12)
            local newCurrencyCount = 0
            for _, currency in ipairs(delve.currencies or {}) do
                if self:FormatDelveCurrencyText(currency, iconSize) then
                    newCurrencyCount = newCurrencyCount + 1
                end
            end
            local oldCurrencyCount = blockFrame.ownedDelveLines and #blockFrame.ownedDelveLines or 0
            local newSpellCount = 0
            for _, spell in ipairs(delve.spells or {}) do
                if self:FormatDelveSpellText(spell, iconSize) then
                    newSpellCount = newSpellCount + 1
                end
            end
            local oldSpellCount = 0
            for _, spell in ipairs((block.delve and block.delve.spells) or {}) do
                if self:FormatDelveSpellText(spell, iconSize) then
                    oldSpellCount = oldSpellCount + 1
                end
            end
            if (newSpellCount > 0) ~= (blockFrame.ownedDelveSpellLine ~= nil) then
                trackerData:ReleaseDelve(delve)
                return false
            end
            local newHasReward = self:FormatDelveRewardText(delve.reward, iconSize) ~= nil
            local oldHasReward = blockFrame.ownedDelveRewardLine ~= nil
            local needsStageLine = self:ScenarioStageLineNeeded(block, delve)
            local hasStageLine = blockFrame.ownedStageLine ~= nil
            if newCurrencyCount ~= oldCurrencyCount
                or newSpellCount ~= oldSpellCount
                or newHasReward ~= oldHasReward
                or needsStageLine ~= hasStageLine then
                trackerData:ReleaseDelve(delve)
                return false
            end

            local oldDelve = block.delve
            block.delve = delve
            if oldDelve ~= delve then
                trackerData:ReleaseDelve(oldDelve)
            end

            local lineIndex = 1
            for _, currency in ipairs(delve.currencies or {}) do
                local currencyText = self:FormatDelveCurrencyText(currency, iconSize)
                if currencyText then
                    local currencyLine = blockFrame.ownedDelveLines[lineIndex]
                    currencyLine.text:SetText(currencyText)
                    local colorKey = currency.isCurrencyMaxed and 'Failed' or 'BlockHeader'
                    local currencyColor = self:GetColor(db, colorKey)
                    currencyLine.text:SetTextColor(currencyColor.r, currencyColor.g, currencyColor.b)
                    lineIndex = lineIndex + 1
                end
            end

            if blockFrame.ownedDelveSpellLine then
                blockFrame.ownedDelveSpellLine.delveTextureKit = delve.frameTextureKit
                self:ApplyDelveSpellLine(blockFrame.ownedDelveSpellLine, delve.spells, db, DELVE_SPELL_ICON_SIZE,
                    delve.frameTextureKit)
            end

            if newHasReward then
                self:ApplyDelveRewardLine(blockFrame.ownedDelveRewardLine, delve.reward, db, iconSize)
            end

            if blockFrame.ownedStageLine then
                local stage = block.stage
                local showStage = stage and stage.total and stage.total > 1
                local headerTimer = stage and stage.headerTimer
                local timeRemaining = headerTimer and self:GetScenarioHeaderTimeRemaining(headerTimer)
                local stageLabel
                if showStage then
                    stageLabel = string.format('%s %d/%d', STAGE or 'Stage', stage.current or 0, stage.total)
                end
                local headerText = self:GetDelveHeaderText(block)
                self:SetScenarioStageLineText(blockFrame.ownedStageLine, stageLabel, timeRemaining, db, delve.tierText,
                    headerText)
                if blockFrame.scenarioHeaderTimer then
                    blockFrame.scenarioHeaderTimer.tierText = delve.tierText
                    blockFrame.scenarioHeaderTimer.headerText = headerText
                    blockFrame.scenarioHeaderTimer.stageLabel = stageLabel
                end
            end
            return true
        end
    end

    return false
end

function display:ApplyFrameSettings(db)
    local frame = self.frame
    if not frame then
        return
    end

    local frameHeight = db.maxHeight
    if not db.hideContainerHeader and db.containerCollapsed then
        frameHeight = self:GetCollapsedFrameHeight(db)
    end
    self:ApplyFramePositionAndSize(db, frameHeight)
    EXUI.utils.applyFrameStrata(frame, db.frameStrata, db.frameLevel)

    self:ApplyPanelBackground(frame, db)

    local title = db.containerTitle
    if not title or title == '' then
        title = TRACKER_ALL_OBJECTIVES or 'Objectives'
    end
    frame.title:SetText(title)
    local fontPath, fontSize, fontFlag = self:GetFont(db.containerFont, db.containerFontSize, db.containerFontFlag)
    frame.title:SetFont(fontPath, fontSize, fontFlag)
    self:ApplyFontShadow(frame.title, db, 'containerFont')

    local spacing = self:GetSpacing(db)
    local padX = spacing.headerPaddingX or 4
    local padY = spacing.headerPaddingY or 2
    local containerHeaderHeight = self:GetCategoryHeaderHeight(db, fontSize, fontFlag)
    frame.header:SetHeight(containerHeaderHeight)

    frame.title:ClearAllPoints()
    if db.hideCollapseButtons then
        frame.minimizeButton:Hide()
        self:ApplyHeaderTitleLayout(frame.title, frame.header, db, padX, padY, frame.minimizeButton, true)
    else
        frame.minimizeButton:Show()
        frame.minimizeButton:ClearAllPoints()
        frame.minimizeButton:SetPoint('RIGHT', frame.header, 'RIGHT', -self.COLLAPSE_BUTTON_RIGHT_INSET, 0)
        frame.minimizeButton:SetPoint('TOP', frame.header, 'TOP', 0, -padY)
        frame.minimizeButton:SetPoint('BOTTOM', frame.header, 'BOTTOM', 0, padY)
        self:ApplyHeaderTitleLayout(frame.title, frame.header, db, padX, padY, frame.minimizeButton, false)
        frame.minimizeButton:SetCollapsedState(db.containerCollapsed)
    end

    if db.hideContainerHeader then
        frame.header:Hide()
        frame.scroll:Show()
    elseif db.containerCollapsed then
        frame.header:Show()
        frame.chipBar:Hide()
        frame.scroll:Hide()
        self:ApplyContainerHeaderPoints(frame.header, frame)
    else
        frame.header:Show()
        frame.scroll:Show()
        self:ApplyContainerHeaderPoints(frame.header, frame)
    end

    self:RefreshChipStates()
end

function display:SyncEncounterState()
    if C_InstanceEncounter and C_InstanceEncounter.IsEncounterInProgress then
        self.inEncounter = C_InstanceEncounter.IsEncounterInProgress()
    else
        self.inEncounter = false
    end
end

function display:ShouldHideInMythicPlus(db)
    return db.hideInMythicPlus and trackerData:IsInMythicPlus() and not objectiveTracker.editorShowing
end

function display:ShouldHideInTrainingRoom()
    return EXUI.IsRetail() and C_TrainingRoom.IsInTrainingRoom() and not objectiveTracker.editorShowing
end

function display:ShouldHideOnEncounter(db)
    local hideOnEncounter = db.hideOnEncounter
    if hideOnEncounter == nil then
        hideOnEncounter = db.hideInCombat
    end
    return hideOnEncounter and self.inEncounter and not objectiveTracker.editorShowing
end

function display:FilterCategoriesForEncounter(categories, db)
    if not self:ShouldHideOnEncounter(db) then
        return categories
    end

    local blocks = trackerData:GetCachedScenarioBlocks()
    if blocks and #blocks > 0 then
        local entry = defaults:GetModuleEntry(self.SCENARIO_CATEGORY_ID)
        self.encounterCategoryScratch = self.encounterCategoryScratch or { {} }
        local filtered = self.encounterCategoryScratch
        local category = filtered[1]
        category.id = self.SCENARIO_CATEGORY_ID
        category.label = entry and trackerData:GetCategoryTitle(entry, db) or (categories[1] and categories[1].label) or
        'Scenario'
        category.blocks = blocks
        filtered[2] = nil
        return filtered
    end

    return self.emptyCategories
end

function display:IsSuppressedByMythicPlusTimer()
    local mythicPlusTimer = EXUI:GetModule('mythic-plus-timer')
    if mythicPlusTimer and mythicPlusTimer.ShouldSuppressObjectiveTracker then
        return mythicPlusTimer:ShouldSuppressObjectiveTracker()
    end
    return false
end

function display:ApplyTrackerVisibility(db, categories)
    if not self.frame then
        return
    end

    self.frame:SetAlpha(1)

    if self:IsSuppressedByMythicPlusTimer() then
        self.frame:Hide()
        return
    end

    if self:ShouldHideInMythicPlus(db) or self:ShouldHideInTrainingRoom() then
        self.frame:Hide()
        return
    end

    if categories and #categories == 0 and db.autoHideWhenEmpty and not objectiveTracker.editorShowing then
        self.frame:Hide()
        return
    end

    self.frame:Show()
end

function display:CancelPendingUpdate()
    self.updateScheduled = false
end

function display:RequestUpdate(event)
    if not objectiveTracker.enabled then
        return
    end
    trackerData:InvalidateForEvent(event)
    if self.updateScheduled then
        return
    end
    self.updateScheduled = true
    EXUI.utils.nextFrame(function()
        display.updateScheduled = false
        if not objectiveTracker.enabled then
            return
        end
        display:Update()
    end)
end

function display:Update()
    if not objectiveTracker.enabled or not self.frame then
        return
    end

    local db = objectiveTracker.Data:GetDB()
    self:BeginPassCaches(db)

    if self:IsSuppressedByMythicPlusTimer() then
        self.frame:Hide()
        self:StopChallengeModeTimerWatch()
        self:StopQuestTimerWatch()
        self:StopScenarioHeaderTimerWatch()
        return
    end

    if self:ShouldHideInMythicPlus(db) or self:ShouldHideInTrainingRoom() then
        self.frame:Hide()
        self:StopChallengeModeTimerWatch()
        self:StopQuestTimerWatch()
        self:StopScenarioHeaderTimerWatch()
        return
    end

    self:ApplyFrameSettings(db)
    EXUI:SnapFrameToPixels(self.frame)

    local categories = trackerData:GetCategories(db)
    categories = self:FilterCategoriesForEncounter(categories, db)

    if db.containerCollapsed then
        self:ApplyTrackerVisibility(db, categories)
        self:StopChallengeModeTimerWatch()
        self:StopQuestTimerWatch()
        self:StopScenarioHeaderTimerWatch()
        self:StopDelveSpellCountWatch()
        return
    end

    if #categories == 0 and db.autoHideWhenEmpty and not objectiveTracker.editorShowing then
        self.frame:Hide()
        self:StopChallengeModeTimerWatch()
        self:StopQuestTimerWatch()
        self:StopScenarioHeaderTimerWatch()
        self:StopDelveSpellCountWatch()
        return
    end

    self.frame:Show()

    local contentSignature = self:GetContentSignature(categories)
    local settingsSignature = self:GetSettingsSignature(db)
    local structureKey = self:GetStructureKey(categories, db)
    if contentSignature == self.lastContentSignature
        and settingsSignature == self.lastSettingsSignature
        and structureKey == self.lastStructureKey then
        self:StartChallengeModeTimerWatch()
        self:StartQuestTimerWatch()
        self:StartScenarioHeaderTimerWatch()
        self:StartDelveSpellCountWatch()
        return
    end

    if settingsSignature == self.lastSettingsSignature and self:TryPatchLayout(categories, db) then
        self.lastContentSignature = contentSignature
        self.lastStructureKey = structureKey
        self.lastSettingsSignature = settingsSignature
        self:StartChallengeModeTimerWatch()
        self:StartQuestTimerWatch()
        self:StartScenarioHeaderTimerWatch()
        self:StartDelveSpellCountWatch()
        return
    end

    self:LayoutCategories(categories, db)
    self.lastContentSignature = contentSignature
    self.lastStructureKey = structureKey
    self.lastSettingsSignature = settingsSignature
    self:StartChallengeModeTimerWatch()
    self:StartQuestTimerWatch()
    self:StartScenarioHeaderTimerWatch()
    self:StartDelveSpellCountWatch()
end

function display:Show()
    self:CreateMainFrame()
    self.frame:Show()
    self:Update()
end

function display:Hide()
    self:CancelPendingUpdate()
    self:StopChallengeModeTimerWatch()
    self:StopQuestTimerWatch()
    self:StopScenarioHeaderTimerWatch()
    self:StopSmoothScroll()
    self.scrollTarget = nil
    if self.frame then
        self.frame:Hide()
    end
    self:ReleaseLayout()
end

function display:CanSafelyUpdateBlizzardTracker()
    return not canaccesssecrets or canaccesssecrets()
end

function display:GetBlizzardOrderedModules()
    return {
        ScenarioObjectiveTracker,
        UIWidgetObjectiveTracker,
        CampaignQuestObjectiveTracker,
        QuestObjectiveTracker,
        AdventureObjectiveTracker,
        AchievementObjectiveTracker,
        MonthlyActivitiesObjectiveTracker,
        InitiativeTasksObjectiveTracker,
        ProfessionsRecipeTracker,
        BonusObjectiveTracker,
        WorldQuestObjectiveTracker,
    }
end

function display:SuppressBlizzardModules()
    if not ObjectiveTrackerManager then
        return
    end
    ObjectiveTrackerManager:SetCanAddModules(false)
    ObjectiveTrackerManager:RemoveAllModules()
end

function display:RestoreBlizzardModules()
    if not ObjectiveTrackerManager or not ObjectiveTrackerFrame then
        return
    end

    ObjectiveTrackerManager:SetCanAddModules(true)

    local orderedModules = self:GetBlizzardOrderedModules()
    ObjectiveTrackerManager:AssignModulesOrder(orderedModules)
    for _, module in ipairs(orderedModules) do
        if module then
            ObjectiveTrackerManager:SetModuleContainer(module, ObjectiveTrackerFrame)
        end
    end
end

function display:RegisterEvents()
    if self.eventFrame then
        return
    end
    self:SyncEncounterState()
    self.eventFrame = CreateFrame('Frame')
    for _, event in ipairs(self.EVENTS) do
        self.eventFrame:RegisterEvent(event)
    end
    if EXUI.IsRetail() then
        self.eventFrame:RegisterEvent('ENTERED_TRAINING_ROOM')
        self.eventFrame:RegisterEvent('EXITED_TRAINING_ROOM')
    end
    self.eventFrame:SetScript('OnEvent', function(_, event, ...)
        if not objectiveTracker.enabled then
            return
        end
        if event == 'ENCOUNTER_START' then
            display.inEncounter = true
        elseif event == 'ENCOUNTER_END' then
            display.inEncounter = false
        elseif event == 'ZONE_CHANGED' or event == 'ZONE_CHANGED_NEW_AREA' or event == 'PLAYER_ENTERING_WORLD' then
            display:SyncEncounterState()
        elseif event == 'QUEST_AUTOCOMPLETE' then
            local questID = ...
            if questID and AddAutoQuestPopUp and AddAutoQuestPopUp(questID, 'COMPLETE') then
                if PlaySound and SOUNDKIT and SOUNDKIT.UI_AUTO_QUEST_COMPLETE then
                    PlaySound(SOUNDKIT.UI_AUTO_QUEST_COMPLETE)
                end
            end
        elseif event == 'SPELL_TEXT_UPDATE' then
            local spellID = ...
            if display:IsShownDelveSpell(spellID) then
                display:QueueDelveSpellCountRefresh()
            end
            return
        elseif event == 'DISPLAY_EVENT_TOASTS' then
            display:QueueDelveSpellCountRefresh()
            return
        elseif event == 'SCENARIO_SPELL_UPDATE' or event == 'SCENARIO_CRITERIA_UPDATE' then
            display:QueueDelveSpellCountRefresh()
        elseif event == 'UPDATE_UI_WIDGET' then
            display:QueueDelveSpellCountRefresh()
            local widgetInfo = ...
            if not widgetInfo
                or not Enum
                or not Enum.UIWidgetVisualizationType
                or widgetInfo.widgetType ~= Enum.UIWidgetVisualizationType.ScenarioHeaderDelves then
                return
            end
            if display:TryUpdateDelveHeaderInPlace() then
                return
            end
        end
        display:RequestUpdate(event)
    end)

    if not self.autoQuestPopUpHooked and QuestObjectiveTracker and QuestObjectiveTracker.AddAutoQuestPopUp then
        self.autoQuestPopUpHooked = true
        hooksecurefunc(QuestObjectiveTracker, 'AddAutoQuestPopUp', function()
            if objectiveTracker.enabled then
                display:RequestUpdate()
            end
        end)
    end
end

function display:UnregisterEvents()
    if self.eventFrame then
        self.eventFrame:UnregisterAllEvents()
        self.eventFrame:SetScript('OnEvent', nil)
        self.eventFrame = nil
    end
end

function display:HideBlizzardTracker()
    if not ObjectiveTrackerFrame then
        return
    end
    if not self.blizzardShowHooked then
        self.blizzardShowHooked = true
        hooksecurefunc(ObjectiveTrackerFrame, 'Show', function()
            if objectiveTracker.enabled then
                ObjectiveTrackerFrame:Hide()
            end
        end)
    end
    self:SuppressBlizzardModules()
    ObjectiveTrackerFrame:Hide()
end

function display:ShowBlizzardTracker()
    self:RestoreBlizzardModules()
    if ObjectiveTrackerFrame then
        ObjectiveTrackerFrame:Show()
        if ObjectiveTrackerManager and self:CanSafelyUpdateBlizzardTracker() then
            ObjectiveTrackerManager:UpdateAll()
        end
    end
end

function display:Enable()
    local db = objectiveTracker.Data:GetDB()
    if not db.rememberCollapsedModules then
        objectiveTracker.Data:SetValue('collapsedModules', {})
        objectiveTracker.Data:SetValue('containerCollapsed', false)
    end

    self:CreateMainFrame()
    self:RegisterEvents()
    self:HideBlizzardTracker()
    self:Show()
end

function display:Disable()
    self:CancelPendingUpdate()
    self:UnregisterEvents()
    self:Hide()
    self:ShowBlizzardTracker()
end
