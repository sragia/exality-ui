---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUIData
local profileData = EXUI:GetModule('data')

---@class EXUICDMDefaults
local defaults = EXUI:GetModule('cdm-defaults')

---@class EXUICDMData
local data = EXUI:GetModule('cdm-data')

local DB_KEY = 'cdm'

function data:GetDB()
    local db = profileData:GetDataByKey(DB_KEY)
    if not db.nodes then
        db.nodes = {}
        profileData:SetDataByKey(DB_KEY, db)
    end
    if db.__version ~= defaults.SCHEMA_VERSION then
        for _, node in pairs(db.nodes) do
            defaults:MergeNode(node)
            -- "Last Seconds" moved to Conditions rules.
            if node.visibility.cooldownState == 'threshold' then
                node.visibility.cooldownState = 'any'
            end
        end
        db.__version = defaults.SCHEMA_VERSION
    end
    return db
end

function data:GetModuleValue(key)
    return self:GetDB()['__' .. key]
end

function data:SetModuleValue(key, value)
    self:GetDB()['__' .. key] = value
end

function data:GetNodes()
    return self:GetDB().nodes
end

function data:GetNode(id)
    return id and self:GetNodes()[id]
end

function data:IsGroup(id)
    local node = self:GetNode(id)
    return node ~= nil and node.kind == 'group'
end

function data:EachItem(callback)
    for id, node in pairs(self:GetNodes()) do
        if node.kind == 'item' then
            callback(id, node)
        end
    end
end

function data:GetParentID(node)
    local parentID = node and node.parentID
    if parentID and self:IsGroup(parentID) then
        return parentID
    end
    return nil
end

function data:GetParent(node)
    return self:GetNode(self:GetParentID(node))
end

function data:GetRoot(id)
    local seen = {}
    local node = self:GetNode(id)
    while node and not seen[node] do
        seen[node] = true
        local parent = self:GetParent(node)
        if not parent then
            return node
        end
        node = parent
    end
    return node
end

function data:GetRootID(id)
    local seen = {}
    while self:GetNode(id) and not seen[id] do
        seen[id] = true
        local parentID = self:GetParentID(self:GetNode(id))
        if not parentID then
            return id
        end
        id = parentID
    end
    return nil
end

function data:Contains(ancestorID, id)
    local seen = {}
    while id and not seen[id] do
        if id == ancestorID then
            return true
        end
        seen[id] = true
        id = self:GetParentID(self:GetNode(id))
    end
    return false
end

------------------------------------------------------------
-- Scope

local USE_TALENT_GROUPS = EXUI.IsForever() and C_SpecializationInfo ~= nil
    and C_SpecializationInfo.GetActiveSpecGroup ~= nil
local SUPPORTS_SPEC_SCOPE = EXUI.IsRetail() or USE_TALENT_GROUPS

function data:SupportsSpecScope()
    return SUPPORTS_SPEC_SCOPE
end

function data:GetActiveSpecInfo()
    if USE_TALENT_GROUPS then
        local group = C_SpecializationInfo.GetActiveSpecGroup()
        local name = group == 1 and DUAL_SPEC_PRIMARY or group == 2 and DUAL_SPEC_SECONDARY
        return group, name or tostring(group), nil
    end
    if not EXUI.IsRetail() or not C_SpecializationInfo or not C_SpecializationInfo.GetSpecialization then
        return nil
    end
    local index = C_SpecializationInfo.GetSpecialization()
    if not index then
        return nil
    end
    local specID, specName, _, icon = C_SpecializationInfo.GetSpecializationInfo(index)
    if not specID or specID == 0 then
        return nil
    end
    return specID, specName, icon
end

function data:GetActiveSpecID()
    return (self:GetActiveSpecInfo())
end

function data:GetClassSpecs()
    local specs = {}
    if USE_TALENT_GROUPS then
        specs[1] = { id = 1, name = DUAL_SPEC_PRIMARY or 'Primary' }
        specs[2] = { id = 2, name = DUAL_SPEC_SECONDARY or 'Secondary' }
        return specs
    end
    if not EXUI.IsRetail() or not C_SpecializationInfo then
        return specs
    end
    local classID = select(3, UnitClass('player'))
    for index = 1, C_SpecializationInfo.GetNumSpecializationsForClassID(classID) do
        local specID, specName, _, icon = C_SpecializationInfo.GetSpecializationInfo(index)
        if specID and specID ~= 0 then
            specs[#specs + 1] = { id = specID, name = specName, icon = icon }
        end
    end
    return specs
end

function data:IsSpecInCurrentClass(specID)
    if not specID then
        return false
    end
    for _, spec in ipairs(self:GetClassSpecs()) do
        if spec.id == specID then
            return true
        end
    end
    return false
end

function data:GetSpecName(specID)
    if not specID then
        return nil
    end
    if USE_TALENT_GROUPS then
        return (specID == 1 and DUAL_SPEC_PRIMARY) or (specID == 2 and DUAL_SPEC_SECONDARY) or tostring(specID)
    end
    local getter = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfoByID) or GetSpecializationInfoByID
    if getter then
        local _, name = getter(specID)
        if name then
            return name
        end
    end
    return nil
end

function data:GetScopeSpecOptions()
    local options = { all = { label = 'All Specs', order = 0 } }
    for index, spec in ipairs(self:GetClassSpecs()) do
        options[tostring(spec.id)] = { label = spec.name, order = index }
    end
    return options
end

function data:GetCharacterKey()
    if self.characterKey then
        return self.characterKey
    end
    local name, suffix = UnitNameUnmodified('player')
    if EXUI.IsForever() then
        self.characterKey = suffix and suffix ~= '' and (name .. ' ' .. suffix) or name
    else
        local realm = GetNormalizedRealmName()
        if not realm then
            return name
        end
        self.characterKey = name .. '-' .. realm
    end
    return self.characterKey
end

function data:BuildScope(mode, specID)
    mode = mode or 'character'
    if mode == 'all' then
        return { mode = 'all' }
    end
    local _, classFile = UnitClass('player')
    return {
        mode = mode,
        owner = mode == 'character' and self:GetCharacterKey() or nil,
        class = classFile,
        specID = specID,
    }
end

function data:ScopeMatches(scope)
    if not scope or scope.mode == 'all' then
        return true
    end
    if scope.mode == 'class' then
        local _, classFile = UnitClass('player')
        return scope.class == classFile
    end
    return scope.owner == self:GetCharacterKey()
end

function data:ScopeMatchesSpec(scope)
    if not scope or scope.mode == 'all' or not scope.specID or not self:SupportsSpecScope() then
        return true
    end
    return scope.specID == self:GetActiveSpecID()
end

function data:IsOwnedHere(id)
    local root = self:GetRoot(id)
    return root ~= nil and self:ScopeMatches(root.scope)
end

function data:IsShared(id)
    local root = self:GetRoot(id)
    local scope = root and root.scope
    return root ~= nil and (not scope or scope.mode == 'all')
end

function data:ScopeLoadsHere(id)
    local root = self:GetRoot(id)
    return root ~= nil and self:ScopeMatches(root.scope) and self:ScopeMatchesSpec(root.scope)
end

function data:GetScope(id)
    local root = self:GetRoot(id)
    return root and root.scope
end

function data:GetScopeLabel(scope)
    if scope and scope.mode == 'class' then
        return LOCALIZED_CLASS_NAMES_MALE[scope.class] or scope.class or '?'
    elseif scope and scope.mode == 'character' then
        return scope.owner or '?'
    end
    return 'All Characters'
end

function data:GetScopeSpecLabel(scope)
    if not scope or scope.mode == 'all' or not scope.specID then
        return nil
    end
    return self:GetSpecName(scope.specID)
end

function data:SetScopeMode(id, mode)
    local root = self:GetRoot(id)
    if not root then
        return
    end
    if mode == 'all' then
        root.scope = { mode = 'all' }
        return
    end
    local existing = root.scope
    local specID = existing and existing.specID
    if specID and not self:IsSpecInCurrentClass(specID) then
        specID = nil
    end
    root.scope = self:BuildScope(mode, specID)
end

function data:SetScopeSpec(id, specID)
    local root = self:GetRoot(id)
    if not root or not root.scope or root.scope.mode == 'all' then
        return
    end
    root.scope.specID = specID
end

function data:AssignToCharacter(id)
    local root = self:GetRoot(id)
    if not root then
        return
    end
    local existing = root.scope
    local specID = existing and existing.specID
    if specID and not self:IsSpecInCurrentClass(specID) then
        specID = nil
    end
    root.scope = self:BuildScope('character', specID)
end

------------------------------------------------------------
-- Enable state and appearance inheritance

function data:IsEnabled(id)
    local seen = {}
    local node = self:GetNode(id)
    while node and not seen[node] do
        seen[node] = true
        if node.enable == false then
            return false
        end
        node = self:GetParent(node)
    end
    return true
end

function data:InheritsFrom(node, section)
    local parent = self:GetParent(node)
    if not parent or node.kind == 'group' then
        return nil
    end
    if node.override and node.override[section] then
        return nil
    end
    return parent
end

local function dispelColor(spellIDs)
    local displayInfo = AuraUtil.GetDebuffDisplayInfoTable()
    for _, spellID in ipairs(spellIDs) do
        local dispelTypeID = C_Spell.GetSpellDispelType(spellID)
        if dispelTypeID then
            local _, invariantName = C_Spell.GetSpellDispelTypeInfo(dispelTypeID)
            local info = invariantName ~= 'None' and displayInfo[invariantName]
            if info then
                return info.color
            end
        end
    end
end

-- Aura items can take their border color from the aura's dispel type; the stored look stays untouched.
local function withDispelBorder(node, look)
    if not look.dispelBorder or not EXUI.IsRetail() or node.source.type ~= 'aura' then
        return look
    end
    local color = dispelColor(node.source.spellIDs or {})
    if not color then
        return look
    end
    local copy = CopyTable(look, true)
    copy.borderColor = { r = color.r, g = color.g, b = color.b, a = look.borderColor.a }
    return copy
end

function data:ResolveIcon(node, forDisplay)
    local resolved = {}
    local look = node.iconAppearance
    local inheritLook = self:InheritsFrom(node, 'icon')
    local inheritSize = self:InheritsFrom(node, 'size')
    for key, value in pairs(look) do
        resolved[key] = value
    end
    if inheritLook then
        for key, value in pairs(inheritLook.iconAppearance) do
            if key ~= 'width' and key ~= 'height' then
                resolved[key] = value
            end
        end
    end
    if inheritSize then
        resolved.width = inheritSize.iconAppearance.width
        resolved.height = inheritSize.iconAppearance.height
    end
    return forDisplay and withDispelBorder(node, resolved) or resolved
end

function data:ResolveBar(node, forDisplay)
    local parent = self:InheritsFrom(node, 'bar')
    local look = parent and parent.barAppearance or node.barAppearance
    return forDisplay and withDispelBorder(node, look) or look
end

function data:ResolveFade(node)
    local parent = self:InheritsFrom(node, 'fade')
    return parent and parent.fade or node.fade
end

function data:ResolveTexts(node)
    local parent = self:InheritsFrom(node, 'texts')
    return parent and parent.texts or node.texts
end

------------------------------------------------------------
-- Ordering

local function compareOrder(a, b)
    local aOrder = a.node.order or math.huge
    local bOrder = b.node.order or math.huge
    if aOrder ~= bOrder then
        return aOrder < bOrder
    end
    local aTime = a.node.createdAt or 0
    local bTime = b.node.createdAt or 0
    if aTime ~= bTime then
        return aTime < bTime
    end
    return a.id < b.id
end

function data:GetChildren(parentID, skipID)
    local children = {}
    for id, node in pairs(self:GetNodes()) do
        if id ~= skipID and self:GetParentID(node) == parentID then
            children[#children + 1] = { id = id, node = node }
        end
    end
    table.sort(children, compareOrder)
    return children
end

-- GetChildren for every group at once: groupID -> children in order. The lists are shared, read only.
function data:GetChildIndex()
    local index = {}
    for id, node in pairs(self:GetNodes()) do
        local parentID = self:GetParentID(node)
        if parentID then
            index[parentID] = index[parentID] or {}
            table.insert(index[parentID], { id = id, node = node })
        end
    end
    for _, children in pairs(index) do
        table.sort(children, compareOrder)
    end
    return index
end

local function writeOrder(children)
    for index, child in ipairs(children) do
        child.node.order = index
    end
end

function data:NextOrder(parentID)
    local children = self:GetChildren(parentID)
    writeOrder(children)
    return #children + 1
end

------------------------------------------------------------
-- CRUD

function data:Create(kind, parentID)
    if parentID and not self:IsGroup(parentID) then
        parentID = nil
    end
    local id = EXUI.utils.generateRandomString(10)
    local node = defaults:BuildNode(kind)
    node.parentID = parentID
    node.order = self:NextOrder(parentID)
    if not parentID then
        node.scope = self:BuildScope('character')
    end
    self:GetNodes()[id] = node
    return id, node
end

function data:Insert(id, node)
    defaults:MergeNode(node)
    self:GetNodes()[id] = node
end

-- Deleting a group deletes everything inside it.
function data:Delete(id)
    local nodes = self:GetNodes()
    if not nodes[id] then
        return
    end
    local children = self:GetChildren(id)
    nodes[id] = nil
    for _, child in ipairs(children) do
        self:Delete(child.id)
    end
end

function data:Duplicate(id)
    local node = self:GetNode(id)
    if not node or node.kind ~= 'item' then
        return nil
    end
    local parentID = self:GetParentID(node)
    local newID = EXUI.utils.generateRandomString(10)
    local copy = EXUI.utils.deepCloneTable(node)
    copy.name = (copy.name or 'Cooldown') .. ' (Copy)'
    copy.createdAt = time()
    if not parentID and not self:IsOwnedHere(id) then
        copy.scope = self:BuildScope('character')
    end
    copy.order = self:NextOrder(parentID)
    self:GetNodes()[newID] = copy
    return newID
end

local function copyTree(nodes, id, parentID)
    local newID = EXUI.utils.generateRandomString(10)
    local copy = EXUI.utils.deepCloneTable(nodes[id])
    copy.parentID = parentID
    copy.createdAt = time()
    for _, child in ipairs(data:GetChildren(id)) do
        copyTree(nodes, child.id, newID)
    end
    nodes[newID] = copy
    return newID, copy
end

-- Copies a top-level node and everything inside it as a new top-level node owned by this character.
function data:CopyToCharacter(id)
    local rootID = self:GetRootID(id)
    if not rootID then
        return nil
    end
    local existing = self:GetScope(rootID)
    local specID = existing and existing.specID
    if specID and not self:IsSpecInCurrentClass(specID) then
        specID = nil
    end
    local order = self:NextOrder(nil)
    local newID, copy = copyTree(self:GetNodes(), rootID, nil)
    copy.scope = self:BuildScope('character', specID)
    copy.order = order
    copy.line = nil
    return newID
end

-- Highest line used by a custom-layout group's children.
function data:LastLine(groupID)
    local last = 1
    for _, child in ipairs(self:GetChildren(groupID)) do
        last = math.max(last, child.node.line or 1)
    end
    return last
end

function data:Reorder(id, parentID, index)
    local node = self:GetNode(id)
    if not node or not self:IsOwnedHere(id) then
        return false
    end
    if parentID and (not self:IsGroup(parentID) or not self:IsOwnedHere(parentID)) then
        return false
    end
    if node.kind == 'group' and parentID and self:Contains(id, parentID) then
        return false
    end
    local oldParentID = self:GetParentID(node)
    if not parentID and oldParentID then
        local scope = self:GetScope(oldParentID)
        node.scope = scope and EXUI.utils.deepCloneTable(scope) or self:BuildScope('character')
    elseif parentID then
        node.scope = nil
    end
    if oldParentID ~= parentID then
        node.line = nil
    end
    node.parentID = parentID

    local siblings = self:GetChildren(parentID, id)
    index = math.max(1, math.min(math.floor(tonumber(index) or (#siblings + 1)), #siblings + 1))
    table.insert(siblings, index, { id = id, node = node })
    writeOrder(siblings)
    if oldParentID ~= parentID then
        writeOrder(self:GetChildren(oldParentID))
    end
    return true
end

------------------------------------------------------------
-- Path access: 'iconAppearance.width', 'source.spellID', ...

local function splitPath(path)
    return { strsplit('.', path) }
end

function data:GetValue(id, path)
    local value = self:GetNode(id)
    for _, key in ipairs(splitPath(path)) do
        if type(value) ~= 'table' then
            return nil
        end
        value = value[tonumber(key) or key]
    end
    return value
end

function data:SetValue(id, path, newValue)
    local target = self:GetNode(id)
    if not target then
        return
    end
    local keys = splitPath(path)
    for i = 1, #keys - 1 do
        local key = tonumber(keys[i]) or keys[i]
        if type(target[key]) ~= 'table' then
            target[key] = {}
        end
        target = target[key]
    end
    local last = keys[#keys]
    target[tonumber(last) or last] = newValue
end
