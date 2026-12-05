-- Loaded only by tools/wowless/run.sh as the last file of a staged ExalityUI TOC.
local EXUI = select(2, ...)

-- print() is not captured by wowless, so the summary is reported through the error handler.
local lines = {}
local function log(...)
    local parts = {}
    for i = 1, select('#', ...) do
        parts[#parts + 1] = (tostring((select(i, ...))):gsub('%%', ' pct'))
    end
    lines[#lines + 1] = table.concat(parts, ' ')
end

local current = '?'
local function step(label, fn, ...)
    current = label
    local ok, err = xpcall(fn, function(e)
        return tostring(e) .. '\n' .. debugstack(2)
    end, ...)
    if not ok then
        geterrorhandler()('[' .. label .. '] ' .. err)
    end
    return ok
end

local function walkModule(name, entry)
    local controller = EXUI:GetModule('options-controller')
    local fields = EXUI:GetModule('options-fields')
    local module = entry.module
    step(name .. ' select', function()
        controller:SetSelectedModule(name)
        fields:Refresh()
        fields:_RefreshFields()
    end)

    local topTabs = (module.useTabs and module.GetTabs and module:GetTabs()) or { false }
    for _, topTab in ipairs(topTabs) do
        if topTab then
            step(name .. ' tab ' .. tostring(topTab.ID), function()
                fields.tabs:onTabClick(topTab.ID)
                fields:_RefreshFields()
            end)
        end
        local items = module.GetSplitViewItems and module:GetSplitViewItems() or {}
        for _, item in ipairs(items) do
            if item.ID and item.type ~= 'category' and (item.type ~= 'group' or item.selectable) then
                step(name .. ' item ' .. tostring(item.ID), function()
                    fields:SetItemID(item.ID)
                    fields:_RefreshFields()
                end)
                local tabs = module.useInnerTabs and module.GetSectionTabs and module:GetSectionTabs(item.ID) or {}
                for _, tab in ipairs(tabs) do
                    step(name .. ' item ' .. tostring(item.ID) .. ' tab ' .. tostring(tab.ID), function()
                        fields.currTabID = tab.ID
                        if fields.innerTabs then
                            fields.innerTabs:onTabClick(tab.ID)
                        end
                        fields:_RefreshFields()
                    end)
                end
            end
        end
    end
end

local function click(button, script)
    button:GetScript(script or 'OnClick')(button)
end

-- Opens the setup wizard and goes through every mode and step. Reloads are counted instead of run.
local function walkOnboarding()
    local onboarding = EXUI:GetModule('onboarding')
    local wizard = EXUI:GetModule('onboarding-wizard')
    local features = EXUI:GetModule('onboarding-features')
    local typography = EXUI:GetModule('styles-typography')
    local data = EXUI:GetModule('data')
    local profile = data:GetCurrentProfile()
    local reloads = 0
    onboarding.Reload = function() reloads = reloads + 1 end
    log('onboarding pending', onboarding:IsPending(), 'snapshot', onboarding:HasSnapshot())

    -- wowless rejects media registration, so treat ExalityUI's own media as valid while applying.
    local lsm = LibStub('LibSharedMedia-3.0')
    local isValid = lsm.IsValid
    local media = { DMSans = true, Bahnschrift = true, ['ExalityUI Status Bar'] = true, ['ExalityUI Noisy'] = true }
    lsm.IsValid = function(self, kind, key)
        return media[key] or isValid(self, kind, key)
    end
    log('scan before', typography:Scan('font'), typography:Scan('statusbar'))

    step('onboarding slash', function() SlashCmdList.EXALITYUI('setup') end)
    step('onboarding guided', function()
        click(wizard.pages.welcome.presetCard.button)
        wizard:StartMode('guided')
        local visited = {}
        for _ = 1, 20 do
            local page = wizard.pages[wizard.pageID]
            visited[#visited + 1] = wizard.pageID
            if wizard.pageID == 'scale' then
                page.presetDropdown:SetInputValue('auto')
                page.modeDropdown:SetInputValue('advanced')
            elseif wizard.pageID == 'features' then
                for id, toggle in pairs(page.toggles) do
                    if not wizard.pending.features[id] then
                        click(toggle, 'OnMouseDown')
                    end
                end
            elseif wizard.pageID == 'styles' then
                page.dropdown:SetInputValue('cut-6')
            elseif wizard.pageID == 'media' then
                page.fontDropdown:SetInputValue('Bahnschrift')
                page.textureDropdown:SetInputValue('ExalityUI Noisy')
            elseif wizard.pageID == 'unitFrames' then
                click(page.toggles.player, 'OnMouseDown')
            elseif wizard.pageID == 'cdm' then
                click(page.toggle, 'OnMouseDown')
            end
            if wizard.pageID == 'finish' then
                break
            end
            click(wizard.nextButton)
        end
        click(wizard.backButton)
        click(wizard.skipButton)
        log('guided', table.concat(visited, '>'), '|', (wizard.pages.finish.summary:GetText():gsub('\n', ' ')))
        click(wizard.nextButton)
        local _, fonts = typography:Scan('font')
        local _, bars = typography:Scan('statusbar')
        log('applied fonts', fonts.Bahnschrift, 'bars', bars['ExalityUI Noisy'], 'player uf',
            features:IsUnitEnabled('player'), 'reloads', reloads)
        log('setup default style', EXUI:GetModule('styles'):GetDefaultForNew())
    end)
    lsm.IsValid = isValid
    step('onboarding minimal', function()
        onboarding:Show()
        wizard:StartMode('minimal')
        click(wizard.backButton)
        wizard:StartMode('minimal')
        click(wizard.nextButton)
        local on = {}
        for id, value in pairs(features:GetStates()) do
            if value then
                on[#on + 1] = id
            end
        end
        table.sort(on)
        log('minimal on:', table.concat(on, ','), 'mode', data:GetOptionsMode(), 'reloads', reloads)
    end)
    step('onboarding profile', function()
        data:CreateProfile('Smoke Other', false)
        onboarding:Show()
        click(wizard.pages.welcome.profileCard.button)
        log('profile', data:GetCurrentProfile(), 'reloads', reloads)
        data:SetCurrentProfile(profile)
    end)
    step('onboarding skip', function()
        onboarding:Show()
        wizard:Skip()
        onboarding:Show()
        click(wizard.window.close)
    end)
    step('onboarding revert', function()
        onboarding:ConfirmRevert()
        onboarding.revertDialog:HideDialog()
        onboarding:RevertToBlizzard()
        local on = {}
        for id, value in pairs(features:GetStates()) do
            if value then
                on[#on + 1] = id
            end
        end
        log('revert profile', data:GetCurrentProfile(), 'on:', #on, 'reloads', reloads)
        data:SetCurrentProfile(profile)
    end)
end

local function findField(fields, name)
    for _, field in ipairs(fields) do
        if field.name == name then
            return field
        end
    end
end

-- Styles page Fonts / Bar Textures: pick media, uncheck a module, replace one texture, count reload prompts.
local function walkStylesMedia()
    local controller = EXUI:GetModule('options-controller')
    local fields = EXUI:GetModule('options-fields')
    local media = EXUI:GetModule('styles-media-options')
    local typography = EXUI:GetModule('styles-typography')
    local reloadDialog = EXUI:GetModule('options-reload-dialog')
    local showDialog = reloadDialog.ShowDialog
    local prompts = {}
    reloadDialog.ShowDialog = function(_, message) prompts[#prompts + 1] = message end

    local lsm = LibStub('LibSharedMedia-3.0')
    local isValid = lsm.IsValid
    local valid = { DMSans = true, Bahnschrift = true, ['ExalityUI Status Bar'] = true, ['ExalityUI Noisy'] = true }
    lsm.IsValid = function(self, kind, key)
        return valid[key] or isValid(self, kind, key)
    end

    step('styles media font', function()
        controller:SetSelectedModule('Styles')
        fields:Refresh()
        fields:SetItemID('media-font')
        fields:_RefreshFields()
        local options = media:GetOptions('media-font')
        local skipped
        for _, field in ipairs(options) do
            if not skipped and field.type == 'checkbox' then
                skipped = field.name
                field.onChange(false)
            end
        end
        findField(options, 'media-to').onChange('DMSans')
        findField(options, 'media-apply').onClick()
        local _, counts = typography:Scan('font')
        log('styles fonts DMSans', counts.DMSans, 'Bahnschrift', counts.Bahnschrift, 'skipped', skipped,
            'prompt', prompts[#prompts])
        findField(media:GetOptions('media-font'), 'media-all').onClick()
    end)
    step('styles media bars', function()
        fields:SetItemID('media-statusbar')
        fields:_RefreshFields()
        local options = media:GetOptions('media-statusbar')
        findField(options, 'media-from').onChange('ExalityUI Noisy')
        findField(options, 'media-to').onChange('ExalityUI Status Bar')
        findField(options, 'media-apply').onClick()
        local _, counts = typography:Scan('statusbar')
        log('styles bars Noisy', counts['ExalityUI Noisy'], 'Status Bar', counts['ExalityUI Status Bar'],
            'prompts', #prompts, 'items', #media:GetSplitViewItems())
    end)

    lsm.IsValid = isValid
    reloadDialog.ShowDialog = showDialog
end

-- CDM list: empty state, then a group with an item, which should open on the item.
-- Items are not drawn: wowless rejects the duration formatter their cooldown text binds.
local function walkCDM()
    local controller = EXUI:GetModule('options-controller')
    local fields = EXUI:GetModule('options-fields')
    local cdm = EXUI:GetModule('cdm')
    local data = EXUI:GetModule('cdm-data')
    local name = cdm:GetName()
    local applyItem = cdm.ApplyItem
    cdm.ApplyItem = function() end
    step('cdm walk', function()
        controller:SetSelectedModule(name)
        fields:Refresh()
        fields:_RefreshFields()
        local emptyID = fields.currItemID
        local groupID = cdm:CreateNode('group')
        local itemID = cdm:CreateNode('item', groupID)
        fields.currItemID = nil
        fields:Refresh()
        fields:_RefreshFields()
        log('cdm empty', emptyID == nil, 'default is item', fields.currItemID == itemID)
        walkModule(name .. ' (with items)', controller:GetAllModules()[name])
        local secondID = cdm:CreateNode('item', groupID)
        fields:Refresh()
        fields:SetItemID(itemID)
        fields.innerTabs:onTabClick('texts')
        fields:SetItemID(secondID)
        log('cdm keeps tab', fields.currTabID == 'texts')
        local optionsMain = EXUI:GetModule('options-main')
        optionsMain:ToggleOptionsMode()
        log('cdm mode switch keeps item/tab', fields.currItemID == secondID, fields.currTabID == 'texts')
        optionsMain:ToggleOptionsMode()
        fields.innerTabs:onTabClick('conditions')
        fields:SetItemID(groupID)
        log('cdm group falls back', fields.currTabID == 'general')
        fields:SetItemID(itemID)
        fields.innerTabs:onTabClick('texts')
        cdm:CreateNode('item', groupID)
        log('cdm new item opens first tab', fields.currTabID == 'general')
        data:Delete(groupID)
        cdm:Refresh()
        fields.currItemID = nil
        fields:Refresh()
        fields:_RefreshFields()
    end)
    step('cdm nested collapse keeps size', function()
        local parentID, parentNode = data:Create('group')
        parentNode.layout.mode = 'custom'
        local childID, childNode = data:Create('group', parentID)
        childNode.layout.mode = 'row'
        childNode.layout.collapse = true
        local firstID = data:Create('item', childID)
        data:Create('item', childID)
        cdm:Rebuild()
        local childFrame, firstFrame = cdm.frames[childID], cdm.frames[firstID]
        if childFrame and firstFrame then
            local width, height = childFrame:GetSize()
            local present = firstFrame.present
            cdm:SetPresent(firstFrame, not present)
            local afterWidth, afterHeight = childFrame:GetSize()
            cdm:SetPresent(firstFrame, present)
            log('cdm nested collapse size', width, height, afterWidth == width and afterHeight == height)
        else
            log('cdm nested collapse size', 'no frames', childFrame ~= nil, firstFrame ~= nil)
        end
        data:Delete(parentID)
        cdm:Refresh()
    end)
    cdm.ApplyItem = applyItem
end

-- Resource Displays: empty page, a new display's tabs, then the display hosted in a CDM group while previewing.
local function walkResourceDisplays()
    local controller = EXUI:GetModule('options-controller')
    local fields = EXUI:GetModule('options-fields')
    local core = EXUI:GetModule('resource-displays-core')
    local cdm = EXUI:GetModule('cdm')
    local data = EXUI:GetModule('cdm-data')
    local applyItem = cdm.ApplyItem
    local displayID, groupID
    step('rd walk', function()
        controller:SetSelectedModule(core:GetName())
        fields.currItemID = nil
        fields:Refresh()
        fields:_RefreshFields()
        local empty = core:GetOptions(nil, nil)
        displayID = core:CreateNewDisplay()
        core:InitFrames()
        local display = core:GetDB()[displayID]
        log('rd empty', #empty, 'new', display.resourceType)
        fields:Refresh()
        walkModule(core:GetName() .. ' (with display)', controller:GetAllModules()[core:GetName()])

        cdm.ApplyItem = function() end
        local itemID, node
        groupID = data:Create('group')
        itemID, node = data:Create('item', groupID)
        node.source.type = 'resourceDisplay'
        node.source.displayID = displayID
        cdm:Rebuild()
        local slot = cdm:GetFrame(itemID)
        local function placeholder()
            return slot and slot.Placeholder ~= nil and slot.Placeholder:IsShown() and slot:IsShown()
        end
        cdm:SetPreviewAll(true)
        local shownDisplay = placeholder()
        display.visibilityRule = 'hidden'
        core:RefreshDisplayByID(displayID)
        local hiddenDisplay = placeholder()
        cdm:SetPreviewAll(false)
        log('rd slot hosted', core:GetDisplayHost(displayID) ~= nil, 'placeholder shown/hidden/after',
            shownDisplay, hiddenDisplay, placeholder())
    end)
    cdm.ApplyItem = applyItem
    step('rd cleanup', function()
        cdm:SetPreviewAll(false)
        if groupID then
            data:Delete(groupID)
            cdm:Refresh()
        end
        if displayID then
            core:DeleteDisplay(displayID)
        end
        fields.currItemID = nil
        fields:Refresh()
        fields:_RefreshFields()
    end)
end

local function run()
    log('start', GetLocale(), EXUI.IsRetail() and 'retail' or 'forever')
    step('options show', function() EXUI:GetModule('options-main'):Show() end)

    local controller = EXUI:GetModule('options-controller')
    local names = {}
    for name in pairs(controller:GetAllModules()) do
        names[#names + 1] = name
    end
    table.sort(names)
    local main = EXUI:GetModule('options-main')
    local data = EXUI:GetModule('data')
    for pass = 1, 2 do
        if main.ToggleOptionsMode and pass == 2 then
            step('toggle options mode', function() main:ToggleOptionsMode() end)
        end
        for _, name in ipairs(names) do
            step(name, walkModule, name, controller:GetAllModules()[name])
        end
        log('walked', #names, 'option modules in', data.GetOptionsMode and data:GetOptionsMode() or 'default', 'mode')
    end

    step('editor on', function()
        local editor = EXUI:GetModule('editor')
        editor:EnableEditor()
        local active, skipped = {}, {}
        for _, entry in ipairs(editor:GetRegisteredFrameEntries()) do
            table.insert(entry.editorActive and active or skipped, entry.label)
        end
        log('editor movers', #active, 'skipped', table.concat(skipped, ', '))
    end)
    step('editor off', function() EXUI:GetModule('editor'):DisableEditor() end)
    step('slash edit on', function() SlashCmdList.EXALITYUI('edit') end)
    step('editor escape', function()
        local editor = EXUI:GetModule('editor')
        editor.keyboardCapture:GetScript('OnEscapePressed')(editor.keyboardCapture)
        log('editor after escape', editor:IsEditorEnabled())
    end)
    step('slash help', function() SlashCmdList.EXALITYUI('help') end)
    step('slash unknown', function() SlashCmdList.EXALITYUI('nope') end)
    step('options escape', function()
        main:Show()
        local closed = 0
        hooksecurefunc(main.window, 'HideWindow', function() closed = closed + 1 end)
        ExalityUIOptionsEscape:Hide()
        log('options escape closes', closed)
    end)

    local profiles = EXUI:GetModule('profiles')
    step('profiles show', function() profiles:Show() end)
    step('profiles name guards', function()
        profiles:OpenCreate()
        local dialog = profiles.nameDialog
        dialog.input:SetEditorValue('  ')
        dialog.submit()
        dialog.input:SetEditorValue(data:GetCurrentProfile())
        dialog.submit()
        dialog:HideDialog()
    end)
    step('profiles duplicate rename delete', function()
        local current = data:GetCurrentProfile()
        profiles:OpenDuplicate(current)
        profiles.nameDialog.input:SetEditorValue('SmokeCopy')
        profiles.nameDialog.submit()
        profiles:OpenRename('SmokeCopy')
        profiles.nameDialog.input:SetEditorValue('SmokeRenamed')
        profiles.nameDialog.submit()
        log('profiles renamed', data:HasProfile('SmokeRenamed'), not data:HasProfile('SmokeCopy'))
        if profiles:SupportsSpecProfiles() then
            local specID = profiles:GetClassSpecs()[1].id
            profiles:ToggleSpecProfile(specID, 'SmokeRenamed')
            log('profiles spec mapped', profiles:GetSpecProfile(specID))
        end
        local shown = 0
        for _, row in ipairs(profiles.rows) do
            if row:IsShown() then shown = shown + 1 end
        end
        log('profiles rows', shown)
        profiles:ConfirmDelete('SmokeRenamed')
        click(profiles.confirmDialog.buttons[1])
        log('profiles deleted', not data:HasProfile('SmokeRenamed'), current == data:GetCurrentProfile())
    end)
    step('profiles export import', function()
        local current = data:GetCurrentProfile()
        local modules = profiles:GetExportModuleList()
        log('profiles export strings', type(profiles:BuildExportString(current, modules)),
            type(profiles:BuildExportString(current, { modules[1], modules[2] })))
        profiles:OpenExport(current)
        click(profiles.moduleDialog.selectAll, 'OnMouseDown')
        log('profiles export none', #profiles:GetSelectedModules())
        profiles.moduleDialog:HideDialog()
        local imports = {
            full = { name = current, data = data:GetProfileData(current) },
            partial = { name = current, partial = true, modules = { modules[1].id, modules[2].id }, data = {} },
        }
        for label, importData in pairs(imports) do
            local opened = profiles:OpenImportOptions(importData)
            local count = 0
            for _ in pairs(profiles.moduleDialog.visible) do count = count + 1 end
            profiles.moduleDialog.intoCurrent:SetValue('value', not profiles.moduleDialog.intoCurrent.value)
            log('profiles import ' .. label, opened, count, profiles.moduleDialog.nameInput:IsShown(),
                #profiles:GetSelectedModules())
            profiles.moduleDialog:HideDialog()
        end
        profiles:OpenImport()
        profiles.textDialog:SetText('garbage')
        profiles:ReadImport()
        log('profiles import invalid', profiles.textDialog.hint:GetText())
        profiles.textDialog:Close()
    end)
    if profiles:SupportsSpecProfiles() then
        step('spec profiles enable', function() profiles:SetSpecProfilesEnabled(true) end)
        step('spec profiles check', function() profiles:CheckSpecProfile() end)
        log('spec profile label', profiles.profileLabel and profiles.profileLabel:GetText())
        step('spec profiles dialog', function() profiles:ShowSpecDialog('Spec', data:GetCurrentProfile()) end)
        step('spec profiles reshow', function() profiles:Show() end)
        step('spec profiles disable', function() profiles:SetSpecProfilesEnabled(false) end)
        log('profile label', profiles.profileLabel and profiles.profileLabel:GetText())
    end

    if EXUI.SmokeExtra then
        for label, fn in pairs(EXUI.SmokeExtra) do
            step('extra ' .. label, fn)
        end
    end
    step('rd number styles', function()
        local helpers = EXUI:GetModule('resource-displays-helpers')
        log('rd formats', helpers:FormatPowerText('current', 1234567, 2000000, 'abbreviated'),
            helpers:FormatPowerText('current', 1234567, 2000000, 'full'),
            helpers:FormatPowerText('current/max', 1234567, 2000000, 'plain'),
            helpers:FormatPowerText('percent', 1234567, 2000000, nil, 61.7),
            helpers:FormatPowerText('current-percent', 1234567, 2000000, 'full', 61.7),
            helpers:FormatPowerText('percent', 5, 10))
    end)
    step('changelog', function()
        local changelog = EXUI:GetModule('changelog')
        changelog:Show()
        changelog:Layout(true)
        if changelog.window then
            changelog.window:Hide()
        end
    end)
    step('damage meter styles', function()
        local meters = EXUI:GetModule('damage-meters')
        local ID, frame = next(meters.frames)
        if not ID then
            log('dm styles: no window')
            return
        end
        local db = meters:GetWindowDB(ID)
        local oldWindow, oldBar = db.windowStyle, db.barStyle
        meters:UpdateValue(ID, 'windowStyle', 'round-6')
        meters:UpdateValue(ID, 'barStyle', 'cut-4')
        local oldIcon = meters:GetIconValue(ID, 'style')
        meters:UpdateIconValue(ID, 'style', 'round-4')
        meters:UpdateById(ID)
        local bars = EXUI:GetModule('damage-meters-bars')
        local row = bars:CreateRow(frame.scrollChild)
        bars:ApplyStyle(row, meters:GetWindowDB(ID))
        log('dm styles window', frame.meterShape and frame.meterShape.Border:IsShown(),
            'row', row and row.shape and row.shape.Border:IsShown(), 'icon', row and row.iconShape and row.iconShape.enabled)
        meters:UpdateIconValue(ID, 'style', oldIcon)
        meters:UpdateValue(ID, 'windowStyle', oldWindow)
        meters:UpdateValue(ID, 'barStyle', oldBar)
        meters:UpdateById(ID)
        log('dm styles cleared', frame.meterShape and not frame.meterShape.Border:IsShown())
    end)
    step('cdm import', function()
        local catalog = EXUI:GetModule('cdm-catalog')
        local data = EXUI:GetModule('cdm-data')
        local getLists, buildEntry, buildAura = catalog.GetViewerLists, catalog.BuildCooldownEntry, catalog.BuildAuraEntry
        catalog.GetViewerLists = function()
            local cooldown = { spellID = 1, flags = 0 }
            return { essential = { cooldown, cooldown }, utility = { cooldown }, buffs = { { spellID = 2, linkedSpellIDs = {} } }, bars = {} }
        end
        catalog.BuildCooldownEntry = function()
            return { name = 'Fake', icon = 135000, source = { type = 'spell', spellID = 1 } }
        end
        catalog.BuildAuraEntry = function()
            return { name = 'Fake Aura', icon = 136000, spellIDs = { 2 }, unit = 'player', filter = 'HELPFUL' }
        end
        local ok, mainID = pcall(EXUI:GetModule('cdm-prefill').CreateGroups, EXUI:GetModule('cdm-prefill'), true)
        catalog.GetViewerLists, catalog.BuildCooldownEntry, catalog.BuildAuraEntry = getLists, buildEntry, buildAura
        if not ok then
            error(mainID)
        end
        local main = data:GetNode(mainID)
        local parts = {}
        for _, child in ipairs(data:GetChildren(mainID)) do
            parts[#parts + 1] = string.format('%s line %s icon %s items %d', child.node.name, tostring(child.node.line),
                tostring(child.node.icon), #data:GetChildren(child.id))
        end
        log('cdm import main', main.name, main.layout.mode, main.position.anchorPoint, main.position.YOff,
            'children:', table.concat(parts, '; '))
        data:Delete(mainID)
        EXUI:GetModule('cdm'):Refresh()
    end)
    step('cdm', walkCDM)
    step('resource displays', walkResourceDisplays)
    step('onboarding', walkOnboarding)
    step('styles media', walkStylesMedia)
    log('done')
    geterrorhandler()('EXUI-SMOKE ' .. table.concat(lines, ' | '))
end

local frame = CreateFrame('Frame')
frame:RegisterEvent('PLAYER_ENTERING_WORLD')
frame:SetScript('OnEvent', function(self)
    self:UnregisterAllEvents()
    C_Timer.After(1, run)
end)
