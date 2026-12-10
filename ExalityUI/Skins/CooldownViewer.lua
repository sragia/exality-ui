---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUISkins
local skins = EXUI:GetModule('skins')

---@class EXUICDMBridge
local bridge = EXUI:GetModule('cdm-bridge')

---@class EXUICooldownViewerSkin
local cooldownViewerSkin = EXUI:GetModule('skin-CooldownViewer')

cooldownViewerSkin.Init = function(self)
    if skins:IsEnabled('CooldownViewer') then
        bridge:SetForceHidden(true)
    end
end
