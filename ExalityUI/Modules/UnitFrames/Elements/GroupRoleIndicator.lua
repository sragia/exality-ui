---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

local groupRoleIndicator = EXUI:GetModule('uf-element-group-role-indicator')

local atlases = {
    'UI-LFG-RoleIcon-Tank-Micro-Raid',
    'UI-LFG-RoleIcon-Healer-Micro-Raid',
    'UI-LFG-RoleIcon-DPS-Micro-Raid',
}

local function PostUpdate(self, role)
    if (role == nil) then return end
    if (self.hideTank and role == Enum.LFGRole.Tank) then
        self:Hide()
        return
    end
    if (self.hideHealer and role == Enum.LFGRole.Healer) then
        self:Hide()
        return
    end
    if (self.hideDamager and role == Enum.LFGRole.Damage) then
        self:Hide()
        return
    end

    self:Show()
end

-- oUF hands PostUpdate no role on clients that set the icon through UnitFrameUtil, so
-- hidden roles are left out of the texture map instead. Blizzard handles secret roles.
local function Override(frame)
    local element = frame.GroupRoleIndicator
    local state = element.roleState
    if not state then
        state = { roleIcon = element, optionTable = { displayRoleIcon = true, textureMap = {} } }
        if EXUI.IsForever() then
            state.optionTable.displayVehicleRoleIcon = false
        else
            state.optionTable.textureMap.VEHICLE = ''
        end
        element.roleState = state
    end

    local textureMap = state.optionTable.textureMap
    textureMap.TANK = element.hideTank and '' or atlases[1]
    textureMap.HEALER = element.hideHealer and '' or atlases[2]
    textureMap.DAMAGER = element.hideDamager and '' or atlases[3]
    state.unit = frame.__unit
    UnitFrameUtil.UpdateUnitFrameRoleIcon(state)

    if element.PostUpdate then
        element:PostUpdate()
    end
end

groupRoleIndicator.Create = function(self, frame)
    local holder = core:CreateElementHolder(frame)
    local groupRoleIndicator = holder:CreateTexture(nil, 'OVERLAY')
    groupRoleIndicator.holder = holder
    EXUI:SetSize(groupRoleIndicator, 16, 16)
    groupRoleIndicator:SetPoint('CENTER')

    groupRoleIndicator.PostUpdate = PostUpdate
    if UnitFrameUtil and UnitFrameUtil.UpdateUnitFrameRoleIcon then
        groupRoleIndicator.Override = Override
    end

    return groupRoleIndicator
end

groupRoleIndicator.Update = function(self, frame)
    local db = frame.db
    local GroupRoleIndicator = frame.GroupRoleIndicator

    if (not db.groupRoleIndicatorEnable) then
        core:DisableElementForFrame(frame, 'GroupRoleIndicator')
        return
    end

    GroupRoleIndicator.hideTank = db.groupRoleIndicatorHideTank
    GroupRoleIndicator.hideHealer = db.groupRoleIndicatorHideHealer
    GroupRoleIndicator.hideDamager = db.groupRoleIndicatorHideDamager

    core:EnableElementForFrame(frame, 'GroupRoleIndicator')
    core:ApplyElementFrameLevel(frame, GroupRoleIndicator.holder, db.groupRoleIndicatorFrameLevel or 0)

    GroupRoleIndicator.iconSize = 16 * db.groupRoleIndicatorScale
    EXUI:SetSize(GroupRoleIndicator, GroupRoleIndicator.iconSize, GroupRoleIndicator.iconSize)
    GroupRoleIndicator:ClearAllPoints()
    EXUI:SetPoint(GroupRoleIndicator, db.groupRoleIndicatorAnchorPoint, frame.ElementFrame,
        db.groupRoleIndicatorRelativeAnchorPoint,
        db.groupRoleIndicatorXOff, db.groupRoleIndicatorYOff)

    if (frame:IsElementPreviewEnabled('grouproleindicator') and not GroupRoleIndicator.isPreview) then
        GroupRoleIndicator.PostUpdate = function(self, role)
            -- UpdateUnitFrameRoleIcon shrinks the width to 1 for units without a role
            EXUI:SetSize(self, self.iconSize, self.iconSize)
            self:SetAtlas(atlases[math.random(1, 3)])
            self:Show()
        end
        GroupRoleIndicator:Show()
        GroupRoleIndicator.isPreview = true
    elseif (not frame:IsElementPreviewEnabled('grouproleindicator') and GroupRoleIndicator.isPreview) then
        GroupRoleIndicator.PostUpdate = PostUpdate
        GroupRoleIndicator.isPreview = false
    end
end
