---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

---@class EXUICDMData
local data = EXUI:GetModule('cdm-data')

---@class EXUICDMDefaults
local defaults = EXUI:GetModule('cdm-defaults')

---@class EXUICDMSources
local sources = EXUI:GetModule('cdm-sources')

---@class EXUICDMNodeOptions
local nodeOptions = EXUI:GetModule('cdm-node-options')

---@class EXUICDMModule
local cdm = EXUI:GetModule('cdm')

---@class EXUIShare
local share = EXUI:GetModule('share')

---@class EXUICDMPrefill
local prefill = EXUI:GetModule('cdm-prefill')

---@class EXUICDMOptionsBuilder
local B = EXUI:GetModule('cdm-options-builder')

---@class EXUIData
local profileData = EXUI:GetModule('data')

---@class EXUISkins
local skins = EXUI:GetModule('skins')

---@class EXUICDMBridge
local bridge = EXUI:GetModule('cdm-bridge')

---@class EXUICDMResourceDisplay
local resourceDisplay = EXUI:GetModule('cdm-resource-display')

---@class EXUICDMConditions
local conditions = EXUI:GetModule('cdm-conditions')

local EXFrames = EXUI.EXFrames
local L = EXUI.L

cdm.useTabs = false
cdm.useSplitView = true
cdm.useInnerTabs = true
cdm.splitViewItemStyle = 'advanced'

local SOURCE_LABELS = { spell = 'Spell', item = 'Item' }

local function sourceLabel(source)
    if source.type == 'equipment' then
        return sources:GetSlotLabel(source.slot)
    elseif source.type == 'aura' then
        return source.filter == 'HARMFUL' and 'Debuff' or 'Buff'
    elseif source.type == resourceDisplay.SOURCE then
        return 'Resource Display'
    end
    return SOURCE_LABELS[source.type]
end

-- New nodes only go inside the selection when it loads here; otherwise they start a top-level node of this character.
local function selectedParentID()
    local current = optionsFields.currItemID
    if not data:GetNode(current) or not data:IsOwnedHere(current) then
        return nil
    end
    if data:IsGroup(current) then
        return current
    end
    return data:GetParentID(data:GetNode(current))
end

local OTHER_GROUP_ID = '__otherCharacters'

-- Top-level nodes split into: this character/class, shared across all characters, and other owners.
local function rootSections()
    local here = { roots = {} }
    local shared = { roots = {} }
    local others, byKey = {}, {}
    for _, child in ipairs(data:GetChildren(nil)) do
        local scope = child.node.scope
        if not scope or scope.mode == 'all' then
            shared.roots[#shared.roots + 1] = child
        elseif data:ScopeMatches(scope) then
            here.roots[#here.roots + 1] = child
        else
            local key = tostring(scope.mode) .. ':' .. tostring(scope.mode == 'class' and scope.class or scope.owner)
            if not byKey[key] then
                local label = data:GetScopeLabel(scope)
                byKey[key] = { label = scope.mode == 'class' and ('Class: ' .. label) or label, roots = {} }
                others[#others + 1] = byKey[key]
            end
            table.insert(byKey[key].roots, child)
        end
    end
    table.sort(others, function(a, b) return a.label < b.label end)
    return here, shared, others
end

local function displayedRoots()
    local here, shared = rootSections()
    local roots = {}
    for _, section in ipairs({ here, shared }) do
        for _, child in ipairs(section.roots) do
            roots[#roots + 1] = child
        end
    end
    return roots
end


function cdm:CreateNode(kind, parentID)
    local id = data:Create(kind, parentID)
    self:SelectCreated(id)
    return id
end

function cdm:CopyToCharacter(id)
    local newID = data:CopyToCharacter(id)
    if newID then
        self:SelectCreated(newID)
    end
    return newID
end

function cdm:AssignToCharacter(id)
    local rootID = data:GetRootID(id)
    if not rootID then
        return
    end
    data:AssignToCharacter(rootID)
    self:Refresh()
    optionsFields:Refresh()
    optionsFields:SetItemID(id)
end

function cdm:MakeShared(id)
    local rootID = data:GetRootID(id)
    if not rootID then
        return
    end
    data:SetScopeMode(rootID, 'all')
    self:Refresh()
    if not data:GetNode(optionsFields.currItemID) then
        optionsFields.currItemID = nil
        optionsFields:Refresh()
        return
    end
    optionsFields:RefreshItemList()
    optionsFields:RefreshOptions()
end

local function enableHideBlizzard()
    local db = profileData:GetDataByKey('skins')
    if type(db) ~= 'table' then
        db = skins:GetDefaultSkins()
    end
    db.CooldownViewer = true
    profileData:SetDataByKey('skins', db)
    bridge:SetForceHidden(true)
end

function cdm:OfferHideBlizzard()
    if profileData.data.cdmHidePromptDismissed or profileData:GetDataByKey('skinsEnabled') == false
        or skins:IsEnabled('CooldownViewer') then
        return
    end
    if not self.hideBlizzardDialog then
        local dialog = EXFrames:GetFrame('dialog-frame'):Create()
        dialog:SetButtons({
            {
                text = L['Hide It'],
                onClick = function()
                    dialog:HideDialog()
                    enableHideBlizzard()
                end,
            },
            {
                text = L['Keep Showing'],
                onClick = function()
                    dialog:HideDialog()
                    profileData.data.cdmHidePromptDismissed = true
                end,
                color = EXFrames.Theme.faded,
            },
        })
        dialog:SetTitle(L['Hide Cooldown Manager'])
        dialog:SetText(L['Blizzard\'s Cooldown Manager can still show up next to yours. Hide it? It keeps running in the background, so your cooldowns keep working. You can change this later under General > Skins > Hide Cooldown Manager.'])
        self.hideBlizzardDialog = dialog
    end
    self.hideBlizzardDialog:ShowDialog()
end

function cdm:SelectCreated(id)
    self:Refresh()
    optionsFields:Refresh()
    if id then
        optionsFields:SelectNewItem(id)
        self:OfferHideBlizzard()
    end
end

cdm.splitViewExtraButton = {
    actions = {
        {
            icon = 'plus',
            text = 'Create',
            onClick = function()
                cdm:CreateNode('item', selectedParentID())
            end,
        },
        share:ImportAction('cdm'),
        {
            icon = 'folderPlus',
            align = 'right',
            tooltip = 'Create Group',
            onClick = function(button)
                EXUI.EXFrames:GetFrame('list-menu-frame'):ToggleAt(button, {
                    {
                        text = 'Empty Group',
                        onClick = function()
                            cdm:CreateNode('group', selectedParentID())
                        end,
                    },
                    { isDivider = true },
                    { text = 'From Cooldown Manager', isHeader = true },
                    {
                        text = 'Current Setup',
                        onClick = function()
                            cdm:SelectCreated(prefill:CreateGroups(true))
                        end,
                    },
                    {
                        text = 'Blizzard Default',
                        onClick = function()
                            cdm:SelectCreated(prefill:CreateGroups(false))
                        end,
                    },
                }, 'drawer')
            end,
        },
        {
            icon = 'lock',
            align = 'right',
            tooltip = 'Unlock',
            onClick = function(button)
                local splitView = optionsFields.splitView
                if not splitView or not splitView.SetReorderEnabled then
                    return
                end
                local enabled = not splitView:IsReorderEnabled()
                splitView:SetReorderEnabled(enabled)
                button:SetIcon(enabled and 'unlock' or 'lock')
                button:SetTooltip(enabled and 'Lock' or 'Unlock')
            end,
        },
    },
}

-- The list index of a top-level node counts every section, so it is applied to the displayed order.
-- A node dropped among another section's rows stays in its own section.
function cdm:Reorder(id, _, parentID, index)
    if parentID == OTHER_GROUP_ID or not data:IsOwnedHere(id) or (parentID and not data:IsOwnedHere(parentID)) then
        optionsFields:RefreshItemList()
        return
    end
    if data:Reorder(id, parentID, index) then
        if not data:GetParentID(data:GetNode(id)) then
            local roots = {}
            for _, child in ipairs(displayedRoots()) do
                if child.id ~= id then
                    roots[#roots + 1] = child.node
                end
            end
            table.insert(roots, math.max(1, math.min(index or (#roots + 1), #roots + 1)), data:GetNode(id))
            for order, node in ipairs(roots) do
                node.order = order
            end
        end
        self:Refresh()
    end
    optionsFields:RefreshItemList()
end

local function deleteNode(id)
    data:Delete(id)
    cdm:Refresh()
    -- The selection may have been inside the deleted group.
    if not data:GetNode(optionsFields.currItemID) then
        optionsFields.currItemID = nil
    end
    optionsFields:Refresh()
end

local function isRoot(id)
    local node = data:GetNode(id)
    return node ~= nil and not data:GetParentID(node)
end

function cdm:HasConditions(id)
    local node = data:GetNode(id)
    return conditions:CanHaveConditions(node) and #(node.conditions or {}) > 0
end

function cdm:CanPasteConditions(targetID)
    local sourceID = self.copiedConditionsID
    if not sourceID or sourceID == targetID then
        return false
    end
    local target = data:GetNode(targetID)
    return conditions:CanHaveConditions(target) and self:HasConditions(sourceID)
end

function cdm:CopyConditions(sourceID, targetID, append)
    if not sourceID or not targetID or sourceID == targetID then
        return false
    end
    local source = data:GetNode(sourceID)
    local target = data:GetNode(targetID)
    if not conditions:CopyRules(source, target, append) then
        return false
    end
    self:Refresh()
    optionsFields:InvalidateFieldCache()
    optionsFields:RefreshFields()
    return true
end

function cdm:GetConditionCopyOptions(targetID)
    local options = {}
    local order = 0
    local seen = {}

    local function visit(id, node, groupLabel)
        if seen[id] or not node then
            return
        end
        seen[id] = true
        local name = node.name or id
        if node.kind == 'group' then
            for _, child in ipairs(data:GetChildren(id)) do
                visit(child.id, child.node, name)
            end
        elseif id ~= targetID and self:HasConditions(id) then
            order = order + 1
            options[id] = {
                label = groupLabel and string.format('%s / %s', groupLabel, name) or name,
                order = order,
            }
        end
    end

    local here, shared, others = rootSections()
    for _, child in ipairs(here.roots) do
        visit(child.id, child.node)
    end
    for _, child in ipairs(shared.roots) do
        visit(child.id, child.node)
    end
    for _, section in ipairs(others) do
        for _, child in ipairs(section.roots) do
            visit(child.id, child.node)
        end
    end

    return options
end

local function conditionCopyMenu(resolveID)
    return {
        {
            label = L['Copy Conditions'],
            isVisible = function(ctxID)
                return cdm:HasConditions(resolveID and resolveID(ctxID) or ctxID)
            end,
            onClick = function(ctxID)
                cdm.copiedConditionsID = resolveID and resolveID(ctxID) or ctxID
            end,
        },
        {
            getLabel = function()
                local source = data:GetNode(cdm.copiedConditionsID)
                return L['Paste Conditions from %s']:format(source and source.name or '')
            end,
            isVisible = function(ctxID)
                return cdm:CanPasteConditions(resolveID and resolveID(ctxID) or ctxID)
            end,
            onClick = function(ctxID)
                cdm:CopyConditions(cdm.copiedConditionsID, resolveID and resolveID(ctxID) or ctxID, false)
            end,
        },
    }
end

function cdm:ContextMenu(kind)
    local menu = { share:ExportMenuItem('cdm', kind) }
    menu[#menu + 1] = {
        label = 'Copy to This Character',
        color = { 2 / 255, 145 / 255, 227 / 255, 1 },
        isVisible = function(id)
            return isRoot(id) and not data:IsOwnedHere(id)
        end,
        onClick = function(id)
            cdm:CopyToCharacter(id)
        end,
    }
    menu[#menu + 1] = {
        label = 'Move Here',
        isVisible = function(id)
            return isRoot(id) and not data:IsOwnedHere(id)
        end,
        onClick = function(id)
            cdm:AssignToCharacter(id)
        end,
    }
    menu[#menu + 1] = {
        label = 'Make Shared',
        isVisible = function(id)
            return isRoot(id) and not data:IsShared(id)
        end,
        onClick = function(id)
            cdm:MakeShared(id)
        end,
    }
    if kind == 'item' then
        for _, entry in ipairs(conditionCopyMenu()) do
            menu[#menu + 1] = entry
        end
        menu[#menu + 1] = {
            label = 'Duplicate',
            color = { 2 / 255, 145 / 255, 227 / 255, 1 },
            onClick = function(id)
                local newID = data:Duplicate(id)
                if newID then
                    cdm:Refresh()
                    optionsFields:Refresh()
                    optionsFields:SetItemID(newID)
                end
            end,
        }
    end
    menu[#menu + 1] = {
        label = 'Delete',
        color = EXUI.EXFrames.Theme.danger,
        onClick = deleteNode,
    }
    return menu
end

local function listIcon(node)
    if node.kind == 'group' then
        return node.icon or defaults.GROUP_ICON
    end
    if resourceDisplay:IsLinked(node) then
        return resourceDisplay:GetListIcon(node.source.displayID)
    end
    return (sources:GetTexture(node.source))
end

function cdm:GetSplitViewItems()
    local items = {}
    local seen = {}

    local emit
    local function emitChild(child, parentID, depth)
        local id, node = child.id, child.node
        if seen[id] then
            return
        end
        seen[id] = true
        local icon, iconDecorator = listIcon(node)
        local row = {
            ID = id,
            label = node.name or id,
            icon = icon,
            iconDecorator = iconDecorator,
            depth = depth,
            parentID = parentID,
            contextMenuItems = self:ContextMenu(node.kind),
        }
        if node.kind == 'group' then
            row.type = 'group'
            row.selectable = true
        else
            row.sublabel = sourceLabel(node.source)
        end
        if not data:IsEnabled(id) or not data:ScopeLoadsHere(id) then
            row.statusIcon = 'inactive'
        elseif select(2, self:GetAuraRowIssue(id)) then
            row.statusIcon = 'warning'
        end
        items[#items + 1] = row
        if node.kind == 'group' then
            emit(id, depth + 1)
        end
    end

    emit = function(parentID, depth)
        for _, child in ipairs(data:GetChildren(parentID)) do
            emitChild(child, parentID, depth)
        end
    end

    local here, shared, others = rootSections()
    local showSections = (#shared.roots > 0) or (#others > 0)
    if showSections and #here.roots > 0 then
        items[#items + 1] = { type = 'category', label = L['This Character'], spacingAbove = 4 }
    end
    for _, child in ipairs(here.roots) do
        emitChild(child, nil, 0)
    end
    if #shared.roots > 0 then
        items[#items + 1] = {
            type = 'category',
            label = L['Shared'],
            spacingAbove = #here.roots > 0 and 8 or 4,
        }
        for _, child in ipairs(shared.roots) do
            emitChild(child, nil, 0)
        end
    end
    if #others > 0 then
        items[#items + 1] = {
            type = 'group',
            ID = OTHER_GROUP_ID,
            label = L['Other Characters'],
            selectable = false,
            spacingAbove = (#here.roots > 0 or #shared.roots > 0) and 16 or 4,
        }
        for _, section in ipairs(others) do
            items[#items + 1] = {
                type = 'category',
                label = section.label,
                parentID = OTHER_GROUP_ID,
                spacingAbove = 4,
            }
            for _, child in ipairs(section.roots) do
                emitChild(child, OTHER_GROUP_ID, 1)
            end
        end
    end
    return items
end

-- Opens on the first node loaded here, never on another character's; without one the empty state shows.
function cdm:GetDefaultItemID(items)
    local activeGroup, ownedItem, ownedGroup
    for _, item in ipairs(items) do
        if item.type ~= 'category' and item.ID ~= OTHER_GROUP_ID and data:IsOwnedHere(item.ID) then
            local loads = data:ScopeLoadsHere(item.ID)
            if item.type ~= 'group' then
                if loads then
                    return item.ID
                end
                ownedItem = ownedItem or item.ID
            else
                if loads then
                    activeGroup = activeGroup or item.ID
                end
                ownedGroup = ownedGroup or item.ID
            end
        end
    end
    return activeGroup or ownedItem or ownedGroup
end

function cdm:GetSectionTabs(id)
    local node = data:GetNode(id)
    if not node then
        return {}
    end
    if node.kind == 'group' then
        return {
            { ID = 'general', label = 'General' },
            { ID = 'layout', label = 'Layout' },
            { ID = 'appearance', label = 'Appearance' },
            { ID = 'texts', label = 'Texts' },
            { ID = 'load', label = 'Load' },
        }
    end
    if node.source.type == 'resourceDisplay' then
        return {
            { ID = 'general', label = 'General' },
            { ID = 'load', label = 'Load' },
        }
    end
    local tabs = {
        { ID = 'general', label = 'General' },
        { ID = 'appearance', label = 'Appearance' },
        { ID = 'texts', label = 'Texts' },
    }
    if node.source.type ~= 'aura' then
        tabs[#tabs + 1] = { ID = 'linked', label = 'Linked Auras' }
    end
    tabs[#tabs + 1] = {
        ID = 'conditions',
        label = 'Conditions',
        contextMenuItems = conditionCopyMenu(function() return id end),
    }
    tabs[#tabs + 1] = { ID = 'load', label = 'Load' }
    return tabs
end

local function emptyFields()
    local fields = {
        B:Title('Cooldown Manager'),
        B:Description('Nothing is set up for this character yet.'),
        B:Button('emptyCreate', 'Create Cooldown', function() cdm:CreateNode('item') end),
        B:Button('emptyGroup', 'Create Group', function() cdm:CreateNode('group') end),
        B:Button('emptyCurrent', 'From Cooldown Manager', function()
            cdm:SelectCreated(prefill:CreateGroups(true))
        end),
        B:Button('emptyDefault', 'From Blizzard Default', function()
            cdm:SelectCreated(prefill:CreateGroups(false))
        end),
    }
    local _, _, others = rootSections()
    if #others > 0 then
        fields[#fields + 1] = B:Description('Groups from other characters are under Other Characters in the list. Open one to copy, move, or share it.')
    end
    return fields
end

function cdm:GetOptions(tabID, id)
    local node = data:GetNode(id)
    if not node then
        return emptyFields()
    end
    local tab = tabID or 'general'
    if tab == 'general' then
        local fields = nodeOptions:GetOwnershipFields(id)
        EXUI.utils.append(fields, node.kind == 'group' and nodeOptions:GetGroupGeneral(id) or nodeOptions:GetItemGeneral(id))
        EXUI.utils.append(fields, nodeOptions:GetVisibilityFields(id))
        if node.kind == 'item' then
            EXUI.utils.append(fields, nodeOptions:GetPositionFields(id))
        end
        return fields
    elseif tab == 'layout' then
        return nodeOptions:GetLayoutFields(id)
    elseif tab == 'appearance' then
        return nodeOptions:GetAppearanceFields(id)
    elseif tab == 'texts' then
        return nodeOptions:GetTextFields(id)
    elseif tab == 'linked' then
        return nodeOptions:GetLinkedAuraFields(id)
    elseif tab == 'conditions' then
        return EXUI:GetModule('cdm-condition-options'):GetFields(id)
    elseif tab == 'load' then
        return nodeOptions:GetLoadFields(id)
    end
    return {}
end

local function nodeOfKind(id, kind)
    local node = data:GetNode(id)
    return node and node.kind == kind and node or nil
end

local function eachOfKind(kind, callback)
    for id, node in pairs(data:GetNodes()) do
        if node.kind == kind then
            callback(id, node)
        end
    end
end

-- Imported nodes belong to whoever imports them; scope is only kept on top-level nodes.
local function insertImported(id, node)
    node.scope = not node.parentID and data:BuildScope('character') or nil
    if not node.parentID then
        node.line = nil
    end
    data:Insert(id, node)
end

share:Register({
    id = 'cdm',
    parentKey = 'parentID',
    idLength = 10,
    getGroup = function(id) return nodeOfKind(id, 'group') end,
    getItem = function(id) return nodeOfKind(id, 'item') end,
    eachGroup = function(callback) eachOfKind('group', callback) end,
    eachItem = function(callback) eachOfKind('item', callback) end,
    nextOrder = function(parentID) return data:NextOrder(parentID) end,
    addGroup = insertImported,
    addItem = insertImported,
    convert = function(payload)
        return EXUI:GetModule('cdm-migration'):ConvertSharePayload(payload)
    end,
    finish = function(selectID)
        cdm:Refresh()
        optionsFields:Refresh()
        optionsFields:SetItemID(selectID)
    end,
})
