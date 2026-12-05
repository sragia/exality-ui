---@class ExalityUI
local EXUI = select(2, ...)

---@class ExalityFrames
local EXFrames = EXUI.EXFrames

---@class EXUIData
local data = EXUI:GetModule('data')

local L = EXUI.L

---@class EXUIOnboardingFeatures
local features = EXUI:GetModule('onboarding-features')

---@class EXUIOnboardingPreset
local preset = EXUI:GetModule('onboarding-preset')

-- First-time setup: when it shows, the pre-ExalityUI snapshot and applying the wizard's choices.
---@class EXUIOnboarding
local onboarding = EXUI:GetModule('onboarding')

local SHOW_DELAY = 2
local EVENT_ID = 'onboarding'
local BLIZZARD_PROFILE = 'Blizzard UI'

-- CVars ExalityUI changes, plus Blizzard's own UI scale. Nameplate CVars are added from the nameplate module.
local SNAPSHOT_CVARS = {
    'useUiScale',
    'uiScale',
    'showTimestamps',
    'chatClassColorOverride',
    'cooldownViewerEnabled',
    'tooltipShowAuraSpellIDs',
    'ShowAllSpellRanks',
}

local DEFAULT_UNITS = {
    player = true,
    target = true,
    targettarget = true,
    focus = true,
    pet = true,
    party = true,
    raid = true,
    boss = true,
}

local function getCVar(name)
    if C_CVar and C_CVar.GetCVar then
        return C_CVar.GetCVar(name)
    end
    return GetCVar(name)
end

local function setCVar(name, value)
    local setter = C_CVar and C_CVar.SetCVar or SetCVar
    pcall(setter, name, value)
end

local function snapshotCVarNames()
    local names, seen = {}, {}
    local function add(name)
        if not seen[name] then
            seen[name] = true
            table.insert(names, name)
        end
    end
    for _, name in ipairs(SNAPSHOT_CVARS) do
        add(name)
    end
    local nameplateCVars = {}
    for _, spec in pairs(EXUI:GetModule('np-cvars').SPEC or {}) do
        table.insert(nameplateCVars, spec.cvar)
    end
    table.sort(nameplateCVars)
    for _, name in ipairs(nameplateCVars) do
        add(name)
    end
    return names
end

onboarding.Init = function(self)
    if data.isNewInstall then
        data.data.onboardingDone = false
        self:TakeSnapshot()
    end
    if self:IsPending() then
        self:ScheduleAutoShow()
    end
end

onboarding.IsPending = function(self)
    return data.data.onboardingDone == false
end

onboarding.MarkDone = function(self)
    data.data.onboardingDone = true
    EXUI:UnregisterEventHandler({ 'PLAYER_ENTERING_WORLD', 'PLAYER_REGEN_ENABLED' }, EVENT_ID)
end

onboarding.Reload = function(self)
    ReloadUI()
end

onboarding.Show = function(self)
    if InCombatLockdown() then
        EXUI.utils.printOut(L['You cannot open the setup during combat.'])
        return
    end
    EXUI:GetModule('onboarding-wizard'):Show()
end

onboarding.ScheduleAutoShow = function(self)
    EXUI:RegisterEventHandler('PLAYER_ENTERING_WORLD', EVENT_ID, function()
        EXUI:UnregisterEventHandler('PLAYER_ENTERING_WORLD', EVENT_ID)
        C_Timer.After(SHOW_DELAY, function()
            onboarding:ShowWhenOutOfCombat()
        end)
    end)
end

onboarding.ShowWhenOutOfCombat = function(self)
    local wizard = EXUI:GetModule('onboarding-wizard')
    if not self:IsPending() or wizard:IsShown() then
        return
    end
    if InCombatLockdown() then
        EXUI:RegisterEventHandler('PLAYER_REGEN_ENABLED', EVENT_ID, function()
            EXUI:UnregisterEventHandler('PLAYER_REGEN_ENABLED', EVENT_ID)
            onboarding:ShowWhenOutOfCombat()
        end)
        return
    end
    self:Show()
end

------------------------------------------------------------
-- Snapshot of the game settings from before ExalityUI

onboarding.TakeSnapshot = function(self)
    if data.data.preExuiSnapshot then
        return
    end
    local cvars = {}
    for _, name in ipairs(snapshotCVarNames()) do
        local value = getCVar(name)
        if value ~= nil then
            cvars[name] = value
        end
    end
    data.data.preExuiSnapshot = {
        cvars = cvars,
        takenAt = time(),
    }
end

onboarding.HasSnapshot = function(self)
    return data.data.preExuiSnapshot ~= nil
end

onboarding.RestoreSnapshot = function(self)
    local snapshot = data.data.preExuiSnapshot
    if not snapshot or type(snapshot.cvars) ~= 'table' then
        return
    end
    local restored = {}
    local function restore(name)
        local value = snapshot.cvars[name]
        if value ~= nil and not restored[name] then
            restored[name] = true
            if getCVar(name) ~= value then
                setCVar(name, value)
            end
        end
    end
    for _, name in ipairs(snapshotCVarNames()) do
        restore(name)
    end
    for name in pairs(snapshot.cvars) do
        restore(name)
    end
end

-- Restores the snapshot and moves to an empty profile with every module off. The old profile is kept.
onboarding.RevertToBlizzard = function(self)
    if InCombatLockdown() then
        EXUI.utils.printOut(L['You cannot revert during combat.'])
        return
    end
    self:RestoreSnapshot()
    local profiles = EXUI:GetModule('profiles')
    if profiles:SupportsSpecProfiles() then
        profiles:SetSpecProfilesEnabled(false)
    end
    if not data:HasProfile(BLIZZARD_PROFILE) then
        data:CreateProfile(BLIZZARD_PROFILE, false)
    end
    data:SetCurrentProfile(BLIZZARD_PROFILE)
    features:DisableAll()
    self:MarkDone()
    self:Reload()
end

onboarding.ConfirmRevert = function(self)
    if not self.revertDialog then
        local dialog = EXFrames:GetFrame('dialog-frame'):Create()
        dialog:SetButtons({
            {
                text = L['Revert & Reload'],
                onClick = function()
                    dialog:HideDialog()
                    onboarding:RevertToBlizzard()
                end,
                color = EXFrames.Theme.danger,
            },
            {
                text = L['Cancel'],
                onClick = function()
                    dialog:HideDialog()
                end,
                color = EXFrames.Theme.faded,
            },
        })
        self.revertDialog = dialog
    end
    local text
    if self:HasSnapshot() then
        text = L['Switch to an empty "%s" profile with every ExalityUI module off and restore the game settings saved before ExalityUI? Your current profile is kept.']
    else
        text = L['Switch to an empty "%s" profile with every ExalityUI module off? No game settings were saved before ExalityUI, so they stay as they are. Your current profile is kept.']
    end
    self.revertDialog:SetText(string.format(text, BLIZZARD_PROFILE))
    self.revertDialog:ShowDialog()
end

------------------------------------------------------------
-- Wizard choices. Nothing is saved until ApplyPending.

onboarding.NewPending = function(self, mode)
    local units = {}
    for _, entry in ipairs(features:GetUnits()) do
        units[entry.unit] = features:IsUnitEnabled(entry.unit)
    end
    local pending = {
        mode = mode,
        features = features:GetStates(),
        units = units,
        optionsMode = data:GetOptionsMode(),
        cdmImport = false,
    }
    if mode == 'minimal' then
        for id in pairs(pending.features) do
            pending.features[id] = features.CORE[id] == true
        end
        pending.optionsMode = 'advanced'
    end
    return pending
end

onboarding.EnsureUnitSelection = function(self, pending)
    for _, enabled in pairs(pending.units) do
        if enabled then
            return
        end
    end
    for unit in pairs(pending.units) do
        pending.units[unit] = DEFAULT_UNITS[unit] == true
    end
end

onboarding.CanImportCooldownManager = function(self)
    return EXUI.IsRetail() and C_CooldownViewer ~= nil
end

local function applyFeatures(pending)
    for _, entry in ipairs(features:List()) do
        local wanted = pending.features[entry.id]
        if entry.id == 'unitFrames' and wanted then
            for unit, enabled in pairs(pending.units) do
                if features:IsUnitEnabled(unit) ~= enabled then
                    features:SetUnitEnabled(unit, enabled)
                end
            end
        elseif wanted ~= nil and wanted ~= entry.get() then
            entry.set(wanted)
        end
    end
end

-- Minimal turns most modules off, so an existing user's profile is copied first.
onboarding.GetBackupProfileName = function(self, pending)
    if pending.mode ~= 'minimal' or self:IsPending() then
        return nil
    end
    return data:GetDuplicateProfileName(string.format(L['%s (before setup)'], data:GetCurrentProfile()))
end

onboarding.ApplyPending = function(self, pending)
    local backupName = self:GetBackupProfileName(pending)
    if backupName then
        data:CreateProfile(backupName, true)
    end
    applyFeatures(pending)
    if pending.uiScale then
        data:SetDataByKey('uiScale', pending.uiScale)
    end
    if pending.optionsMode then
        data:SetOptionsMode(pending.optionsMode)
    end
    if pending.style then
        local styles = EXUI:GetModule('styles')
        for _, target in ipairs(styles:GetTargets()) do
            target.set(pending.style)
        end
        styles:SetDefaultForNew(styles:IsStyle(pending.style) and pending.style or nil)
    end
    local typography = EXUI:GetModule('styles-typography')
    if pending.font then
        typography:Apply(typography.KIND_FONT, pending.font)
    end
    if pending.barTexture then
        typography:Apply(typography.KIND_BAR_TEXTURE, pending.barTexture)
    end
    if pending.cdmImport and self:CanImportCooldownManager() then
        EXUI:GetModule('cdm-prefill'):CreateGroups(true)
    end
    self:MarkDone()
end

-- Human readable list of what ApplyPending will change.
onboarding.DescribePending = function(self, pending)
    local lines = {}
    local enabled, disabled = {}, {}
    for _, entry in ipairs(features:List()) do
        local wanted = pending.features[entry.id]
        if wanted ~= nil and wanted ~= entry.get() then
            table.insert(wanted and enabled or disabled, entry.label)
        end
    end
    if #enabled > 0 then
        table.insert(lines, string.format(L['Turn on: %s'], table.concat(enabled, ', ')))
    end
    if #disabled > 0 then
        table.insert(lines, string.format(L['Turn off: %s'], table.concat(disabled, ', ')))
    end
    if pending.features.unitFrames then
        local units = {}
        for _, entry in ipairs(features:GetUnits()) do
            if pending.units[entry.unit] then
                table.insert(units, entry.label)
            end
        end
        table.insert(lines, string.format(L['Unit frames: %s'], #units > 0 and table.concat(units, ', ') or L['none']))
    end
    if pending.uiScale then
        table.insert(lines, string.format(L['UI scale: %.3f'], pending.uiScale))
    end
    if pending.optionsMode and pending.optionsMode ~= data:GetOptionsMode() then
        table.insert(lines, string.format(L['Options: %s'], pending.optionsMode == 'advanced' and L['Advanced'] or L['Simple']))
    end
    if pending.style then
        local style = EXUI:GetModule('styles'):Get(pending.style)
        table.insert(lines, string.format(L['Style: %s'], style and style.name or L['None']))
    end
    if pending.font then
        table.insert(lines, string.format(L['Font: %s'], pending.font))
    end
    if pending.barTexture then
        table.insert(lines, string.format(L['Bar texture: %s'], pending.barTexture))
    end
    if pending.cdmImport then
        table.insert(lines, L['Cooldown Manager groups from your Blizzard Cooldown Manager layout'])
    end
    local backupName = self:GetBackupProfileName(pending)
    if backupName then
        table.insert(lines, 1, string.format(L['A copy of your current profile is saved as "%s".'], backupName))
    end
    return lines
end

------------------------------------------------------------
-- Shortcuts from the welcome screen

onboarding.ApplyPreset = function(self)
    if not preset:IsAvailable() then
        return false
    end
    local profiles = EXUI:GetModule('profiles')
    local profileData = profiles:DecodeImportString(preset:GetString())
    if not profileData or not profiles:Validate(profileData) then
        EXUI.utils.printOut(L['The preset could not be read.'])
        return false
    end
    if profileData.partial then
        data:MergeProfileData(profileData.data)
    else
        local name = data:GetDuplicateProfileName(profileData.name)
        data:CreateProfileFromData(name, profileData.data)
        data:SetCurrentProfile(name)
    end
    self:MarkDone()
    self:Reload()
    return true
end

onboarding.GetOtherProfiles = function(self)
    local list = {}
    local current = data:GetCurrentProfile()
    for name in pairs(data:GetAllProfiles()) do
        if name ~= current then
            list[name] = name
        end
    end
    return list
end

onboarding.UseProfile = function(self, name)
    if not name or not data:HasProfile(name) then
        return
    end
    data:SetCurrentProfile(name)
    self:MarkDone()
    self:Reload()
end
