---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIOptionsController
local optionsController = EXUI:GetModule('options-controller')

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUIData
local data = EXUI:GetModule('data')

---@class EXUINotifications
local Notifications = EXUI:GetModule('notifications')

---@class EXUITweaksAndBugfixes
local tweaksAndBugfixes = EXUI:GetModule('tweaks-and-bugfixes')

tweaksAndBugfixes.tweaks = {}

tweaksAndBugfixes.Init = function(self)
    optionsController:RegisterModule(self)
    self.Data:UpdateDefaults({});

    for key, tweak in pairs(self.tweaks) do
        if (self.Data:GetValue(key)) then
            tweak:enable()
        else
            tweak:disable()
        end
    end
end

tweaksAndBugfixes.Data = data:GetControlsForKey('tweaks-and-bugfixes')

tweaksAndBugfixes.GetName = function(self)
    return 'Tweaks/Bugfixes'
end

tweaksAndBugfixes.GetCategory = function(self)
    return 'Quality of Life'
end

tweaksAndBugfixes.GetOrder = function(self)
    return 90
end

tweaksAndBugfixes.GetProfileExportSpec = function(self)
    return { id = 'tweaks-and-bugfixes', keys = { 'tweaks-and-bugfixes' } }
end

tweaksAndBugfixes.GetOptions = function(self)
    local options = {}
    local tweakOptions = {}
    local bugOptions = {}

    local keys = {}
    for key in pairs(self.tweaks) do
        table.insert(keys, key)
    end
    table.sort(keys, function(a, b)
        return self.tweaks[a].label < self.tweaks[b].label
    end)

    for _, key in ipairs(keys) do
        local tweak = self.tweaks[key]
        if (tweak.type == 'tweak') then
            table.insert(tweakOptions, {
                type = 'toggle',
                label = tweak.label,
                name = key,
                onChange = function(value)
                    self.Data:SetValue(key, value)
                    self:RefreshTweak(key)
                    if (tweak.getOptions) then
                        optionsFields:RefreshOptions()
                    end
                end,
                currentValue = function()
                    return self.Data:GetValue(key)
                end,
                width = 100
            });
            if (tweak.description) then
                table.insert(tweakOptions, {
                    type = 'description',
                    label = tweak.description,
                    width = 100
                });
            end
            if (tweak.getOptions) then
                for _, field in ipairs(tweak.getOptions()) do
                    field.depends = field.depends or function()
                        return self.Data:GetValue(key)
                    end
                    table.insert(tweakOptions, field)
                end
            end
        elseif (tweak.type == 'bug') then
            table.insert(bugOptions, {
                type = 'toggle',
                label = tweak.label,
                name = key,
                onChange = function(value)
                    self.Data:SetValue(key, value)
                    self:RefreshTweak(key)
                end,
                currentValue = function()
                    return self.Data:GetValue(key)
                end,
                width = 100
            });
            if (tweak.description) then
                table.insert(bugOptions, {
                    type = 'description',
                    label = tweak.description,
                    width = 100
                });
            end
        end
    end

    if (#tweakOptions > 0) then
        table.insert(options, {
            type = 'title',
            label = 'Tweaks',
            width = 100
        })
        table.insert(options, {
            type = 'description',
            label = 'For many of these, Notifications need to be enabled to show anything.',
            width = 100
        })
        EXUI.utils.spreadTable(options, tweakOptions)
    end
    if (#bugOptions > 0) then
        table.insert(options, {
            type = 'title',
            label = 'Bugfixes',
            width = 100
        })
        EXUI.utils.spreadTable(options, bugOptions)
    end

    return options
end

tweaksAndBugfixes.RefreshTweak = function(self, key)
    if (not self.tweaks[key]) then return end
    local tweak = self.tweaks[key]

    if (self.Data:GetValue(key)) then
        tweak:enable()
    else
        tweak:disable()
    end
end

---@param tweak { label: string, type: 'bug' | 'tweak', enable: function, disable: function, description?: string, getOptions?: function }
tweaksAndBugfixes.RegisterTweak = function(self, key, tweak)
    self.tweaks[key] = tweak
end


-- tweaksAndBugfixes:RegisterTweak('quest-bug', {
--     name = 'Quest Tracking FPS Bugfix',
--     type = 'bug',
--     description =
--     '"Fixes" issue where you lose FPS due to SUPER_TRACKING_PATH_UPDATED event spam.\n WARNING: This will untrack all of your quests if triggered. Will trigger automatically when issue is noticed.',
--     enable = function()
--         EXUI:UnregisterEventHandler('SUPER_TRACKING_PATH_UPDATED', 'quest-tracking-bugfix') -- Just in case enable is called twice
--         local count = 0
--         local lastTriggered = 0
--         local UnwatchEverything = function()
--             for i = 1, C_QuestLog.GetNumQuestWatches() do
--                 local qID = C_QuestLog.GetQuestIDForQuestWatchIndex(i)
--                 if qID then
--                     C_QuestLog.RemoveQuestWatch(qID)
--                 end
--             end
--         end

--         EXUI:RegisterEventHandler('SUPER_TRACKING_PATH_UPDATED', 'quest-tracking-bugfix', function()
--             local now = time()
--             if (now - lastTriggered > 2) then
--                 count = 0
--             else
--                 count = count + 1
--                 if (count > 20) then
--                     UnwatchEverything()
--                     count = 0
--                     EXUI.utils.printOut('Quest Tracking FPS Bugfix triggered. Unwatching all quests...')
--                 end
--             end
--             lastTriggered = now
--         end)
--     end,
--     disable = function()
--         EXUI:UnregisterEventHandler('SUPER_TRACKING_PATH_UPDATED', 'quest-tracking-bugfix')
--     end,
-- })

tweaksAndBugfixes:RegisterTweak('repair-notification', {
    label = 'Repair Notification (<20%)',
    type = 'tweak',
    enable = function()
        local isNotificationActive = false

        local CheckDurability = function()
            local minDurability = 100
            for _, slotId in ipairs({ 1, 3, 5, 6, 7, 8, 9, 10, 16, 17 }) do
                local min, max = GetInventoryItemDurability(slotId)
                if (min) then
                    local perc = (min / max) * 100
                    minDurability = math.min(minDurability, perc)
                end
            end
            if (minDurability < 20 and not isNotificationActive) then
                isNotificationActive = true
                Notifications:Add({
                    id = 'repair-notification',
                    message = '|cffffd200Repair!|r',
                    icon = 132281
                })
            elseif (isNotificationActive and minDurability >= 20) then
                isNotificationActive = false
                Notifications:Remove('repair-notification')
            end
        end

        EXUI:RegisterEventHandler({ 'UPDATE_INVENTORY_DURABILITY', 'PLAYER_ENTERING_WORLD' }, 'repair-notification',
            function()
                CheckDurability()
            end
        )
        CheckDurability()
    end,
    disable = function()
        EXUI:UnregisterEventHandler({ 'UPDATE_INVENTORY_DURABILITY', 'PLAYER_ENTERING_WORLD' }, 'repair-notification')
        Notifications:Remove('repair-notification')
    end,
})

tweaksAndBugfixes:RegisterTweak('almost-full-bags', {
    label = 'Low Bag Space Notification (<5 Slots)',
    type = 'tweak',
    enable = function()
        EXUI:RegisterEventHandler('BAG_UPDATE_DELAYED', 'almost-full-bags', function()
            local freeSlots = 0
            for i = 0, 4 do
                local free = C_Container.GetContainerNumFreeSlots(i)
                freeSlots = freeSlots + free
            end

            if (freeSlots < 5) then
                if (not Notifications:IsActive('almost-full-bags')) then
                    Notifications:Add({
                        id = 'almost-full-bags',
                        duration = 4,
                        message = string.format("|cffffffff%s|r slot/s left!", freeSlots),
                        icon = 133644
                    })
                else
                    Notifications:UpdateMessage('almost-full-bags',
                        string.format("|cffffffff%s|r slot/s left!", freeSlots))
                end
            elseif (Notifications:IsActive('almost-full-bags')) then
                Notifications:Remove('almost-full-bags')
            end
        end)
    end,
    disable = function()
        EXUI:UnregisterEventHandler('BAG_UPDATE_DELAYED', 'almost-full-bags')
        Notifications:Remove('almost-full-bags')
    end,
})

tweaksAndBugfixes:RegisterTweak('loot-tracker', {
    label = 'Loot Pickup Notifications',
    type = 'tweak',
    enable = function()
        local nextFallbackId = 0

        local function BuildMessage(link, qty)
            if qty then
                return link .. ' x' .. qty
            end
            return link
        end

        local QUEST_COLOR = { r = 1, g = 0.82, b = 0 }
        local QUEST_COLOR_CODE = '|c' .. CreateColor(QUEST_COLOR.r, QUEST_COLOR.g, QUEST_COLOR.b):GenerateHexColor()
        local QUEST_MARKUP = ' ' .. CreateAtlasMarkup('QuestNormal', 0, 0)

        local function IsQuestItem(itemId)
            local classID = select(6, C_Item.GetItemInfoInstant(itemId))
            return classID == Enum.ItemClass.Questitem
        end

        local MONEY_ICON = 'Interface\\Icons\\INV_Misc_Coin_01'

        local function ToAmountPattern(format)
            return (format:gsub('([%(%)%.%+%-%*%?%[%]%^%$])', '%%%1'):gsub('%%d', '(%%d+)'))
        end
        local MONEY_PATTERNS = {
            { pattern = ToAmountPattern(GOLD_AMOUNT), copper = COPPER_PER_GOLD },
            { pattern = ToAmountPattern(SILVER_AMOUNT), copper = COPPER_PER_SILVER },
            { pattern = ToAmountPattern(COPPER_AMOUNT), copper = 1 },
        }

        local function ParseMoney(text)
            local total = 0
            for _, entry in ipairs(MONEY_PATTERNS) do
                local amount = tonumber(text:match(entry.pattern))
                if amount then
                    total = total + amount * entry.copper
                end
            end
            return total
        end

        local function ShowLootNotification(id, message, icon, color, link)
            Notifications:Add({
                id = 'loot-tracker-' .. tostring(id),
                duration = 4,
                message = message,
                icon = icon,
                color = color,
                tooltip = link and function(tooltip)
                    tooltip:SetHyperlink(link)
                end,
            })
        end

        EXUI:RegisterEventHandler({ 'CHAT_MSG_LOOT', 'CHAT_MSG_CURRENCY', 'CHAT_MSG_MONEY' }, 'loot-tracker',
            function(event, text, _, _, _, _, _, _, _, _, _, lineID, guid)
                if not text then return end

                local notificationId = lineID
                if not notificationId then
                    nextFallbackId = nextFallbackId + 1
                    notificationId = nextFallbackId
                end

                if event == 'CHAT_MSG_LOOT' then
                    if guid ~= UnitGUID('player') then return end

                    local itemId = text:match('item:(%d+)')
                    if not itemId then return end

                    local link = text:match('|c[^|]*|Hitem:.-|h.-|h|r')
                    if not link then
                        link = select(2, C_Item.GetItemInfo(itemId))
                    end
                    if not link then return end

                    local qty = text:match('x(%d+)')
                    local icon = C_Item.GetItemIconByID(itemId)
                    if IsQuestItem(itemId) then
                        local questLink = link:gsub('^|c[^|]+', QUEST_COLOR_CODE)
                        ShowLootNotification(notificationId, BuildMessage(questLink .. QUEST_MARKUP, qty), icon,
                            QUEST_COLOR, link)
                    else
                        ShowLootNotification(notificationId, BuildMessage(link, qty), icon,
                            Notifications:GetQualityColor(C_Item.GetItemQualityByID(link)), link)
                    end
                elseif event == 'CHAT_MSG_CURRENCY' then
                    local currencyId = text:match('currency:(%d+)')
                    if not currencyId then return end

                    local link = text:match('|c[^|]*|Hcurrency:.-|h.-|h|r')
                    if not link then
                        link = C_CurrencyInfo.GetCurrencyLink(tonumber(currencyId))
                    end
                    if not link then return end

                    local qty = text:match('x(%d+)')
                    local info = C_CurrencyInfo.GetCurrencyInfo(tonumber(currencyId))
                    local icon = info and info.iconFileID
                    ShowLootNotification(notificationId, BuildMessage(link, qty), icon,
                        Notifications:GetQualityColor(info and info.quality), link)
                elseif event == 'CHAT_MSG_MONEY' then
                    local copper = ParseMoney(text)
                    if copper <= 0 then return end
                    ShowLootNotification(notificationId, GetMoneyString(copper, true), MONEY_ICON)
                end
            end
        )
    end,
    disable = function()
        EXUI:UnregisterEventHandler({ 'CHAT_MSG_LOOT', 'CHAT_MSG_CURRENCY', 'CHAT_MSG_MONEY' }, 'loot-tracker')
    end,
})
