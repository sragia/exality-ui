---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

---@class EXUIExecuteHighlight
local executeHighlight = EXUI:GetModule('uf-element-execute-highlight')

local DEFAULT_COLOR = { r = 1, g = 0.2, b = 0.2, a = 1 }
local curveCache = {}

local function getCurve(threshold, alpha)
    local key = string.format('%.3f:%.3f', threshold, alpha)
    local curve = curveCache[key]
    if curve then
        return curve
    end
    curve = C_CurveUtil.CreateColorCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    curve:AddPoint(0, CreateColor(1, 1, 1, alpha))
    curve:AddPoint(threshold / 100, CreateColor(1, 1, 1, 0))
    curveCache[key] = curve
    return curve
end

local function clearVisuals(holder)
    if holder.PPBorder then
        holder.PPBorder:Hide()
    end
    if holder.BorderArt then
        holder.BorderArt:Hide()
    end
    if holder.TargetGlow then
        for _, tex in pairs(holder.TargetGlow) do
            tex:Hide()
        end
    end
end

local function ensureHolder(frame, host)
    local holder = frame.ExecuteOverlay
    if holder then
        if holder:GetParent() ~= host then
            holder:SetParent(host)
            holder:ClearAllPoints()
            holder:SetAllPoints(host)
        end
        return holder
    end
    holder = CreateFrame('Frame', nil, host)
    holder:EnableMouse(false)
    holder:SetAllPoints(host)
    holder:SetAlpha(0)
    frame.ExecuteOverlay = holder
    return holder
end

local function configureVisual(holder, host, styleID, mode, color)
    local sig = string.format('%s|%s|%.3f|%.3f|%.3f|%d',
        tostring(styleID or ''),
        tostring(mode or 'border'),
        color.r, color.g, color.b,
        styles:GetVersion())
    if holder._executeSig == sig and holder._executeHost == host then
        return
    end
    holder._executeSig = sig
    holder._executeHost = host
    clearVisuals(holder)

    if mode == 'glow' then
        holder:SetFrameLevel(math.max(0, host:GetFrameLevel() - 1))
        EXUI:GetModule('np-element-target-highlight'):ApplyGlow(holder, host, styleID, {
            r = color.r, g = color.g, b = color.b, a = 1,
        })
        return
    end

    holder:SetFrameLevel(host:GetFrameLevel() + 6)
    if styles:IsStyle(styleID) then
        local _, borderArt, margins = styles:GetArt(styleID)
        holder.BorderArt = holder.BorderArt or holder:CreateTexture(nil, 'OVERLAY')
        holder.BorderArt:SetAllPoints(host)
        holder.BorderArt:SetTexture(borderArt)
        styles:ApplySlices(holder.BorderArt, margins)
        holder.BorderArt:SetVertexColor(color.r, color.g, color.b, 1)
        holder.BorderArt:Show()
    else
        holder.PPBorder = holder.PPBorder or EXUI:AddPixelPerfectBorder(holder, 2, {
            register = false,
            layer = 'OVERLAY',
        })
        holder.PPBorder:SetBorderThickness(2)
        holder.PPBorder:SetBorderColor(color.r, color.g, color.b, 1)
        holder.PPBorder:Show()
    end
end

function executeHighlight:Hide(frame)
    local holder = frame and frame.ExecuteOverlay
    if holder then
        holder:SetAlpha(0)
        holder:Hide()
    end
end

function executeHighlight:Apply(frame, host, styleID, db, unit, cur, max)
    if not db or not db.executeEnable then
        self:Hide(frame)
        return
    end

    local holder = ensureHolder(frame, host)
    local color = db.executeColor or DEFAULT_COLOR
    local mode = db.executeStyle or 'border'
    local threshold = db.executeThreshold or 20
    configureVisual(holder, host, styleID, mode, color)
    holder:Show()

    if not unit or not UnitExists(unit) or not UnitCanAttack('player', unit) or UnitIsDeadOrGhost(unit) then
        holder:SetAlpha(0)
        return
    end

    local alpha = color.a or 1
    if EXUI.IsRetail() and C_CurveUtil and C_CurveUtil.CreateColorCurve and UnitHealthPercent then
        local pct = UnitHealthPercent(unit, true)
        local curve = getCurve(threshold, alpha)
        holder:SetAlpha(select(4, curve:Evaluate(pct):GetRGBA()))
        return
    end

    if cur == nil or max == nil then
        cur = UnitHealth(unit)
        max = UnitHealthMax(unit)
    end
    if issecretvalue(cur) or issecretvalue(max) then
        holder:SetAlpha(0)
        return
    end
    local inExecute = max > 0 and cur > 0 and (cur / max) < (threshold / 100)
    holder:SetAlpha(inExecute and alpha or 0)
end

function executeHighlight:UpdateUnitFrame(frame, unit, cur, max)
    local db = frame and frame.db
    if not db or not db.executeEnable then
        self:Hide(frame)
        return
    end
    local host = frame.ElementFrame or frame
    local styleID = (frame.FrameShape and frame.FrameShape.styleKey)
        or (db.overrideFrameStyle ~= '' and db.overrideFrameStyle)
        or (frame.generalDB and frame.generalDB.frameStyle)
    self:Apply(frame, host, styleID, db, unit or frame.unit or frame.__unit, cur, max)
end

function executeHighlight:UpdateNameplate(frame, unit, cur, max)
    local db = frame and frame.db
    if not db or not db.executeEnable or EXUI:GetModule('np-core'):IsFriendlyNameOnly(frame) then
        self:Hide(frame)
        return
    end
    local host = frame.HealthHost or frame
    local styleID = EXUI:GetModule('np-element-shape'):GetStyleID(frame)
    self:Apply(frame, host, styleID, db, unit or frame.unit or frame.__unit, cur, max)
end
