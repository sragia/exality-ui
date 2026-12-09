---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIOptionsController
local optionsController = EXUI:GetModule('options-controller')

---@class EXUIData
local data = EXUI:GetModule('data')

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUICharacterFrameWindow
local characterFrame = EXUI:GetModule('character-frame-window')

---@class EXUITalentsWindow
local talentsWindow = EXUI:GetModule('talents-window')

---@class EXUIQuestLogWindow
local questLogWindow = EXUI:GetModule('quest-log-window')

---@class EXUIMerchantWindow
local merchantWindow = EXUI:GetModule('merchant-window')

---@class EXUILootRolls
local lootRolls = EXUI:GetModule('loot-rolls')

---@class EXUILootWindow
local lootWindow = EXUI:GetModule('loot-window')

------------------

---@class EXUICustomWindows
local customWindows = EXUI:GetModule('custom-windows')

customWindows.useSplitView = true

customWindows.Init = function(self)
    optionsController:RegisterModule(self)
    self.Data:UpdateDefaults(self:GetDefaults())
end

customWindows.GetName = function(self)
    return 'Custom Windows'
end

customWindows.GetCategory = function(self)
    return 'Quality of Life'
end

customWindows.GetOrder = function(self)
    return 100
end

customWindows.GetProfileExportSpec = function(self)
    return { id = 'custom-windows', keys = { 'custom-windows' } }
end

customWindows.GetDefaults = function(self)
    return {
        TalentsEnabled = false,
        QuestLogEnabled = false,
        QuestLogSide = 'right',
        QuestLogMapHeight = questLogWindow.mapHeightDefault or 533,
        QuestLogCoordinates = true,
        MerchantEnabled = false,
        LootRollsEnabled = false,
        LootRollsGrowth = 'up',
        LootRollsKeepWhileRolling = true,
        LootRollsResultHold = 2,
        LootRollsAnchor = 'TOP',
        LootRollsRelativeAnchor = 'CENTER',
        LootRollsXOff = 0,
        LootRollsYOff = -150,
        LootWindowEnabled = false,
    }
end

local function HasQuestLog()
    return EXUI.IsRetail() or EXUI.IsForever()
end

customWindows.GetSplitViewItems = function(self)
    local items = {
        { label = 'Character Frame', ID = 'characterFrame' },
        { label = 'Talents', ID = 'talents' },
        { label = 'Merchant', ID = 'merchant' },
    }
    if (HasQuestLog()) then
        table.insert(items, { label = 'Map & Quest Log', ID = 'questLog' })
    end
    table.insert(items, { label = 'Loot', ID = 'loot' })
    return items
end


local function EnableToggle(label, name, key, window, strict)
    return {
        label = label,
        name = name,
        type = 'toggle',
        onChange = function(value)
            customWindows.Data:SetValue(key, value)
            if (value) then
                window:Enable()
            else
                window:Disable()
            end
            optionsFields:RefreshOptions()
        end,
        currentValue = function()
            local value = customWindows.Data:GetValue(key)
            if (strict) then
                return value == true
            end
            return value
        end,
        width = 100,
    }
end

local function HalfWidth(field)
    field.width = 50
    return field
end

local function Group(label, name, children, depends)
    return {
        type = 'optionGroup',
        label = label,
        name = name,
        width = 100,
        collapsible = true,
        expanded = true,
        children = children,
        depends = depends,
    }
end

local function IsEnabled(key)
    return function()
        return customWindows.Data:GetValue(key) == true
    end
end

local function GetQuestLogOptions()
    return {
        {
            type = 'disclaimer',
            label = 'Minimal map window with quest log. Replaces the Blizzard window, so other addons cannot customize it unless they add support specifically for ExalityUI.',
            name = 'disclaimer',
            width = 100,
        },
        EnableToggle('Enable', 'questLogEnabled', 'QuestLogEnabled', questLogWindow, true),
        Group('Settings', 'questLogSettings', {
            {
                label = 'Quest Log Side',
                name = 'questLogSide',
                type = 'dropdown',
                width = 50,
                getOptions = function()
                    return {
                        right = { label = 'Right', order = 1 },
                        left = { label = 'Left', order = 2 },
                    }
                end,
                currentValue = function()
                    return customWindows.Data:GetValue('QuestLogSide') or 'right'
                end,
                onChange = function(value)
                    customWindows.Data:SetValue('QuestLogSide', value)
                    if (questLogWindow.Layout and questLogWindow.isCreated) then
                        questLogWindow:Layout()
                    end
                end,
            },
            {
                label = 'Map Height',
                name = 'questLogMapHeight',
                type = 'range',
                width = 50,
                min = questLogWindow.mapHeightMin or 400,
                max = questLogWindow.mapHeightMax or 1100,
                step = 1,
                currentValue = function()
                    return customWindows.Data:GetValue('QuestLogMapHeight') or questLogWindow.mapHeightDefault or 533
                end,
                onChange = function(value)
                    customWindows.Data:SetValue('QuestLogMapHeight', value)
                    if (questLogWindow.Layout and questLogWindow.isCreated) then
                        questLogWindow:Layout()
                    end
                end,
            },
            {
                label = 'Show Coordinates',
                name = 'questLogCoordinates',
                type = 'toggle',
                width = 50,
                currentValue = function()
                    return customWindows.Data:GetValue('QuestLogCoordinates') ~= false
                end,
                onChange = function(value)
                    customWindows.Data:SetValue('QuestLogCoordinates', value)
                    questLogWindow:ApplyCoordinatesSetting()
                end,
            },
        }, IsEnabled('QuestLogEnabled')),
    }
end

local function PositionOption(fieldType, label, name, key)
    return {
        type = fieldType,
        label = label,
        name = name,
        width = 25,
        min = -1500,
        max = 1500,
        step = 1,
        currentValue = function()
            return customWindows.Data:GetValue(key)
        end,
        onChange = function(value)
            customWindows.Data:SetValue(key, value)
            lootRolls:UpdatePosition()
        end,
    }
end

local function GetLootOptions()
    return {
        {
            type = 'disclaimer',
            label = 'Loot roll frames showing who picked Need, Greed, Transmog or Pass, and a loot window for /loot with roll winners per encounter. Replaces the Blizzard window, so other addons cannot customize it unless they add support specifically for ExalityUI.',
            name = 'disclaimer',
            width = 100,
        },
        Group('Roll Frames', 'lootRollsGroup', {
            HalfWidth(EnableToggle('Enable Roll Frames', 'lootRollsEnabled', 'LootRollsEnabled', lootRolls, true)),
            {
                label = 'Toggle Preview',
                depends = IsEnabled('LootRollsEnabled'),
                name = 'lootRollsPreview',
                type = 'button',
                width = 50,
                onClick = function()
                    lootRolls:TogglePreview()
                end,
            },
            {
                label = 'Grow Direction',
                depends = IsEnabled('LootRollsEnabled'),
                name = 'lootRollsGrowth',
                type = 'dropdown',
                width = 50,
                getOptions = function()
                    return {
                        up = { label = 'Up', order = 1 },
                        down = { label = 'Down', order = 2 },
                    }
                end,
                currentValue = function()
                    return customWindows.Data:GetValue('LootRollsGrowth') or 'up'
                end,
                onChange = function(value)
                    customWindows.Data:SetValue('LootRollsGrowth', value)
                    lootRolls:Layout()
                end,
            },
            { type = 'spacer', width = 50, depends = IsEnabled('LootRollsEnabled') },
            {
                label = 'Keep While Rolling',
                depends = IsEnabled('LootRollsEnabled'),
                name = 'lootRollsKeepWhileRolling',
                type = 'toggle',
                width = 50,
                tooltip = {
                    text = 'Keep the roll frame shown after you pick until everyone has rolled. When off it hides as soon as you pick',
                },
                currentValue = function()
                    return customWindows.Data:GetValue('LootRollsKeepWhileRolling') ~= false
                end,
                onChange = function(value)
                    customWindows.Data:SetValue('LootRollsKeepWhileRolling', value)
                    lootRolls:Layout()
                    optionsFields:RefreshOptions()
                end,
            },
            {
                label = 'Hide After Finished (sec)',
                depends = function()
                    return customWindows.Data:GetValue('LootRollsEnabled') == true
                        and customWindows.Data:GetValue('LootRollsKeepWhileRolling') ~= false
                end,
                name = 'lootRollsResultHold',
                type = 'range',
                width = 25,
                advanced = true,
                min = 0,
                max = 30,
                step = 0.5,
                currentValue = function()
                    return customWindows.Data:GetValue('LootRollsResultHold') or 2
                end,
                onChange = function(value)
                    customWindows.Data:SetValue('LootRollsResultHold', value)
                end,
            },
        }),
        Group('Roll Frames Position', 'lootRollsPosition', {
            PositionOption('anchor-point', 'Anchor Point', 'lootRollsAnchor', 'LootRollsAnchor'),
            PositionOption('anchor-point', 'Relative Anchor Point', 'lootRollsRelativeAnchor', 'LootRollsRelativeAnchor'),
            { type = 'spacer', width = 50 },
            PositionOption('range', 'X Offset', 'lootRollsXOff', 'LootRollsXOff'),
            PositionOption('range', 'Y Offset', 'lootRollsYOff', 'LootRollsYOff'),
        }, IsEnabled('LootRollsEnabled')),
        Group('Loot Window', 'lootWindowGroup', {
            EnableToggle('Enable Loot Window', 'lootWindowEnabled', 'LootWindowEnabled', lootWindow, true),
        }),
    }
end

customWindows.GetOptions = function(self, _, currItemID)
    if (currItemID == 'characterFrame') then
        return {
            {
                type = 'disclaimer',
                label = 'Character frame with updated visuals without reskinning existing frames. Replaces the Blizzard window, so other addons cannot customize it unless they add support specifically for ExalityUI.',
                name = 'disclaimer',
                width = 100,
            },
            EnableToggle('Enable', 'paperDollEnabled', 'CharacterFrameEnabled', characterFrame),
        }
    elseif (currItemID == 'talents') then
        return {
            {
                type = 'disclaimer',
                label = 'Talents & Spellbook reimagined (not really but buzzwords you know). Replaces the Blizzard window, so other addons cannot customize it unless they add support specifically for ExalityUI.',
                name = 'disclaimer',
                width = 100,
            },
            EnableToggle('Enable', 'talentsEnabled', 'TalentsEnabled', talentsWindow, true),
        }
    elseif (currItemID == 'merchant') then
        return {
            {
                type = 'disclaimer',
                label = 'Vendor window with a paged item grid and bulk buying. Replaces the Blizzard window, so other addons cannot customize it unless they add support specifically for ExalityUI.',
                name = 'disclaimer',
                width = 100,
            },
            EnableToggle('Enable', 'merchantEnabled', 'MerchantEnabled', merchantWindow, true),
        }
    elseif (currItemID == 'questLog' and HasQuestLog()) then
        return GetQuestLogOptions()
    elseif (currItemID == 'loot') then
        return GetLootOptions()
    end
    return {}
end

customWindows.Data = data:GetControlsForKey('custom-windows')
