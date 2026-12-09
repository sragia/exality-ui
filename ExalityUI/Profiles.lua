---@class ExalityUI
local EXUI = select(2, ...)

---@class ExalityFrames
local EXFrames = EXUI.EXFrames

local L = EXUI.L

---@class ExalityFramesPanelFrame
local panel = EXFrames:GetFrame('panel-frame')

---@class EXUIData
local data = EXUI:GetModule('data')

---@class EXUIOptionsController
local optionsController = EXUI:GetModule('options-controller')

---@class EXUIProfiles
local profiles = EXUI:GetModule('profiles')

local USE_TALENT_GROUPS = EXUI.IsForever() and C_SpecializationInfo ~= nil
    and C_SpecializationInfo.GetActiveSpecGroup ~= nil
local SUPPORTS_SPEC_PROFILES = EXUI.IsRetail() or USE_TALENT_GROUPS
local SPEC_CHANGED_EVENT = USE_TALENT_GROUPS and 'ACTIVE_TALENT_GROUP_CHANGED' or 'PLAYER_SPECIALIZATION_CHANGED'
local NUM_TALENT_GROUPS = 2
local SPEC_EVENT_ID = 'profiles-spec'

local WINDOW_SIZE = { 680, 540 }
local PAD = 12
local ROW_HEIGHT = 44
local ROW_GAP = 6
local SPEC_BUTTON = 28
local MORE_BUTTON = 32
local CHECK_ROW = 24
local NAME_INPUT_HEIGHT = 40
local DIALOG_WIDTH = 460
local DEFAULT_PROFILE_DATA = { showMinimap = true }

local COLOR_CREATE = { 0, 130 / 255, 9 / 255, 1 }
local COLOR_EXPORT = { 237 / 255, 138 / 255, 0, 1 }
local COLOR_DANGER = { 158 / 255, 0, 32 / 255, 1 }

profiles.window = nil
profiles.profileLabel = nil
profiles.rows = {}
profiles.specDialog = nil
profiles.pendingSpecProfile = nil

profiles.Init = function(self)
    if self:SupportsSpecProfiles() and data:GetSpecProfiles().enabled then
        self:RegisterSpecEvents(true)
    end
end

profiles.SupportsSpecProfiles = function(self)
    return SUPPORTS_SPEC_PROFILES
end

profiles.GetTalentGroupName = function(self, group)
    local name = group == 1 and DUAL_SPEC_PRIMARY or group == 2 and DUAL_SPEC_SECONDARY
    return name or tostring(group)
end

profiles.GetActiveSpec = function(self)
    if USE_TALENT_GROUPS then
        local group = C_SpecializationInfo.GetActiveSpecGroup()
        return group, self:GetTalentGroupName(group)
    end
    local specIndex = C_SpecializationInfo.GetSpecialization()
    if not specIndex then
        return
    end
    local specID, specName = C_SpecializationInfo.GetSpecializationInfo(specIndex)
    if not specID or specID == 0 then
        return
    end
    return specID, specName
end

profiles.GetClassSpecs = function(self)
    local specs = {}
    if USE_TALENT_GROUPS then
        for group = 1, NUM_TALENT_GROUPS do
            table.insert(specs, { id = group, name = self:GetTalentGroupName(group) })
        end
        return specs
    end
    local classID = select(3, UnitClass('player'))
    for specIndex = 1, C_SpecializationInfo.GetNumSpecializationsForClassID(classID) do
        local specID, specName, _, icon = C_SpecializationInfo.GetSpecializationInfo(specIndex)
        if specID and specID ~= 0 then
            table.insert(specs, { id = specID, name = specName, icon = icon })
        end
    end
    return specs
end

profiles.GetSpecProfile = function(self, specID)
    local name = data:GetSpecProfiles()[specID]
    if name and data:HasProfile(name) then
        return name
    end
end

profiles.RegisterSpecEvents = function(self, checkOnLogin)
    -- Retail also fires this on talent changes; only act when the spec itself changed.
    self.lastSpecID = self:GetActiveSpec()
    EXUI:RegisterEventHandler(SPEC_CHANGED_EVENT, SPEC_EVENT_ID, function(_, unit)
        if not USE_TALENT_GROUPS and unit ~= 'player' then
            return
        end
        local specID = self:GetActiveSpec()
        if specID ~= self.lastSpecID then
            self.lastSpecID = specID
            self:CheckSpecProfile()
        end
    end)
    if checkOnLogin then
        EXUI:RegisterEventHandler('PLAYER_ENTERING_WORLD', SPEC_EVENT_ID, function(_, isInitialLogin)
            EXUI:UnregisterEventHandler('PLAYER_ENTERING_WORLD', SPEC_EVENT_ID)
            self.lastSpecID = self:GetActiveSpec()
            if isInitialLogin then
                self:CheckSpecProfile()
            end
        end)
    end
end

profiles.UnregisterSpecEvents = function(self)
    EXUI:UnregisterEventHandler(
        { SPEC_CHANGED_EVENT, 'PLAYER_ENTERING_WORLD', 'PLAYER_REGEN_ENABLED' },
        SPEC_EVENT_ID
    )
    if self.specDialog then
        self.specDialog:HideDialog()
    end
end

profiles.SetSpecProfilesEnabled = function(self, enabled)
    local settings = data:GetSpecProfiles()
    if settings.enabled == enabled then
        return
    end
    settings.enabled = enabled
    if enabled then
        self:RegisterSpecEvents(false)
    else
        self:UnregisterSpecEvents()
    end
    self:UpdateProfileLabel()
end

profiles.CheckSpecProfile = function(self)
    if InCombatLockdown() then
        EXUI:RegisterEventHandler('PLAYER_REGEN_ENABLED', SPEC_EVENT_ID, function()
            EXUI:UnregisterEventHandler('PLAYER_REGEN_ENABLED', SPEC_EVENT_ID)
            self:CheckSpecProfile()
        end)
        return
    end

    self:UpdateProfileLabel()
    local specID, specName = self:GetActiveSpec()
    local target = specID and self:GetSpecProfile(specID)
    if not target or target == data:GetCurrentProfile() then
        if self.specDialog then
            self.specDialog:HideDialog()
        end
        return
    end
    self:ShowSpecDialog(specName, target)
end

profiles.ShowSpecDialog = function(self, specName, profileName)
    if not self.specDialog then
        local dialog = EXFrames:GetFrame('dialog-frame'):Create()
        dialog:SetFrameLevel(160)
        dialog:SetTitle(L['Specialization Changed'])
        dialog:SetButtons({
            {
                text = L['Switch & Reload'],
                onClick = function()
                    local target = self.pendingSpecProfile
                    if target and data:HasProfile(target) then
                        data:SetCurrentProfile(target)
                        ReloadUI()
                    end
                    dialog:HideDialog()
                end,
                color = { 25 / 255, 120 / 255, 0, 1 }
            },
            {
                text = L['Not now'],
                onClick = function()
                    dialog:HideDialog()
                end,
                color = { 158 / 255, 0, 32 / 255, 1 }
            }
        })
        self.specDialog = dialog
    end

    self.pendingSpecProfile = profileName
    self.specDialog:SetText(L['Switch to the |cfff96109%s|r profile for %s? This reloads the UI.']:format(profileName, specName))
    self.specDialog:ShowDialog()
end

profiles.UpdateProfileLabel = function(self)
    if not self.profileLabel then
        return
    end

    local current = data:GetCurrentProfile()
    local text = L['Current profile: |cfff96109%s|r']:format(current)
    if self:SupportsSpecProfiles() and data:GetSpecProfiles().enabled then
        local specID, specName = self:GetActiveSpec()
        local mapped = specID and self:GetSpecProfile(specID)
        if mapped == current then
            text = L['Current profile: |cfff96109%s|r (%s specialization profile)']:format(current, specName)
        elseif mapped then
            text = L['Current profile: |cfff96109%s|r (%s specialization uses |cfff96109%s|r)']:format(current, specName, mapped)
        end
    end
    self.profileLabel:SetText(text)
end

local SHADOW_INSET = 7
local GLOW_IDLE_ALPHA = 0.08
local GLOW_HOVER_ALPHA = 0.14
local SPEC_IDLE_ALPHA = 0.4

local function setFont(fontString, size, color)
    fontString:SetFont(EXFrames.assets.font.default(), size, 'OUTLINE')
    fontString:SetTextColor(unpack(color or EXFrames.Theme.text))
end

local function showTooltip(owner, text)
    GameTooltip:SetOwner(owner, 'ANCHOR_TOP')
    GameTooltip:SetText(text, 1, 1, 1, 1, true)
    GameTooltip:Show()
end

local function hideTooltip()
    GameTooltip:Hide()
end

local function sortedProfileNames()
    local current = data:GetCurrentProfile()
    local names = {}
    for name in pairs(data:GetAllProfiles()) do
        table.insert(names, name)
    end
    table.sort(names, function(a, b)
        if (a == current) ~= (b == current) then
            return a == current
        end
        return a:lower() < b:lower()
    end)
    return names
end

local function listMenu()
    return EXFrames:GetFrame('list-menu-frame')
end

local function isRowHovered(row)
    if row:IsMouseMotionFocus() or row.more:IsMouseMotionFocus() then
        return true
    end
    for _, button in ipairs(row.specButtons) do
        if button:IsMouseMotionFocus() then
            return true
        end
    end
    return false
end

local function applyRowHighlight(row)
    local theme = EXFrames.Theme
    local hovered = isRowHovered(row)
    if row.isCurrent then
        row.glow:SetVertexColor(unpack(theme.accent))
        row.glow:SetAlpha(1)
    else
        row.glow:SetVertexColor(1, 1, 1, 1)
        row.glow:SetAlpha(hovered and GLOW_HOVER_ALPHA or GLOW_IDLE_ALPHA)
    end
    row.PopupBorder:SetVertexColor(unpack((row.isCurrent or hovered) and theme.accent or theme.border))
end

local function trackRowHover(row, frame)
    frame:HookScript('OnEnter', function()
        applyRowHighlight(row)
    end)
    frame:HookScript('OnLeave', function()
        applyRowHighlight(row)
    end)
end

local function createSpecButton(row, spec)
    local button = CreateFrame('Button', nil, row)
    button:SetSize(SPEC_BUTTON, SPEC_BUTTON)

    local icon = button:CreateTexture(nil, 'ARTWORK')
    icon:SetAllPoints()
    if spec.icon then
        icon:SetTexture(spec.icon)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    else
        icon:SetTexture(EXFrames.assets.textures.solidWhite)
        icon:SetVertexColor(unpack(EXFrames.Theme.backgroundLight))
        local label = button:CreateFontString(nil, 'OVERLAY')
        setFont(label, 11)
        label:SetPoint('CENTER')
        label:SetText(tostring(spec.id))
        button.label = label
    end
    -- Sliced masks squeeze icons, so the icon mask stretches whole.
    local mask = button:CreateMaskTexture()
    mask:SetTexture(EXFrames.assets.textures.generic.bg5, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
    mask:SetAllPoints(icon)
    icon:AddMaskTexture(mask)
    button.icon = icon

    local border = button:CreateTexture(nil, 'OVERLAY', nil, 1)
    border:SetAllPoints()
    border:SetTexture(EXFrames.assets.textures.generic.border5)
    border:SetTextureSliceMargins(6, 6, 6, 6)
    border:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    border:SetVertexColor(unpack(EXFrames.Theme.accent))
    button.border = border

    button:SetScript('OnEnter', function(self)
        if not self.assigned then
            self:SetAlpha(1)
        end
        local text = self.assigned
            and L['%s uses this profile. Click to clear.']:format(spec.name)
            or L['Click to use this profile for %s.']:format(spec.name)
        showTooltip(self, text)
    end)
    button:SetScript('OnLeave', function(self)
        self:SetAlpha(self.assigned and 1 or SPEC_IDLE_ALPHA)
        hideTooltip()
    end)
    button:SetScript('OnClick', function()
        profiles:ToggleSpecProfile(spec.id, row.profileName)
    end)
    trackRowHover(row, button)
    return button
end

local function applySpecButtonState(button, assigned)
    button.assigned = assigned
    button:SetAlpha((assigned or button:IsMouseMotionFocus()) and 1 or SPEC_IDLE_ALPHA)
    button.border:SetShown(assigned)
    if GameTooltip:IsOwned(button) then
        button:GetScript('OnEnter')(button)
    end
end

profiles.ToggleSpecProfile = function(self, specID, name)
    local specProfiles = data:GetSpecProfiles()
    specProfiles[specID] = specProfiles[specID] ~= name and name or nil
    self:Refresh()
end

profiles.GetRowMenu = function(self, profileName)
    local isCurrent = profileName == data:GetCurrentProfile()
    local entries = {}
    if not isCurrent then
        table.insert(entries, { text = L['Load'], onClick = function() self:ConfirmLoad(profileName) end })
    end
    table.insert(entries, { text = L['Rename'], onClick = function() self:OpenRename(profileName) end })
    table.insert(entries, { text = L['Duplicate'], onClick = function() self:OpenDuplicate(profileName) end })
    table.insert(entries, { text = L['Export'], onClick = function() self:OpenExport(profileName) end })
    if not isCurrent then
        table.insert(entries, { isDivider = true })
        table.insert(entries, {
            text = L['Delete'],
            color = EXFrames.Theme.danger,
            onClick = function() self:ConfirmDelete(profileName) end,
        })
    end
    return entries
end

profiles.CreateRow = function(self, parent)
    local row = CreateFrame('Button', nil, parent)
    row:SetHeight(ROW_HEIGHT)
    row:RegisterForClicks('LeftButtonUp', 'RightButtonUp')
    EXFrames:ApplyPopupChrome(row)

    local glow = row:CreateTexture(nil, 'BACKGROUND', nil, 1)
    glow:SetAllPoints()
    glow:SetTexture(EXUI.const.textures.profiles.glow)
    EXFrames:AddRoundedMask(row, glow)
    row.glow = glow

    local name = row:CreateFontString(nil, 'OVERLAY')
    setFont(name, 13)
    name:SetJustifyH('LEFT')
    name:SetWordWrap(false)
    name:SetPoint('LEFT', 16, 0)
    row.name = name

    local more = CreateFrame('Button', nil, row)
    more:SetSize(MORE_BUTTON, ROW_HEIGHT - 8)
    more:SetPoint('RIGHT', -6, 0)
    local moreIcon = more:CreateTexture(nil, 'ARTWORK')
    moreIcon:SetTexture(EXUI.const.textures.profiles.more)
    moreIcon:SetSize(24, 13.5)
    moreIcon:SetPoint('CENTER')
    moreIcon:SetAlpha(0.8)
    more:SetScript('OnEnter', function(button)
        moreIcon:SetAlpha(1)
        showTooltip(button, L['More actions'])
    end)
    more:SetScript('OnLeave', function()
        moreIcon:SetAlpha(0.8)
        hideTooltip()
    end)
    more:SetScript('OnClick', function(button)
        hideTooltip()
        self:ToggleRowMenu(row, button)
    end)
    trackRowHover(row, more)
    row.more = more

    row.specButtons = {}
    local anchor = more
    local specs = SUPPORTS_SPEC_PROFILES and self:GetClassSpecs() or {}
    for index = #specs, 1, -1 do
        local button = createSpecButton(row, specs[index])
        button:SetPoint('RIGHT', anchor, 'LEFT', anchor == more and -4 or -6, 0)
        button.specID = specs[index].id
        anchor = button
        table.insert(row.specButtons, button)
    end
    row.rightReserved = 6 + MORE_BUTTON + (#specs > 0 and (4 + #specs * (SPEC_BUTTON + 6)) or 0) + 12

    row:SetScript('OnEnter', applyRowHighlight)
    row:SetScript('OnLeave', applyRowHighlight)
    row:SetScript('OnMouseDown', function()
        row.menuWasOpen = listMenu():IsOpen()
    end)
    row:SetScript('OnClick', function(_, mouseButton)
        if row.menuWasOpen then
            row.menuWasOpen = false
            listMenu():Hide()
        elseif mouseButton == 'RightButton' then
            self:ToggleRowMenu(row, more)
        elseif not row.isCurrent then
            self:ConfirmLoad(row.profileName)
        end
    end)

    return row
end

profiles.ToggleRowMenu = function(self, row, anchor)
    listMenu():ToggleAt(anchor, self:GetRowMenu(row.profileName), 'drawer')
end

profiles.UpdateRow = function(self, row, profileName)
    row.profileName = profileName
    row.isCurrent = profileName == data:GetCurrentProfile()
    applyRowHighlight(row)

    row.name:SetText(profileName)
    local maxWidth = row:GetWidth() - 16 - row.rightReserved
    row.name:SetWidth(math.max(40, math.min(row.name:GetUnboundedStringWidth(), maxWidth)))

    for _, button in ipairs(row.specButtons) do
        applySpecButtonState(button, self:GetSpecProfile(button.specID) == profileName)
    end
end

profiles.Refresh = function(self)
    if not self.window then
        return
    end
    self:UpdateProfileLabel()
    if self.specToggle then
        self.specToggle:SetValue('value', data:GetSpecProfiles().enabled and true or false)
    end

    local child = self.scroll.child
    local names = sortedProfileNames()
    self.scroll:UpdateScrollChild(nil, math.max(1, #names * (ROW_HEIGHT + ROW_GAP) - ROW_GAP + SHADOW_INSET * 2))
    local y = SHADOW_INSET
    for index, profileName in ipairs(names) do
        local row = self.rows[index]
        if not row then
            row = self:CreateRow(child)
            self.rows[index] = row
        end
        row:ClearAllPoints()
        row:SetPoint('TOPLEFT', child, 'TOPLEFT', SHADOW_INSET, -y)
        row:SetPoint('TOPRIGHT', child, 'TOPRIGHT', -SHADOW_INSET, -y)
        row:Show()
        self:UpdateRow(row, profileName)
        y = y + ROW_HEIGHT + ROW_GAP
    end
    for index = #names + 1, #self.rows do
        self.rows[index]:Hide()
    end
end

local function createBarButton(parent, label, color, icon, onClick)
    local button = EXFrames:GetFrame('simple-button'):Create(parent)
    button:SetOptionData({
        label = label,
        color = color,
        icon = icon,
        onClick = onClick,
    })
    button:SetSize(button.text:GetStringWidth() + (icon and 44 or 32), 28)
    return button
end

profiles.SetupWindow = function(self)
    local window = EXFrames:GetFrame('window-frame'):Create({
        size = WINDOW_SIZE,
        title = L['Profiles']
    })
    local container = window.container

    local profileLabel = container:CreateFontString(nil, 'OVERLAY')
    setFont(profileLabel, 11)
    profileLabel:SetJustifyH('LEFT')
    profileLabel:SetWordWrap(false)
    profileLabel:SetPoint('TOPLEFT', PAD, -PAD)
    profileLabel:SetPoint('TOPRIGHT', -PAD, -PAD)
    self.profileLabel = profileLabel

    local listTop = profileLabel
    if SUPPORTS_SPEC_PROFILES then
        local specToggle = EXFrames:GetFrame('toggle'):Create({
            text = L['Switch profile when changing specialization'],
            value = data:GetSpecProfiles().enabled and true or false
        }, container)
        specToggle:Observe('value', function(value)
            self:SetSpecProfilesEnabled(value and true or false)
        end)
        specToggle:SetPoint('TOPLEFT', profileLabel, 'BOTTOMLEFT', 0, -12)
        specToggle:SetPoint('TOPRIGHT', profileLabel, 'BOTTOMRIGHT', 0, -12)
        self.specToggle = specToggle

        local hint = container:CreateFontString(nil, 'OVERLAY')
        setFont(hint, 10, EXFrames.Theme.textMuted)
        hint:SetJustifyH('LEFT')
        hint:SetPoint('TOPLEFT', specToggle, 'BOTTOMLEFT', 0, -6)
        hint:SetPoint('TOPRIGHT', specToggle, 'BOTTOMRIGHT', 0, -6)
        hint:SetText(L['Click a specialization icon on a profile to use that profile for the specialization.'])
        listTop = hint
    end

    local newButton = createBarButton(container, L['New Profile'], COLOR_CREATE,
        { file = EXUI.const.textures.frame.icons.plus, width = 12, height = 12 },
        function()
            self:OpenCreate()
        end)
    newButton:SetPoint('BOTTOMLEFT', PAD, PAD)

    local exportButton = createBarButton(container, L['Export'], COLOR_EXPORT, nil,
        function()
            self:OpenExport(data:GetCurrentProfile())
        end)
    exportButton:SetPoint('BOTTOMRIGHT', -PAD, PAD)

    local importButton = createBarButton(container, L['Import'], nil, nil,
        function()
            self:OpenImport()
        end)
    importButton:SetPoint('RIGHT', exportButton, 'LEFT', -8, 0)

    local listPanel = panel:Create()
    listPanel:SetSubtleChrome()
    listPanel:SetParent(container)
    listPanel:SetPoint('TOPLEFT', listTop, 'BOTTOMLEFT', 0, -12)
    listPanel:SetPoint('RIGHT', container, 'RIGHT', -PAD, 0)
    listPanel:SetPoint('BOTTOM', newButton, 'TOP', 0, 12)

    local scroll = EXFrames:GetFrame('smooth-scroll-frame'):Create(listPanel)
    scroll:SetPoint('TOPLEFT', 6, -6)
    scroll:SetPoint('BOTTOMRIGHT', -6, 6)
    scroll.child:HookScript('OnSizeChanged', function()
        for _, row in ipairs(self.rows) do
            if row:IsShown() then
                self:UpdateRow(row, row.profileName)
            end
        end
    end)
    self.scroll = scroll

    window:HookScript('OnHide', function()
        local menuAnchor = listMenu():IsOpen() and listMenu():GetAnchor()
        for _, row in ipairs(self.rows) do
            if menuAnchor == row.more then
                listMenu():Hide()
                break
            end
        end
        for _, key in ipairs({ 'nameDialog', 'moduleDialog', 'confirmDialog' }) do
            if self[key] then
                self[key]:HideDialog()
            end
        end
        if self.textDialog then
            self.textDialog:Close()
        end
    end)

    self.window = window
    EXUI:GetModule('options-main'):RegisterEscapeClose(window, 'ExalityUIProfilesEscape')
    EXUI:GetModule('options-main'):RegisterCombatClose(window)
end

profiles.Show = function(self)
    if not self.window then
        self:SetupWindow()
    end
    self:Refresh()
    self.window:ShowWindow()
end

-- Dialogs

local function createDialog(level)
    local dialog = EXFrames:GetFrame('dialog-frame'):Create()
    dialog:SetFrameLevel(level)
    dialog.content:SetFrameLevel(level + 1)
    dialog:SetWidth(DIALOG_WIDTH)
    dialog:ShowClose(function()
        dialog:HideDialog()
    end)
    return dialog
end

local function cancelButton(dialog)
    return {
        text = L['Cancel'],
        onClick = function()
            dialog:HideDialog()
        end,
    }
end

profiles.Confirm = function(self, title, text, confirmText, onConfirm, confirmColor)
    if not self.confirmDialog then
        self.confirmDialog = createDialog(160)
    end
    local dialog = self.confirmDialog
    dialog:SetTitle(title)
    dialog:SetText(text)
    dialog:SetButtons({
        {
            text = confirmText,
            color = confirmColor or COLOR_DANGER,
            onClick = function()
                dialog:HideDialog()
                onConfirm()
            end,
        },
        cancelButton(dialog),
    })
    dialog:ShowDialog()
end

profiles.ValidateNewName = function(self, name, currentName)
    if name == '' then
        EXUI.utils.printOut(L['Enter a name for the new profile.'])
        return false
    end
    if name ~= currentName and data:HasProfile(name) then
        EXUI.utils.printOut(L['A profile named |cfff96109%s|r already exists.']:format(name))
        return false
    end
    return true
end

profiles.GetNameDialog = function(self)
    if self.nameDialog then
        return self.nameDialog
    end
    local dialog = createDialog(120)

    local input = EXFrames:GetFrame('edit-box-input'):Create({ label = L['Profile Name'] }, dialog.content)
    input:SetHeight(NAME_INPUT_HEIGHT)
    input:SetPoint('TOPLEFT')
    input:SetPoint('TOPRIGHT')
    input.editBox:SetScript('OnEnterPressed', function()
        if dialog.submit then
            dialog.submit()
        end
    end)
    dialog.input = input

    local copyToggle = EXFrames:GetFrame('toggle'):Create({
        text = L['Duplicate from current profile'],
        value = false
    }, dialog.content)
    copyToggle:SetPoint('TOPLEFT', input, 'BOTTOMLEFT', 0, -12)
    copyToggle:SetPoint('TOPRIGHT', input, 'BOTTOMRIGHT', 0, -12)
    dialog.copyToggle = copyToggle

    self.nameDialog = dialog
    return dialog
end

---@param options { title: string, text?: string, confirm: string, initial?: string, currentName?: string, showCopy?: boolean, onConfirm: fun(name: string, copy: boolean) }
profiles.OpenNameDialog = function(self, options)
    local dialog = self:GetNameDialog()
    dialog.input:SetEditorValue(options.initial or '')
    dialog.copyToggle:SetValue('value', false)
    dialog.copyToggle:SetShown(options.showCopy and true or false)

    dialog.submit = function()
        local name = strtrim(dialog.input:GetEditorValue() or '')
        if not self:ValidateNewName(name, options.currentName) then
            return
        end
        dialog:HideDialog()
        options.onConfirm(name, dialog.copyToggle.value and true or false)
    end

    dialog:SetTitle(options.title)
    dialog:SetText(options.text or '')
    dialog:SetContentHeight(NAME_INPUT_HEIGHT + (options.showCopy and 35 or 0))
    dialog:SetButtons({
        { text = options.confirm, color = COLOR_CREATE, onClick = dialog.submit },
        cancelButton(dialog),
    })
    dialog:ShowDialog()
    dialog.input.editBox:SetFocus()
    dialog.input.editBox:HighlightText()
end

profiles.OpenCreate = function(self)
    self:OpenNameDialog({
        title = L['Create New Profile'],
        text = L['The new profile is loaded right away. This reloads the UI.'],
        confirm = L['Create'],
        showCopy = true,
        onConfirm = function(name, copy)
            data:CreateProfile(name, copy)
            data:SetCurrentProfile(name)
            ReloadUI()
        end,
    })
end

profiles.OpenRename = function(self, profileName)
    self:OpenNameDialog({
        title = L['Rename Profile'],
        confirm = L['Rename'],
        initial = profileName,
        currentName = profileName,
        onConfirm = function(name)
            if name ~= profileName then
                data:RenameProfile(profileName, name)
                self:Refresh()
            end
        end,
    })
end

profiles.OpenDuplicate = function(self, profileName)
    self:OpenNameDialog({
        title = L['Duplicate Profile'],
        text = L['Copies |cfff96109%s|r to a new profile.']:format(profileName),
        confirm = L['Duplicate'],
        initial = data:GetDuplicateProfileName(profileName),
        onConfirm = function(name)
            data:CreateProfileFromData(name, CopyTable(data:GetProfileData(profileName)))
            self:Refresh()
        end,
    })
end

profiles.ConfirmLoad = function(self, profileName)
    self:Confirm(
        L['Load Profile'],
        L['Switch to the |cfff96109%s|r profile? This reloads the UI.']:format(profileName),
        L['Switch & Reload'],
        function()
            self:LoadProfile(profileName)
        end,
        EXFrames.Theme.accent
    )
end

profiles.LoadProfile = function(self, profileName)
    if not data:HasProfile(profileName) then
        return
    end
    data:SetCurrentProfile(profileName)
    ReloadUI()
end

profiles.ConfirmDelete = function(self, profileName)
    self:Confirm(
        L['Delete Profile'],
        L['Delete the |cfff96109%s|r profile? Other characters using it switch to Base. This can not be undone.']:format(profileName),
        L['Delete'],
        function()
            data:DeleteProfile(profileName)
            self:Refresh()
        end
    )
end

-- Module selection (export and import)

profiles.GetExportModuleList = function(self)
    if not self.cachedExportModules then
        self.cachedExportModules = optionsController:GetProfileExportModules()
    end
    return self.cachedExportModules
end

local function setCheckboxValue(checkbox, value)
    local onChange = checkbox.onChange
    checkbox.onChange = nil
    checkbox:SetValue('value', value and true or false)
    checkbox.onChange = onChange
end

profiles.GetSelectedModules = function(self)
    local dialog = self.moduleDialog
    local selected = {}
    for _, mod in ipairs(self:GetExportModuleList()) do
        if dialog.visible[mod.id] and dialog.selected[mod.id] then
            table.insert(selected, mod)
        end
    end
    return selected
end

profiles.AreAllModulesSelected = function(self)
    local dialog = self.moduleDialog
    for id in pairs(dialog.visible) do
        if not dialog.selected[id] then
            return false
        end
    end
    return true
end

profiles.SyncModuleChecks = function(self)
    local dialog = self.moduleDialog
    for id, checkbox in pairs(dialog.checks) do
        setCheckboxValue(checkbox, dialog.selected[id])
    end
    setCheckboxValue(dialog.selectAll, self:AreAllModulesSelected())
end

profiles.GetModuleDialog = function(self)
    if self.moduleDialog then
        return self.moduleDialog
    end
    local dialog = createDialog(120)
    self.moduleDialog = dialog
    dialog.selected = {}
    dialog.visible = {}
    dialog.checks = {}
    local content = dialog.content

    local intoCurrent = EXFrames:GetFrame('toggle'):Create({ text = '', value = false }, content)
    intoCurrent:Observe('value', function()
        if dialog.mode then
            self:LayoutModuleDialog()
        end
    end)
    dialog.intoCurrent = intoCurrent

    local nameInput = EXFrames:GetFrame('edit-box-input'):Create({ label = L['Profile Name'] }, content)
    nameInput:SetHeight(NAME_INPUT_HEIGHT)
    dialog.nameInput = nameInput

    local selectAll = EXFrames:GetFrame('checkbox'):Create()
    selectAll:SetParent(content)
    selectAll:SetOptionData({
        label = L['Select all'],
        onChange = function(value)
            for id in pairs(dialog.visible) do
                dialog.selected[id] = value
            end
            self:SyncModuleChecks()
        end,
    })
    dialog.selectAll = selectAll

    for _, mod in ipairs(self:GetExportModuleList()) do
        local checkbox = EXFrames:GetFrame('checkbox'):Create()
        checkbox:SetParent(content)
        checkbox:SetOptionData({
            label = L[mod.name],
            onChange = function(value)
                dialog.selected[mod.id] = value
                setCheckboxValue(selectAll, self:AreAllModulesSelected())
            end,
        })
        dialog.checks[mod.id] = checkbox
    end

    return dialog
end

profiles.LayoutModuleDialog = function(self)
    local dialog = self.moduleDialog
    local width = dialog:GetContentWidth()
    local y = 0

    local isImport = dialog.mode == 'import'
    dialog.intoCurrent:SetShown(isImport)
    local showName = isImport and not dialog.intoCurrent.value
    dialog.nameInput:SetShown(showName)
    if isImport then
        dialog.intoCurrent:ClearAllPoints()
        dialog.intoCurrent:SetPoint('TOPLEFT', 0, -y)
        dialog.intoCurrent:SetPoint('TOPRIGHT', 0, -y)
        y = y + 23 + 12
    end
    if showName then
        dialog.nameInput:ClearAllPoints()
        dialog.nameInput:SetPoint('TOPLEFT', 0, -y)
        dialog.nameInput:SetPoint('TOPRIGHT', 0, -y)
        y = y + NAME_INPUT_HEIGHT + 14
    end

    dialog.selectAll:ClearAllPoints()
    dialog.selectAll:SetPoint('TOPLEFT', 0, -y)
    dialog.selectAll:SetWidth(width)
    y = y + CHECK_ROW + 6

    local column = 0
    local columnWidth = width / 2
    for _, mod in ipairs(self:GetExportModuleList()) do
        local checkbox = dialog.checks[mod.id]
        if dialog.visible[mod.id] then
            checkbox:ClearAllPoints()
            checkbox:SetPoint('TOPLEFT', column * columnWidth, -y)
            checkbox:SetWidth(columnWidth - 8)
            checkbox:Show()
            column = column + 1
            if column == 2 then
                column = 0
                y = y + CHECK_ROW
            end
        else
            checkbox:Hide()
        end
    end
    if column == 1 then
        y = y + CHECK_ROW
    end

    dialog:SetContentHeight(y)
end

profiles.OpenModuleDialog = function(self, mode, visible, title, text, confirm)
    local dialog = self:GetModuleDialog()
    dialog.mode = nil
    dialog.visible = visible
    dialog.selected = {}
    for id in pairs(visible) do
        dialog.selected[id] = true
    end
    self:SyncModuleChecks()
    dialog:SetTitle(title)
    dialog:SetText(text)
    dialog:SetButtons({ confirm, cancelButton(dialog) })
    dialog.mode = mode
    self:LayoutModuleDialog()
    dialog:ShowDialog()
    return dialog
end

-- Export

profiles.OpenExport = function(self, profileName)
    local visible = {}
    for _, mod in ipairs(self:GetExportModuleList()) do
        visible[mod.id] = true
    end
    self:OpenModuleDialog('export', visible, L['Export Profile'],
        L['Choose what to export from |cfff96109%s|r.']:format(profileName), {
            text = L['Export'],
            color = COLOR_EXPORT,
            onClick = function()
                local exportString = self:BuildExportString(profileName, self:GetSelectedModules())
                if exportString then
                    self.moduleDialog:HideDialog()
                    self:ShowExportString(exportString)
                end
            end,
        })
end

profiles.BuildExportString = function(self, profileName, selectedModules)
    if #selectedModules == 0 then
        EXUI.utils.printOut(L['Select at least one module to export.'])
        return
    end
    local source = data:GetProfileData(profileName)
    if not source then
        return
    end

    local exportData
    if #selectedModules == #self:GetExportModuleList() then
        exportData = { name = profileName, data = source }
    else
        local keys = {}
        local moduleIds = {}
        for _, mod in ipairs(selectedModules) do
            table.insert(moduleIds, mod.id)
            for _, key in ipairs(mod.keys) do
                keys[key] = true
            end
        end
        local keyList = {}
        for key in pairs(keys) do
            table.insert(keyList, key)
        end
        exportData = {
            name = profileName,
            partial = true,
            modules = moduleIds,
            data = data:ExtractProfileKeys(keyList, source)
        }
    end

    local serialized = C_EncodingUtil.SerializeCBOR(exportData)
    local compressed = C_EncodingUtil.CompressString(serialized)
    return C_EncodingUtil.EncodeBase64(compressed)
end

profiles.GetTextDialog = function(self)
    if not self.textDialog then
        self.textDialog = EXFrames:GetFrame('text-dialog-frame'):Create()
    end
    return self.textDialog
end

profiles.ShowExportString = function(self, exportString)
    local dialog = self:GetTextDialog()
    dialog:Open({
        title = L['Export Profile'],
        hint = L['Press Ctrl+C to copy.'],
        text = dialog:WrapText(exportString),
        highlight = true,
        buttons = {
            { text = L['Close'], onClick = function() dialog:Close() end },
        },
        onReady = function()
            dialog:SetText(dialog:WrapText(exportString))
        end,
    })
end

-- Import

profiles.OpenImport = function(self)
    local dialog = self:GetTextDialog()
    dialog:Open({
        title = L['Import Profile'],
        hint = L['Paste a profile export string to import.'],
        text = '',
        buttons = {
            { text = L['Next'], onClick = function() self:ReadImport() end },
            { text = L['Cancel'], onClick = function() dialog:Close() end },
        },
    })
end

profiles.DecodeImportString = function(self, importString)
    importString = (importString or ''):gsub('%s', '')
    if importString == '' then
        return
    end
    local ok, profileData = pcall(function()
        local decoded = C_EncodingUtil.DecodeBase64(importString)
        local decompressed = C_EncodingUtil.DecompressString(decoded)
        return C_EncodingUtil.DeserializeCBOR(decompressed)
    end)
    if ok and type(profileData) == 'table' and type(profileData.name) == 'string'
        and type(profileData.data) == 'table' then
        return profileData
    end
end

profiles.GetImportModules = function(self, importData)
    local listed
    if importData.partial and type(importData.modules) == 'table' then
        listed = {}
        for _, id in ipairs(importData.modules) do
            listed[id] = true
        end
    end
    local present = {}
    for _, mod in ipairs(self:GetExportModuleList()) do
        if listed then
            present[mod.id] = listed[mod.id]
        else
            for _, key in ipairs(mod.keys) do
                if importData.data[key] ~= nil then
                    present[mod.id] = true
                    break
                end
            end
        end
    end
    return present
end

profiles.ReadImport = function(self)
    local textDialog = self:GetTextDialog()
    local importData = self:DecodeImportString(textDialog:GetText())
    if not importData or not self:OpenImportOptions(importData) then
        textDialog:SetHint(L['Invalid profile data.'], EXFrames.Theme.dangerHover)
        return
    end
    textDialog:Close()
end

profiles.OpenImportOptions = function(self, importData)
    local visible = self:GetImportModules(importData)
    if not next(visible) then
        return false
    end

    local dialog = self:GetModuleDialog()
    dialog.mode = nil
    dialog.importData = importData
    dialog.intoCurrent.label:SetText(L['Import into current profile (%s)']:format(data:GetCurrentProfile()))
    dialog.intoCurrent:SetValue('value', importData.partial and true or false)
    dialog.nameInput:SetEditorValue(importData.name)

    self:OpenModuleDialog('import', visible, L['Import Profile'],
        L['Choose what to import from |cfff96109%s|r.']:format(importData.name), {
            text = L['Import'],
            color = COLOR_CREATE,
            onClick = function()
                self:ConfirmImport()
            end,
        })
    return true
end

profiles.ConfirmImport = function(self)
    local dialog = self.moduleDialog
    local selected = self:GetSelectedModules()
    if #selected == 0 then
        EXUI.utils.printOut(L['Select at least one module to import.'])
        return
    end
    if dialog.intoCurrent.value then
        dialog:HideDialog()
        self:ApplyImport(nil, selected)
        return
    end

    local name = strtrim(dialog.nameInput:GetEditorValue() or '')
    if name == '' then
        EXUI.utils.printOut(L['Enter a name for the new profile.'])
        return
    end
    if data:HasProfile(name) then
        self:Confirm(L['Import Profile'], L['Profile already exists. Overwrite?'], L['Overwrite'], function()
            dialog:HideDialog()
            self:ApplyImport(name, selected)
        end)
        return
    end
    dialog:HideDialog()
    self:ApplyImport(name, selected)
end

---@param profileName string? nil imports into the current profile
profiles.ApplyImport = function(self, profileName, selected)
    local dialog = self.moduleDialog
    local importData = dialog.importData

    local keys = {}
    for _, mod in ipairs(selected) do
        for _, key in ipairs(mod.keys) do
            table.insert(keys, key)
        end
    end
    local extracted = data:ExtractProfileKeys(keys, importData.data)

    if not profileName then
        data:MergeProfileData(extracted)
        ReloadUI()
        return
    end

    local visibleCount = 0
    for _ in pairs(dialog.visible) do
        visibleCount = visibleCount + 1
    end
    local profileData
    if not importData.partial and #selected == visibleCount then
        profileData = importData.data
    else
        profileData = CopyTable(DEFAULT_PROFILE_DATA)
        for key, value in pairs(extracted) do
            profileData[key] = value
        end
    end
    data:CreateProfileFromData(profileName, profileData)
    data:SetCurrentProfile(profileName)
    ReloadUI()
end
