---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUINameplatesOptionsHelpers
local helpers = EXUI:GetModule('np-options-helpers')

---@class EXUINameplatesOptionsBehavior
local behavior = EXUI:GetModule('np-options-behavior')

function behavior:GetMenu()
    return {
        {
            id = 'stacking',
            name = 'Stacking',
            options = function()
                return {
                    helpers.CVarToggle('Stack Enemies', 'stackEnemies', 50),
                    helpers.CVarToggle('Stack Friendlies', 'stackFriendlies', 50),
                    helpers.CVarRange('Overlap Horizontal', 'overlapH', 0.1, 3, 0.05, 50),
                    helpers.CVarRange('Overlap Vertical', 'overlapV', 0.1, 3, 0.05, 50),
                }
            end,
        },
        {
            id = 'visibility',
            name = 'Visibility',
            options = function()
                return {
                    helpers.CVarToggle('Always Show Nameplates', 'showAll'),
                    { type = 'title', label = 'Enemy', width = 100, size = 18 },
                    helpers.CVarToggle('Enemies', 'showEnemies', 33),
                    helpers.CVarToggle('Minions', 'showEnemyMinions', 33),
                    helpers.CVarToggle('Minor', 'showEnemyMinus', 33),
                    helpers.CVarToggle('Pets', 'showEnemyPets', 33),
                    helpers.CVarToggle('Guardians', 'showEnemyGuardians', 33),
                    helpers.CVarToggle('Totems', 'showEnemyTotems', 33),
                    { type = 'title', label = 'Friendly', width = 100, size = 18 },
                    helpers.CVarToggle('Players', 'showFriendlyPlayers', 33),
                    helpers.CVarToggle('Minions', 'showFriendlyPlayerMinions', 33),
                    helpers.CVarToggle('NPCs', 'showFriendlyNpcs', 33),
                }
            end,
        },
        {
            id = 'offscreen',
            name = 'Off-screen',
            options = function()
                local behindDistance = helpers.CVarRange('Target Behind Distance', 'targetBehindMaxDistance', 0, 60, 1, 50)
                behindDistance.advanced = true
                return {
                    helpers.CVarToggle('Show Off-screen', 'showOffscreen'),
                    helpers.CVarDropdown('Target Radial', 'targetRadialPosition', function()
                        return {
                            [0] = 'Off',
                            [1] = 'Target only',
                            [2] = 'All in combat',
                        }
                    end, 50),
                    behindDistance,
                }
            end,
        },
        {
            id = 'distance',
            name = 'Distance',
            options = function()
                return {
                    helpers.CVarRange('NPC Distance', 'maxDistance', 1, 100, 1, 50),
                    helpers.CVarRange('Player Distance', 'playerMaxDistance', 1, 100, 1, 50),
                }
            end,
        },
        {
            id = 'scale',
            name = 'Scale',
            options = function()
                local occludedAlpha = helpers.CVarRange('Occluded Alpha', 'occludedAlphaMult', 0, 1, 0.05, 33)
                occludedAlpha.tooltip = { text = 'Opacity of nameplates for units out of line of sight, for example behind a wall.' }
                return {
                    helpers.CVarRange('Target Scale', 'selectedScale', 0.5, 2, 0.05, 33),
                    helpers.CVarRange('Min Scale', 'minScale', 0.5, 2, 0.05, 33),
                    helpers.CVarRange('Max Scale', 'maxScale', 0.5, 2, 0.05, 33),
                    occludedAlpha,
                }
            end,
        },
    }
end
