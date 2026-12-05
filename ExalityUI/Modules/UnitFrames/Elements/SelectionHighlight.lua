---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIUnitFramesCore
local core = EXUI:GetModule('uf-core')

---@class EXUIUnitFramesElementsSelectionHighlight
local selectionHighlight = EXUI:GetModule('uf-element-selection-highlight')

---@class EXUIUnitFramesElementsShape
local shape = EXUI:GetModule('uf-element-shape')

local GROUP_UNITS = { 'party', 'raid' }

local function ApplyBorderColor(frame, color)
    local border = frame.ElementFrame and frame.ElementFrame.PPBorder
    if not border then
        return
    end
    border:SetBorderColor(color.r, color.g, color.b, color.a)
    frame.FrameShape.Border:SetVertexColor(color.r, color.g, color.b, color.a)
end

local function GetUnitToken(frame)
    return frame.displayedUnit or frame.__unit
end

local function ApplyHighlight(frame)
    local db = frame.db
    local border = frame.ElementFrame and frame.ElementFrame.PPBorder
    if not border or not db then
        return
    end

    local unit = GetUnitToken(frame)
    if not unit then
        ApplyBorderColor(frame, shape:GetBorderColor(frame))
        return
    end

    if db.targetBorderEnable and UnitExists('target') and UnitIsUnit(unit, 'target') then
        ApplyBorderColor(frame, db.targetBorderColor or shape:GetBorderColor(frame))
        return
    end

    if db.mouseoverBorderEnable and UnitExists('mouseover') and UnitIsUnit(unit, 'mouseover') then
        ApplyBorderColor(frame, db.mouseoverBorderColor or shape:GetBorderColor(frame))
        return
    end

    ApplyBorderColor(frame, shape:GetBorderColor(frame))
end

local function UpdateFrameList(frames)
    for _, frame in ipairs(frames) do
        if frame and frame.SelectionHighlight then
            ApplyHighlight(frame)
        end
    end
end

local prevTargetFrame
local prevHoverFrame

local function FindFrameForUnit(frames, unit)
    if not unit or not UnitExists(unit) then
        return nil
    end
    for _, frame in ipairs(frames) do
        if frame and frame.SelectionHighlight then
            local token = GetUnitToken(frame)
            if token and UnitIsUnit(token, unit) then
                return frame
            end
        end
    end
    return nil
end

local seen = {}

local function Touch(frame)
    if frame and not seen[frame] then
        seen[frame] = true
        ApplyHighlight(frame)
    end
end

local function UpdateAll()
    local targetFrame = FindFrameForUnit(core.partyFrames, 'target')
        or FindFrameForUnit(core.raidFrames, 'target')
    local hoverFrame = FindFrameForUnit(core.partyFrames, 'mouseover')
        or FindFrameForUnit(core.raidFrames, 'mouseover')

    if (prevTargetFrame or prevHoverFrame or targetFrame or hoverFrame) then
        wipe(seen)
        Touch(prevTargetFrame)
        Touch(prevHoverFrame)
        Touch(targetFrame)
        Touch(hoverFrame)
        wipe(seen)
        prevTargetFrame = targetFrame
        prevHoverFrame = hoverFrame
        return
    end

    UpdateFrameList(core.partyFrames)
    UpdateFrameList(core.raidFrames)
end

local function IsMouseoverInGroup()
    return UnitPlayerOrPetInParty('mouseover') or UnitPlayerOrPetInRaid('mouseover')
        or UnitIsUnit('mouseover', 'player')
end

local watcher = CreateFrame('Frame')
watcher:SetScript('OnEvent', function(_, event)
    if (event == 'UPDATE_MOUSEOVER_UNIT' and not prevHoverFrame and not IsMouseoverInGroup()) then
        return
    end
    UpdateAll()
end)

local function IsOptionEnabled(key)
    for _, unit in ipairs(GROUP_UNITS) do
        local db = core:GetDBForUnit(unit)
        if (db.enable and db[key]) then
            return true
        end
    end
    return false
end

local function SetEventRegistered(event, enabled)
    if (enabled) then
        if (not watcher:IsEventRegistered(event)) then
            watcher:RegisterEvent(event)
        end
    elseif (watcher:IsEventRegistered(event)) then
        watcher:UnregisterEvent(event)
    end
end

local function RefreshEvents()
    SetEventRegistered('PLAYER_TARGET_CHANGED', IsOptionEnabled('targetBorderEnable'))
    SetEventRegistered('UPDATE_MOUSEOVER_UNIT', IsOptionEnabled('mouseoverBorderEnable'))
end

selectionHighlight.Update = function(self, frame)
    RefreshEvents()
    ApplyHighlight(frame)
end

selectionHighlight.Create = function(self, frame)
    RefreshEvents()
    return {}
end
