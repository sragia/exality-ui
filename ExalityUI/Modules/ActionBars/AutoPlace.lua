---@class ExalityUI
local EXUI = select(2, ...)

-- A dual spec swap counts as learning the talent abilities again. The game then places them on the bars,
-- picking slots by the old spec's layout, so they land on top of the new spec's abilities.
---@class EXUIActionBarsAutoPlace
local autoPlace = EXUI:GetModule('action-bars-auto-place')

local CVAR = 'AutoPushSpellToActionBar'
local EVENT_ID = 'action-bars-auto-place'
local RESUME_EVENT_ID = 'action-bars-auto-place-resume'
-- Longer than the swap cast, also covers a cancelled one
local HOLD_TIME = 15

autoPlace.active = false
autoPlace.hooked = false

-- The CVar is stored per character, so is the note to turn it back on
autoPlace.Pause = function(self)
    if not self.active then
        return
    end
    if C_CVar.GetCVarBool(CVAR) then
        ExalityUICharData.actionBarAutoPlaceOff = true
        C_CVar.SetCVar(CVAR, '0')
    elseif not ExalityUICharData.actionBarAutoPlaceOff then
        -- Turned off by the player
        return
    end
    if self.timer then
        self.timer:Cancel()
    end
    self.timer = C_Timer.NewTimer(HOLD_TIME, function()
        self:Resume()
    end)
end

autoPlace.Resume = function(self)
    if self.timer then
        self.timer:Cancel()
        self.timer = nil
    end
    if ExalityUICharData.actionBarAutoPlaceOff then
        ExalityUICharData.actionBarAutoPlaceOff = nil
        C_CVar.SetCVar(CVAR, '1')
    end
end

-- After a logout or reload in the middle of a swap
autoPlace.Init = function(self)
    if not ExalityUICharData.actionBarAutoPlaceOff then
        return
    end
    EXUI:RegisterEventHandler('SETTINGS_LOADED', RESUME_EVENT_ID, function()
        EXUI:UnregisterEventHandler('SETTINGS_LOADED', RESUME_EVENT_ID)
        self:Resume()
    end)
end

autoPlace.Enable = function(self)
    if self.active or not EXUI.IsForever() then
        return
    end
    self.active = true
    if not self.hooked then
        self.hooked = true
        hooksecurefunc(C_SpecializationInfo, 'SetActiveSpecGroup', function()
            self:Pause()
        end)
    end
    -- Swaps started any other way, the abilities are placed after this event
    EXUI:RegisterEventHandler('ACTIVE_TALENT_GROUP_CHANGED', EVENT_ID, function()
        self:Pause()
    end)
end

autoPlace.Disable = function(self)
    if not self.active then
        return
    end
    self.active = false
    EXUI:UnregisterEventHandler('ACTIVE_TALENT_GROUP_CHANGED', EVENT_ID)
    self:Resume()
end
