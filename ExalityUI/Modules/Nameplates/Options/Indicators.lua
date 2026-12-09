---@class ExalityUI
local EXUI = select(2, ...)

---@class EXUINameplatesOptionsHelpers
local helpers = EXUI:GetModule('np-options-helpers')

---@class EXUINameplatesOptionsIndicators
local indicators = EXUI:GetModule('np-options-indicators')

function indicators:GetMenu()
    return {
        {
            id = 'raidtarget',
            name = 'Raid Target',
            options = function()
                local fields = {
                    helpers.ElementToggle('raidTargetIndicatorEnable'),
                    helpers.Range('Scale', 'raidTargetIndicatorScale', 0.5, 3, 0.1, 50),
                }
                EXUI.utils.append(fields, helpers.PositionFields('raidTargetIndicator', 'XOff', 'YOff'))
                return EXUI.utils.append(fields, {
                    helpers.Dropdown('Frame Strata', 'raidTargetIndicatorFrameStrata', function()
                        return EXUI.const.frameStrata
                    end, 25),
                    helpers.Range('Frame Level', 'raidTargetIndicatorFrameLevel', 0, 200, 1, 25),
                })
            end,
        },
        {
            id = 'mouseover',
            name = 'Mouseover',
            options = function()
                local lightenAmount = helpers.Range('Lighten Amount', 'mouseoverLightenAmount', 0.05, 0.75, 0.05, 25)
                lightenAmount.depends = function()
                    return helpers.Get('mouseoverLightenHealth')
                end
                return {
                    helpers.ElementToggle('mouseoverHighlightEnable'),
                    helpers.Color('Border Color', 'mouseoverHighlightColor', 25),
                    { type = 'spacer', width = 75 },
                    helpers.Toggle('Lighten Health', 'mouseoverLightenHealth', 50),
                    lightenAmount,
                }
            end,
        },
        {
            id = 'targethighlight',
            name = 'Target',
            options = function()
                local dimAlpha = helpers.Range('Dim Alpha', 'targetHighlightDimAlpha', 0.1, 1, 0.05, 25)
                dimAlpha.depends = function()
                    return helpers.Get('targetHighlightDimOthers')
                end
                return {
                    helpers.ElementToggle('targetHighlightEnable'),
                    helpers.Dropdown('Style', 'targetHighlightStyle', function()
                        return {
                            border = 'Border',
                            glow = 'Glow',
                            borderglow = 'Border + Glow',
                        }
                    end, 50),
                    helpers.Color('Color', 'targetHighlightColor', 25),
                    helpers.Toggle('Dim Others', 'targetHighlightDimOthers', 50),
                    dimAlpha,
                }
            end,
        },
    }
end
