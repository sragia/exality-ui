---@class ExalityUI
local EXUI = select(2, ...)

---@class ExalityFrames
local EXFrames = EXUI.EXFrames

local LSM = LibStub('LibSharedMedia-3.0')

---@class EXUIData
local data = EXUI:GetModule('data')

local L = EXUI.L

---@class EXUIOnboarding
local onboarding = EXUI:GetModule('onboarding')

---@class EXUIOnboardingFeatures
local features = EXUI:GetModule('onboarding-features')

---@class EXUIOnboardingPreset
local preset = EXUI:GetModule('onboarding-preset')

---@class EXUIStyles
local styles = EXUI:GetModule('styles')

---@class EXUIStylesTypography
local typography = EXUI:GetModule('styles-typography')

---@class EXUIOnboardingWizard
local wizard = EXUI:GetModule('onboarding-wizard')

local WINDOW_SIZE = { 820, 640 }
local PAD = 16
local GAP = 10
local NAV_HEIGHT = 30
local CARD_HEIGHT = 66
local CARD_BUTTON_WIDTH = 150
local CARD_INSET = GAP + 2
local BUTTON_TEXT_PAD = 12
local ROW_HEIGHT = 42
local DOT_SIZE = 8
local SLIDE_OFFSET = 40
local SLIDE_IN_DURATION = 0.22
local SLIDE_OUT_DURATION = 0.12
local KEEP = '__keep'
local PREVIEW_ICON = 136081
local BORDER_COLOR = { 0.85, 0.85, 0.85, 1 }

wizard.window = nil
wizard.pages = {}
wizard.pending = nil
wizard.steps = {}
wizard.stepIndex = 0
wizard.pageID = nil
wizard.finished = false

------------------------------------------------------------
-- Widgets

local function CreateText(parent, size, color)
    local text = parent:CreateFontString(nil, 'OVERLAY')
    text:SetFont(EXFrames.assets.font.default(), size, 'OUTLINE')
    text:SetJustifyH('LEFT')
    text:SetJustifyV('TOP')
    text:SetWordWrap(true)
    text:SetTextColor(unpack(color or EXFrames.Theme.text))
    return text
end

-- Grows the button to fit its label, never below minWidth.
local function FitButton(button, minWidth)
    button.minWidth = minWidth or button.minWidth or 0
    button:SetWidth(math.max(button.minWidth, math.ceil(button.text:GetStringWidth()) + BUTTON_TEXT_PAD * 2))
end

local function CreateButton(parent, label, onClick, color, minWidth)
    local button = EXFrames:GetFrame('simple-button'):Create(parent)
    button:SetOptionData({ label = label, onClick = onClick, color = color })
    button:SetHeight(NAV_HEIGHT)
    FitButton(button, minWidth or 0)
    return button
end

local function SetButtonText(button, label)
    button:SetText(label)
    FitButton(button)
end

local function SetButtonEnabled(button, enabled)
    button:SetAlpha(enabled and 1 or 0.4)
    button:EnableMouse(enabled)
end

local function CreatePanel(parent)
    local panel = EXFrames:GetFrame('panel-frame'):Create()
    panel:SetParent(parent)
    panel:SetSubtleChrome()
    return panel
end

-- Title and wrapped description on the left, button on the right. Height follows the description.
local function CreateCard(parent, title, description, buttonLabel, onClick, color, buttonWidth)
    local panel = CreatePanel(parent)
    panel:SetHeight(CARD_HEIGHT)
    local button = CreateButton(panel, buttonLabel, onClick, color, buttonWidth or CARD_BUTTON_WIDTH)
    button:SetPoint('RIGHT', -GAP, 0)
    local name = CreateText(panel, 14, EXFrames.Theme.white)
    name:SetPoint('TOPLEFT', CARD_INSET, -CARD_INSET)
    name:SetPoint('RIGHT', button, 'LEFT', -GAP, 0)
    name:SetWordWrap(false)
    name:SetText(title)
    local text = CreateText(panel, 10, EXFrames.Theme.textMuted)
    text:SetPoint('TOPLEFT', name, 'BOTTOMLEFT', 0, -6)
    text:SetText(description)
    panel.button = button
    panel.text = text

    panel.Layout = function(self)
        local width = self:GetWidth()
        if width <= 0 then
            return
        end
        local reserved = CARD_INSET + self.button:GetWidth() + GAP * 2
        if self.extra and self.extra:IsShown() then
            reserved = reserved + self.extra:GetWidth() + GAP
        end
        self.text:SetWidth(math.max(1, width - reserved))
        local height = CARD_INSET * 2 + name:GetStringHeight() + 6 + self.text:GetStringHeight()
        height = math.max(CARD_HEIGHT, math.ceil(height))
        if math.abs(self:GetHeight() - height) > 0.5 then
            self:SetHeight(height)
        end
    end
    panel:HookScript('OnSizeChanged', function(self)
        self:Layout()
    end)
    return panel
end

local function CreateToggle(parent, label, description, onChange)
    local toggle = EXFrames:GetFrame('toggle'):Create({ text = label, secondaryText = description }, parent)
    toggle.onChange = onChange
    return toggle
end

local function SetToggle(toggle, value)
    toggle.suppressOnChange = true
    toggle:SetValue('value', value and true or false)
    toggle.suppressOnChange = false
end

local function CreateDropdown(parent, label, onChange)
    local dropdown = EXFrames:GetFrame('dropdown'):Create({ label = label, height = 40 }, parent)
    dropdown.onChange = onChange
    return dropdown
end

local function SetDropdown(dropdown, options, value)
    dropdown:SetOptions(options)
    if value ~= nil then
        dropdown:SetValue('value', value)
    end
end

local function MediaOptions(kind)
    local options = { [KEEP] = { label = L['Keep current'], order = 0 } }
    local names = {}
    for _, name in ipairs(LSM:List(kind) or {}) do
        table.insert(names, name)
    end
    table.sort(names)
    for index, name in ipairs(names) do
        options[name] = { label = name, order = index }
    end
    return options
end

-- A shape sample like the one on the Styles page.
local function CreateSample(parent, width, height, isIcon)
    local sample = CreateFrame('Frame', nil, parent)
    sample:SetSize(width, height)
    local mask = sample:CreateMaskTexture()
    mask:SetAllPoints()
    local border = sample:CreateTexture(nil, 'OVERLAY', nil, 1)
    border:SetAllPoints()
    border:SetVertexColor(unpack(BORDER_COLOR))
    sample.state = { Mask = mask, Border = border, masked = {}, isIcon = isIcon }

    if isIcon then
        local icon = sample:CreateTexture(nil, 'ARTWORK')
        icon:SetAllPoints()
        icon:SetTexture(PREVIEW_ICON)
        icon:SetTexCoord(EXUI.utils.getTexCoords(1, 1, 10))
        sample.icon = icon
        return sample
    end

    local bar = CreateFrame('StatusBar', nil, sample)
    bar:SetAllPoints()
    bar:SetStatusBarTexture(LSM:Fetch('statusbar', 'ExalityUI Status Bar'))
    bar:SetStatusBarColor(0.8, 0.2, 0.2, 1)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0.7)
    local bg = bar:CreateTexture(nil, 'BACKGROUND')
    bg:SetAllPoints()
    bg:SetColorTexture(0.12, 0.12, 0.12, 1)
    bar.bg = bg
    border:SetParent(bar)
    sample.bar = bar
    return sample
end

local function ApplySampleStyle(sample, styleID)
    local shape = EXUI:GetModule('uf-element-shape')
    local enabled = shape:SelectStyle(sample.state, styleID)
    if sample.bar then
        shape:SetBarMasked(sample.state, sample.bar, enabled)
    end
    shape:SetMasked(sample.state, sample.icon, enabled)
    sample.state.Border:SetShown(enabled)
end

local function CurrentSharedStyle()
    local shared
    for _, target in ipairs(styles:GetTargets()) do
        local styleID = target.get()
        if shared and shared ~= styleID then
            return nil
        end
        shared = styleID
    end
    return shared
end

local function MostUsed(kind)
    local total, counts = typography:Scan(kind)
    local best, bestCount = nil, 0
    for name, count in pairs(counts) do
        if count > bestCount then
            best, bestCount = name, count
        end
    end
    return best, total
end

------------------------------------------------------------
-- Pages. build(frame) runs once, refresh(frame) on every show, reset() when the step is skipped.

local PAGES = {}

local function PageHeader(frame, text)
    local description = CreateText(frame, 11, EXFrames.Theme.textMuted)
    description:SetPoint('TOPLEFT')
    description:SetPoint('TOPRIGHT')
    description:SetText(text)
    return description
end

PAGES.welcome = {
    title = function() return L['Welcome to ExalityUI'] end,
    build = function(frame)
        local intro = PageHeader(frame, L['Pick how you want to start. Everything can be changed later from /exui, and this setup can be opened again with /exui setup.'])

        local cards = {}
        local function card(...)
            local panel = CreateCard(frame, ...)
            table.insert(cards, panel)
            return panel
        end

        card(L['Minimal'],
            L['I\'ll figure it out myself. Keeps skins and fonts, turns everything else off and shows every option.'],
            L['Start Minimal'], function() wizard:StartMode('minimal') end)
        card(L['Guided Setup'], L['Walk through UI scale, features, styles, fonts and unit frames step by step.'],
            L['Start Guided'], function() wizard:StartMode('guided') end, EXFrames.Theme.accentDark)
        frame.presetCard = card(L['Exality\'s Preset'], L['The setup Exality plays with, added as a new profile.'],
            L['Apply Preset'], function() onboarding:ApplyPreset() end)
        frame.profileCard = card(L['Use Existing Profile'], L['Switch to a profile you already have.'], L['Use Profile'],
            function() onboarding:UseProfile(frame.profileDropdown.value) end)
        card(L['Skip'], L['Keep the defaults and close. Run /exui setup any time.'], L['Skip Setup'],
            function() wizard:Skip() end)

        local dropdown = CreateDropdown(frame.profileCard, '')
        dropdown:SetHeight(28)
        dropdown:SetWidth(180)
        dropdown:SetPoint('RIGHT', frame.profileCard.button, 'LEFT', -GAP, 6)
        frame.profileCard.extra = dropdown
        frame.profileDropdown = dropdown

        local previous = intro
        for _, panel in ipairs(cards) do
            panel:SetPoint('TOPLEFT', previous, 'BOTTOMLEFT', 0, -GAP)
            panel:SetPoint('RIGHT', frame, 'RIGHT')
            previous = panel
        end
    end,
    refresh = function(frame)
        local hasPreset = preset:IsAvailable()
        SetButtonEnabled(frame.presetCard.button, hasPreset)
        SetButtonText(frame.presetCard.button, hasPreset and L['Apply Preset'] or L['Coming soon'])
        frame.presetCard:Layout()

        local others = onboarding:GetOtherProfiles()
        local first = next(others)
        SetDropdown(frame.profileDropdown, others, first)
        frame.profileDropdown:SetShown(first ~= nil)
        SetButtonEnabled(frame.profileCard.button, first ~= nil)
        frame.profileCard.text:SetText(first and L['Switch to a profile you already have.']
            or L['No other profiles yet.'])
        frame.profileCard:Layout()
    end,
}

PAGES.scale = {
    title = function() return L['UI Scale & Options'] end,
    build = function(frame)
        local intro = PageHeader(frame, L['Auto picks the scale where one UI pixel matches one screen pixel, which keeps borders crisp. The scale is applied after the reload at the end.'])

        local presetDropdown = CreateDropdown(frame, L['Scale'], function(value)
            if value == 'auto' then
                wizard.pending.uiScale = wizard:GetAutoScale()
            elseif value == KEEP then
                wizard.pending.uiScale = nil
            end
            PAGES.scale.refresh(frame)
        end)
        presetDropdown:SetPoint('TOPLEFT', intro, 'BOTTOMLEFT', 0, -24)
        presetDropdown:SetPoint('RIGHT', frame, 'CENTER', -GAP, 0)
        frame.presetDropdown = presetDropdown

        local range = EXFrames:GetFrame('range-input'):Create()
        range:SetParent(frame)
        range:SetOptionData({ label = L['Custom Scale'], min = 0.2, max = 1, step = 0.001 })
        range:SetOnChange(function(value)
            wizard.pending.uiScale = tonumber(value)
            SetDropdown(presetDropdown, frame.presetOptions, 'custom')
        end)
        range:SetPoint('BOTTOMLEFT', presetDropdown, 'BOTTOMRIGHT', GAP * 2, 0)
        range:SetPoint('RIGHT', frame, 'RIGHT')
        frame.range = range

        local modeDropdown = CreateDropdown(frame, L['Options Detail'], function(value)
            wizard.pending.optionsMode = value
        end)
        modeDropdown:SetPoint('TOPLEFT', presetDropdown, 'BOTTOMLEFT', 0, -30)
        modeDropdown:SetPoint('RIGHT', frame, 'CENTER', -GAP, 0)
        SetDropdown(modeDropdown, {
            simple = { label = L['Simple'], order = 1 },
            advanced = { label = L['Advanced'], order = 2 },
        }, 'simple')
        frame.modeDropdown = modeDropdown

        local modeText = CreateText(frame, 10, EXFrames.Theme.textMuted)
        modeText:SetPoint('LEFT', modeDropdown, 'RIGHT', GAP * 2, -6)
        modeText:SetPoint('RIGHT', frame, 'RIGHT')
        modeText:SetText(L['Simple hides fine tuning like offsets, spacing and frame levels. Advanced shows every option. You can switch any time from the bottom of the options window.'])
    end,
    refresh = function(frame)
        local pending = wizard.pending
        local current = wizard:GetCurrentScale()
        local auto = wizard:GetAutoScale()
        frame.presetOptions = {
            auto = { label = string.format(L['Auto (pixel perfect, %.3f)'], auto), order = 1 },
            [KEEP] = { label = string.format(L['Keep current (%.3f)'], current), order = 2 },
            custom = { label = L['Custom'], order = 3 },
        }
        local selected = KEEP
        if pending.uiScale then
            selected = math.abs(pending.uiScale - auto) < 0.0005 and 'auto' or 'custom'
        end
        SetDropdown(frame.presetDropdown, frame.presetOptions, selected)
        frame.range:SetState(pending.uiScale or current)
        SetDropdown(frame.modeDropdown, frame.modeDropdown.options, pending.optionsMode)
    end,
    reset = function()
        wizard.pending.uiScale = nil
        wizard.pending.optionsMode = data:GetOptionsMode()
    end,
}

PAGES.features = {
    title = function() return L['Features'] end,
    build = function(frame)
        local intro = PageHeader(frame, L['Pick what ExalityUI should take care of. Anything left off stays on the Blizzard default. Unit frame details come in a later step.'])

        local scroll = EXFrames:GetFrame('smooth-scroll-frame'):Create(frame)
        scroll:SetPoint('TOPLEFT', intro, 'BOTTOMLEFT', 0, -GAP)
        scroll:SetPoint('BOTTOMRIGHT')
        frame.scroll = scroll

        local child = scroll.child
        frame.toggles = {}
        local y = 0
        for _, category in ipairs(features.CATEGORIES) do
            local entries = {}
            for _, entry in ipairs(features:List()) do
                if entry.category == category then
                    table.insert(entries, entry)
                end
            end
            if #entries > 0 then
                local title = CreateText(child, 14, EXFrames.Theme.accentLight)
                title:SetPoint('TOPLEFT', 0, -y)
                title:SetText(features:GetCategoryLabel(category))
                y = y + 26
                for index, entry in ipairs(entries) do
                    local toggle = CreateToggle(child, entry.label, entry.description, function(value)
                        wizard.pending.features[entry.id] = value
                        if entry.id == 'unitFrames' and value then
                            onboarding:EnsureUnitSelection(wizard.pending)
                        end
                        wizard:UpdateSteps()
                    end)
                    local column = (index - 1) % 2
                    local row = math.floor((index - 1) / 2)
                    toggle:SetPoint('TOPLEFT', child, 'TOPLEFT', 0, -(y + row * ROW_HEIGHT))
                    toggle:SetPoint('RIGHT', child, 'CENTER', -GAP, 0)
                    if column == 1 then
                        toggle:ClearAllPoints()
                        toggle:SetPoint('TOPLEFT', child, 'TOP', GAP, -(y + row * ROW_HEIGHT))
                        toggle:SetPoint('RIGHT', child, 'RIGHT', -GAP, 0)
                    end
                    frame.toggles[entry.id] = toggle
                end
                y = y + math.ceil(#entries / 2) * ROW_HEIGHT + GAP
            end
        end
        frame.contentHeight = y
    end,
    refresh = function(frame)
        for id, toggle in pairs(frame.toggles) do
            SetToggle(toggle, wizard.pending.features[id])
        end
        frame.scroll:UpdateScrollChild(nil, frame.contentHeight)
    end,
    reset = function()
        wizard.pending.features = features:GetStates()
    end,
}

PAGES.styles = {
    title = function() return L['Styles'] end,
    build = function(frame)
        local intro = PageHeader(frame, L['A style sets the shape and border of frames, bars and icons. Picking one here uses it everywhere at once. Single frames can still get their own style later.'])

        local dropdown = CreateDropdown(frame, L['Style'], function(value)
            wizard.pending.style = value ~= KEEP and value or nil
            PAGES.styles.refresh(frame)
        end)
        dropdown:SetPoint('TOPLEFT', intro, 'BOTTOMLEFT', 0, -24)
        dropdown:SetPoint('RIGHT', frame, 'CENTER', -GAP, 0)
        frame.dropdown = dropdown

        local targetsText = CreateText(frame, 10, EXFrames.Theme.textMuted)
        targetsText:SetPoint('TOPLEFT', dropdown, 'BOTTOMLEFT', 0, -GAP)
        targetsText:SetPoint('RIGHT', frame, 'CENTER', -GAP, 0)
        frame.targetsText = targetsText

        local previewPanel = CreatePanel(frame)
        previewPanel:SetPoint('TOPLEFT', intro, 'BOTTOM', GAP, -24)
        previewPanel:SetPoint('RIGHT', frame, 'RIGHT')
        previewPanel:SetHeight(150)
        frame.bar = CreateSample(previewPanel, 200, 36)
        frame.bar:SetPoint('TOP', 0, -30)
        frame.icon = CreateSample(previewPanel, 44, 44, true)
        frame.icon:SetPoint('TOP', frame.bar, 'BOTTOM', 0, -24)
    end,
    refresh = function(frame)
        local options = styles:GetDropdownOptions()
        local shared = CurrentSharedStyle()
        local keepLabel = L['Keep current']
        if shared then
            keepLabel = string.format(L['Keep current (%s)'], options[shared] and options[shared].label or shared)
        end
        options[KEEP] = { label = keepLabel, order = 0 }
        local value = wizard.pending.style or KEEP
        SetDropdown(frame.dropdown, options, value)

        local labels = {}
        for _, target in ipairs(styles:GetTargets()) do
            table.insert(labels, target.label)
        end
        frame.targetsText:SetText(string.format(L['Applies to: %s'], table.concat(labels, ', ')))

        local previewID = wizard.pending.style or shared or styles.NONE
        ApplySampleStyle(frame.bar, previewID)
        ApplySampleStyle(frame.icon, previewID)
    end,
    reset = function()
        wizard.pending.style = nil
    end,
}

PAGES.media = {
    title = function() return L['Fonts & Bar Textures'] end,
    build = function(frame)
        local intro = PageHeader(frame, L['Sets the font and bar texture in every module at once. Shared Media fonts and textures from other addons show up here too.'])

        local fontDropdown = CreateDropdown(frame, L['Font'], function(value)
            wizard.pending.font = value ~= KEEP and value or nil
            PAGES.media.refresh(frame)
        end)
        fontDropdown:SetPoint('TOPLEFT', intro, 'BOTTOMLEFT', 0, -24)
        fontDropdown:SetPoint('RIGHT', frame, 'CENTER', -GAP, 0)
        frame.fontDropdown = fontDropdown

        local fontInfo = CreateText(frame, 10, EXFrames.Theme.textMuted)
        fontInfo:SetPoint('TOPLEFT', fontDropdown, 'BOTTOMLEFT', 0, -6)
        fontInfo:SetPoint('RIGHT', fontDropdown, 'RIGHT')
        frame.fontInfo = fontInfo

        local textureDropdown = CreateDropdown(frame, L['Bar Texture'], function(value)
            wizard.pending.barTexture = value ~= KEEP and value or nil
            PAGES.media.refresh(frame)
        end)
        textureDropdown:SetPoint('TOPLEFT', fontDropdown, 'BOTTOMLEFT', 0, -36)
        textureDropdown:SetPoint('RIGHT', frame, 'CENTER', -GAP, 0)
        frame.textureDropdown = textureDropdown

        local textureInfo = CreateText(frame, 10, EXFrames.Theme.textMuted)
        textureInfo:SetPoint('TOPLEFT', textureDropdown, 'BOTTOMLEFT', 0, -6)
        textureInfo:SetPoint('RIGHT', textureDropdown, 'RIGHT')
        frame.textureInfo = textureInfo

        local previewPanel = CreatePanel(frame)
        previewPanel:SetPoint('TOPLEFT', intro, 'BOTTOM', GAP, -24)
        previewPanel:SetPoint('RIGHT', frame, 'RIGHT')
        previewPanel:SetHeight(150)

        local sampleText = previewPanel:CreateFontString(nil, 'OVERLAY')
        sampleText:SetFont(EXFrames.assets.font.default(), 14, 'OUTLINE')
        sampleText:SetPoint('TOPLEFT', GAP, -30)
        sampleText:SetPoint('TOPRIGHT', -GAP, -30)
        sampleText:SetText(L['The quick brown fox jumps over the lazy dog'])
        frame.sampleText = sampleText

        local bar = CreateSample(previewPanel, 200, 24)
        bar:SetPoint('TOP', sampleText, 'BOTTOM', 0, -30)
        frame.bar = bar
    end,
    refresh = function(frame)
        local pending = wizard.pending
        SetDropdown(frame.fontDropdown, MediaOptions(typography.KIND_FONT), pending.font or KEEP)
        SetDropdown(frame.textureDropdown, MediaOptions(typography.KIND_BAR_TEXTURE), pending.barTexture or KEEP)

        local currentFont, fontCount = MostUsed(typography.KIND_FONT)
        local currentTexture, textureCount = MostUsed(typography.KIND_BAR_TEXTURE)
        frame.fontInfo:SetText(string.format(L['%d font settings, mostly %s'], fontCount, currentFont or '-'))
        frame.textureInfo:SetText(string.format(L['%d bar texture settings, mostly %s'], textureCount,
            currentTexture or '-'))

        local font = LSM:Fetch('font', pending.font or currentFont or 'DMSans', true)
        frame.sampleText:SetFont(font or EXFrames.assets.font.default(), 14, 'OUTLINE')
        frame.bar.bar:SetStatusBarTexture(LSM:Fetch('statusbar', pending.barTexture or currentTexture
            or 'ExalityUI Status Bar'))
    end,
    reset = function()
        wizard.pending.font = nil
        wizard.pending.barTexture = nil
    end,
}

PAGES.unitFrames = {
    title = function() return L['Unit Frames'] end,
    build = function(frame)
        local intro = PageHeader(frame, L['Pick which unit frames ExalityUI should replace. The rest keep the Blizzard frame.'])
        frame.toggles = {}
        for index, entry in ipairs(features:GetUnits()) do
            local toggle = CreateToggle(frame, entry.label, nil, function(value)
                wizard.pending.units[entry.unit] = value
            end)
            local row = math.floor((index - 1) / 2)
            local offset = -(GAP * 2 + row * ROW_HEIGHT)
            if (index - 1) % 2 == 0 then
                toggle:SetPoint('TOPLEFT', intro, 'BOTTOMLEFT', 0, offset)
                toggle:SetPoint('RIGHT', frame, 'CENTER', -GAP, 0)
            else
                toggle:SetPoint('TOPLEFT', intro, 'BOTTOM', GAP, offset)
                toggle:SetPoint('RIGHT', frame, 'RIGHT')
            end
            frame.toggles[entry.unit] = toggle
        end
    end,
    refresh = function(frame)
        for unit, toggle in pairs(frame.toggles) do
            SetToggle(toggle, wizard.pending.units[unit])
        end
    end,
    reset = function()
        for _, entry in ipairs(features:GetUnits()) do
            wizard.pending.units[entry.unit] = features:IsUnitEnabled(entry.unit)
        end
        if wizard.pending.features.unitFrames then
            onboarding:EnsureUnitSelection(wizard.pending)
        end
    end,
}

PAGES.cdm = {
    title = function() return L['Cooldown Manager'] end,
    build = function(frame)
        local intro = PageHeader(frame, L['ExalityUI can build its Cooldown Manager groups from your current Blizzard Cooldown Manager layout for this spec, with the same spells, sizes and positions.'])
        local toggle = CreateToggle(frame, L['Copy my Cooldown Manager layout'], L['Adds new groups next to any you already have.'], function(value)
                wizard.pending.cdmImport = value
            end)
        toggle:SetPoint('TOPLEFT', intro, 'BOTTOMLEFT', 0, -GAP * 2)
        toggle:SetPoint('RIGHT', frame, 'RIGHT')
        frame.toggle = toggle
    end,
    refresh = function(frame)
        SetToggle(frame.toggle, wizard.pending.cdmImport)
    end,
    reset = function()
        wizard.pending.cdmImport = false
    end,
}

PAGES.finish = {
    title = function() return L['All Set'] end,
    build = function(frame)
        local intro = PageHeader(frame, L['These changes are saved when you press Finish, then the UI reloads.'])

        local revertPanel = CreateCard(frame, L['Changed your mind?'],
            L['Turn every module off and restore the game settings from before ExalityUI. Also available in General options.'],
            L['Revert to Blizzard UI'], function() onboarding:ConfirmRevert() end, EXFrames.Theme.danger,
            CARD_BUTTON_WIDTH + 20)
        revertPanel:SetPoint('BOTTOMLEFT')
        revertPanel:SetPoint('BOTTOMRIGHT')

        local summaryPanel = CreatePanel(frame)
        summaryPanel:SetPoint('TOPLEFT', intro, 'BOTTOMLEFT', 0, -GAP)
        summaryPanel:SetPoint('BOTTOMRIGHT', revertPanel, 'TOPRIGHT', 0, GAP)
        local summary = CreateText(summaryPanel, 11)
        summary:SetPoint('TOPLEFT', GAP + 2, -GAP - 2)
        summary:SetPoint('BOTTOMRIGHT', -GAP - 2, GAP + 2)
        summary:SetSpacing(6)
        frame.summary = summary
    end,
    refresh = function(frame)
        local lines = onboarding:DescribePending(wizard.pending)
        if #lines == 0 then
            lines = { L['Nothing to change, your current settings stay as they are.'] }
        end
        frame.summary:SetText('- ' .. table.concat(lines, '\n- '))
    end,
}

------------------------------------------------------------
-- Window and navigation

wizard.GetCurrentScale = function(self)
    local stored = data:GetData().uiScale
    if type(stored) == 'number' then
        return stored
    end
    return UIParent:GetScale()
end

wizard.GetAutoScale = function(self)
    local _, screenHeight = GetPhysicalScreenSize()
    return 768 / screenHeight
end

wizard.Create = function(self)
    local window = EXFrames:GetFrame('window-frame'):Create({
        size = WINDOW_SIZE,
        title = L['ExalityUI Setup'],
        onClose = function()
            wizard:OnClose()
        end,
    })
    window:DisableResize()
    self.window = window
    local container = window.container

    local header = CreateFrame('Frame', nil, container)
    header:SetPoint('TOPLEFT', PAD, -PAD)
    header:SetPoint('TOPRIGHT', -PAD, -PAD)
    header:SetHeight(40)
    local stepLabel = CreateText(header, 10, EXFrames.Theme.accentLight)
    stepLabel:SetPoint('TOPLEFT')
    local title = CreateText(header, 18, EXFrames.Theme.white)
    title:SetPoint('TOPLEFT', stepLabel, 'BOTTOMLEFT', 0, -4)
    self.stepLabel = stepLabel
    self.title = title
    self.header = header
    self.dots = {}

    local nav = CreateFrame('Frame', nil, container)
    nav:SetPoint('BOTTOMLEFT', PAD, PAD)
    nav:SetPoint('BOTTOMRIGHT', -PAD, PAD)
    nav:SetHeight(NAV_HEIGHT)
    self.nav = nav
    self.backButton = CreateButton(nav, L['Back'], function() wizard:Back() end, nil, 110)
    self.backButton:SetPoint('LEFT')
    self.nextButton = CreateButton(nav, L['Next'], function() wizard:Next() end, EXFrames.Theme.accentDark, 150)
    self.nextButton:SetPoint('RIGHT')
    self.skipButton = CreateButton(nav, L['Skip Step'], function() wizard:SkipStep() end, nil, 110)
    self.skipButton:SetPoint('RIGHT', self.nextButton, 'LEFT', -GAP, 0)

    local body = CreateFrame('Frame', nil, container)
    body:SetPoint('TOPLEFT', header, 'BOTTOMLEFT', 0, -PAD)
    body:SetPoint('TOPRIGHT', header, 'BOTTOMRIGHT', 0, -PAD)
    body:SetPoint('BOTTOM', nav, 'TOP', 0, PAD)
    body:SetClipsChildren(true)
    self.body = body
    self.container = container
end

wizard.GetPage = function(self, id)
    local page = self.pages[id]
    if not page then
        page = CreateFrame('Frame', nil, self.body)
        page:SetAllPoints()
        PAGES[id].build(page)
        self:CreatePageAnimations(page)
        self.pages[id] = page
    end
    return page
end

wizard.UpdateSteps = function(self)
    local pending = self.pending
    if not pending or pending.mode ~= 'guided' then
        self.steps = { 'finish' }
    else
        self.steps = { 'scale', 'features', 'styles', 'media' }
        if pending.features.unitFrames then
            table.insert(self.steps, 'unitFrames')
        end
        if onboarding:CanImportCooldownManager() then
            table.insert(self.steps, 'cdm')
        end
        table.insert(self.steps, 'finish')
    end
    self:UpdateHeader()
end

wizard.UpdateDots = function(self, count, active)
    for index = #self.dots + 1, count do
        local dot = self.header:CreateTexture(nil, 'OVERLAY')
        dot:SetTexture(EXFrames.assets.textures.solidWhite)
        dot:SetSize(DOT_SIZE, DOT_SIZE)
        self.dots[index] = dot
    end
    for index, dot in ipairs(self.dots) do
        dot:ClearAllPoints()
        dot:SetShown(index <= count)
        if index <= count then
            dot:SetPoint('RIGHT', self.header, 'RIGHT', -(count - index) * (DOT_SIZE + 6), 0)
            local color = EXFrames.Theme.border
            if index == active then
                color = EXFrames.Theme.accent
            elseif index < active then
                color = EXFrames.Theme.accentDark
            end
            dot:SetVertexColor(unpack(color))
        end
    end
end

wizard.UpdateHeader = function(self)
    if not self.window or not self.pageID then
        return
    end
    local onWelcome = self.pageID == 'welcome'
    self.title:SetText(PAGES[self.pageID].title())
    self.nav:SetShown(not onWelcome)
    if onWelcome then
        self.body:SetPoint('BOTTOM', self.container, 'BOTTOM', 0, PAD)
        self.stepLabel:SetText(L['FIRST TIME SETUP'])
        self:UpdateDots(0, 0)
        return
    end
    self.body:SetPoint('BOTTOM', self.nav, 'TOP', 0, PAD)
    local count = #self.steps
    local isFinish = self.pageID == 'finish'
    self.stepLabel:SetText(string.format(L['STEP %d OF %d'], self.stepIndex, count))
    self:UpdateDots(count, self.stepIndex)
    self.skipButton:SetShown(not isFinish)
    SetButtonText(self.nextButton, isFinish and L['Finish & Reload'] or L['Next'])
end

local function AddTranslation(group, order, xOff, duration)
    local anim = group:CreateAnimation('Translation')
    anim:SetOrder(order)
    anim:SetOffset(xOff, 0)
    anim:SetDuration(duration)
    anim:SetSmoothing('OUT')
    return anim
end

local function AddAlpha(group, order, from, to, duration)
    local anim = group:CreateAnimation('Alpha')
    anim:SetOrder(order)
    anim:SetFromAlpha(from)
    anim:SetToAlpha(to)
    anim:SetDuration(duration)
    anim:SetSmoothing('OUT')
    return anim
end

wizard.CreatePageAnimations = function(self, page)
    local slideIn = page:CreateAnimationGroup()
    page.slideInStart = AddTranslation(slideIn, 1, 0, 0)
    page.slideInMove = AddTranslation(slideIn, 2, 0, SLIDE_IN_DURATION)
    AddAlpha(slideIn, 1, 0, 0, 0)
    AddAlpha(slideIn, 2, 0, 1, SLIDE_IN_DURATION)
    page.slideIn = slideIn

    local slideOut = page:CreateAnimationGroup()
    page.slideOutMove = AddTranslation(slideOut, 1, 0, SLIDE_OUT_DURATION)
    AddAlpha(slideOut, 1, 1, 0, SLIDE_OUT_DURATION)
    slideOut:SetToFinalAlpha(true)
    slideOut:SetScript('OnFinished', function()
        page:Hide()
        page:SetAlpha(1)
    end)
    page.slideOut = slideOut
end

wizard.ShowPage = function(self, id, direction)
    local previous = self.pages[self.pageID]
    for pageID, page in pairs(self.pages) do
        if pageID ~= id and page:IsShown() then
            page.slideIn:Stop()
            if direction and page == previous then
                page.slideOutMove:SetOffset(-direction * SLIDE_OFFSET, 0)
                page.slideOut:Play()
            else
                page.slideOut:Stop()
                page:SetAlpha(1)
                page:Hide()
            end
        end
    end
    local page = self:GetPage(id)
    self.pageID = id
    page.slideOut:Stop()
    page.slideIn:Stop()
    page:SetAlpha(1)
    page:Show()
    PAGES[id].refresh(page)
    self:UpdateHeader()
    if direction then
        page.slideInStart:SetOffset(direction * SLIDE_OFFSET, 0)
        page.slideInMove:SetOffset(-direction * SLIDE_OFFSET, 0)
        page.slideIn:Play()
    end
end

wizard.GoToStep = function(self, index, direction)
    self.stepIndex = index
    self:ShowPage(self.steps[index], direction)
end

wizard.StartMode = function(self, mode)
    self.pending = onboarding:NewPending(mode)
    self:UpdateSteps()
    self:GoToStep(1, 1)
end

wizard.Next = function(self)
    if self.pageID == 'finish' then
        self:Finish()
        return
    end
    self:UpdateSteps()
    self:GoToStep(math.min(self.stepIndex + 1, #self.steps), 1)
end

wizard.Back = function(self)
    if self.stepIndex <= 1 then
        self.pending = nil
        self.stepIndex = 0
        self:ShowPage('welcome', -1)
        return
    end
    self:GoToStep(self.stepIndex - 1, -1)
end

wizard.SkipStep = function(self)
    local reset = PAGES[self.pageID].reset
    if reset then
        reset()
    end
    self:Next()
end

wizard.Finish = function(self)
    if InCombatLockdown() then
        EXUI.utils.printOut(L['You cannot finish the setup during combat.'])
        return
    end
    onboarding:ApplyPending(self.pending)
    self.finished = true
    self.window:HideWindow()
    onboarding:Reload()
end

wizard.Skip = function(self)
    self.finished = true
    onboarding:MarkDone()
    self.window:HideWindow()
    EXUI.utils.printOut(L['Setup skipped. Type /exui setup to run it any time.'])
end

wizard.OnClose = function(self)
    if not self.finished then
        onboarding:MarkDone()
        EXUI.utils.printOut(L['Setup closed. Type /exui setup to run it any time.'])
    end
    self.finished = true
    self.pending = nil
end

wizard.IsShown = function(self)
    return self.window ~= nil and self.window:IsShown()
end

wizard.Show = function(self)
    if not self.window then
        self:Create()
    end
    self.finished = false
    self.pending = nil
    self.stepIndex = 0
    self.window:ShowWindow()
    self:ShowPage('welcome')
end
