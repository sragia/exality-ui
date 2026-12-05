-- Loaded only by tools/wowless/run.sh as the last file of a staged ExalityUI TOC.
local EXUI = select(2, ...)

-- print() is not captured by wowless, so the summary is reported through the error handler.
local lines = {}
local function log(...)
    local parts = {}
    for i = 1, select('#', ...) do
        parts[#parts + 1] = tostring((select(i, ...)))
    end
    lines[#lines + 1] = table.concat(parts, ' ')
end

local current = '?'
local function step(label, fn, ...)
    current = label
    local ok, err = xpcall(fn, function(e)
        return tostring(e) .. '\n' .. debugstack(2)
    end, ...)
    if not ok then
        geterrorhandler()('[' .. label .. '] ' .. err)
    end
    return ok
end

local function walkModule(name, entry)
    local controller = EXUI:GetModule('options-controller')
    local fields = EXUI:GetModule('options-fields')
    local module = entry.module
    step(name .. ' select', function()
        controller:SetSelectedModule(name)
        fields:Refresh()
        fields:_RefreshFields()
    end)

    local topTabs = (module.useTabs and module.GetTabs and module:GetTabs()) or { false }
    for _, topTab in ipairs(topTabs) do
        if topTab then
            step(name .. ' tab ' .. tostring(topTab.ID), function()
                fields.tabs:onTabClick(topTab.ID)
                fields:_RefreshFields()
            end)
        end
        local items = module.GetSplitViewItems and module:GetSplitViewItems() or {}
        for _, item in ipairs(items) do
            if item.ID and item.type ~= 'category' and (item.type ~= 'group' or item.selectable) then
                step(name .. ' item ' .. tostring(item.ID), function()
                    fields:SetItemID(item.ID)
                    fields:_RefreshFields()
                end)
                local tabs = module.useInnerTabs and module.GetSectionTabs and module:GetSectionTabs(item.ID) or {}
                for _, tab in ipairs(tabs) do
                    step(name .. ' item ' .. tostring(item.ID) .. ' tab ' .. tostring(tab.ID), function()
                        fields.currTabID = tab.ID
                        if fields.innerTabs then
                            fields.innerTabs:onTabClick(tab.ID)
                        end
                        fields:_RefreshFields()
                    end)
                end
            end
        end
    end
end

local function run()
    log('start', GetLocale(), EXUI.IsRetail() and 'retail' or 'forever')
    step('options show', function() EXUI:GetModule('options-main'):Show() end)

    local controller = EXUI:GetModule('options-controller')
    local names = {}
    for name in pairs(controller:GetAllModules()) do
        names[#names + 1] = name
    end
    table.sort(names)
    local main = EXUI:GetModule('options-main')
    local data = EXUI:GetModule('data')
    for pass = 1, 2 do
        if main.ToggleOptionsMode and pass == 2 then
            step('toggle options mode', function() main:ToggleOptionsMode() end)
        end
        for _, name in ipairs(names) do
            step(name, walkModule, name, controller:GetAllModules()[name])
        end
        log('walked', #names, 'option modules in', data.GetOptionsMode and data:GetOptionsMode() or 'default', 'mode')
    end

    step('editor on', function() EXUI:GetModule('editor'):EnableEditor() end)
    step('editor off', function() EXUI:GetModule('editor'):DisableEditor() end)

    local profiles = EXUI:GetModule('profiles')
    step('profiles show', function() profiles:Show() end)
    if profiles:SupportsSpecProfiles() then
        step('spec profiles enable', function() profiles:SetSpecProfilesEnabled(true) end)
        step('spec profiles map', function()
            local count = 0
            for _, dropdown in pairs(profiles.specDropdowns) do
                dropdown:SetInputValue(data:GetCurrentProfile())
                count = count + 1
            end
            log('spec dropdowns', count)
        end)
        step('spec profiles check', function() profiles:CheckSpecProfile() end)
        log('spec profile label', profiles.profileLabel and profiles.profileLabel:GetText())
        step('spec profiles dialog', function() profiles:ShowSpecDialog('Spec', data:GetCurrentProfile()) end)
        step('spec profiles reshow', function() profiles:Show() end)
        step('spec profiles disable', function() profiles:SetSpecProfilesEnabled(false) end)
        log('profile label', profiles.profileLabel and profiles.profileLabel:GetText())
    end

    if EXUI.SmokeExtra then
        for label, fn in pairs(EXUI.SmokeExtra) do
            step('extra ' .. label, fn)
        end
    end
    log('done')
    geterrorhandler()('EXUI-SMOKE ' .. table.concat(lines, ' | '))
end

local frame = CreateFrame('Frame')
frame:RegisterEvent('PLAYER_ENTERING_WORLD')
frame:SetScript('OnEvent', function(self)
    self:UnregisterAllEvents()
    C_Timer.After(1, run)
end)
