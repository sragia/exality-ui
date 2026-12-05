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

SLASH_EXALITYUI1 = '/exui'
function SlashCmdList.EXALITYUI(msg)
    msg = strtrim(msg or '')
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
    else
        optionsMain:Show()
    end
end

local dataBroker = libDataBroker:NewDataObject('ExalityUI', {
    type = "data source",
    text = 'ExalityUI',
    icon = [[Interface\AddOns\ExalityUI\Assets\Images\logo_icon.png]],
    OnClick = function(self, button)
        if (button == 'LeftButton') then
            optionsMain:Show()
        elseif (button == 'RightButton') then
            optionsMain:Show()
        end
    end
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
