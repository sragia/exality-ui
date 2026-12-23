---@class ExalityUI
local EXUI = select(2, ...)

ExalityUI = {}

---@class ExalityFrames
local EXFrames = EXUI.EXFrames

EXFrames:Configure({
    logoPath = [[Interface/Addons/ExalityUI/Assets/Images/logo_icon.png]],
    defaultFontPath = [[Interface/Addons/ExalityUI/Assets/Fonts/DMSans.ttf]],
})

EXUI.const = {
    theme = {

        white           = { 237 / 255, 237 / 255, 237 / 255, 1 }, -- #ededed
        accent          = { 1, 68 / 255, 0, 1 },                  -- #FF4400
        accentLight     = { 1, 110 / 255, 51 / 255, 1 },          -- #FF6E33  button hover
        accentDark      = { 184 / 255, 51 / 255, 0, 1 },          -- #B83300  pressed / deep accent

        background      = { 23 / 255, 20 / 255, 18 / 255, 1 },    -- #171412  main window bg
        backgroundLight = { 38 / 255, 32 / 255, 28 / 255, 1 },    -- #26201C  elevated rows / submenu
        backgroundDeep  = { 13 / 255, 11 / 255, 10 / 255, 1 },    -- #0D0B0A  deepest dark
        backgroundPanel = { 48 / 255, 40 / 255, 34 / 255, 0.4 },  -- #302822  panels / tabs / header


        border         = { 61 / 255, 53 / 255, 48 / 255, 1 },      -- #3D3530  warm neutral border
        borderActive   = { 217 / 255, 69 / 255, 16 / 255, 1 },     -- #D94510  selected border
        borderInactive = { 168 / 255, 158 / 255, 148 / 255, 0.8 }, -- #A89E94  editor unselected
        text           = { 237 / 255, 230 / 255, 223 / 255, 1 },   -- #EDE6DF  warm off-white
        textMuted      = { 138 / 255, 128 / 255, 118 / 255, 1 },   -- #8A8076
        danger         = { 232 / 255, 48 / 255, 80 / 255, 1 },     -- #E83050  close / destructive
        dangerHover    = { 245 / 255, 64 / 255, 96 / 255, 1 },     -- #F54060  close hover
        dangerDark     = { 168 / 255, 30 / 255, 54 / 255, 1 },     -- #A81E36  danger dark
        success        = { 107 / 255, 168 / 255, 50 / 255, 1 },    -- #6BA832  success
        successDark    = { 82 / 255, 130 / 255, 38 / 255, 1 },     -- #528226  success dark
        inProgress     = { 245 / 255, 160 / 255, 32 / 255, 1 },    -- #F5A020  amber progress
        faded          = { 28 / 255, 24 / 255, 22 / 255, 1 },      -- #1C1816  muted button bg
        gray           = { 110 / 255, 100 / 255, 92 / 255, 1 },    -- #6E645C

        minimap        = {
            buttonBg = { 13 / 255, 11 / 255, 10 / 255, 1 },    -- #0D0B0A  ldb / drawer buttons
            mailButtonBg = { 92 / 255, 34 / 255, 8 / 255, 1 }, -- #5C2208  dark accent blend for mail
        },
    },
    textures = {
        frame = {
            bg = [[Interface/Addons/ExalityUI/Assets/Images/Frames/window-bg]],
            closeIcon = [[Interface/Addons/ExalityUI/Assets/Images/Icons/x.png]],
            windowBg = [[Interface/Addons/ExalityUI/Options/Assets/main-bg_2.png]],
            windowTabActive = [[Interface/Addons/ExalityUI/Assets/Images/Talents/tab-active.png]],
            windowTabInactive = [[Interface/Addons/ExalityUI/Assets/Images/Talents/tab-inactive.png]],
            statusBar = [[Interface/Addons/ExalityUI/Assets/Images/Frames/statusBar]],
            iconMask = [[Interface/Addons/ExalityUI/Assets/Images/Frames/icon-mask]],
            settingsIcon = [[Interface/Addons/ExalityUI/Assets/Images/Frames/settings-icon.png]],
            inputs = {
                editboxBg = [[Interface/Addons/ExalityUI/Assets/Images/Frames/editbox-bg]],
                buttonBg = [[Interface/Addons/ExalityUI/Assets/Images/Frames/button-bg.png]],
                chevronDown = [[Interface/Addons/ExalityUI/Assets/Images/Frames/chevronDown]],
            },
            editor = {
                arrowActive = [[Interface/Addons/ExalityUI/Assets/Images/Frames/editor/arrow-active.png]],
                arrowInactive = [[Interface/Addons/ExalityUI/Assets/Images/Frames/editor/arrow-inactive.png]],
            },
            solidBg = [[Interface/Addons/ExalityUI/Assets/Images/Frames/white.png]],
            whiteTextured = [[Interface/Addons/ExalityUI/ExalityFrames/Assets/white-textured.png]],
            gradientBottom = [[Interface/Addons/ExalityUI/Assets/Images/Frames/gradient-bottom.png]],
            gradientTop = [[Interface/Addons/ExalityUI/Assets/Images/Frames/gradient-top.png]],
            gradient = [[Interface/Addons/ExalityUI/Assets/Images/Generic/gradient.png]],
            icons = {
                info = [[Interface/Addons/ExalityUI/Assets/Images/Frames/info_icon.png]],
                fullscreen = [[Interface/Addons/ExalityUI/Assets/Images/Icons/fullscreen.png]],
                minimize = [[Interface/Addons/ExalityUI/Assets/Images/Icons/minimize.png]],
                chevronLeft = [[Interface/Addons/ExalityUI/Assets/Images/Icons/chevron-left.png]],
                chevronRight = [[Interface/Addons/ExalityUI/Assets/Images/Icons/chevron-right.png]],
                plus = [[Interface/Addons/ExalityUI/Assets/Images/Icons/plus.png]],
                duplicate = [[Interface/Addons/ExalityUI/Assets/Images/Icons/duplicate.png]],
                delete = [[Interface/Addons/ExalityUI/Assets/Images/Icons/delete.png]],
                eye = [[Interface/Addons/ExalityUI/Assets/Images/Icons/eye.png]],
                eyeOff = [[Interface/Addons/ExalityUI/Assets/Images/Icons/eye-off.png]],
                auraTypeBorder = [[Interface/Addons/ExalityUI/Assets/Images/Icons/aura-type-border.png]],
                alignRight = [[Interface/Addons/ExalityUI/Assets/Images/Icons/align-right.png]],
            },
            previewIcon = [[Interface/Addons/ExalityUI/Assets/Images/Frames/preview_icon.png]],
        },
        profiles = {
            glow = [[Interface/Addons/ExalityUI/Assets/Images/Profiles/glow.png]],
            more = [[Interface/Addons/ExalityUI/Assets/Images/Profiles/more-icon.png]],
        },
        raidTools = {
            skull = [[Interface/Addons/ExalityUI/Assets/Images/Frames/raid-tools/skull.png]],
        },
        characterFrame = {
            border = {
                empty = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/border-empty.png]],
                uncommon = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/border-uncommon.png]],
                rare = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/border-rare.png]],
                epic = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/border-epic.png]],
                legendary = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/border-legendary.png]],
                max = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/border-max.png]],
                supermax = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/border-supermax.png]],
            },
            slotMask = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/slot-mask.png]],
            highlight = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/highlight.png]],
            dot = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/dot.png]],
            toBlizzIcon = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/to-blizz-icon.png]],
            characterGlow = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/character-glow.png]],
            check = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/check.png]],
            coins = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/coins.png]],
            users = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/users.png]],
            skills = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/skills.png]],
            foreverBackground = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/forever-background.png]],
            tabGlow = EXFrames.assets.textures.tabs.glow,
            input = {
                bg = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/input-bg.png]],
                border = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/input-border.png]],
                buttonBg = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/button-bg.png]],
            },
            gem = {
                empty = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/gem-empty.png]],
                border = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/border-gem.png]],
            },
            stats = {
                bars = {
                    stats = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/stats-bar-stats.png]],
                    header = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/stats-bar-header.png]],
                }
            }
        },
        vignetteGradient = [[Interface/Addons/ExalityUI/Assets/Images/Frames/vignette.png]],
        logo = [[Interface/Addons/ExalityUI/Assets/Images/logo_icon.png]],
        minimap = {
            drawerOpen = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/open.png]],
            mail = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/mail.png]],
            buttonSquareBg = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/button-square-bg.png]],
            buttonSquareBorder = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/button-square-border.png]],
            buttonCircleBg = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/button-circle-bg.png]],
            buttonCircleBorder = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/button-circle-border.png]],
            maskRoundSmall = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/mask-round-small.tga]],
            maskRoundMedium = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/mask-round-medium.tga]],
            maskRoundLarge = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/mask-round-large.tga]],
            maskRoundSmallBorder = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/mask-round-small-border.tga]],
            maskRoundMediumBorder = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/mask-round-medium-border.tga]],
            maskRoundLargeBorder = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/mask-round-large-border.tga]],
            maskRoundSmallExui = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/rounded-small-exui.png]],
            maskRoundMediumExui = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/rounded-medium-exui.png]],
            maskRoundLargeExui = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/rounded-large-exui.png]],
            maskRoundSmallExuiBorder = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/rounded-small-border-exui.png]],
            maskRoundMediumExuiBorder = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/rounded-medium-border-exui.png]],
            maskRoundLargeExuiBorder = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/rounded-large-border-exui.png]],
            maskCircle =[[Interface/Addons/ExalityUI/Assets/Images/Minimap/round-exui.png]],
            maskCircleBorder = [[Interface/Addons/ExalityUI/Assets/Images/Minimap/round-border-exui.png]],
        },
        unitFrames = {
            dispelOverlay = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/dispel-overlay.png]],
            portraitSprite = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Portraits/shape-sprite.png]],
            portraitMaskCircle = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Portraits/circle-mask.png]],
            portraitMaskHexagon = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Portraits/hexagon-mask.png]],
            portraitMaskSquare = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Portraits/square-mask.png]],
            shapeRound4 = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/round-4.png]],
            shapeRound4Border = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/round-4-border.png]],
            shapeRound6 = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/round-6.png]],
            shapeRound6Border = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/round-6-border.png]],
            shapeRound10 = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/round-10.png]],
            shapeRound10Border = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/round-10-border.png]],
            shapeCut4 = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/cut-4.png]],
            shapeCut4Border = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/cut-4-border.png]],
            shapeCut6 = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/cut-6.png]],
            shapeCut6Border = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/cut-6-border.png]],
            shapeCut10 = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/cut-10.png]],
            shapeCut10Border = [[Interface/Addons/ExalityUI/Assets/Images/UnitFrames/Masks/cut-10-border.png]],
        },
        nameplates = {
            glow = [[Interface/Addons/ExalityUI/Assets/Images/Nameplates/glow.png]],
            glow4 = [[Interface/Addons/ExalityUI/Assets/Images/Nameplates/glow-4.png]],
            glow6 = [[Interface/Addons/ExalityUI/Assets/Images/Nameplates/glow-6.png]],
            glow10 = [[Interface/Addons/ExalityUI/Assets/Images/Nameplates/glow-10.png]],
        },
        skins = {
            btnHighlight = [[Interface/Addons/ExalityUI/Assets/Images/Skins/btn-highlight.png]],
            lfgSprite = [[Interface/Addons/ExalityUI/Assets/Images/Skins/LFG/LFG-sprite.png]],
            lfgSpecMask = [[Interface/Addons/ExalityUI/Assets/Images/Skins/LFG/spec-mask.png]],
        },
        bags = {
            bg = [[Interface/Addons/ExalityUI/Assets/Images/Bags/bg.png]],
            border = [[Interface/Addons/ExalityUI/Assets/Images/Bags/bg-border.png]],
            glow = [[Interface/Addons/ExalityUI/Assets/Images/Bags/glow.png]],
            slotBorder = [[Interface/Addons/ExalityUI/Assets/Images/Bags/slot-border.png]],
            slotEmpty = [[Interface/Addons/ExalityUI/Assets/Images/Bags/slot-empty.png]],
            slotMask = [[Interface/Addons/ExalityUI/Assets/Images/Bags/slot-mask.png]],
            sort = [[Interface/Addons/ExalityUI/Assets/Images/Icons/clean.png]],
            deposit = [[Interface/Addons/ExalityUI/Assets/Images/Icons/package-plus.png]],
            buyTab = [[Interface/Addons/ExalityUI/Assets/Images/CharacterFrame/coins.png]],
        },
        cdm = {
            icons = [[Interface/Addons/ExalityUI/Assets/Images/CDM/icons.png]],
        },
    },
    masque = {
        rectangle = {
            border = [[Interface/Addons/ExalityUI/Assets/Images/Masque/Border.png]],
            highlight = [[Interface/Addons/ExalityUI/Assets/Images/Masque/Highlight.png]],
            spellHighlight = [[Interface/Addons/ExalityUI/Assets/Images/Masque/SpellHighlight.png]],
        }
    },
    fonts = {
        Bahnschrift = [[Interface\AddOns\ExalityUI\Assets\Fonts\bahnschrift.ttf]],
        DEFAULT = [[Interface\AddOns\ExalityUI\Assets\Fonts\DMSans.ttf]],
    },
    backdrop = {
        DEFAULT = {
            bgFile = "Interface\\BUTTONS\\WHITE8X8.blp",
            edgeFile = "Interface\\BUTTONS\\WHITE8X8.blp",
            tile = false,
            tileSize = 0,
            edgeSize = 1,
            insets = { left = 0, right = 0, top = 0, bottom = 0 }
        },
        backgroundOnly = {
            bgFile = "Interface\\BUTTONS\\WHITE8X8.blp",
            tile = false,
        },
        pixelPerfect = function(borderSize, region)
            borderSize = borderSize or 1
            local edge = EXUI:ScalePixels(borderSize, region)
            return {
                bgFile = "Interface\\BUTTONS\\WHITE8X8.blp",
                edgeFile = "Interface\\BUTTONS\\WHITE8X8.blp",
                tile = false,
                tileSize = 0,
                edgeSize = edge,
                insets = { left = 0, right = 0, top = 0, bottom = 0 }
            }
        end
    },
    anchorPoints = {
        TOPLEFT = 'TOPLEFT',
        TOPRIGHT = 'TOPRIGHT',
        BOTTOMLEFT = 'BOTTOMLEFT',
        BOTTOMRIGHT = 'BOTTOMRIGHT',
        CENTER = 'CENTER',
        TOP = 'TOP',
        BOTTOM = 'BOTTOM',
        LEFT = 'LEFT',
        RIGHT = 'RIGHT',
    },
    -- Ordered lowest → highest to match in-game frame strata stacking.
    frameStrata = {
        BACKGROUND = { label = 'Background', order = 1 },
        LOW = { label = 'Low', order = 2 },
        MEDIUM = { label = 'Medium', order = 3 },
        HIGH = { label = 'High', order = 4 },
        DIALOG = { label = 'Dialog', order = 5 },
        FULLSCREEN = { label = 'Fullscreen', order = 6 },
        FULLSCREEN_DIALOG = { label = 'Fullscreen Dialog', order = 7 },
        TOOLTIP = { label = 'Tooltip', order = 8 },
    },
    fontFlags = {
        OUTLINE = { label = 'Outline', order = 2 },
        THICKOUTLINE = { label = 'Thick Outline', order = 3 },
        MONOCHROME = { label = 'Monochrome', order = 4 },
        [""] = { label = 'None', order = 1 },
    },
    colWidth = 150,
    colors = {
        red = { 158 / 255, 0, 32 / 255, 1 },
        gray = { 122 / 255, 122 / 255, 122 / 255, 1 },
        accent = { 219 / 255, 73 / 255, 0, 1 },
        accentSecondary = { 0, 153 / 255, 242 / 255, 1 },
        white = { 237 / 255, 237 / 255, 237 / 255, 1 },
    }
}

local ilvlBorders = EXUI.const.textures.characterFrame.border
EXUI.const.ilvlColors = {
    { ilvl = 0,   color = 'ffffffff', border = ilvlBorders.empty },
    { ilvl = 279, color = 'ff26ff3f', border = ilvlBorders.uncommon },
    { ilvl = 292, color = 'ff26e2ff', border = ilvlBorders.rare },
    { ilvl = 305, color = 'ffe226ff', border = ilvlBorders.epic },
    { ilvl = 318, color = 'ffffc526', border = ilvlBorders.legendary },
    { ilvl = 334, color = 'ffff2634', border = ilvlBorders.max },
    { ilvl = 344, color = 'FFF6FF00', border = ilvlBorders.supermax },
}

EXUI.const.crestCurrencyIDs = {
    3442, -- Adventurer
    3443, -- Veteran
    3444, -- Champion
    3445, -- Hero
    3446, -- Myth
}

EXFrames:SetTheme(EXUI.const.theme)

EXUI.IsRetail = function()
    return WOW_PROJECT_ID == 1
end

EXUI.IsForever = function()
    return WOW_PROJECT_ID == 18
end
