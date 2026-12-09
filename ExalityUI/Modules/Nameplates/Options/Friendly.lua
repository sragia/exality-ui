---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUINameplatesOptionsHelpers
local helpers = EXUI:GetModule('np-options-helpers')

---@class EXUINameplatesCore
local npCore = EXUI:GetModule('np-core')

---@class EXUINameplatesOptionsFriendly
local friendly = EXUI:GetModule('np-options-friendly')

local function cvarToggle(label, key, width)
    local field = helpers.CVarToggle(label, key, width)
    local apply = field.onChange
    field.onChange = function(value)
        apply(value)
        npCore:UpdateAllPlates()
    end
    return field
end

function friendly:GetMenu()
    local guildColor = helpers.Color('Color', 'friendlyGuildColor', 25)
    guildColor.depends = function()
        return helpers.Get('friendlyGuildColorEnable')
    end
    local friendColor = helpers.Color('Color', 'friendlyFriendColor', 25)
    friendColor.depends = function()
        return helpers.Get('friendlyFriendColorEnable')
    end

    return {
        {
            id = 'display',
            name = 'Display',
            options = function()
                return {
                    cvarToggle('Name Only', 'friendlyNameOnly', 33),
                    cvarToggle('Class Color on Name', 'friendlyNameClassColor', 33),
                    cvarToggle('Show Realm Name', 'friendlyShowRealm', 33),
                }
            end,
        },
        {
            id = 'font',
            name = 'Name Font',
            options = function()
                return helpers.FontFields('friendlyName')
            end,
        },
        {
            id = 'colors',
            name = 'Colors',
            options = function()
                return {
                    helpers.Toggle('Color Guild Members', 'friendlyGuildColorEnable', 50),
                    guildColor,
                    helpers.Toggle('Color Friends', 'friendlyFriendColorEnable', 50),
                    friendColor,
                }
            end,
        },
        {
            id = 'hitbox',
            name = 'Hit Box',
            options = function()
                return {
                    helpers.Range('Width', 'friendlyHitWidth', 1, 400, 1, 50),
                    helpers.Range('Height', 'friendlyHitHeight', 1, 80, 1, 50),
                }
            end,
        },
    }
end
