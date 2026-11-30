---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUICharacterFrameEquipmentPopout
local equipmentPopout = EXUI:GetModule('character-frame-equipment-popout')

-------------------

---@class EXUICharacterFrameEquipmentSlot
local equipmentSlot = EXUI:GetModule('character-frame-equipment-slot')

local SLOTNAME_BY_ID = {
    [1] = 'HEADSLOT',
    [2] = 'NECKSLOT',
    [3] = 'SHOULDERSLOT',
    [4] = 'SHIRTSLOT',
    [5] = 'CHESTSLOT',
    [6] = 'WAISTSLOT',
    [7] = 'LEGSSLOT',
    [8] = 'FEETSLOT',
    [9] = 'WRISTSLOT',
    [10] = 'HANDSSLOT',
    [11] = 'FINGER0SLOT',
    [12] = 'FINGER1SLOT',
    [13] = 'TRINKET0SLOT',
    [14] = 'TRINKET1SLOT',
    [15] = 'BACKSLOT',
    [16] = 'MAINHANDSLOT',
    [17] = 'SECONDARYHANDSLOT',
    [18] = 'RANGEDSLOT',
    [19] = 'TABARDSLOT',
    [0] = 'AMMOSLOT',
}

local BLIZZARD_SLOT_INFO_NAME = {
    [18] = 'RangedSlot',
    [0] = 'AmmoSlot',
}

local function LookupEmptyTexture(slotId)
    local token = SLOTNAME_BY_ID[slotId]
    if token then
        local ok, _, textureName = pcall(GetInventorySlotInfo, token)
        if ok and textureName then
            return textureName
        end
    end
    local infoName = BLIZZARD_SLOT_INFO_NAME[slotId]
    if infoName and C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo then
        local ok, _, textureName = pcall(C_PaperDollInfo.GetInventorySlotInfo, infoName)
        if ok and textureName then
            return textureName
        end
    end
end

-- Blizzard paper doll buttons (trusted PickupInventoryItem for oils/enchants)
local BLIZZARD_SLOT_BUTTONS = {
    [1] = 'CharacterHeadSlot',
    [2] = 'CharacterNeckSlot',
    [3] = 'CharacterShoulderSlot',
    [4] = 'CharacterShirtSlot',
    [5] = 'CharacterChestSlot',
    [6] = 'CharacterWaistSlot',
    [7] = 'CharacterLegsSlot',
    [8] = 'CharacterFeetSlot',
    [9] = 'CharacterWristSlot',
    [10] = 'CharacterHandsSlot',
    [11] = 'CharacterFinger0Slot',
    [12] = 'CharacterFinger1Slot',
    [13] = 'CharacterTrinket0Slot',
    [14] = 'CharacterTrinket1Slot',
    [15] = 'CharacterBackSlot',
    [16] = 'CharacterMainHandSlot',
    [17] = 'CharacterSecondaryHandSlot',
    [18] = 'CharacterRangedSlot',
    [19] = 'CharacterTabardSlot',
    [0] = 'CharacterAmmoSlot',
}

local autoEquipSlotIds = {
    1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 19
}

if EXUI.IsForever() then
    table.insert(autoEquipSlotIds, INVSLOT_RANGED)
    table.insert(autoEquipSlotIds, INVSLOT_AMMO)
end

local function CursorCanGoInSlot(slotId)
    local check = C_PaperDollInfo and C_PaperDollInfo.CursorCanGoInSlot
    if (not check) then
        return nil
    end
    return check(slotId)
end

local CD_Font = CreateFont('ExalityUI_EQUIPMENT_SLOT_CD_Font')
CD_Font:SetFont(EXUI.const.fonts.DEFAULT, 12, 'OUTLINE')

local EVENTS = {
    "PLAYER_EQUIPMENT_CHANGED",
    "CURSOR_CHANGED",
    "UPDATE_INVENTORY_ALERTS",
    "BAG_UPDATE_COOLDOWN",
    "ENCHANT_SPELL_COMPLETED",
    "SOCKET_INFO_SUCCESS",
}

local function RefreshSlotAfterItemChange(slot)
    EXUI.utils.InvalidateItemGemCache(GetInventoryItemLink('player', slot:GetID()))
    slot:Update()
    C_Timer.After(0, function()
        if not slot:IsShown() then
            return
        end
        EXUI.utils.InvalidateItemGemCache(GetInventoryItemLink('player', slot:GetID()))
        slot:Update()
    end)
end

local function ItemQuality(itemLocation, itemLink)
    if (C_Item.GetItemQuality and itemLocation) then
        local ok, quality = pcall(C_Item.GetItemQuality, itemLocation)
        if (ok and type(quality) == 'number') then
            return quality
        end
    end
    if (itemLink and C_Item.GetItemQualityByID) then
        local ok, quality = pcall(C_Item.GetItemQualityByID, itemLink)
        if (ok and type(quality) == 'number') then
            return quality
        end
    end
end

local function QualityBorder(quality)
    local borders = EXUI.const.textures.characterFrame.border
    local q = Enum and Enum.ItemQuality
    if (q and quality == q.Uncommon) then
        return borders.uncommon
    elseif (q and quality == q.Rare) then
        return borders.rare
    elseif (q and quality == q.Epic) then
        return borders.epic
    elseif (q and quality == q.Legendary) then
        return borders.legendary
    elseif (q and quality == q.Artifact) then
        return borders.supermax
    elseif (q and (quality == q.Heirloom or quality == q.WoWToken)) then
        return borders.rare
    end
    return borders.empty
end

equipmentSlot.QualityBorder = function(self, quality)
    return QualityBorder(quality)
end

equipmentSlot.SlotName = function(self, slotId)
    return _G[strupper(SLOTNAME_BY_ID[slotId] or '')]
end

equipmentSlot.GetItemColorAndBorder = function(self, ilvl)
    local result = EXUI.utils.getIlvlInfo(ilvl)
    return result.color, result.border
end

equipmentSlot.replacements = {
    ['Critical Strike'] = 'Crit',
    ["Agility"] = 'Agi',
    ['Stamina'] = 'Stam',
    ['Strength'] = 'Str',
    ['Waking Stats'] = 'Stats',
    ['Armor'] = 'Arm',
    ['Shadowflame Wreathe'] = 'Shadowflame',
    ['Regenerative Leech'] = 'Leech',
    ['Authority of the Depths'] = 'Depths',
    ["Scout's March"] = 'Speed',
    ['Chant of Winged Grace'] = 'Avoid',
    ['Crystalline Radiance'] = 'Primary Stat',
    ['Chant of Leeching Fangs'] = 'Leech',
    ['Mark of the Worldsoul'] = 'Primary Stat',
    ['Empowered Rune of Avoidance'] = 'Avoidance',
    ["Amirdrassil's Grace"] = 'Avoidance',
    ["Acuity of the Ren'dorei"] = 'Primary Stat',
    ["Silvermoon's Tenacity"] = 'Versatility',
    ["Shaladrassil's Roots"] = 'Leech + Stamina'
}

equipmentSlot.CreateGem = function(self, parent)
    local gem = CreateFrame('Frame', nil, parent)
    gem:SetSize(10, 10)
    gem:SetFrameLevel(parent.OverlayFrame:GetFrameLevel() + 10)

    local icon = gem:CreateTexture(nil, 'BACKGROUND')
    gem.Icon = icon
    icon:SetAllPoints()
    icon:SetTexture(EXUI.const.textures.characterFrame.gem.empty)

    local border = gem:CreateTexture(nil, 'OVERLAY')
    gem.Border = border
    border:SetPoint('TOPLEFT', -1, 1)
    border:SetPoint('BOTTOMRIGHT', 1, -1)
    border:SetTexture(EXUI.const.textures.characterFrame.gem.border)


    gem.SetIcon = function(self, icon)
        self.Icon:SetTexture(icon)
    end

    gem:SetScript('OnEnter', function(self)
        if (self.ItemLink) then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT");
            GameTooltip:SetHyperlink(self.ItemLink);
            GameTooltip:Show();
        end
    end)

    gem:SetScript('OnLeave', function(self)
        GameTooltip:Hide();
    end)

    return gem
end

equipmentSlot.BuildVisuals = function(self, slot, slotId, side, index)
    local textureName = LookupEmptyTexture(slotId)
    slot.emptyTexture = textureName

    -- Icon Texture
    local icon = slot:CreateTexture(nil, 'BACKGROUND')
    slot.Icon = icon
    icon:SetAllPoints()
    icon:SetTexture(textureName)

    -- Border is a rounded frame drawn 1px outside the slot. Clip the square icon to that inner shape.
    local iconMask = slot:CreateMaskTexture()
    iconMask:SetPoint('TOPLEFT', -1, 1)
    iconMask:SetPoint('BOTTOMRIGHT', 1, -1)
    iconMask:SetTexture(EXUI.const.textures.characterFrame.slotMask, 'CLAMPTOBLACKADDITIVE', 'CLAMPTOBLACKADDITIVE')
    icon:AddMaskTexture(iconMask)
    slot.IconMask = iconMask


    local overlayFrame = CreateFrame('Frame', nil, slot)
    overlayFrame:SetAllPoints()
    overlayFrame:SetFrameLevel(slot:GetFrameLevel() + 10)
    slot.OverlayFrame = overlayFrame

    -- Border
    local border = overlayFrame:CreateTexture(nil, 'OVERLAY')
    slot.Border = border
    border:SetPoint('TOPLEFT', -1, 1)
    border:SetPoint('BOTTOMRIGHT', 1, -1)
    border:SetTexture(EXUI.const.textures.characterFrame.border.empty)

    -- Ilvl Text
    local itemLevel = overlayFrame:CreateFontString(nil, 'OVERLAY')
    slot.ItemLevel = itemLevel
    itemLevel:SetFont(EXUI.const.fonts.DEFAULT, 12, 'OUTLINE')
    itemLevel:SetPoint('TOPRIGHT', -1, -3)
    itemLevel:SetJustifyH('RIGHT')
    itemLevel:SetText('')

    -- Highlight
    local highlight = overlayFrame:CreateTexture(nil, 'ARTWORK')
    slot.Highlight = highlight
    highlight:SetTexture(EXUI.const.textures.characterFrame.highlight)
    highlight:SetPoint('TOPLEFT', 1, -1)
    highlight:SetPoint('BOTTOMRIGHT', -1, 1)
    slot.Highlight.FadeIn = EXUI.utils.animation.fade(highlight, 0.2, 0, 1)
    slot.Highlight.FadeOut = EXUI.utils.animation.fade(highlight, 0.2, 1, 0)
    slot.Highlight.FadeOut:SetScript('OnFinished', function() slot.Highlight:SetAlpha(0) end)
    slot.Highlight:SetAlpha(0)

    -- Enchant Text
    local enchantText = overlayFrame:CreateFontString(nil, 'OVERLAY')
    slot.EnchantText = enchantText
    enchantText:SetFont(EXUI.const.fonts.DEFAULT, 10, 'OUTLINE')
    enchantText:SetVertexColor(48 / 255, 1, 0, 1)
    enchantText:SetText('')
    enchantText:SetWidth(100)

    if (side == 'LEFT') then
        enchantText:SetPoint('BOTTOMLEFT', overlayFrame, 'BOTTOMRIGHT', 5, 3)
        enchantText:SetJustifyH('LEFT')
    elseif (side == 'RIGHT') then
        enchantText:SetPoint('BOTTOMRIGHT', overlayFrame, 'BOTTOMLEFT', -5, 3)
        enchantText:SetJustifyH('RIGHT')
    elseif (side == 'BOTTOM') then -- Weapons
        if (index == 1) then
            enchantText:SetPoint('BOTTOMRIGHT', overlayFrame, 'BOTTOMLEFT', -5, 3)
            enchantText:SetJustifyH('RIGHT')
        elseif (EXUI.IsForever() and slotId == INVSLOT_OFFHAND) then
            -- Ranged/ammo slots sit to the right on Forever
            enchantText:SetPoint('TOPLEFT', overlayFrame, 'BOTTOMLEFT', 0, -5)
            enchantText:SetJustifyH('LEFT')
        else
            enchantText:SetPoint('BOTTOMLEFT', overlayFrame, 'BOTTOMRIGHT', 5, 3)
            enchantText:SetJustifyH('LEFT')
        end
    end

    slot.GemFrames = {}
    slot.AddGems = function(self, itemLink)
        self.pendingGemLink = itemLink

        for _, gem in ipairs_reverse(self.GemFrames) do
            gem:ClearAllPoints()
        end

        if (not itemLink) then
            for _, gem in ipairs(self.GemFrames) do
                gem:Hide()
                gem.ItemLink = nil
            end
            return
        end

        local prev = nil
        local gems = EXUI.utils.GetItemGems(itemLink, function()
            if self.pendingGemLink == itemLink then
                self:AddGems(itemLink)
            end
        end)
        local isOnlyOne = #gems == 1
        for index, gem in ipairs(gems) do
            if (not self.GemFrames[index]) then
                self.GemFrames[index] = equipmentSlot:CreateGem(self)
            end
            local f = self.GemFrames[index]
            f:Show()
            if (gem.name == 'Empty Slot') then
                f:SetIcon(EXUI.const.textures.characterFrame.gem.empty)
            else
                f:SetIcon(gem.icon)
            end
            f.ItemLink = gem.iLink
            if (isOnlyOne) then
                f:SetPoint('CENTER', self.OverlayFrame, 'LEFT', 0, 0)
            elseif (prev) then
                f:SetPoint('TOP', prev, 'BOTTOM', 0, -4)
            else
                f:SetPoint('CENTER', self.OverlayFrame, 'LEFT', 0, 7)
            end
            prev = f
        end

        for i = #gems + 1, #self.GemFrames do
            local f = self.GemFrames[i]
            f:Hide()
            f:ClearAllPoints()
            f.ItemLink = nil
        end
    end
end

---@param self EXUICharacterFrameEquipmentSlot
---@param slotId number
---@param side 'LEFT' | 'RIGHT' | 'BOTTOM'
---@param parent Frame
---@return Frame
equipmentSlot.Create = function(self, slotId, side, index, parent)
    local slot = CreateFrame('Button', nil, parent, 'SecureActionButtonTemplate')
    slot:SetSize(36, 36)
    slot:SetID(slotId)
    slot:SetAttribute('type2', 'item')
    slot:SetAttribute('item', slotId)
    slot:RegisterForDrag('LeftButton')
    -- Both up/down required for SecureActionButton actions to fire reliably
    slot:RegisterForClicks('LeftButtonUp', 'LeftButtonDown', 'RightButtonUp', 'RightButtonDown')
    slot.Side = side
    slot.Index = index
    slot.slotId = slotId

    equipmentSlot:BuildVisuals(slot, slotId, side, index)

    local cooldown = CreateFrame('Cooldown', nil, slot, 'CooldownFrameTemplate')
    slot.Cooldown = cooldown
    cooldown:SetAllPoints()
    cooldown:SetSwipeColor(0, 0, 0, 0.6)
    cooldown:SetDrawEdge(false)
    cooldown:SetCountdownFont('ExalityUI_EQUIPMENT_SLOT_CD_Font')
    slot.AnchorCooldownText = function(self)
        local countdown = self.Cooldown.GetCountdownFontString and self.Cooldown:GetCountdownFontString()
        if not countdown then
            return
        end
        countdown:ClearAllPoints()
        countdown:SetPoint('BOTTOMLEFT', self.Cooldown, 'BOTTOMLEFT', 4, 3)
        countdown:SetJustifyH('LEFT')
    end
    slot:AnchorCooldownText()

    -- Dim overlay for invalid enchant / temp-enchant targets (below Border OVERLAY)
    local itemContextOverlay = slot.OverlayFrame:CreateTexture(nil, 'ARTWORK', nil, 1)
    slot.ItemContextOverlay = itemContextOverlay
    itemContextOverlay:SetAllPoints(slot)
    itemContextOverlay:SetColorTexture(0, 0, 0, 0.8)
    itemContextOverlay:AddMaskTexture(slot.IconMask)
    itemContextOverlay:Hide()

    -- Oils / profession enchants use spell-targeting (SpellCanTargetItem), not a cursor item.
    -- Addon PickupInventoryItem is forbidden in that state; PaperDoll uses PickupInventoryItem from
    -- trusted UI. Proxy the click to the matching Blizzard slot via SecureActionButton type="click".
    slot:SetScript('PreClick', function(self, button)
        if (button ~= 'LeftButton' or InCombatLockdown()) then
            return
        end

        if (SpellCanTargetItem() or SpellCanTargetItemID()) then
            local blizzSlot = _G[BLIZZARD_SLOT_BUTTONS[self:GetID()]]
            if (blizzSlot) then
                self:SetAttribute('type1', 'click')
                self:SetAttribute('clickbutton', blizzSlot)
                self.spellTargetClick = true
                return
            end
        end

        self:SetAttribute('type1', nil)
        self:SetAttribute('clickbutton', nil)
    end)

    slot.OnClick = function(self, button)
        if (IsModifiedClick()) then
            local itemLocation = ItemLocation:CreateFromEquipmentSlot(self:GetID());
            if (IsModifiedClick('EXPANDITEM')) then
                if (C_Item.DoesItemExist(itemLocation)) then
                    -- Place Item in the slot
                    SocketInventoryItem(self:GetID())
                end
                return;
            end

            if (HandleModifiedItemClick(GetInventoryItemLink('player', self:GetID()), itemLocation)) then
                return;
            end
        else
            -- Nothing attached to cursor basically
            if (button == 'LeftButton') then
                local type = GetCursorInfo()
                if (type == 'merchant' and MerchantFrame.extendedCost) then
                    MerchantFrame_ConfirmExtendedItemCost(MerchantFrame.extendedCost)
                else
                    local hasItem = CursorHasItem()

                    local canPickupInventoryItem = not hasItem
                    if (hasItem) then
                        local canCheck = C_PaperDollInfo and C_PaperDollInfo.CursorCanGoInSlot
                        if (not canCheck) then
                            canPickupInventoryItem = true
                        else
                            for _, slotId in ipairs(autoEquipSlotIds) do
                                if (CursorCanGoInSlot(slotId)) then
                                    canPickupInventoryItem = true
                                    break
                                end
                            end
                        end
                    end

                    if (canPickupInventoryItem) then
                        PickupInventoryItem(self:GetID())
                    end

                    if (CursorHasItem()) then
                        MerchantFrame_SetRefundItem(self, 1);
                    end
                end
            else -- Right Button
            end
        end
    end

    slot:SetScript('OnDragStart', function(self)
        self:OnClick('LeftButton')
    end)
    -- Insecure pickup only on mouse-up. Mouse-down is reserved for SecureActionButton (and would
    -- also clear spellTargetClick too early when ActionButtonUseKeyDown is on).
    slot:SetScript('PostClick', function(self, button, down)
        if (button == 'LeftButton' and down) then
            return
        end
        if (self.spellTargetClick) then
            self.spellTargetClick = nil
            return
        end
        self:OnClick(button)
    end)
    slot:SetScript('OnReceiveDrag', function(self)
        self:OnClick('LeftButton')
    end)
    slot.UpdateCooldown = function(self)
        local textureName = GetInventoryItemTexture('player', self:GetID())
        if not textureName then
            self.Cooldown:Clear()
            return
        end
        local start, duration = GetInventoryItemCooldown('player', self:GetID())
        self.Cooldown:SetCooldown(start, duration)
        self:AnchorCooldownText()
    end

    slot.UpdateDurability = function(self)
        if not GetInventoryItemTexture('player', self:GetID()) then
            return
        end
        local currDurability = GetInventoryItemDurability(self:GetID())
        if currDurability == 0 then
            self.Icon:SetVertexColor(1, 0, 0, 1)
        else
            self.Icon:SetVertexColor(1, 1, 1, 1)
        end
    end

    slot:SetScript('OnShow', function(self)
        FrameUtil.RegisterFrameForEvents(self, EVENTS)
        self:RegisterUnitEvent('UNIT_INVENTORY_CHANGED', 'player')
        self:Update()
        self:UpdateItemContextMatching()
        ItemButtonUtil.RegisterCallback(ItemButtonUtil.Event.ItemContextChanged, self.OnItemContextChanged, self)
    end)

    slot:SetScript('OnHide', function(self)
        self:UnregisterAllEvents()
        ItemButtonUtil.UnregisterCallback(ItemButtonUtil.Event.ItemContextChanged, self)
    end)

    slot.GetItemContextMatchResult = function(self)
        return ItemButtonUtil.GetItemContextMatchResultForItem(ItemLocation:CreateFromEquipmentSlot(self:GetID()))
    end

    slot.OnItemContextChanged = function(self)
        self:UpdateItemContextMatching()
    end

    slot.UpdateItemContextMatching = function(self)
        local result = self:GetItemContextMatchResult()
        local shouldDim = result == ItemButtonUtil.ItemContextMatchResult.Mismatch
        self.ItemContextOverlay:SetShown(shouldDim)
    end

    slot:SetScript('OnEnter', function(self)
        self:RegisterEvent("MODIFIER_STATE_CHANGED");
        self.Highlight.FadeIn:Play()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT");

        GameTooltip_SuppressAutomaticCompareItem(GameTooltip)

        local hasItem = GameTooltip:SetInventoryItem('player', self:GetID())
        if (not hasItem) then
            GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')

            GameTooltip:SetText(_G[strupper(SLOTNAME_BY_ID[self:GetID()])])
            GameTooltip:Show()
        end
        local itemLocation = ItemLocation:CreateFromEquipmentSlot(self:GetID());
        if (itemLocation and itemLocation:IsValid()) then
            SetCursorHoveredItem(itemLocation)
        end

        if (IsAltKeyDown()) then
            GameTooltip:Hide()
            equipmentPopout:Show(self)
        else
            equipmentPopout:Hide()
        end

        CursorUpdate(self)
    end)

    slot:SetScript('OnLeave', function(self)
        if (not IsAltKeyDown()) then
            self:UnregisterEvent("MODIFIER_STATE_CHANGED");
        end
        self.Highlight.FadeOut:Play()
        GameTooltip:Hide();
        ClearCursorHoveredItem()
        ResetCursor()
    end)

    slot.Update = function(self)
        local textureName = GetInventoryItemTexture('player', self:GetID())
        local hasItem = textureName ~= nil
        self.lastItemLink = hasItem and GetInventoryItemLink('player', self:GetID()) or nil
        if (hasItem) then
            local itemLocation = ItemLocation:CreateFromEquipmentSlot(self:GetID());
            local itemLink = GetInventoryItemLink("player", self:GetID())
            self.Icon:SetTexture(textureName)
            local isAmmo = self:GetID() == INVSLOT_AMMO
            if isAmmo then
                local count = GetInventoryItemCount('player', self:GetID()) or 0
                self.ItemLevel:SetText(count > 0 and count or '')
                self.Border:SetTexture(EXUI.const.textures.characterFrame.border.empty)
            else
                local ilvl = C_Item.GetCurrentItemLevel(itemLocation)
                local color, border = equipmentSlot:GetItemColorAndBorder(ilvl)
                if (EXUI.IsForever()) then
                    border = QualityBorder(ItemQuality(itemLocation, itemLink))
                end
                self.ItemLevel:SetText(WrapTextInColorCode(ilvl, color))
                self.Border:SetTexture(border)
            end
            local start, duration = GetInventoryItemCooldown("player", self:GetID());
            self.Cooldown:SetCooldown(start, duration)
            self:AnchorCooldownText()

            -- Enchant
            local enchant = not isAmmo and EXUI.utils.GetItemEnchant(itemLink)
            if (enchant) then
                for pattern, replacement in pairs(equipmentSlot.replacements) do
                    enchant = string.gsub(enchant, pattern, replacement)
                end
            end
            self.EnchantText:SetText(enchant and string.gsub(string.gsub(enchant, '|A.-|a', ''), '^.-%-%s*', '') or '')
            self:AddGems(isAmmo and nil or itemLink)

            local currDurability, maxDurability = GetInventoryItemDurability(self:GetID())
            if (currDurability == 0) then
                self.Icon:SetVertexColor(1, 0, 0, 1)
            else
                self.Icon:SetVertexColor(1, 1, 1, 1)
            end

            local item = Item:CreateFromEquipmentSlot(self:GetID())
            if item and not item:IsItemEmpty() and item:GetItemID() and not item:IsItemDataCached() then
                local slotId = self:GetID()
                item:ContinueOnItemLoad(function()
                    if self:GetID() == slotId then
                        self:Update()
                    end
                end)
            end
        else
            self.Icon:SetTexture(self.emptyTexture)
            self.Border:SetTexture(EXUI.const.textures.characterFrame.border.empty)
            self.ItemLevel:SetText('')
            self.EnchantText:SetText('')
            self:AddGems(nil) -- Clear Gems
        end
        self:UpdateItemContextMatching()
    end

    slot:SetScript('OnEvent', function(self, event, ...)
        if (event == 'PLAYER_EQUIPMENT_CHANGED') then
            local slot = ...
            if (slot == self:GetID()) then
                self:Update()
            end
        elseif (event == 'UNIT_INVENTORY_CHANGED') then
            -- Enchant/gem changes land here after ENCHANT_SPELL_COMPLETED / SOCKET_INFO_SUCCESS
            if (self:GetID() == INVSLOT_AMMO or GetInventoryItemLink('player', self:GetID()) ~= self.lastItemLink) then
                self:Update()
            end
        elseif (event == 'BAG_UPDATE_COOLDOWN') then
            self:UpdateCooldown()
        elseif (event == 'UPDATE_INVENTORY_ALERTS') then
            self:Update()
        elseif (event == 'ENCHANT_SPELL_COMPLETED') then
            local successful, enchantedItem = ...
            if successful and enchantedItem and enchantedItem:IsValid()
                and enchantedItem:IsEquipmentSlot()
                and enchantedItem:GetEquipmentSlot() == self:GetID() then
                RefreshSlotAfterItemChange(self)
            end
        elseif (event == 'SOCKET_INFO_SUCCESS') then
            RefreshSlotAfterItemChange(self)
        elseif (event == 'CURSOR_CHANGED') then
            if (CursorCanGoInSlot(self:GetID())) then
                self.Highlight:SetAlpha(1)
            else
                self.Highlight:SetAlpha(0)
            end
        elseif (event == 'MODIFIER_STATE_CHANGED') then
            if (IsAltKeyDown()) then
                equipmentPopout:Show(self)
                GameTooltip:Hide()
            else
                if (not self:IsMouseOver()) then
                    self:UnregisterEvent("MODIFIER_STATE_CHANGED");
                end
                equipmentPopout:Hide()
            end
        end
    end)

    return slot
end
