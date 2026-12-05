---@class ExalityUI
local EXUI = select(2, ...)

---@class ExalityFrames
local EXFrames = EXUI.EXFrames

---@class EXUIData
local data = EXUI:GetModule('data')

data.currentProfile = 'Base'
---@type string?
data.savedVersion = nil

data.data = {
    profiles = {
        Base = {
            showMinimap = true
        }
    },
    mythicPlusHistory = {},
}

data.Init = function(self)
    if (ExalityUIData) then
        self.data = ExalityUIData
        -- nil when saved before versioning was added
        self.savedVersion = self.data.version
        -- Existing users keep every option visible
        self.data.optionsMode = self.data.optionsMode or 'advanced'
    else
        self.isNewInstall = true
        self.savedVersion = EXUI.GetChangelog()[1].version
        self.data.version = self.savedVersion
        self.data.optionsMode = 'simple'
    end
    if (ExalityUICharData) then
        self.currentProfile = ExalityUICharData.currentProfile
    else
        ExalityUICharData = {
            currentProfile = self.currentProfile,
            optionsNavCompact = false,
            optionsWindowScale = 1,
        }
    end
    -- The profile may have been deleted or renamed on another character
    if not self.data.profiles[self.currentProfile] then
        self.data.profiles.Base = self.data.profiles.Base or { showMinimap = true }
        self.currentProfile = 'Base'
    end
    if (ExalityUICharData.optionsNavCompact == nil) then
        ExalityUICharData.optionsNavCompact = false
    end
    if type(ExalityUICharData.optionsWindowScale) ~= 'number' then
        ExalityUICharData.optionsWindowScale = 1
    end
    EXFrames:SetPersistentStore(self.data)
    if self.data.mythicPlusHistory == nil then
        self.data.mythicPlusHistory = {}
    end
end

data.GetOptionsMode = function(self)
    return self.data.optionsMode or 'advanced'
end

data.SetOptionsMode = function(self, mode)
    self.data.optionsMode = mode
end

local function ParseVersion(version)
    local major, minor, patch = string.match(version or '', '^(%d+)%.(%d+)%.?(%d*)')
    return tonumber(major) or 0, tonumber(minor) or 0, tonumber(patch) or 0
end

--- True if saved variables were last written by a version older than `version` (or before versioning existed)
data.IsSavedVersionOlderThan = function(self, version)
    if (not self.savedVersion) then return true end
    local aMajor, aMinor, aPatch = ParseVersion(self.savedVersion)
    local bMajor, bMinor, bPatch = ParseVersion(version)
    if (aMajor ~= bMajor) then return aMajor < bMajor end
    if (aMinor ~= bMinor) then return aMinor < bMinor end
    return aPatch < bPatch
end

-- Called after all modules init, so migrations that error are retried next load
data.StampVersion = function(self)
    local currentVersion = EXUI.GetChangelog()[1].version
    if (self:IsSavedVersionOlderThan(currentVersion)) then
        self.data.version = currentVersion
    end
end

data.CreateProfile = function(self, name, copyFromCurrent)
    if (copyFromCurrent) then
        self.data.profiles[name] = CopyTable(self.data.profiles[self.currentProfile])
    else
        self.data.profiles[name] = {
            showMinimap = true
        }
    end
end

data.CreateProfileFromData = function(self, name, data)
    self.data.profiles[name] = data
end

data.SetCurrentProfile = function(self, profile)
    self.currentProfile = profile
end

data.GetDuplicateProfileName = function(self, name)
    local baseName = name
    local indx = 1
    while (self:HasProfile(name)) do
        name = baseName .. ' (' .. indx .. ')'
        indx = indx + 1
    end
    return name
end

data.HasProfile = function(self, name)
    return self.data.profiles[name] ~= nil
end

data.GetCurrentProfile = function(self)
    return self.currentProfile
end

data.GetProfileData = function(self, name)
    return self.data.profiles[name]
end

local function RemapSpecProfiles(specProfiles, oldName, newName)
    for key, name in pairs(specProfiles) do
        if key ~= 'enabled' and name == oldName then
            specProfiles[key] = newName
        end
    end
end

data.DeleteProfile = function(self, name)
    if name == self.currentProfile or not self:HasProfile(name) then
        return false
    end
    self.data.profiles[name] = nil
    RemapSpecProfiles(self:GetSpecProfiles(), name, nil)
    return true
end

data.RenameProfile = function(self, oldName, newName)
    if not self:HasProfile(oldName) or self:HasProfile(newName) then
        return false
    end
    self.data.profiles[newName] = self.data.profiles[oldName]
    self.data.profiles[oldName] = nil
    if self.currentProfile == oldName then
        self.currentProfile = newName
        ExalityUICharData.currentProfile = newName
    end
    RemapSpecProfiles(self:GetSpecProfiles(), oldName, newName)
    return true
end

---@return { enabled: boolean, [number]: string }
data.GetSpecProfiles = function(self)
    if type(ExalityUICharData.specProfiles) ~= 'table' then
        ExalityUICharData.specProfiles = { enabled = false }
    end
    return ExalityUICharData.specProfiles
end

data.GetAllProfiles = function(self)
    local profiles = {}
    for name, _ in pairs(self.data.profiles) do
        profiles[name] = name
    end
    return profiles
end

---@param code string|nil nil follows the client language
data.SetLocale = function(self, code)
    self.data.locale = code
end

data.GetData = function(self)
    return self.data.profiles[self.currentProfile]
end

data.GetMythicPlusHistory = function(self)
    self.data.mythicPlusHistory = self.data.mythicPlusHistory or {}
    return self.data.mythicPlusHistory
end

data.GetFlightTimes = function(self)
    self.data.flightTimes = self.data.flightTimes or { hops = {} }
    return self.data.flightTimes
end

local function CopyProfileValue(value)
    if type(value) == 'table' then
        return CopyTable(value)
    end
    return value
end

---@param source? table profile data, defaults to the current profile
data.ExtractProfileKeys = function(self, keys, source)
    source = source or self:GetData()
    local result = {}
    for _, key in ipairs(keys) do
        if source[key] ~= nil then
            result[key] = CopyProfileValue(source[key])
        end
    end
    return result
end

data.MergeProfileData = function(self, importData)
    local profile = self:GetData()
    for key, value in pairs(importData) do
        profile[key] = CopyProfileValue(value)
    end
end

data.Save = function(self)
    ExalityUIData = self.data
    ExalityUICharData.currentProfile = self.currentProfile
end

data.SetDataByKey = function(self, key, data)
    self.data.profiles[self.currentProfile][key] = data;
end

data.GetDataByKey = function(self, key)
    self.data.profiles[self.currentProfile] = self.data.profiles[self.currentProfile] or {}
    local data = self.data.profiles[self.currentProfile][key]
    if (data == nil) then
        return {}
    end

    return data;
end

data.AddDataToKey = function(self, key, data)
    self.data.profiles[self.currentProfile][key] = self.data.profiles[self.currentProfile][key] or {}
    table.insert(self.data.profiles[self.currentProfile][key], data)
end

data.UpdateDefaults = function(self, defaults)
    for key, value in pairs(defaults) do
        if (self.data.profiles[self.currentProfile][key] == nil) then
            self.data.profiles[self.currentProfile][key] = value
        end
    end
end

--- Returns a table with functions to update value under a key
---@param dataKey string
---@return { GetDB: function, SetDB: function, GetValue: function, SetValue: function, UpdateDefaults: function }
data.GetControlsForKey = function(self, dataKey)
    return {
        GetDB = function(self)
            return data:GetDataByKey(dataKey)
        end,
        SetDB = function(self, db)
            data:SetDataByKey(dataKey, db)
        end,
        GetValue = function(self, key)
            local db = self:GetDB()
            return db[key]
        end,
        SetValue = function(self, key, value)
            local db = self:GetDB()
            db[key] = value
            self:SetDB(db)
        end,
        UpdateDefaults = function(self, defaults)
            local db = self:GetDB()
            for key, value in pairs(defaults) do
                if (db[key] == nil) then
                    db[key] = value
                end
            end
            self:SetDB(db)
        end
    }
end
