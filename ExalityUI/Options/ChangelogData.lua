---@class ExalityUI
local EXUI = select(2, ...)

-- Entry: { 'Tag', 'Text', { 'Sub item', ... } } or plain 'Text'. Multiple tags: { { 'Tag', 'Tag' }, 'Text' }.
-- Forever specific entry: { 'Tag', 'Text', forever = true } (tag can be nil for untagged: { nil, 'Text', forever = true }).
-- Version fields: version, subtitle, intro, changes, sections ({ title, new, forever, text, changes }), notes.
EXUI.GetChangelog = function()
    return {
        {
            version = '0.9.17',
            changes = {
                { 'Options',         'Clicking a group name in the list now opens its options and expands it. The arrow on the right only expands or collapses' },
                { 'Options',         'Side menu items now fade their text color and show a soft glow on hover. Tabs and list items also fade on hover instead of snapping' },
                { 'Options',         'Dropdowns now fade and unfold when opened' },
                { 'Notifications',   'Added background with color option. Loot pickups can color it by item quality' },
                { 'Notifications',   'Icons can now be zoomed and use Styles, with border and shadow options' },
                { 'Notifications',   'Notifications now slide in and out, and the rest move smoothly into place' },
                { 'Notifications',   'Hovering a notification keeps it from hiding. Loot pickups show the item or currency tooltip on hover' },
                { 'Quest Log',       'Quests that require gold now show it as an objective' },
                { 'Quest Log',       'Quest details now list objectives with their progress above rewards' },
                { 'Quest Log',       'Fix thin lines showing between map tiles and map corners growing rounder when zoomed in' },
                { 'Tweaks',          'Loot pickup notifications now show looted gold, including your share when it is split' },
                { 'Tweaks',          'Quest items in loot pickup notifications are now shown in quest yellow with a quest icon after the name' },
                { 'Tweaks',          'Fix loot pickup notifications not showing while loot roll frames or the loot window were enabled' },
                { 'Chat',            'Fix /dump and other printed output missing lines, or not showing at all when printed again' },
                { 'Chat',            'Copy Chat now shows plain text in a text box that can be selected and copied. Falls back to the old view when the tab has restricted messages' },
                { 'General',         "Fix UI Scale being set to 1 on new characters and profiles. The game's UI Scale is now only changed if you set it in ExalityUI" },
                { 'Character Frame', 'Off-hand enchant now shows below the item instead of next to it',                                                                              forever = true },
                { 'Character Frame', 'Fix Lua error when holding Alt over the ammo slot',                                                                                            forever = true },
                { 'Minimap',         'Minimap button options now only list buttons from addons that are loaded. Settings for the others are kept' },
                { 'Action Bars',     'Spell picker (Ctrl + Right Click) now lists spells that are not on any bar at the top' },
                { 'Minimap',         'Fix mail button showing at the top left of the minimap until hovered',                                                                         forever = true },
                { 'Styles',          'Fix icon masks squeezing icons into a corner on 12.2' },
                { 'Styles',          'New CDM items, aura displays, resource displays, damage meter windows, custom texts and data brokers now start with the font and bar texture picked in Setup or on the Styles page' },
                { 'Styles',          'Added Default for New Items under a style\'s Usage tab. New resource displays, aura display groups (including unit frame and nameplate auras) and Cooldown Manager groups and items start with that style' },
                { 'Objective Tracker', 'Fix Lua error when a quest popup (Quest Discovered!) is shown' },
                { 'Skins',           'Fix Lua error and missing skin in the Professions Book on 12.2' },
                { 'Action Bars',     'Fix Lua errors on buttons with charges during combat on 12.2' },
                { 'Damage Meters',   'Fix Lua error in combat on 12.2. On Retail bars stay empty during combat and fill again once it ends, values keep updating' },
                { 'Action Bars',     'Fix queue status eye overlapping the micro menu on 12.2. It sits next to the menu again and hides or fades with it, unless moved in Edit Mode' },
                { 'Minimap',         "Blizzard's event button now shows around the minimap instead of being hidden" },
                { 'Objective Tracker', 'Added Show Quest Level option to show the level before quest titles' },
                { 'Objective Tracker', 'Tracker now hides in the Training Room, same as the default one' },
                { 'Resource Displays', 'Added Cost Prediction to power bars. While casting, the part of the bar the spell will spend shows in its own texture and color' },
                { 'Action Bars',     'Added Marching Ants and Pandemic glow types, same as the ones Blizzard uses' },
                { 'Unit Frames',     'Aura glows can now use Marching Ants and Pandemic glow types' },
                { { 'Unit Frames', 'Aura Displays' }, 'Pandemic Glow has a Style option: Border, Pandemic or Marching Ants' },
                { 'Unit Frames',     'Added Orientation (Horizontal / Vertical) and Reverse Fill for health and power bars. Absorbs follow the health bar direction' },
                { 'Unit Frames',     'Fix Lua error for disconnected units when using custom health color' },
                { 'Cooldown Manager', 'List now shows this character\'s groups first and other characters\' groups in their own sections. It no longer opens on another character\'s group' },
                { 'Cooldown Manager', 'Create and Create Group no longer add to another character\'s group. Added Copy to This Character / Make Visible to All for other characters\' groups' },
                { 'Cooldown Manager', 'With nothing set up on this character, options open on a page to create a cooldown or group, or fill groups from Blizzard\'s Cooldown Manager' },
                { 'Options',         'Added Advanced Options toggle at the bottom of the options window. When off, fine tuning settings like offsets, spacing, padding and strata are hidden. New installs start with it off' },
                { 'General',         'Added Frame Strata and Frame Level options to unit frames, action bars, XP bar, notifications, data brokers, objective tracker, damage meters, raid tools, flight timer, bags and aura displays. Default keeps the current layering' },
                { 'General',         'Added text Shadow options (toggle, offset and color) everywhere a font outline can be picked: Aura Displays, Nameplates, Resource Displays, Damage Meters, Objective Tracker, Mythic+ Timer, XP Bar, Notifications, Minimap, Data Brokers and Raid Tools' },
                { 'General',         'Added Language option. ExalityUI follows the game language by default and can be switched to English, Deutsch, Español, Français, Italiano, Português, Русский, Korean, Simplified and Traditional Chinese, Latviešu, Polski, Українська or Türkçe. Options window, module settings, Profiles and Styles are translated' },
                { 'Action Bars',     'Performance: pet bar, vehicle leave button and cooldown debug no longer react to events from other units or while disabled' },
                { 'Profiles',        'Added Specialization Profiles: pick a profile per specialization and ExalityUI offers to switch to it (with a reload) when you change spec. On Forever this works with dual spec, picking a profile for your primary and secondary talents' },
                { 'Nameplates',      'Performance: group roster changes and leaving combat no longer restyle every nameplate. Quest updates are throttled and skipped when Color Quest is off, classification changes recolor only that nameplate' },
                { 'Unit Frames',     'Performance: cast, boss range and selection highlight events are only registered when those features are used' },
                { 'Data Brokers',    'Performance: FPS, Clock, Gold, Guild and Friends brokers only update while a data broker display (ours or another addon\'s) shows them' },
                { 'Aura Displays',   'Performance: entering and leaving combat skips displays without combat load conditions, and mouseover is only tracked when a display uses it' },
                { 'Setup',           'Added first time setup: Minimal, Guided Setup (UI scale, features, style, fonts and bar textures, unit frames, Cooldown Manager), use an existing profile or skip. Open it again with /exui setup or the Setup link in options. Revert to Blizzard UI is available in General' },
                { 'Chat',            'Performance: the chat window does much less work every frame while the input box is closed' },
                { 'Damage Meters',   'Performance: meters stop updating a few seconds after combat ends instead of updating all the time, and cache styling' },
                { 'Resource Displays', 'Performance: shapeshifting only refreshes displays that show or hide, color curves and Essence timers are cached' },
                { 'General',         'Performance: Raid Tools encounter timer and Minimap coordinates only redraw when their value changes' },
                { 'Cooldown Manager', "Performance: only items that read Blizzard's Cooldown Manager refresh when it changes, target changes only refresh items with a range, and events are skipped while nothing can load on this character" },
                { 'Styles',          'New "Fonts & Bar Textures" section on the Styles page: see which fonts and bar textures are in use and replace them everywhere or only in selected modules' },
                { 'Unit Frames',     'Fix Lua error from the [perhp:decimal] tag when health values are restricted, e.g. in combat in instances' },
                { 'Nameplates',      'Fix possible Lua errors from threat and co-tank coloring when threat or group roles are restricted. Threat coloring is skipped while they are hidden' },
                { 'Options',         'Settings of a turned off element or feature are now hidden until it is turned on: unit frame and nameplate texts, cast bars and indicators, Action Bar paging, Micro Menu and Bag Bar, Raid Tools, Quest Log, Loot Roll Frames and XP Bar' },
                { 'Options',         'Font Flag and Frame Strata dropdowns now read None, Outline, Thick Outline, Monochrome and Low, Medium, High and so on instead of internal names' },
                { 'Options',         'Position labels are the same everywhere: Anchor Point, Relative Anchor Point, X Offset and Y Offset. Aura editors use Font Flag like the rest' },
                { 'Options',         'Empty Aura Displays and Data Brokers pages now have a create button' },
                { 'Options',         'Descriptions in options are quieter and padded, so they no longer crowd the fields around them' },
                { 'Options',         'Added tooltips to Action Bar paging, Damage Meter Update Interval, Nameplate Occluded Alpha and Bottom Vignette' },
                { 'Nameplates',      'Fix options that depend on a toggle (absorbs, mouseover lighten) not showing or hiding until the page was reopened' },
                { 'Tweaks',          'Tweaks are listed in a fixed order and can be translated. Flight Timer layering options show right after turning it on' },
                { 'Unit Frames',     'Removed a duplicate Spark Color option from cast bar options' },
                { 'Options',         'Cast bar Spark Width, Empowered Stage Width, detached cast bar offsets and Damage Meter Update Interval are now under Advanced Options' },
                { 'Resource Displays', 'With no displays yet, the page has a create button' },
                { 'Resource Displays', 'Fix new displays on Elemental Shamans starting as the Enhancement Maelstrom bar' },
                { 'Resource Displays', 'Added tooltips to Show Always When Available, Fade On Show, Resource Color Curve, stack, cap and Stagger thresholds and the rune countdown. Rune and Essence On CD Color and CD Text options are now On Cooldown Color and Countdown' },
                { 'Resource Displays', 'Frame Strata lists every strata, the same as other modules' },
                { 'Resource Displays', 'Fix Lua errors on the Stagger display in combat on 12.2. When the amount is hidden from addons, the bar, threshold colors, percent text and Hide When No Stagger keep working' },
                { 'Options',         'Edit Mode can no longer be entered in combat and closes when combat starts. Escape exits it, and its panel lists the keyboard controls (arrow keys nudge, Shift moves 10px, Tab picks the next frame)' },
                { 'Options',         'Turned off unit frames, action bars, Micro Menu, Bag Bar, XP Bar, Raid Tools, Damage Meter windows and Data Brokers no longer show in Edit Mode. Deleted Data Brokers no longer leave an empty frame there' },
                { 'Options',         'Escape closes the options and Profiles windows. The Profiles and Edit Mode buttons show what they are on hover' },
                { 'General',         '/exui edit toggles Edit Mode and /exui help lists the commands. Unknown commands show that list instead of opening options' },
                { 'General',         'Minimap button tooltip lists its actions. Right-click now toggles Edit Mode, left-click still opens options' },
                { 'Profiles',        'Creating a profile with the name of an existing one no longer overwrites it' },
            },
            sections = {
                {
                    title = 'Cooldown Manager',
                    new = true,
                    text = {
                        'Replaces Cooldowns. Track spells, items, equipment slots, buffs and debuffs as icons or bars, laid out in groups with their own look, texts and load conditions. Existing Cooldowns are moved over automatically and keep their positions.',
                    },
                    changes = {
                        "Create Group can fill groups from Blizzard's Cooldown Manager, its current setup or default, with the same order, size and layout",
                        "Pick spells and auras straight from Blizzard's Cooldown Manager list with search, or type any spell ID or name. Picked auras get their unit and buff/debuff type set for you",
                        'Link buffs or debuffs to a cooldown to show their icon, swipe and texts while active',
                        "Debuffs you cast on yourself, like Arcane Blast, show while Blizzard's Cooldown Manager has them active",
                        'Fade In / Out option under Appearance with its own fade in and fade out time. Groups pass it on to their items',
                        'Conditions tab with "When ... then ..." rules for glow (including Blizzard-style Proc, Marching Ants, Flash and Pandemic), border, alpha, desaturate, colors and text size, position or visibility (can be limited, as much as blizz allows)',
                        'Grid, Custom Lines and Aura Row layouts, with a live preview to drag, reorder and add items',
                        'Export and import single cooldowns or whole groups. Old Cooldowns strings can be imported too',
                        "Dispel Type Color border option colors aura borders by the aura's dispel type (Magic, Curse, Disease, Poison, Bleed)",
                        "Items in an Aura Row always use the row's Aura Unit. Items that don't fit the row get a warning icon in the list, with an explanation in their options",
                        "Resource Displays can be put into groups: pick Resource Display as an item's Source, add one with the group's \"+\", or use Add to Cooldown Manager Group in the display's options. The display keeps its own look and visibility, and Close Gaps closes its spot while it is hidden",
                    },
                },
            }
        },
        {
            version = '0.9.16',
            changes = {
                { 'Loot',            'Added custom loot roll frames. Shows how many and who picked Need, Greed, Transmog or Pass, and who is still deciding. Has anchor, grow direction and preview options. Enable it in Custom Windows > Loot' },
                { 'Loot',            "Added custom loot window (/loot) with encounter selection and roll winners. Hover the winner to see everyone's rolls" },
                { 'Custom Windows',  'Options are now split per window' },
                { 'Damage Meters',   'Dropdowns now use the same style as the minimap button drawer' },
                { 'Character Frame', 'Background now uses the same art as retail from talent UI per spec',                                                                                                                                       forever = true },
                { 'Quest Log',       'Map no longer switches to your current zone while open when moving between zones. Opening the map still shows your current zone' },
                { 'Chat',            'Arrow keys now move the cursor in the chat input' },
                { 'Bags',            'Other addons can now add their own markers to bag and bank items' },
                { 'Bags',            'Fix equipped bags not being able to be picked up. Bags in the bag bar can now be dragged or clicked to move, swap or unequip them' },
                { 'Bags',            'Pinned items are now saved per character. Your current pins move to the first character you log in with' },
                { 'XP Bar',          'Adjusted styling of the bar. Added Spark Color option' },
                { 'Action Bars',     'Spell picker (Ctrl + Right Click) now shows spell rank next to spells that have one',                                                                                                                      forever = true },
                { 'Talents',         'Fix not being able to view or activate second spec after buying dual spec. Spec buttons now only change which spec you are viewing, and Apply Changes turns into Activate when viewing the inactive one',  forever = true },
            }
        },
        {
            version = '0.9.15',
            changes = {
                { 'Quest Log', 'Added search above the quest log' },
                { 'XP Bar',    'Bar Style is now also applied to the end of the filled bar' },
                { 'Chat',      'Fix old messages (addon prints, Guild MOTD, played time, etc.) showing up again in chat after loading screens' },
                { 'Talents',   'Talent changes are no longer applied instantly. Pick your talents and press Apply Changes, or Reset to undo them', forever = true },
                { 'Quest Log', 'Reward choices are now shown first with a "Choose one of" label, followed by rewards you also receive' },
                { 'Quest Log', 'Added quest count above the quest log. Turns red when your quest log is full' },
                { 'Quest Log', 'Map, quest list, details and coordinates now all have the same rounded corners regardless of map size' },
                { 'Quest Log', 'Quest level is now shown as a colored tag next to the tracking icon',                                              forever = true },
            }
        },
        {
            version = '0.9.14',
            changes = {
                { 'Bags',              'Added Keys section below reagents that shows keys in your keyring. Hidden when you have no keys',                                                                                                                      forever = true },
                { 'Quest Log',         'Clicking a quest on the map now opens its details and scrolls the quest list to it' },
                { 'Bags',              'Item tooltips now show how many you have in your bags, bank and warband bank, along with the total when it is in more than one place. Can be turned off in Bags options' },
                { 'Objective Tracker', 'Added option to group quests by the same categories as the quest log. Quests from your current zone are always on top, followed by the closest ones. Categories can be collapsed and have their own underline options' },
                { 'Chat',              'Fix level up messages (and stat increases on Forever) not showing in chat' },
                { 'Bags',              'Hovering an equipped bag now highlights the slots that belong to it' },
                { 'Tweaks',            'Added Flight timer. Shows where you are flying from and to, every stop along the way, and how much time is left to each of them. Times get more accurate the more you fly. Can be moved in the editor' },
                { 'Broker',            'Fix Guild broker not coloring members in your zone green' },
                { 'Resource Displays', 'Fix Combo Points not updating when changing targets',                                                                                                                                                                  forever = true },
                { 'Map',               'Fix Questie icons not showing on the map with the latest Questie version',                                                                                                                                             forever = true },
            }
        },
        {
            version = '0.9.13',
            changes = {
                { 'Bags',            'Fix bag tooltip staying on screen after closing bags while hovering an equipped bag' },
                { 'Bags',            'Pinned items now show the total count of all stacks in your bags and use the first stack found. Pins no longer disappear when you run out, they show desaturated with 0 count' },
                { 'Quest Log',       'Failed quests now show a red "Failed" line under their objectives' },
                { 'Quest Log',       'Completed quests have a green glow in the background' },
                { 'Quest Log',       'Fix collapsed headers re-opening when other addons (e.g. RXPGuides) expand the quest log' },
                { 'XP Bar',          'Added Bar Texture option' },
                { 'Skins',           'Talents/Spellbook skin is temporarily disabled while it gets fixed' },
                { 'Skins',           'World Map skin is temporarily disabled while it gets fixed' },
                { 'Merchant',        'Fix other windows (professions, etc.) opening on top of the merchant window' },
                { 'Bags',            'Bank now shows its bag slots. Locked slots can be bought by clicking the next one, and bags can be put into bought slots',                                                     forever = true },
                { 'Character Frame', 'Added background art',                                                                                                                                                         forever = true },
                { 'Map',             'Added Questie support. Questie icons now show on the map',                                                                                                                     forever = true },
                { 'Minimap',         'Fix mail icon showing up in the top left corner until hovered',                                                                                                                forever = true },
            }
        },
        {
            version = '0.9.12',
            changes = {
                { 'Character Frame', 'Fix enchants and gems not updating right away after applying them' },
                { 'Auras',           'Fix Item Enchants (poisons, oils, etc.) not being visible. They now use the look of the first aura group in the display' },
                { 'Quest Log',       'Show experience in quest rewards' },
                { 'Quest Log',       'Fix some item rewards (mostly gear) not showing up in quest rewards' },
                { 'Quest Log',       'Show item level for gear rewards instead of item count' },
                { 'Quest Log',       'Item rewards glow in their rarity color' },
                { 'Talents',         'Talents locked behind spending more points are faded, and their tooltip shows how many more points you need' },
                { 'Action Bars',     'Ctrl+Right Click spell picker got a new look, and spells not on any bar are highlighted in blue like in the spellbook' },
                { 'Quest Log',       'Added player and cursor coordinates below the map. Can be turned off in Custom Windows settings' },
                { 'Chat',            'Links in chat messages can now be clicked to open a dialog to copy them' },
                { 'Chat',            'Shift+Click on a player name now looks them up (/who) when the chat input is closed, same as default chat' },
                { 'Minimap',         'Added Circle shape and EXUI Style rounded shapes (Small, Medium, Large)' },
                { 'Minimap',         'Minimap buttons can now use Square or Circle background shapes with a border and Border Color option, and the Button Drawer now follows these background settings' },
                { 'Minimap',         'Button Drawer and Addon Compartment menus now use the same row look as Quest Log rewards' },
                { 'Minimap',         'Expansion Button now only shows when the game makes it available, instead of appearing while editing the minimap' },
                { 'Styles',          'Fix style icon previews in the styles list',                                                                                                                       forever = true },
            }
        },
        {
            version = '0.9.11',
            changes = {
                { { 'Resource Displays', 'XP Bar' }, 'Added Styles support. See Styles' },
                { 'Objective Tracker',               'Show timer bar for quests that have time limit' },
                { 'Objective Tracker',               'Added option to color quest titles by difficulty' },
                { 'Chat',                            'Added Skill-ups, Experience, Honor, Reputation, Misc Info, Pet Info, Battleground and Target Icons groups to chat tabs. Existing tabs follow their System setting' },
                { 'Chat',                            'Fix map pin links not being clickable in system messages' },
                { 'Quest Log',                       'Expand quest headers of the zone currently shown on the map, same as Blizzard quest log' },
                { 'Map',                             'Map now resets back to current zone whenever it is opened' },
                { 'Talents',                         'Show talent rank in talent tooltips' },
                { 'Nameplates',                      'Added coloring by level difference (+1, +2, +3, +4 and above) outside of instances. Miniboss coloring no longer treats +1 level units as minibosses outside of instances' },
                { 'Action Bars',                     'Snap action bars to pixel grid' },
                { 'Bags',                            'Fix Lua errors when buying bank tab or when gold amount changes after visiting bank' },
                { 'Character Frame',                 'Added Skills panel',                                                                                                                                                      forever = true },
                { 'Action Bars',                     'Fix Lua error when hovering micro menu in combat while it is set to show on hover',                                                                                       forever = true },
                { 'Talents',                         'Disable PvP talents sidebar as it is not available',                                                                                                                      forever = true },
                { 'Unit Frames',                     'Fix castbar icon getting squished when using styles',                                                                                                                     forever = true },
            }
        },
        {
            version = '0.9.10',
            changes = {
                { 'Misc', 'Various Lua error fixes for Forever and styles fixes for icon masks', forever = true }
            }
        },
        {
            version = '0.9.9',
            changes = {
                { { 'Unit Frames', 'Nameplates', 'Action Bars', 'Auras' }, 'Added different shapes for the unitframes - Rounded (4px, 6px, 10px), Cut (4px, 6px, 10px). See Styles' },
                {
                    'Unit Frames',
                    'Color options for UF borders. Adjust backdrop texture for the UF',
                },
                {
                    'Minimap', 'Added Rounded corners styles for minimap'
                },
                {
                    'Nameplates', 'Fix custom texts not anchoring like they should.'
                }
            },
            sections = {
                {
                    title = 'Styles',
                    new = true,
                    text = {
                        'Added support to add styling for shapes and borders of unitframes, nameplates, auras, action bars.',
                        'Super basic functionality for now to be ready for Forever release, but you can customize the look of things however you want by providing your own masks and borders' }
                }
            }
        },
        {
            version = '0.9.8',
            changes = {
                { 'Options', 'Bunch of changes visually and functionality wise for tabs and side option items.', {
                    'Now you can group up and adjust ordering of Resource Displays, Cooldowns, Aura Displays, Aura Editors for UF/NP. Also add icons to them.',
                } },
                { 'Options',                                     'Import and export a single item or a whole group for Aura Displays, Unit Frame auras, Nameplate auras, Resource Displays, and Cooldowns.' },
                { 'Auras',                                       'Add glow type for Unit Frame auras.' },
                { 'Auras',                                       'Adjust/Fix load conditions for aura displays across the board.' },
                { 'Auras',                                       'Add Encounter load condition, so you can load aura only for specific encounters.' },
                { { 'Auras', 'Cooldowns', 'Resource Displays' }, 'Add option to export/import individual items/groups from them.' },
                { 'Character Frame',                             'Add same styling for Inspect UI too. As well as when viewing other players talents use talent UI if enabled.' },
                { 'Profiles',                                    'Fix toggle that somehow got broken.' },
                { 'Unit Frames',                                 'Add portrait element with 4 different styles - circle, square, hexagon as separate elements and attached as part of the unitframe.' },
                { 'Unit Frames',                                 'Add option to change frame level for all text elements' },
                { 'Misc',                                        'Default font - DMSans, now supports Cyrillic characters.' },
                { 'Nameplates',                                  'Add options to modify friendly nameplates font.' },
                { 'Skins',                                       'Re-skin LFG frame (LFG/PvP/M+) with much more polish. And some small added features like filtering of LFG.' },
                { 'Objective Tracker',                           'Fix category underline color option and adjust texture used' },
                { 'Changelog',                                   'Adjust/Improve look of changelog window' },
                { 'Action Bars',                                 'Fix Ctrl+Click spell menu not working' }
            },
            sections = {
                {
                    title = 'Chat',
                    new = true,
                    text = { 'Add chat window that replaces default chat. More changes to come, but generally styled and adds some features I wanted out of it. Feature wise fairly basic, so don\'t expect too much.' },
                },
                {
                    title = 'Custom Map / Quest Log Window',
                    new = true,
                    text = { 'Fairly minimal Map window, with definitely less features, but most of the features removed are ones I didnt use much anyway. Has support for HandyNotes and TomTom.' },
                },
                {
                    title = 'Custom Vendor Window',
                    new = true,
                    text = { 'Custom vendor window that replaces default one with our styling' }
                },
                {
                    title = 'Forever',
                    forever = true,
                    changes = {
                        { 'Bags',            'Remove Crest currency display from bags' },
                        { 'Character Frame', 'Use item rarity instead of ILvL for the equipment slots' },
                    },
                },
            },
        },
        {
            version = '0.9.7',
            changes = {
                { 'Minimap',       'Add PoI scale option. Scales Point of Interest pins like quest/repair/portal etc icons in minimap.' },
                { 'Minimap',       'Fix mail icon on minimap not being hidden after closing options. Add Difficulty preview while we are viewing it\'s options.' },
                { 'BW Skin',       'Fix icon not showing after latest update.' },
                { 'Action Bars',   'Fix taint issue after going into keybind mode.' },
                { 'Pixel Perfect', 'Updates using new 12.1.5 API for better support for native rounding.' },
                { 'Auras',         'Add support for pandemic glows.' },
                { 'Minimap',       'Add coordinates display. And hide default one by default.' },
                { 'Damage Meters', 'Move overall enable/disable out of window options' },
                { 'Unit Frames',   'Hide filtered auras when unit is not visible to you.' },
                { 'Unit Frames',   'Add an option to fade boss frames when they are out of range.' },
            },
            sections = {
                {
                    title = 'Support for Forever',
                    forever = true,
                    new = true,
                    text = { 'Basic support for things to work mostly. Some small adjustments for Forever differences from Retail.' },
                },
                {
                    title = 'Talents Custom Window',
                    new = true,
                    text = { 'New custom window added for talents. Fairly basic stuff here. Essentially just talents re-imagined.' },
                },
            },
        },
        {
            version = '0.9.6',
            changes = {
                { 'Action Bars',       'Add our own keybind mode dialog instead of using Blizzard one.' },
                { 'Options',           'Visul rework of options. Probably more to come to improve UX more.' },
                { 'Misc',              'Bunch of small fixes and improvements.' },
                { 'Nameplates',        'Add bunch of options for friendly nameplates.' },
                { 'Objective Tracker', 'Add "affixes" display for delves.' },
            },
            sections = {
                {
                    title = 'Damage Meter',
                    new = true,
                    text = { 'For now fairly alpha version of them. Mostly mimicking default damage meters. With some added customization options of how you are displaying the values on bars.' },
                },
            },
        },
        {
            version = '0.9.5',
            changes = {
                { 'Action Bars',   'Allow to ping action bars.' },
                { 'Bags',          'Add keystone level text to the item.' },
                { 'Mythic+ Timer', 'Add historic data and keep timer visible until you leave key.' },
            },
        },
        {
            version = '0.9.4',
            changes = {
                { 'Minimap',     'Instance difficulty is now overlay text instead of a minimap button.' },
                { 'Action Bars', 'Fix issue where sometimes possess bar buttons are not shown.' },
                { 'Unit Frames', 'Override player castbar with pet/vehicle if player is possessed.' },
                { 'General',     'A lot of small optimizations to improve FPS.' },
                { 'Action Bars', 'Fix pet bar not showing up' },
            },
            sections = {
                {
                    title = 'Nameplates',
                    new = true,
                    text = {
                        'Basic nameplates. Using same aura system as Unit Frames / Aura Displays.',
                        'Have basic functionality that I wanted out of them Not a lot of options, still quite not a lot of customization that dedicated nameplate addons offer, but good enough for me to start.',
                    },
                },
                {
                    title = 'Bags',
                    new = true,
                    text = { 'Bags and Bank module. Offers basic one bag mode and also other tabs like Gear, Reagents, Consumables and Quest Items. Also sticky item section where you can pin items. Drag them into empty slot and middle click to remove them.' },
                },
            },
        },
        {
            version = '0.9.3',
            changes = {
                { 'Objective Tracker', 'Update delve display to show remaining lives' },
                { 'Objective Tracker', 'Show auto completable quests in tracker.' },
                { 'XP Bar',            'Add reputation watch inside of XP bar. Supports rep/hr' },
                { 'Unit Frames',       'Fix group role indicator hide to work after update.' },
                { 'Action Bars',       'Add Leave Vehicle button that was missed.' },
            },
        },
        {
            version = '0.9.2',
            changes = {
                { 'Action Bars',       'Fix issue with button highlight going out of container' },
                { 'Resource Displays', 'Fix issue with preview staying shown after options switch/window close' },
                { 'Action Bars',       'Possess Bar replaces Bar 1' },
                { 'Objective Tracker', 'Fix issue of scenarios missing timer.' },
                { 'Objective Tracker', 'Show delve tier.' },
                { 'Unit Frames',       'Keep Blizzard party/raid frames hidden across roster changes in combat.' },
                { 'Skins',             'Some fixes for taints happening all over the place. Still more to do, i know...' },
            },
        },
        {
            version = '0.9.0',
            intro = {
                'This major update marks the first step of 1.0.0, as feature wise it\'s basically quite complete of what I currently want from this addon. Most major things are there, things that are missing mainly are Bags and Nameplates, both of which personally I think other addons handle quite well.',
                'There\'s ton of new stuff added, and while in my testing things are working quite well, there\'s still a lot of polishing that will need to happen and many bugs that I haven\'t found yet to fix.',
            },
            sections = {
                {
                    title = 'General',
                    changes = {
                        'Updated options. Adjusted styling, made them more compact (aka smaller), sidebar menu is collapsable.',
                        'Improved Pixel Perfect across the board. Most if not all elements should now look much closer to what is set.',
                        'Floating combat text font now is also replaced with the configured font.',
                    },
                },
                {
                    title = 'Aura Displays',
                    new = true,
                    text = {
                        'New module for displaying auras using new 12.1 aura system.',
                        'Create aura displays and place them anywhere on your screen. Adjust visual look, what unit to show it for, what filters to use, and what kind of conditions to load them on.',
                    },
                },
                {
                    title = 'Action Bars',
                    new = true,
                    text = {
                        'Fairly basic action bar module. Adjust visual look of each bar, quick keybind mode.',
                        'There are couple things built in it that I have always wanted from action bars and some other stuff:',
                    },
                    changes = {
                        'Non-Square buttons. Generally AB addons make you make them square as that\'s the default Blizzard style, but I wanted some bars to have rectangle buttons.',
                        'Showing CD on charges instead of only showing when charges = 0. There were some addons that did this already, this was more just something to add on top.',
                        'Spell Picker (|cffdb4900Ctrl + Right Click|r) to pick spells/consumables from spellbook or bags. Just easier way to setup bars.',
                        'Custom Glow. Added LibCustomGlow that allows you to have some wider choice of glows to pick from.',
                        'CD Text location adjustments.',
                    },
                },
                {
                    title = 'Minimap',
                    new = true,
                    text = { 'Minimap styling. Adjust size, clock, zone name, button styling on it.' },
                },
                {
                    title = 'Objective Tracker',
                    new = true,
                    text = {
                        'Custom objective tracker replacing default blizzard one. Allows to have more styling options. Easier filtering of objectives via quick filter bar at the top of tracker.',
                        'Easier untracking of the quests/recipes/achievements by just middle clicking on them.',
                    },
                },
                {
                    title = 'Mythic Plus Timer',
                    new = true,
                    text = {
                        'As complimentary to the objective tracker, added M+ timer. Fairly basic functionality.',
                        'Mostly meant as something that is there to use while also using my Objective Tracker as other M+ Timers will not be able to hide them easily. However there\'s option to hide my Objective Tracker in M+ setting.',
                    },
                },
                {
                    title = 'Unit Frames',
                    text = {
                        'Aura Rework. Now you can make as many displays on each unit frame as you want, you can reuse the same display for multiple units. Have much more powerful filters to use.',
                        'Old aura settings will no longer be available and you will need to redo them, sorry.',
                        'Additionally:',
                    },
                    changes = {
                        'Added targetting border color change for current target and mouseover for party/raid frames.',
                        'Fixed party frame size in edit mode.',
                        'Fixed Mythic visibility (1-4 grp) staying on after leaving Mythic raid.',
                        'Added options to Dispel Overlay to show also when there\'s any dispellable auras present, that anyone in raid/grp can dispel or anything at all.',
                    },
                },
                {
                    title = 'Profiles',
                    text = { 'Profiles moved completely to it\'s own window. Added partial profile import/export, you can choose which modules to export now.' },
                },
                {
                    title = 'Cooldowns & Resource Displays',
                    text = {
                        'Updated both module options to match new style better, and also added some more additional options to use, like color curve where you can adjust the color of the resource display bar depending on value.',
                        'Or some improved CD options like desature on cooldown.',
                    },
                },
                {
                    title = 'Character Frame',
                    changes = {
                        'Fix temp enchant applying throwing error.',
                        'Update slot border visuals a bit to not be as "chaotic".',
                        'Dim icons that enchant is not for.',
                        'Add Sets and Titles tabs like in default character frame.',
                        'Add Currency and Reputation display',
                    },
                },
                {
                    title = 'Skinning',
                    text = {
                        'Added a lot more blizzard window skins. You can also now enable/disable individual skins.',
                        'There will be more in future probably. Skinning these frames are boring.',
                    },
                },
                {
                    title = 'Edit Mode',
                    text = { 'Improved Edit mod, added X/Y offset editor, improved selecting frames that are overlapping, added snap mode, nudge frames with keyboard. Fixed frame sizes for party/raid frames to better match reality.' },
                },
                {
                    title = 'Misc',
                    changes = {
                        'Added loot pickup notification option under Tweaks',
                    },
                },
            },
        },
        {
            version = '0.2.8',
            changes = {
                { 'Unit Frames', 'Update oUF to 13.4.5.' },
                { 'General',     'Fix missing LibDBIcon library.' },
            },
            notes = {
                'If after the patch you can\'t target anyone by clicking on the unit frame, go into Options > Gameplay Enhancements > Click Casting > Set keybind to Target Unit Frame.',
            },
        },
        {
            version = '0.2.7',
            changes = {
                'Some quick fixes for 12.0.5 compatibility.',
            },
        },
        {
            version = '0.2.6',
            changes = {
                { 'Skins',       'Add basic bigwigs bar skin. Basically adds border and darker background.' },
                { 'Unit Frames', 'Update oUF to 13.3.2 to fix private aura issues.' },
            },
        },
        {
            version = '0.2.5',
            changes = {
                { 'Unit Frames',     'Add missed preview option for Dispel Overlay.' },
                { 'Unit Frames',     'Fix issue where player frame previews wouldn\'t hide on window close.' },
                { 'Character Frame', 'Equipment popout now limits to 10 items due to some issue where it causes freezes with more items.' },
                { 'Character Frame', 'Increase window height slightly to accomodate specs with more stats showing.' },
            },
        },
        {
            version = '0.2.4',
            changes = {
                { 'Character Frame', 'Equipment popout small improvements' },
                { 'Unit Frames',     'Fix issue where party/raid frames still enabled elements in background when they should be disabled. Should improve performance a bit.' },
                { 'Unit Frames',     'New UF element - Dispel Overlay. Shows a colored overlay on the unit frame when dispellable auras are present, that you can dispel. This is enabled by default for Raid and Party frames.' },
                { 'Unit Frames',     'Update oUF to 13.3.1' },
                { 'Brezz',           'Only show in encounters in raid' },
                { 'Media',           'Add new absorb bar texture' },
                { 'Character Frame', 'Add crest display' },
            },
        },
        {
            version = '0.2.3',
            changes = {
                'Bunch of small fixes for spotted errors during leveling.',
            },
        },
        {
            version = '0.2.2',
            changes = {
                { 'Broker',      'Fix issue with guild broker throwing error when API doesnt return zone for player' },
                { 'Unit Frames', 'Update oUF to 13.3.0' },
                { 'Skins',       'Adjust tooltip skinning to not taint from loot frame' },
                { 'Unit Frames', 'Update NSRT nickname tag on nickname update' },
                { 'Tweaks',      'Remove quest tracking bugfix which is causing more issues than it fixes.' },
            },
        },
        {
            version = '0.2.1',
            changes = {
                'Update visuals of Anchor Point inputs and titles.',
                'New option "Smooth Health Color" for UFs. Uses smooth gradient to color the health bar based on the unit\'s current health percentage.',
                'Adjust menu sidebar in options',
                'Fix issue with custom text offsets not updating.',
                'Fix issue with group role indicator preview not showing.',
                'Add Notifications which will be used for other modules to show notifications (Disabled by default).',
                'Add Tweaks and Bugfixes module which will be used for some small tweaks or bugfixes in UI. (All are disabled by default). Not much added here yet, but core framework is in place to add more easily in future.',
            },
        },
        {
            version = '0.2.0',
            subtitle = '"The Previews" Update',
            intro = {
                'A lot of improvements for previewing each element for unitframes.',
            },
            changes = {
                'Fix buffs and debuffs CD font settings being shared between units.',
                'Add additional aura display to all UFs. Disabled by default.',
                'Fix issue where raid frame flickers on screen on zone change.',
                'Improve Party/Raid preview to include all units',
                'Make aura previews toggleable in the options instead of showing no matter what.',
                'Update oUF to latest version, which includes updates to many icons that show up on UFs',
                'Add previewing for almost all of the elements that can be seen on UFs, excluding text elements.',
                'Fix issue where encounter timer would not stop after finishing encounter',
            },
        },
        {
            version = '0.1.4',
            changes = {
                'Add support for NSRT nicknames via custom tag [nsrt-name]',
                'Fix duplicate friends showing up in friends broker.',
                'Update oUF for 12.0.1 compatibility.',
            },
        },
        {
            version = '0.1.3',
            changes = {
                'Fix ilvl for default character frame Improvements.',
                'Fix ilvl text in custom Character Frame, to correctly display the bag ilvl.',
                'Update battle ress display more often to detect charge changes more reliably.',
                'Small option improvements.',
                'Add filter options to buffs/debuffs elements. Note: Either Buffs or Debuffs always need to be enabled to see any auras. You can use other filters to filter them down further. Also some filter options only work on 12.0.1 patch.',
                'Add options to customize castbar\'s spark and empowered stage width and color.',
            },
        },
        {
            version = '0.1.2',
            changes = {
                'Fix ilvl for available items in custom Character Frame',
                'Fixing profile creation',
                'Rework how custom Character Frame is shown, to allow default character frame to be shown in combat',
                'Update defaults to something more sensible. First time load should result in a more usable UI.',
                'Fixing Data Broker options breaking if none have been created yet.',
                'Adding changelog to highlight changes ingame.',
            },
        },
    }
end
