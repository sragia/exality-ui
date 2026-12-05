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

local WINDOW_SIZE = { 980, SUPPORTS_SPEC_PROFILES and 780 or 700 }
local COLUMN_GAP = 10
local PANEL_INSET = 10
local SPEC_DROPDOWN_HEIGHT = 40
local SPEC_ROW_GAP = 10
local NO_SPEC_PROFILE = ''
local SPEC_EVENT_ID = 'profiles-spec'

profiles.window = nil
profiles.copyFromCurrent = false
profiles.newProfileName = ''
profiles.importInput = nil
profiles.exportInput = nil
profiles.profileSelector = nil
profiles.profileLabel = nil
profiles.exportModules = {}
profiles.moduleCheckboxes = {}
profiles.selectAllCheckbox = nil
profiles.cachedExportModules = nil
profiles.specDropdowns = {}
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

profiles.GetSpecProfileOptions = function(self)
    local options = {
        [NO_SPEC_PROFILE] = { label = L['None (keep current)'], order = 0 }
    }
    for name in pairs(data:GetAllProfiles()) do
        options[name] = { label = name }
    end
    return options
end

profiles.RefreshSpecDropdowns = function(self)
    local options = self:GetSpecProfileOptions()
    for specID, dropdown in pairs(self.specDropdowns) do
        dropdown:SetOptions(options)
        dropdown:SetValue('value', self:GetSpecProfile(specID) or NO_SPEC_PROFILE)
    end
end

profiles.SetupSpecPanel = function(self, parent)
    local specs = self:GetClassSpecs()
    local rows = math.ceil(#specs / 2)

    local specPanel = panel:Create()
    specPanel:SetSubtleChrome()
    specPanel:SetParent(parent)
    specPanel:SetHeight(36 + 23 + 12 + rows * (SPEC_DROPDOWN_HEIGHT + SPEC_ROW_GAP) + PANEL_INSET)

    self:CreateSectionTitle(specPanel, L['Specialization Profiles'])

    local enableToggle = EXFrames:GetFrame('toggle'):Create({
        text = L['Switch profile when changing specialization'],
        value = data:GetSpecProfiles().enabled and true or false
    })
    enableToggle:Observe('value', function(value)
        self:SetSpecProfilesEnabled(value and true or false)
    end)
    enableToggle:SetParent(specPanel)
    enableToggle:SetPoint('TOPLEFT', specPanel, 'TOPLEFT', PANEL_INSET, -36)
    enableToggle:SetPoint('TOPRIGHT', specPanel, 'TOPRIGHT', -PANEL_INSET, -36)

    local dropdownFactory = EXFrames:GetFrame('dropdown')
    local options = self:GetSpecProfileOptions()
    self.specDropdowns = {}
    for index, spec in ipairs(specs) do
        local specID = spec.id
        local label = spec.name or ''
        if spec.icon then
            label = ('|T%s:12:12|t %s'):format(spec.icon, label)
        end
        local dropdown = dropdownFactory:Create({
            initial = self:GetSpecProfile(specID) or NO_SPEC_PROFILE,
            onChange = function(value)
                data:GetSpecProfiles()[specID] = value ~= NO_SPEC_PROFILE and value or nil
                self:UpdateProfileLabel()
            end,
            options = options,
            label = label,
            height = SPEC_DROPDOWN_HEIGHT,
        }, specPanel)

        local row = math.ceil(index / 2) - 1
        local offsetY = -(36 + 23 + 12 + row * (SPEC_DROPDOWN_HEIGHT + SPEC_ROW_GAP))
        if index % 2 == 1 then
            dropdown:SetPoint('TOPLEFT', specPanel, 'TOPLEFT', PANEL_INSET, offsetY)
            dropdown:SetPoint('RIGHT', specPanel, 'CENTER', -COLUMN_GAP / 2, 0)
        else
            dropdown:SetPoint('TOPRIGHT', specPanel, 'TOPRIGHT', -PANEL_INSET, offsetY)
            dropdown:SetPoint('LEFT', specPanel, 'CENTER', COLUMN_GAP / 2, 0)
        end
        self.specDropdowns[specID] = dropdown
    end

    return specPanel
end

profiles.SetCheckboxValue = function(self, cb, value)
    if not cb or not cb.SetValue then
        return
    end
    local onChange = cb.onChange
    cb.onChange = nil
    cb:SetValue('value', value and true or false)
    cb.onChange = onChange
end

profiles.CreateImportInput = function(self, container)
    local input = CreateFrame('EditBox', nil, container, 'BackdropTemplate')
    input:SetMultiLine(true)
    input:SetClipsChildren(true)
    input:SetAutoFocus(false)
    input:SetBackdrop(EXUI.const.backdrop.DEFAULT)
    input:SetBackdropColor(0.1, 0.1, 0.1, 0.8)
    input:SetBackdropBorderColor(0.2, 0.2, 0.2, 1)
    input:SetFont(EXUI.const.fonts.DEFAULT, 8, 'OUTLINE')
    input:SetTextInsets(10, 10, 10, 10)
    input:SetScript('OnEscapePressed', function(editBox) editBox:ClearFocus() end)

    return input
end

profiles.CreateSectionTitle = function(self, parent, text)
    local title = parent:CreateFontString(nil, 'OVERLAY')
    title:SetFont(EXUI.const.fonts.DEFAULT, 16, 'OUTLINE')
    title:SetTextColor(1, 1, 1, 1)
    title:SetText(text)
    title:SetPoint('TOPLEFT', parent, 'TOPLEFT', PANEL_INSET, -PANEL_INSET)
    return title
end

profiles.GetExportModuleList = function(self)
    if not self.cachedExportModules then
        self.cachedExportModules = optionsController:GetProfileExportModules()
    end
    return self.cachedExportModules
end

profiles.InitExportModuleState = function(self)
    self.exportModules = {}
    for _, mod in ipairs(self:GetExportModuleList()) do
        self.exportModules[mod.id] = true
    end
end

profiles.IsAllModulesSelected = function(self)
    for _, mod in ipairs(self:GetExportModuleList()) do
        if not self.exportModules[mod.id] then
            return false
        end
    end
    return true
end

profiles.GetSelectedExportModules = function(self)
    local selected = {}
    for _, mod in ipairs(self:GetExportModuleList()) do
        if self.exportModules[mod.id] then
            table.insert(selected, mod)
        end
    end
    return selected
end

profiles.SyncModuleCheckboxStates = function(self)
    for _, mod in ipairs(self:GetExportModuleList()) do
        self:SetCheckboxValue(self.moduleCheckboxes[mod.id], self.exportModules[mod.id])
    end
    self:SetCheckboxValue(self.selectAllCheckbox, self:IsAllModulesSelected())
end

profiles.SetAllModulesChecked = function(self, checked)
    for _, mod in ipairs(self:GetExportModuleList()) do
        self.exportModules[mod.id] = checked
    end
    self:SyncModuleCheckboxStates()
end

profiles.RefreshProfileSelector = function(self)
    if not self.profileSelectorContainer then
        return
    end

    if self.profileSelector then
        self.profileSelector:Hide()
        self.profileSelector = nil
    end

    local dropdown = EXFrames:GetFrame('dropdown')
    self.profileSelector = dropdown:Create({
        initial = data:GetCurrentProfile(),
        onChange = function(value)
            data:SetCurrentProfile(value)
            ReloadUI()
        end,
        options = data:GetAllProfiles(),
        label = L['Profile'],
        height = 40,
    }, self.profileSelectorContainer)
    self.profileSelector:SetPoint('TOPLEFT')
    self.profileSelector:SetPoint('TOPRIGHT')
end

profiles.SetupExportCheckboxes = function(self, container)
    self.moduleCheckboxes = {}

    local selectAll = EXFrames:GetFrame('checkbox'):Create()
    selectAll:SetParent(container)
    selectAll:SetOptionData({
        label = L['Select all'],
        name = 'select-all',
        width = 100,
        currentValue = function()
            return self:IsAllModulesSelected()
        end,
        onChange = function(value)
            self:SetAllModulesChecked(value)
        end,
    })
    self.selectAllCheckbox = selectAll
    selectAll:SetPoint('TOPLEFT', container, 'TOPLEFT', 0, 0)
    selectAll:SetPoint('TOPRIGHT', container, 'TOPRIGHT', 0, 0)

    local gridItems = {}
    for _, mod in ipairs(self:GetExportModuleList()) do
        local cb = EXFrames:GetFrame('checkbox'):Create()
        cb:SetParent(container)
        cb:SetOptionData({
            label = L[mod.name],
            name = mod.id,
            width = 50,
            currentValue = function()
                return self.exportModules[mod.id]
            end,
            onChange = function(value)
                self.exportModules[mod.id] = value
                self:SetCheckboxValue(self.selectAllCheckbox, self:IsAllModulesSelected())
            end,
        })
        self.moduleCheckboxes[mod.id] = cb
        table.insert(gridItems, cb)
    end

    local gridContainer = CreateFrame('Frame', nil, container)
    gridContainer:SetPoint('TOPLEFT', selectAll, 'BOTTOMLEFT', 0, -8)
    gridContainer:SetPoint('TOPRIGHT', selectAll, 'BOTTOMRIGHT', 0, -8)
    gridContainer:SetPoint('BOTTOMRIGHT', container, 'BOTTOMRIGHT')

    EXUI.utils.organizeFramesInGrid('profiles-export-modules', gridItems, 6, gridContainer, 0, 0)
end

profiles.SetupWindow = function(self)
    local window = EXFrames:GetFrame('window-frame'):Create({
        size = WINDOW_SIZE,
        title = L['Profiles']
    })

    local leftColumn = CreateFrame('Frame', nil, window.container)
    leftColumn:SetPoint('TOPLEFT', window.container, 'TOPLEFT', COLUMN_GAP, -COLUMN_GAP)
    leftColumn:SetPoint('BOTTOMLEFT', window.container, 'BOTTOMLEFT', COLUMN_GAP, COLUMN_GAP)
    leftColumn:SetPoint('RIGHT', window.container, 'CENTER', -COLUMN_GAP / 2, 0)

    local rightColumn = CreateFrame('Frame', nil, window.container)
    rightColumn:SetPoint('TOPRIGHT', window.container, 'TOPRIGHT', -COLUMN_GAP, -COLUMN_GAP)
    rightColumn:SetPoint('BOTTOMRIGHT', window.container, 'BOTTOMRIGHT', -COLUMN_GAP, COLUMN_GAP)
    rightColumn:SetPoint('LEFT', window.container, 'CENTER', COLUMN_GAP / 2, 0)

    -- Left column: profile + create
    local profilePanel = panel:Create()
    profilePanel:SetSubtleChrome()
    profilePanel:SetParent(leftColumn)
    profilePanel:SetPoint('TOPLEFT')
    profilePanel:SetPoint('TOPRIGHT')
    profilePanel:SetHeight(225)

    self:CreateSectionTitle(profilePanel, L['Active Profile'])

    local profileLabel = profilePanel:CreateFontString(nil, 'OVERLAY')
    profileLabel:SetFont(EXUI.const.fonts.DEFAULT, 10, 'OUTLINE')
    profileLabel:SetTextColor(0.85, 0.85, 0.85, 1)
    profileLabel:SetWordWrap(false)
    profileLabel:SetPoint('TOPLEFT', profilePanel, 'TOPLEFT', PANEL_INSET, -36)
    profileLabel:SetPoint('TOPRIGHT', profilePanel, 'TOPRIGHT', -PANEL_INSET, -36)
    self.profileLabel = profileLabel

    local profileSelectorContainer = CreateFrame('Frame', nil, profilePanel)
    profileSelectorContainer:SetHeight(40)
    profileSelectorContainer:SetPoint('TOPLEFT', profileLabel, 'BOTTOMLEFT', 0, -8)
    profileSelectorContainer:SetPoint('TOPRIGHT', profileLabel, 'BOTTOMRIGHT', 0, -8)
    self.profileSelectorContainer = profileSelectorContainer

    local createTitle = profilePanel:CreateFontString(nil, 'OVERLAY')
    createTitle:SetFont(EXUI.const.fonts.DEFAULT, 16, 'OUTLINE')
    createTitle:SetTextColor(1, 1, 1, 1)
    createTitle:SetText(L['Create New Profile'])
    createTitle:SetPoint('TOPLEFT', profileSelectorContainer, 'BOTTOMLEFT', 0, -16)
    createTitle:SetPoint('TOPRIGHT', profileSelectorContainer, 'BOTTOMRIGHT', 0, -16)

    local createInput = EXFrames:GetFrame('edit-box-input'):Create({
        label = L['Profile Name'],
        onChange = function(value)
            self.newProfileName = value
        end
    })
    createInput:SetHeight(40)
    createInput:SetParent(profilePanel)
    createInput:SetPoint('TOPLEFT', createTitle, 'BOTTOMLEFT', 0, -8)
    createInput:SetPoint('TOPRIGHT', createTitle, 'BOTTOMRIGHT', 0, -8)

    local createButton = EXFrames:GetFrame('simple-button'):Create(profilePanel)
    createButton:SetOptionData({
        label = L['Create'],
        onClick = function()
            self:CreateProfile()
        end,
        color = { 0, 130 / 255, 9 / 255, 1 },
    })
    createButton:SetSize(80, 27)
    createButton:SetPoint('TOPLEFT', createInput, 'BOTTOMLEFT', 0, -10)

    local shouldCopyToggle = EXFrames:GetFrame('toggle'):Create({
        text = L['Duplicate from current profile'],
        value = false
    })
    shouldCopyToggle:Observe('value', function(value)
        self.copyFromCurrent = value
    end)
    shouldCopyToggle:SetParent(profilePanel)
    shouldCopyToggle:SetPoint('LEFT', createButton, 'RIGHT', 15, 0)
    shouldCopyToggle:SetPoint('TOP', createButton, 'TOP', 0, 0)
    shouldCopyToggle:SetPoint('RIGHT', createInput, 'RIGHT', 0, 0)

    local importAnchor = profilePanel
    if self:SupportsSpecProfiles() then
        local specPanel = self:SetupSpecPanel(leftColumn)
        specPanel:SetPoint('TOPLEFT', profilePanel, 'BOTTOMLEFT', 0, -COLUMN_GAP)
        specPanel:SetPoint('TOPRIGHT', profilePanel, 'BOTTOMRIGHT', 0, -COLUMN_GAP)
        importAnchor = specPanel
    end

    -- Left column: import
    local importPanel = panel:Create()
    importPanel:SetSubtleChrome()
    importPanel:SetParent(leftColumn)
    importPanel:SetPoint('TOPLEFT', importAnchor, 'BOTTOMLEFT', 0, -COLUMN_GAP)
    importPanel:SetPoint('BOTTOMRIGHT')

    self:CreateSectionTitle(importPanel, L['Import Profile'])

    local importButton = EXFrames:GetFrame('simple-button'):Create(importPanel)
    importButton:SetOptionData({
        label = L['Import'],
        onClick = function()
            self:OnImport()
        end,
        color = { 0, 130 / 255, 9 / 255, 1 },
    })
    importButton:SetHeight(27)
    importButton:SetPoint('BOTTOMLEFT', importPanel, 'BOTTOMLEFT', PANEL_INSET, PANEL_INSET)
    importButton:SetPoint('BOTTOMRIGHT', importPanel, 'BOTTOMRIGHT', -PANEL_INSET, PANEL_INSET)

    local importInput = self:CreateImportInput(importPanel)
    importInput:SetPoint('TOPLEFT', importPanel, 'TOPLEFT', PANEL_INSET, -40)
    importInput:SetPoint('TOPRIGHT', importPanel, 'TOPRIGHT', -PANEL_INSET, -40)
    importInput:SetPoint('BOTTOMLEFT', importButton, 'TOPLEFT', 0, 8)
    importInput:SetPoint('BOTTOMRIGHT', importButton, 'TOPRIGHT', 0, 8)
    self.importInput = importInput

    -- Right column: export
    local exportPanel = panel:Create()
    exportPanel:SetSubtleChrome()
    exportPanel:SetParent(rightColumn)
    exportPanel:SetAllPoints()

    self:CreateSectionTitle(exportPanel, L['Export Profile'])

    local exportModulesLabel = exportPanel:CreateFontString(nil, 'OVERLAY')
    exportModulesLabel:SetFont(EXUI.const.fonts.DEFAULT, 10, 'OUTLINE')
    exportModulesLabel:SetTextColor(0.75, 0.75, 0.75, 1)
    exportModulesLabel:SetText(L['Select modules to include:'])
    exportModulesLabel:SetPoint('TOPLEFT', exportPanel, 'TOPLEFT', PANEL_INSET, -36)
    exportModulesLabel:SetPoint('TOPRIGHT', exportPanel, 'TOPRIGHT', -PANEL_INSET, -36)

    local exportBottom = CreateFrame('Frame', nil, exportPanel)
    exportBottom:SetPoint('BOTTOMLEFT', exportPanel, 'BOTTOMLEFT', PANEL_INSET, PANEL_INSET)
    exportBottom:SetPoint('BOTTOMRIGHT', exportPanel, 'BOTTOMRIGHT', -PANEL_INSET, PANEL_INSET)
    exportBottom:SetHeight(280)

    local exportButton = EXFrames:GetFrame('simple-button'):Create(exportBottom)
    exportButton:SetOptionData({
        label = L['Export'],
        onClick = function()
            self:GenerateExportString()
        end,
        color = { 237 / 255, 138 / 255, 0, 1 },
    })
    exportButton:SetHeight(27)
    exportButton:SetPoint('BOTTOMLEFT', exportBottom, 'BOTTOMLEFT', 0, 0)
    exportButton:SetPoint('BOTTOMRIGHT', exportBottom, 'BOTTOMRIGHT', 0, 0)

    local exportInput = self:CreateImportInput(exportBottom)
    exportInput:SetPoint('TOPLEFT', exportBottom, 'TOPLEFT', 0, 0)
    exportInput:SetPoint('TOPRIGHT', exportBottom, 'TOPRIGHT', 0, 0)
    exportInput:SetPoint('BOTTOMLEFT', exportButton, 'TOPLEFT', 0, 8)
    exportInput:SetPoint('BOTTOMRIGHT', exportButton, 'TOPRIGHT', 0, 8)
    self.exportInput = exportInput

    local checkboxContainer = CreateFrame('Frame', nil, exportPanel)
    checkboxContainer:SetPoint('TOPLEFT', exportModulesLabel, 'BOTTOMLEFT', 0, -8)
    checkboxContainer:SetPoint('TOPRIGHT', exportModulesLabel, 'BOTTOMRIGHT', 0, -8)
    checkboxContainer:SetPoint('BOTTOMLEFT', exportBottom, 'TOPLEFT', 0, -8)
    checkboxContainer:SetPoint('BOTTOMRIGHT', exportBottom, 'TOPRIGHT', 0, -8)

    self:InitExportModuleState()
    self:SetupExportCheckboxes(checkboxContainer)

    self.window = window
    self:RefreshProfileSelector()
    EXUI:GetModule('options-main'):RegisterEscapeClose(window, 'ExalityUIProfilesEscape')
end

profiles.CreateProfile = function(self)
    local name = strtrim(self.newProfileName or '')
    if name == '' then
        EXUI.utils.printOut(L['Enter a name for the new profile.'])
        return
    end
    if data:HasProfile(name) then
        EXUI.utils.printOut(L['A profile named |cfff96109%s|r already exists.']:format(name))
        return
    end
    data:CreateProfile(name, self.copyFromCurrent)
    data:SetCurrentProfile(name)
    ReloadUI()
end

profiles.Show = function(self)
    if (not self.window) then
        self:SetupWindow()
    end

    self:InitExportModuleState()
    self:SyncModuleCheckboxStates()

    self:UpdateProfileLabel()
    self:RefreshSpecDropdowns()
    self:RefreshProfileSelector()
    self.window:ShowWindow()
end

profiles.GenerateExportString = function(self)
    local selectedModules = self:GetSelectedExportModules()
    if #selectedModules == 0 then
        EXUI.utils.printOut(L['Select at least one module to export.'])
        return
    end

    local allModules = self:GetExportModuleList()
    local isFullExport = #selectedModules == #allModules

    local exportData
    if isFullExport then
        exportData = {
            name = data:GetCurrentProfile(),
            data = data:GetData()
        }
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
            name = data:GetCurrentProfile(),
            partial = true,
            modules = moduleIds,
            data = data:ExtractProfileKeys(keyList)
        }
    end

    local serialized = C_EncodingUtil.SerializeCBOR(exportData)
    local compressed = C_EncodingUtil.CompressString(serialized)
    local exportString = C_EncodingUtil.EncodeBase64(compressed)

    self.exportInput:SetText(exportString)
end

profiles.OnImport = function(self)
    local importString = self.importInput:GetText()
    if not importString or importString:match('^%s*$') then
        EXUI.utils.printOut(L['Paste a profile export string to import.'])
        return
    end

    local profileData = self:DecodeImportString(importString)
    if not profileData then
        EXUI.utils.printOut(L['Invalid profile data.'])
        return
    end

    local valid = self:Validate(profileData)
    if not valid then
        return
    end

    if profileData.partial then
        data:MergeProfileData(profileData.data)
        local moduleList = profileData.modules and table.concat(profileData.modules, ', ') or L['unknown']
        EXUI.utils.printOut(string.format(
            L['Imported partial profile data (%s) into |cfff96109%s|r.'],
            moduleList,
            data:GetCurrentProfile()
        ))
        ReloadUI()
        return
    end

    if (data:HasProfile(profileData.name)) then
        local dialog = EXFrames:GetFrame('dialog-frame'):Create()
        dialog:SetText(L['Profile already exists. Overwrite?'])
        dialog:SetButtons({
            {
                text = L['Overwrite'],
                onClick = function()
                    data:CreateProfileFromData(profileData.name, profileData.data)
                    data:SetCurrentProfile(profileData.name)
                    ReloadUI()
                end,
                color = { 235 / 255, 162 / 255, 52 / 255, 1 }
            },
            {
                text = L['Duplicate'],
                onClick = function()
                    local newName = data:GetDuplicateProfileName(profileData.name)
                    data:CreateProfileFromData(newName, profileData.data)
                    data:SetCurrentProfile(newName)
                    ReloadUI()
                end,
                color = { 235 / 255, 162 / 255, 52 / 255, 1 }
            },
            {
                text = L['Cancel'],
                onClick = function()
                    dialog:HideDialog()
                    return
                end,
                color = { 235 / 255, 52 / 255, 52 / 255, 1 }
            }
        })

        dialog:ShowDialog()
        return
    end

    data:CreateProfileFromData(profileData.name, profileData.data)
    data:SetCurrentProfile(profileData.name)
    ReloadUI()
end

profiles.DecodeImportString = function(self, importString)
    local ok, profileData = pcall(function()
        local decoded = C_EncodingUtil.DecodeBase64(importString)
        local decompressed = C_EncodingUtil.DecompressString(decoded)
        return C_EncodingUtil.DeserializeCBOR(decompressed)
    end)
    if ok and type(profileData) == 'table' then
        return profileData
    end
end

profiles.Validate = function(self, importData)
    if (not importData) then
        EXUI.utils.printOut(L['Invalid profile data.'])
        return false
    end
    if (not importData.name or not importData.data) then
        EXUI.utils.printOut(L['Invalid profile data.'])
        return false
    end

    return true
end
