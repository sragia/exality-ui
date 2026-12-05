---@class ExalityUI
local EXUI = select(2, ...)

---@class Data
local data = EXUI:GetModule('data')
---@class OptionsMain
local optionsMain = EXUI:GetModule('options-main')

----------------

---@class Cmd
local cmd = EXUI:GetModule('cmd')

local libDB = LibStub("LibDBIcon-1.0")
local libDataBroker = LibStub("LibDataBroker-1.1")

local L = EXUI.L

local function PrintHelp()
    EXUI.utils.printOut(L['Commands:'])
    EXUI.utils.printOut('/exui - ' .. L['Open options'])
    EXUI.utils.printOut('/exui edit - ' .. L['Toggle Edit Mode'])
    EXUI.utils.printOut('/exui setup - ' .. L['Run the first time setup'])
    EXUI.utils.printOut('/exui help - ' .. L['Show this list'])
end

SLASH_EXALITYUI1 = '/exui'
function SlashCmdList.EXALITYUI(msg)
    msg = strlower(strtrim(msg or ''))
    if msg == 'test' then
        EXUI.utils.printOut('Test')
    elseif msg == 'abcd' or msg == 'abcd on' then
        EXUI:GetModule('action-bars-cooldown-debug'):Toggle()
    elseif msg == 'abcd off' then
        local debugMod = EXUI:GetModule('action-bars-cooldown-debug')
        if debugMod.enabled then
            debugMod:Toggle()
        end
    elseif msg == 'setup' then
        EXUI:GetModule('onboarding'):Show()
    elseif msg == 'edit' then
        optionsMain:ToggleEditMode()
    elseif msg == 'help' then
        PrintHelp()
    elseif msg == '' then
        optionsMain:Show()
    else
        EXUI.utils.printOut(L['Unknown command: %s']:format(msg))
        PrintHelp()
    end
end

local dataBroker = libDataBroker:NewDataObject('ExalityUI', {
    type = "data source",
    text = 'ExalityUI',
    icon = [[Interface\AddOns\ExalityUI\Assets\Images\logo_icon.png]],
    OnClick = function(self, button)
        if (button == 'RightButton') then
            optionsMain:ToggleEditMode()
        else
            optionsMain:Show()
        end
    end,
    OnTooltipShow = function(tooltip)
        tooltip:AddLine('ExalityUI')
        tooltip:AddLine(L['|cffffffffLeft-click:|r Open options'], 0.7, 0.7, 0.7)
        tooltip:AddLine(L['|cffffffffRight-click:|r Toggle Edit Mode'], 0.7, 0.7, 0.7)
    end,
})

cmd.Init = function(self)
    local profile = data:GetData()
    profile.minimapIcon = profile.minimapIcon or {}
    if (profile.minimapIcon.hide == nil) then
        profile.minimapIcon.hide = not profile.showMinimap
    end
    libDB:Register('ExalityUI', dataBroker, profile.minimapIcon)
    self:RefreshMinimap();
end

cmd.RefreshMinimap = function(self)
    local showMinimap = data:GetDataByKey('showMinimap')
    if (showMinimap) then
        C_Timer.After(1, function()
            libDB:Show('ExalityUI')
        end)
    else
        C_Timer.After(1, function()
            libDB:Hide('ExalityUI')
        end)
    end
end
