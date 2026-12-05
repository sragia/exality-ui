---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIData
local data = EXUI:GetModule('data')

local L = EXUI.L

-- One place that knows how every module stores its on/off switch.
---@class EXUIOnboardingFeatures
local features = EXUI:GetModule('onboarding-features')

local function unitOrder()
    return {
        { unit = 'player', label = L['Player'] },
        { unit = 'target', label = L['Target'] },
        { unit = 'targettarget', label = L['Target of Target'] },
        { unit = 'focus', label = L['Focus'] },
        { unit = 'pet', label = L['Pet'] },
        { unit = 'party', label = L['Party'] },
        { unit = 'raid', label = L['Raid'] },
        { unit = 'boss', label = L['Boss'] },
        { unit = 'arena', label = L['Arena'] },
    }
end

local function ufCore()
    return EXUI:GetModule('uf-core')
end

local function isUnitRegistered(unit)
    local core = ufCore()
    return tContains(core.units, unit) or core.groupUnits[unit] ~= nil or core.playerGroupUnits[unit] ~= nil
end

-- Unit frames the client has: { unit, label }
features.GetUnits = function(self)
    local list = {}
    for _, entry in ipairs(unitOrder()) do
        if isUnitRegistered(entry.unit) then
            table.insert(list, entry)
        end
    end
    return list
end

features.IsUnitEnabled = function(self, unit)
    return ufCore():GetValueForUnit(unit, 'enable') and true or false
end

-- Disabled units fall back to the Blizzard frame.
features.SetUnitEnabled = function(self, unit, enabled)
    local core = ufCore()
    core:UpdateValueForUnit(unit, 'enable', enabled)
    core:UpdateValueForUnit(unit, 'showBlizzardFrame', not enabled)
end

local function dataKeyEntry(moduleID, key)
    local function controls()
        return EXUI:GetModule(moduleID).Data
    end
    return {
        available = function()
            return controls() ~= nil
        end,
        get = function()
            return controls():GetValue(key) and true or false
        end,
        set = function(value)
            controls():SetValue(key, value)
        end,
    }
end

local function profileKeyEntry(keys)
    return {
        get = function()
            for _, key in ipairs(keys) do
                if data:GetDataByKey(key) then
                    return true
                end
            end
            return false
        end,
        set = function(value)
            for _, key in ipairs(keys) do
                data:SetDataByKey(key, value)
            end
        end,
    }
end

local function define(id, label, description, category, entry)
    entry.id = id
    entry.label = label
    entry.description = description
    entry.category = category
    return entry
end

local RAID_TOOL_KEYS = { 'brezzEnabled', 'readyCheckEnabled', 'pullTimerEnabled' }

local function buildList()
    return {
        define('unitFrames', L['Unit Frames'], L['Player, target, party, raid and other unit frames.'], 'Combat', {
            get = function()
                for _, entry in ipairs(features:GetUnits()) do
                    if features:IsUnitEnabled(entry.unit) then
                        return true
                    end
                end
                return false
            end,
            set = function(value)
                for _, entry in ipairs(features:GetUnits()) do
                    features:SetUnitEnabled(entry.unit, value)
                end
            end,
        }),
        define('nameplates', L['Nameplates'], L['Restyled nameplates with auras and cast bars.'], 'Combat', {
            get = function()
                return EXUI:GetModule('np-core'):GetValue('enable') and true or false
            end,
            set = function(value)
                EXUI:GetModule('np-core'):SetValue('enable', value)
            end,
        }),
        define('actionBars', L['Action Bars'], L['Replaces the Blizzard action bars.'], 'Combat',
            dataKeyEntry('action-bars', 'enable')),
        define('damageMeters', L['Damage Meters'], L['Damage and healing meters built on the game\'s meter data.'], 'Combat', {
            available = function()
                return C_DamageMeter ~= nil
            end,
            get = function()
                return EXUI:GetModule('damage-meters'):GetModuleValue('enable') and true or false
            end,
            set = function(value)
                EXUI:GetModule('damage-meters'):SetModuleValue('enable', value)
            end,
        }),
        define('raidTools', L['Raid Tools'], L['Battle res counter, ready check and pull timer.'], 'Combat', {
            get = profileKeyEntry(RAID_TOOL_KEYS).get,
            set = function(value)
                profileKeyEntry(RAID_TOOL_KEYS).set(value)
                if not value then
                    data:SetDataByKey('encounterTimerEnabled', false)
                end
            end,
        }),
        define('mythicPlusTimer', L['Mythic+ Timer'], L['Key timer with forces and death counts.'], 'Combat',
            dataKeyEntry('mythic-plus-timer', 'enable')),
        define('minimap', L['Minimap'], L['Square minimap with a button drawer, clock and coordinates.'], 'Interface',
            dataKeyEntry('minimap', 'enable')),
        define('chat', L['Chat'], L['Replaces the chat window.'], 'Interface', dataKeyEntry('chat', 'enable')),
        define('bags', L['Bags'], L['One combined bag and bank window.'], 'Interface', dataKeyEntry('bags', 'enable')),
        define('objectiveTracker', L['Objective Tracker'], L['Restyled quest and objective tracker.'], 'Interface',
            dataKeyEntry('objective-tracker', 'enable')),
        define('xpBar', L['Experience Bar'], L['Experience and reputation bar.'], 'Interface', dataKeyEntry('xp-bar', 'enable')),
        define('notifications', L['Notifications'], L['Small alerts used by other features, like low durability.'],
            'Interface', dataKeyEntry('notifications', 'enable')),
        define('skins', L['Skins'], L['Restyles Blizzard windows to match ExalityUI.'], 'Interface',
            profileKeyEntry({ 'skinsEnabled' })),
        define('replaceFonts', L['Replace Fonts'], L['Uses the ExalityUI font across the game.'], 'Interface',
            profileKeyEntry({ 'replaceFonts' })),
        define('characterFrame', L['Character Frame'], L['Replaces the character window.'], 'Windows',
            dataKeyEntry('custom-windows', 'CharacterFrameEnabled')),
        define('talents', L['Talents'], L['Replaces the talents and spellbook window.'], 'Windows',
            dataKeyEntry('custom-windows', 'TalentsEnabled')),
        define('merchant', L['Merchant'], L['Replaces the vendor window.'], 'Windows',
            dataKeyEntry('custom-windows', 'MerchantEnabled')),
        define('questLog', L['Map & Quest Log'], L['Replaces the world map quest log.'], 'Windows',
            dataKeyEntry('custom-windows', 'QuestLogEnabled')),
        define('lootRolls', L['Loot Rolls'], L['Replaces the need / greed roll frames.'], 'Windows',
            dataKeyEntry('custom-windows', 'LootRollsEnabled')),
        define('lootWindow', L['Loot Window'], L['Replaces the loot window.'], 'Windows',
            dataKeyEntry('custom-windows', 'LootWindowEnabled')),
    }
end

-- Kept on in Minimal mode.
features.CORE = {
    skins = true,
    replaceFonts = true,
}

features.CATEGORIES = { 'Combat', 'Interface', 'Windows' }

features.GetCategoryLabel = function(self, category)
    local labels = {
        Combat = L['Combat'],
        Interface = L['Interface'],
        Windows = L['Windows'],
    }
    return labels[category] or category
end

local allEntries

features.List = function(self)
    local list = {}
    allEntries = allEntries or buildList()
    for _, entry in ipairs(allEntries) do
        if not entry.available or entry.available() then
            table.insert(list, entry)
        end
    end
    return list
end

features.Get = function(self, id)
    for _, entry in ipairs(self:List()) do
        if entry.id == id then
            return entry
        end
    end
end

features.GetStates = function(self)
    local states = {}
    for _, entry in ipairs(self:List()) do
        states[entry.id] = entry.get()
    end
    return states
end

local function disableTweaks()
    local tweaks = EXUI:GetModule('tweaks-and-bugfixes')
    for key in pairs(tweaks.tweaks or {}) do
        tweaks.Data:SetValue(key, false)
    end
end

-- Every module off, including switches that are not offered in the wizard.
features.DisableAll = function(self)
    for _, entry in ipairs(self:List()) do
        entry.set(false)
    end
    data:SetDataByKey('paperDollEnabled', false)
    data:SetDataByKey('bottomVignette', false)
    disableTweaks()
end
