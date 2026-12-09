---@class ExalityUI
local EXUI = select(2, ...)

---@class ExalityFrames
local EXFrames = EXUI.EXFrames

---@class EXUINameplatesCustomTexts
local ctCore = EXUI:GetModule('np-custom-texts')

---@class EXUINameplatesCore
local npCore = EXUI:GetModule('np-core')

---@class EXUIOptionsFields
local optionsFields = EXUI:GetModule('options-fields')

local LSM = LibStub:GetLibrary('LibSharedMedia-3.0', true)

---@class EXUINameplatesCustomTextsEditor
local editor = EXUI:GetModule('np-custom-texts-editor')

editor.window = nil
editor.fields = {}
editor.currentID = nil

editor.CreateWindow = function(self)
    local window = EXFrames:GetFrame('window-frame'):Create({
        size = { 500, 600 },
        title = 'Custom Text Editor',
    })
    EXUI:GetModule('options-main'):RegisterCombatClose(window)
    return window
end

editor.GetOptions = function(self, id)
    local fields = {
        { type = 'title', width = 100, label = 'Font Style', size = 18 },
        {
            type = 'range',
            label = 'Font Size',
            name = 'fontSize',
            min = 1,
            max = 40,
            step = 1,
            width = 50,
            currentValue = function() return ctCore:GetValue(id, 'fontSize') end,
            onChange = function(value)
                ctCore:UpdateValue(id, 'fontSize', value)
                npCore:UpdateAllPlates()
            end,
        },
        {
            type = 'color-picker',
            label = 'Color',
            name = 'fontColor',
            currentValue = function() return ctCore:GetValue(id, 'fontColor') end,
            onChange = function(value)
                ctCore:UpdateValue(id, 'fontColor', value)
                npCore:UpdateAllPlates()
            end,
            width = 50,
        },
        {
            type = 'dropdown',
            label = 'Font',
            name = 'font',
            isFontDropdown = true,
            getOptions = function()
                local options = {}
                for _, font in ipairs(LSM:List('font')) do
                    options[font] = font
                end
                return options
            end,
            currentValue = function() return ctCore:GetValue(id, 'font') end,
            onChange = function(value)
                ctCore:UpdateValue(id, 'font', value)
                npCore:UpdateAllPlates()
            end,
            width = 50,
        },
        {
            type = 'dropdown',
            label = 'Font Flag',
            name = 'fontFlag',
            getOptions = function() return EXUI.const.fontFlags end,
            currentValue = function() return ctCore:GetValue(id, 'fontFlag') end,
            onChange = function(value)
                ctCore:UpdateValue(id, 'fontFlag', value)
                npCore:UpdateAllPlates()
            end,
            width = 50,
        },
    }
    EXUI.utils.append(fields, EXUI.utils.fontShadowFields(
        'font',
        function(key)
            return ctCore:GetValue(id, key)
        end,
        function(key, value)
            ctCore:UpdateValue(id, key, value)
            npCore:UpdateAllPlates()
        end,
        25,
        function()
            C_Timer.After(0, function()
                if self.window and self.window:IsShown() and self.currentID == id then
                    self:Populate(id)
                end
            end)
        end
    ))
    EXUI.utils.append(fields, {
        { type = 'title', width = 100, label = 'Position', size = 18 },
        {
            type = 'anchor-point',
            label = 'Anchor Point',
            name = 'anchorPoint',
            currentValue = function() return ctCore:GetValue(id, 'anchorPoint') end,
            onChange = function(value)
                ctCore:UpdateValue(id, 'anchorPoint', value)
                npCore:UpdateAllPlates()
            end,
            width = 50,
        },
        {
            type = 'anchor-point',
            label = 'Relative Anchor Point',
            name = 'relativeAnchorPoint',
            currentValue = function() return ctCore:GetValue(id, 'relativeAnchorPoint') end,
            onChange = function(value)
                ctCore:UpdateValue(id, 'relativeAnchorPoint', value)
                npCore:UpdateAllPlates()
            end,
            width = 50,
        },
        {
            type = 'range',
            label = 'X Offset',
            name = 'XOffset',
            min = -1000,
            max = 1000,
            step = 1,
            width = 50,
            currentValue = function() return ctCore:GetValue(id, 'XOffset') end,
            onChange = function(value)
                ctCore:UpdateValue(id, 'XOffset', value)
                npCore:UpdateAllPlates()
            end,
        },
        {
            type = 'range',
            label = 'Y Offset',
            name = 'YOffset',
            min = -1000,
            max = 1000,
            step = 1,
            width = 50,
            currentValue = function() return ctCore:GetValue(id, 'YOffset') end,
            onChange = function(value)
                ctCore:UpdateValue(id, 'YOffset', value)
                npCore:UpdateAllPlates()
            end,
        },
        { type = 'title', width = 100, label = 'Tag', size = 18 },
        {
            type = 'edit-box',
            label = 'Tag',
            name = 'tag',
            currentValue = function() return ctCore:GetValue(id, 'tag') end,
            onChange = function(value)
                if (not EXUI:GetModule('oUF-Tags'):IsValidTagString(value)) then
                    return
                end
                ctCore:UpdateValue(id, 'tag', value)
                npCore:UpdateAllPlates()
            end,
            width = 92,
        },
        {
            type = 'button',
            icon = {
                file = EXUI.const.textures.frame.icons.info,
                width = 16,
                height = 16,
            },
            onClick = function()
                EXUI:GetModule('uf-options-tags-info'):Show()
            end,
            tooltip = { text = 'Available tags' },
            color = { 3 / 255, 140 / 255, 252 / 255, 1 },
            width = 8,
            squareSize = 29,
            align = 'bottom',
        },
    })
    return fields
end

editor.Populate = function(self, id)
    for _, field in ipairs(self.fields) do
        field:Destroy()
    end
    wipe(self.fields)
    for _, option in ipairs(self:GetOptions(id)) do
        if optionsFields:ShouldMountOptionNode(option) then
            local field = optionsFields:GetField(option)
            optionsFields:CreateOrUpdateTooltip(field, option.tooltip)
            if field then
                field:SetOptionData(optionsFields:LocalizeOption(option))
                field:SetParent(self.window.container)
                table.insert(self.fields, field)
            end
        end
    end
    optionsFields:LayoutWidgets(self.window.container, self.fields, 10, 10, 10)
end

editor.Show = function(self, id)
    if not self.window then
        self.window = self:CreateWindow()
    end
    if not ctCore:Get(id) then
        return
    end
    self.currentID = id
    self:Populate(id)
    self.window:ShowWindow()
end
