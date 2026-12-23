---@class ExalityUI
local EXUI = select(2, ...)

local L = EXUI.L

---@class EXUIOptionsController
local optionsController = EXUI:GetModule('options-controller')

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUIResourceDisplaysCore
local rdCore = EXUI:GetModule('resource-displays-core')

---@class EXUICDMData
local data = EXUI:GetModule('cdm-data')

---@class EXUICDMDefaults
local defaults = EXUI:GetModule('cdm-defaults')

---@class EXUICDMLayout
local layout = EXUI:GetModule('cdm-layout')

---@class EXUICDMResourceDisplay
local resourceDisplay = EXUI:GetModule('cdm-resource-display')

-- Items with this source hold a slot in their group; the Resource Display's own frame is anchored into it.
resourceDisplay.SOURCE = 'resourceDisplay'

local DEFAULT_WIDTH, DEFAULT_HEIGHT = 200, 20

local function cdm()
    return EXUI:GetModule('cdm')
end

function resourceDisplay:IsLinked(node)
    return node ~= nil and node.kind == 'item' and node.source.type == self.SOURCE
end

function resourceDisplay:GetDisplay(displayID)
    if not displayID then
        return nil
    end
    local display = rdCore:GetDB()[displayID]
    return rdCore:IsDisplayEntry(displayID, display) and display or nil
end

function resourceDisplay:GetDisplayName(displayID)
    local display = self:GetDisplay(displayID)
    return display and (display.name or displayID) or nil
end

function resourceDisplay:GetIcon(displayID)
    local display = self:GetDisplay(displayID)
    return display and display.icon or defaults.QUESTION_MARK_ICON
end

function resourceDisplay:GetListIcon(displayID)
    local display = self:GetDisplay(displayID)
    if not display then
        return defaults.QUESTION_MARK_ICON
    end
    local icon, _, decorator = rdCore:GetListIcon(display)
    return icon, decorator
end

function resourceDisplay:GetDisplayOptions()
    local entries = {}
    for displayID, display in pairs(rdCore:GetDB()) do
        if rdCore:IsDisplayEntry(displayID, display) then
            entries[#entries + 1] = { id = displayID, display = display }
        end
    end
    table.sort(entries, function(a, b)
        local aName, bName = a.display.name or a.id, b.display.name or b.id
        if aName ~= bName then
            return aName < bName
        end
        return a.id < b.id
    end)
    local options = {}
    for index, entry in ipairs(entries) do
        options[entry.id] = { label = entry.display.name or entry.id, order = index }
    end
    return options, entries
end

-- Slot size in the group's units: the display's frame once it exists, else its saved size.
function resourceDisplay:GetSize(displayID)
    local frame = displayID and rdCore.frames[displayID]
    if frame then
        local width, height = frame:GetSize()
        local scale = frame:GetScale()
        if width > 0 and height > 0 then
            return width * scale, height * scale
        end
    end
    local display = self:GetDisplay(displayID)
    if not display then
        return DEFAULT_WIDTH, DEFAULT_HEIGHT
    end
    local scale = display.scale or 1
    return (display.width or DEFAULT_WIDTH) * scale, (display.height or DEFAULT_HEIGHT) * scale
end

-- The display drawn with sample values inside parent; give it back with ReleasePreview.
function resourceDisplay:BuildPreview(parent, displayID)
    return rdCore:BuildStaticPreview(parent, displayID)
end

function resourceDisplay:ReleasePreview(frame)
    rdCore:ReleaseStaticPreview(frame)
end

-- Width and height a preview takes in its parent.
function resourceDisplay:GetPreviewSize(frame)
    local scale = frame:GetScale()
    return frame:GetWidth() * scale, frame:GetHeight() * scale
end

function resourceDisplay:IsShown(displayID)
    local frame = displayID and rdCore.frames[displayID]
    return frame ~= nil and frame:IsShown()
end

-- One slot per display: among loaded items naming the same display, the oldest holds it.
function resourceDisplay:ClaimOwners(wanted)
    local ids = {}
    for id in pairs(wanted) do
        local node = data:GetNode(id)
        if self:IsLinked(node) and self:GetDisplay(node.source.displayID) then
            ids[#ids + 1] = id
        end
    end
    table.sort(ids, function(a, b)
        local aTime, bTime = data:GetNode(a).createdAt or 0, data:GetNode(b).createdAt or 0
        if aTime ~= bTime then
            return aTime < bTime
        end
        return a < b
    end)
    local owners = {}
    for _, id in ipairs(ids) do
        local displayID = data:GetNode(id).source.displayID
        if displayID and not owners[displayID] then
            owners[displayID] = id
        end
    end
    return owners
end

function resourceDisplay:GetHostLabel(nodeID)
    local node = data:GetNode(nodeID)
    local target = data:GetParent(node) or node
    return target and target.name or ''
end

function resourceDisplay:Attach(slot, displayID)
    slot.displayID = displayID
    local nodeID = slot.nodeID
    rdCore:SetDisplayHost(displayID, {
        frame = slot,
        nodeID = nodeID,
        onChange = function()
            cdm():SyncSlot(slot)
        end,
    })
end

function resourceDisplay:Detach(slot)
    if slot.displayID then
        rdCore:ClearDisplayHost(slot.displayID, slot)
        slot.displayID = nil
    end
end

-- While previewing, a slot whose display is hidden shows the display's name so it is not an empty gap.
function resourceDisplay:UpdatePlaceholder(slot, node, show)
    if not show then
        if slot.Placeholder then
            slot.Placeholder:Hide()
            slot.PlaceholderBg:Hide()
        end
        return
    end
    if not slot.PlaceholderBg then
        slot.PlaceholderBg = slot:CreateTexture(nil, 'BACKGROUND')
        slot.PlaceholderBg:SetAllPoints()
        slot.PlaceholderBg:SetColorTexture(0, 0, 0, 0.35)
    end
    rdCore:EnsurePlaceholder(slot)
    slot.Placeholder:SetText(self:GetDisplayName(node.source.displayID) or node.name or '')
    slot.Placeholder:Show()
    slot.PlaceholderBg:Show()
end

-- Items naming this display, loaded here or not.
function resourceDisplay:FindLinks(displayID)
    local links = {}
    for id, node in pairs(data:GetNodes()) do
        if self:IsLinked(node) and node.source.displayID == displayID then
            links[#links + 1] = id
        end
    end
    table.sort(links)
    return links
end

------------------------------------------------------------
-- Options navigation

function resourceDisplay:OpenNode(nodeID)
    optionsController:SetSelectedModule(cdm():GetName())
    optionsFields:SetItemID(nodeID)
end

function resourceDisplay:OpenDisplay(displayID)
    optionsController:SetSelectedModule(rdCore:GetName())
    optionsFields:SetItemID(displayID)
end

local function groupPath(id)
    local names = {}
    local seen = {}
    local node = data:GetNode(id)
    while node and not seen[node] do
        seen[node] = true
        table.insert(names, 1, node.name or '')
        node = data:GetParent(node)
    end
    return table.concat(names, ' / ')
end

-- Groups loaded on this character that can hold a display (Aura Rows only show buffs and debuffs).
function resourceDisplay:GetGroupChoices()
    local choices = {}
    for id, node in pairs(data:GetNodes()) do
        if node.kind == 'group' and data:IsOwnedHere(id) and not layout:IsAuraRow(node) then
            choices[#choices + 1] = { id = id, label = groupPath(id) }
        end
    end
    table.sort(choices, function(a, b) return a.label < b.label end)
    return choices
end

function resourceDisplay:AddToGroup(displayID, groupID)
    local group = data:GetNode(groupID)
    local _, node = data:Create('item', groupID)
    node.source.type = self.SOURCE
    node.source.displayID = displayID
    node.name = self:GetDisplayName(displayID) or node.name
    if group.layout.mode == 'custom' then
        node.line = data:LastLine(groupID)
    end
    cdm():Rebuild()
end

function resourceDisplay:ShowGroupMenu(anchor, displayID, onAdded)
    local entries = {}
    for _, choice in ipairs(self:GetGroupChoices()) do
        entries[#entries + 1] = {
            text = choice.label,
            onClick = function()
                resourceDisplay:AddToGroup(displayID, choice.id)
                onAdded()
            end,
        }
    end
    if #entries == 0 then
        entries[1] = { text = L['No Cooldown Manager groups on this character'], isHeader = true }
    end
    EXUI.EXFrames:GetFrame('list-menu-frame'):ToggleAt(anchor, entries, 'drawer')
end
