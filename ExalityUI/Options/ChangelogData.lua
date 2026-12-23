---@class ExalityUI
local EXUI = select(2, ...)

-- Entry: { 'Tag', 'Text', { 'Sub item', ... } } or plain 'Text'. Multiple tags: { { 'Tag', 'Tag' }, 'Text' }.
-- Forever specific entry: { 'Tag', 'Text', forever = true } (tag can be nil for untagged: { nil, 'Text', forever = true }).
-- Version fields: version, subtitle, intro, changes, sections ({ title, new, forever, text, changes }), notes.
EXUI.GetChangelog = function()
    return {
        {
            version = '1.0.0',
            subtitle = 'Full release',
            intro = {
                'ExalityUI is out of beta. This release adds the Cooldown Manager, a first time setup, translations, specialization profiles and a lot of polish and fixes across every module.',
            },
            sections = {
                {
                    title = 'Cooldown Manager',
                    new = true,
                    text = {
                        'Replaces Cooldowns. Track spells, items, equipment slots, buffs and debuffs as icons or bars, laid out in groups with their own look, texts and load conditions. Existing Cooldowns are moved over automatically and keep their positions.',
                    },
                    changes = {
                        { 'New',      "Fill groups from Blizzard's Cooldown Manager, its current setup or default, with the same order, size and layout. They go into one group named after your spec, one line per Blizzard bar, placed below your character" },
                        { 'New',      "Pick spells and auras straight from Blizzard's Cooldown Manager list with search, or type any spell ID or name" },
                        { 'New',      'Link buffs or debuffs to a cooldown to show their icon, swipe and texts while active' },
                        { 'New',      'Conditions tab with "When ... then ..." rules for glow, border, alpha, desaturate, colors and texts, as far as Blizzard allows' },
                        { 'New',      'Copy Conditions between items via right-click Copy / Paste or Copy Conditions on the Conditions tab' },
                        { 'New',      'Grid, Custom Lines and Aura Row layouts, with a live preview to drag, reorder and add items' },
                        { 'New',      'Fade In / Out, Dispel Type Color borders and export / import of single cooldowns or whole groups. Old Cooldowns strings can be imported too' },
                        { 'New',      'Icon Color for icons and bar icons. Icon Color rules on Is Active also color a buff or debuff icon while it is up' },
                        { 'New',      'Play Sound condition effect with channel and test button' },
                        { 'Improved', "Can Be Refreshed (pandemic) conditions support And checks and all non-slot effects (sound, colors, alpha, desaturate, texts) through Blizzard's Cooldown Manager" },
                        { 'New',      "Resource Displays can be put into groups: pick Resource Display as an item's Source, add one with the group's \"+\", or use Add to Cooldown Manager Group in the display's options. The group's layout preview shows the display itself, and the item list shows them with the display's own icon or a bar icon in its color" },
                        { 'New',      "Groups belong to a character, class or all characters (Shared) and can be scoped to a specialization. Other characters' groups sit in a collapsible Other Characters section at the bottom of the list and can be copied, moved to this character or made shared" },
                        { 'New',      'With nothing set up on this character, options open on a page to create a cooldown or group, or fill groups from Blizzard\'s Cooldown Manager' },
                        { 'New',      "Hide Cooldown Manager in General > Skins keeps Blizzard's Cooldown Manager out of sight. Creating a cooldown or group offers to turn it on" },
                        { 'Improved', "A group with Close Gaps inside another group keeps its size, so the rest of the layout stays in place when auras or items appear and go" },
                        { 'Improved', 'Condition rule move and delete buttons now show as icons with hover glow and desaturate when unavailable' },
                        { 'Improved', 'Linked aura conditions now live in the same Rules list as the spell\'s own rules, with the aura states available right in the When dropdown so they can be reordered and combined freely' },
                        { 'Improved', "Auras and spells needed by rules, self-debuff tracking, takeover or Effect Active are now added to Blizzard's Cooldown Manager automatically and prompt for a UI reload to apply" },
                        { 'Improved', 'Linked aura conditions now live in the same Rules list as the spell\'s own rules, with the aura states available right in the When dropdown so they can be reordered and combined freely' },
                        { 'Improved', "Auras and spells needed by rules, self-debuff tracking, takeover or Effect Active are now added to Blizzard's Cooldown Manager automatically and prompt for a UI reload to apply" },
                        { 'Fixed',    'Tracked debuffs on yourself showing the icon and timer of another debuff you cast on yourself earlier' },
                    },
                },
                {
                    title = 'First Time Setup',
                    new = true,
                    text = {
                        'New installs start with a short setup: Minimal, Guided Setup, use an existing profile or skip. The guided setup walks through UI scale, features, style, fonts and bar textures, unit frames and the Cooldown Manager.',
                    },
                    changes = {
                        { 'New', 'Open it again with /exui setup or the Setup link in options' },
                        { 'New', 'Revert to Blizzard UI in General turns ExalityUI back into the default look' },
                        { 'New', 'Steps slide and fade in when moving forward or back' },
                    },
                },
                {
                    title = 'Languages',
                    new = true,
                    text = {
                        'ExalityUI follows the game language. Options, module settings, Profiles and Styles are translated to Deutsch, Español, Français, Italiano, Português, Русский, Korean, Simplified and Traditional Chinese, Polski, Українська, Türkçe and Latviešu. The Language option in General switches it, English included.',
                    },
                },
                {
                    title = 'Profiles',
                    changes = {
                        { 'New',      'Specialization Profiles: click a specialization icon on a profile to use it for that spec, and ExalityUI offers to switch to it when you change spec. On Forever this works with dual spec' },
                        { 'New',      'Profiles can be renamed, duplicated and deleted' },
                        { 'New',      'Import shows what the string contains, so you can pick which modules to take and whether they go into a new profile or the current one' },
                        { 'Improved', 'Redesigned Profiles window: every profile in one list. Click a profile to switch to it, or open its "..." menu (or right-click it) to load, rename, duplicate, export or delete it. Import and Export open in their own windows' },
                        { 'Fixed',    'Creating a profile with the name of an existing one no longer overwrites it' },
                    },
                },
                {
                    title = 'Styles',
                    changes = {
                        { 'New',      'Fonts & Bar Textures: see which fonts and bar textures are in use and replace them everywhere or only in selected modules' },
                        { 'New',      "Bar gradients for Unit Frame health, power and cast bars, Nameplate health and cast bars, Resource Displays, Cooldown Manager bars, Damage Meters, XP Bar and Mythic+ Timer bars. Set Fill to Gradient and pick the colors in the new gradient input: click either end of the bar to change its color, keep the bar's own color at the start, or start from Darken, Lighten or premade gradients like Sunset, Ocean and Aurora, previewed with the bar's texture" },
                        { 'New',      'Unit Frames: every health color has its own gradient, including Custom Color, Custom Backdrop Color, each Smooth Health % color, every class, every reaction and Tapped / Disconnected. Class, reaction, Tapped and Disconnected colors can now be changed in General > Colors and only affect Unit Frames' },
                        { 'New',      'Unit Frames: color and gradient for every power type, like Astral Power, Maelstrom, Insanity and Pain, and per unit Bar Fill overrides' },
                        { 'New',      'Unit Frames: cast bar color and gradient are set in General > Colors for every unit. Override Bar Colors in a unit\'s Cast Bar options gives it its own. Existing profiles start from the Player cast bar color' },
                        { 'New',      'Nameplates: every health color has its own gradient, including Custom Color, each Health Curve color, threat, quest, tapped, classification and the other conditional colors. Reaction and enemy class colors get their own gradient end color' },
                        { 'New',      'Nameplates: Interruptible and Interrupted cast bar colors each have their own gradient' },
                        { 'New',      'Default for New Items in a style\'s Usage tab, also set by the style picked in Setup. New Resource Displays, aura groups, Cooldown Manager groups and items and Damage Meter windows start with that style' },
                        { 'Improved', 'New displays, windows and texts start with the font and bar texture picked in Setup or on the Styles page' },
                        { 'Fixed',    'Icon masks squeezing icons into a corner on 12.2' },
                    },
                },
                {
                    title = 'Options & Edit Mode',
                    changes = {
                        { 'Improved', 'Redesigned color picker: rounded hue and alpha bars, larger current and previous colors with copy / paste on hover, recent colors next to them, and Cancel / Accept buttons' },
                        { 'New',      'Advanced Options toggle at the bottom of the options window. When off, fine tuning settings like offsets, spacing and strata are hidden. New installs start with it off' },
                        { 'New',      'Frame Strata and Frame Level options for unit frames, action bars, XP bar, notifications, data brokers, objective tracker, damage meters, raid tools, flight timer, bags and aura displays' },
                        { 'New',      'Text Shadow options everywhere a font outline can be picked' },
                        { 'New',      '/exui edit toggles Edit Mode and /exui help lists the commands. Right-clicking the minimap button toggles Edit Mode' },
                        { 'Improved', 'Options keep your place: switching items keeps the same tab, and switching Advanced Options keeps the page you are on' },
                        { 'Improved', 'Options line up in columns, and settings that appear or hide no longer stretch the ones next to them. Repeated text settings are grouped per text, and related settings share a row' },
                        { 'Improved', 'With Advanced Options off, per-text fonts, font outlines, shadows, border thickness, angles and similar fine tuning are hidden too, leaving sizes, colors, textures and positions. Fonts can still be changed everywhere at once in Styles > Fonts' },
                        { 'Improved', 'Group headers use an arrow instead of an eye and smoothly slide open and closed' },
                        { 'Improved', 'Settings of a turned off element or feature are hidden until it is turned on' },
                        { 'Improved', 'Clicking a group name in the list opens it. Hover fades, dropdown animations and quieter descriptions' },
                        { 'Improved', 'Pages slide in when switching modules and list items, up or down following the list, once layout has settled' },
                        { 'Improved', 'Readable dropdown values (Outline, Thick Outline, Low, Medium, High), the same position labels everywhere and more tooltips' },
                        { 'Improved', 'Empty Aura Displays, Data Brokers and Resource Displays pages have a create button' },
                        { 'Improved', 'Edit Mode cannot be entered in combat and closes when combat starts. Escape exits it, its panel lists the keyboard controls, and turned off frames no longer show in it' },
                        { 'Improved', 'Escape closes the options and Profiles windows' },
                        { 'Improved', 'Options, Profiles and the aura and custom text editors close when combat starts, so nothing is changed mid fight' },
                        { 'Improved', 'New groups use the ExalityUI logo as their icon instead of a question mark. Icon fields also accept a texture path' },
                        { 'Improved', 'Dropdown lists close when clicking anywhere outside of them' },
                        { 'Fixed',    'Frames moved in Edit Mode shifting up or down after closing it' },
                        { 'Fixed',    'Dropdown lists not matching the dropdown width and text size when the options window is scaled' },
                        { 'Fixed',    'Reload, confirmation and keybind dialogs showing behind ExalityUI windows' },
                        { 'Fixed',    'Leftover tab labels flashing in while opening or closing the options window' },
                    },
                },
                {
                    title = 'Unit Frames',
                    changes = {
                        { 'New',   'Orientation (Horizontal / Vertical) and Reverse Fill for health and power bars. Absorbs follow the health bar direction' },
                        { 'New',   'Aura glows can use Marching Ants and Pandemic. Pandemic Glow has a Style option, also in Aura Displays' },
                        { 'New',   'Execute Highlight (border or glow below a health % threshold) on Target, Focus, Boss, Arena and Target of Target frames' },
                        { 'Fixed', 'Lua error for disconnected units when using custom health color' },
                        { 'Fixed', 'Lua error from the [perhp:decimal] tag in combat in instances' },
                        { 'Fixed', 'Lua errors when entering battlegrounds with the dispel icon shown, which also kept the rest of the unit frames from updating' },
                        { 'Fixed', 'Lua errors from portraits with class colored borders or class icons in restricted content, like battlegrounds' },
                        { 'Fixed', 'Group role icons squashed in the party and raid preview' },
                    },
                },
                {
                    title = 'Nameplates',
                    changes = {
                        { 'New',   'Execute Range highlight (border or glow below a health % threshold) under Health > Colors' },
                        { 'Fixed', 'Possible Lua errors from threat and co-tank coloring in restricted content' },
                        { 'Fixed', 'Absorb and mouseover options not showing or hiding until the page was reopened' },
                    },
                },
                {
                    title = 'Action Bars',
                    changes = {
                        { 'New',      'Marching Ants and Pandemic glow types' },
                        { 'Improved', 'Spell picker (Ctrl + Right Click) lists spells that are not on any bar at the top' },
                        { 'Fixed',    'Lua errors on buttons with charges during combat on 12.2' },
                        { 'Fixed',    'Queue status eye overlapping the micro menu on 12.2' },
                    },
                },
                {
                    title = 'Resource Displays',
                    changes = {
                        { 'New',      'Cost Prediction for power bars: while casting, the part the spell will spend shows in its own texture and color' },
                        { 'New',      'Number Style for texts: Abbreviated, Full or Full without separators, e.g. to see your whole mana' },
                        { 'New',      'Percent and Current (Percent) text formats for power bars' },
                        { 'New',      'Fade When Empty and Fade When Full with a Faded Alpha slider for power bars, working in combat' },
                        { 'Improved', 'Clearer option names and tooltips' },
                        { 'Improved', 'Displays without their own icon show a small bar, or segments for Combo Points, Holy Power and other segment types, in their color in the list instead of a question mark' },
                        { 'Fixed',    'Lua errors on the Stagger display in combat on 12.2' },
                        { 'Fixed',    'Stagger keeping one color and not hiding at zero in combat on 12.2' },
                        { 'Fixed',    'Essence preview showing your current Essence, or nothing on other classes, instead of sample orbs' },
                        { 'Fixed',    'Stagger showing at zero after login or reload with Hide When No Stagger on, and staying hidden in Edit Mode' },
                        { 'Fixed',    'Leftover Edit Mode box after changing a display type' },
                        { 'Fixed',    'New displays on Elemental Shamans starting as the Enhancement Maelstrom bar' },
                    },
                },
                {
                    title = 'Notifications & Loot',
                    changes = {
                        { 'New',      'Background with color option. Loot pickups can color it by item quality' },
                        { 'New',      'Icons can be zoomed and use Styles, with border and shadow options' },
                        { 'New',      'Loot pickups show looted gold, including your share when it is split. Quest items show in quest yellow' },
                        { 'New',      'Loot roll frames: Keep While Rolling option, on by default, keeps the frame after you pick until everyone has rolled. Turned off, it hides as soon as you pick. Hide After Finished sets how long the result stays' },
                        { 'Improved', 'Notifications slide in and out and stay while hovered. Loot pickups show the item or currency tooltip' },
                        { 'Fixed',    'Loot pickups not showing while loot roll frames or the loot window were enabled' },
                    },
                },
                {
                    title = 'Quest Log & Objective Tracker',
                    changes = {
                        { 'New',      'Show Quest Level option in the tracker' },
                        { 'Improved', 'Quests that require gold show it as an objective. Quest details list objectives with their progress above rewards' },
                        { 'Improved', 'Tracker hides in the Training Room, same as the default one' },
                        { 'Fixed',    'Quest Log map: thin lines between tiles and inside explored areas, and corners growing rounder when zoomed in' },
                        { 'Fixed',    'Lua error when a quest popup (Quest Discovered!) is shown' },
                    },
                },
                {
                    title = 'Chat',
                    changes = {
                        { 'Improved', 'Copy Chat shows plain text that can be selected and copied' },
                        { 'Fixed',    '/dump and other printed output missing lines' },
                    },
                },
                {
                    title = 'Other',
                    changes = {
                        { 'New',      'Damage Meters: Window Style, Bar Style and Icon Style options' },
                        { 'New',      "Damage Meters: copy one window's text, bar, icon and window styling to another, from Copy Style / Paste Style when right-clicking a window in the list or from Copy Style in a window's General tab. Name, view, size and position stay" },
                        { 'Improved', 'Damage Meters: Bar Spacing goes down to -3 so bars can overlap' },
                        { 'Improved', 'Damage Meters: Bar Style also shapes the end of bars that are not full' },
                        { 'Improved', 'Damage Meters: rows show specialization icons by default (including during combat on 12.2), falling back to class icons' },
                        { 'Improved', 'New default layout and settings for Unit Frames, Minimap, Chat, Notifications, Objective Tracker, Damage Meters, Mythic+ Timer and Raid Tools. Party frames show a status text, Arena and Boss frames show power' },
                        { 'Improved', "Minimap: Blizzard's event button shows around the minimap, and button options only list loaded addons. ExalityUI's own button starts outside the drawer" },
                        { 'New',      'Talents: progress bar with remaining time above Apply Changes when switching specializations or applying talent changes' },
                        { 'Fixed',    'General: UI Scale being set to 1 on new characters and profiles' },
                        { 'Fixed',    'Skins: Lua error and missing skin in the Professions Book on 12.2' },
                        { 'Fixed',    "Bags: \"AddOn 'ExalityUI' tried to call the protected function\" errors in combat while the housing decor bag tip is shown" },
                        { 'Fixed',    'Bags: window closing and clearing the search when swapping bags' },
                        { 'Removed',  'General: Paper Doll Improvements option. Use the Character Frame in Custom Windows instead' },
                    },
                },
                {
                    title = 'Performance',
                    text = {
                        'Less work in combat and while idle across nameplates, unit frames, aura displays, the Cooldown Manager, chat, damage meters, resource displays, data brokers, action bars, raid tools and the minimap.',
                    },
                },
                {
                    title = 'Forever',
                    forever = true,
                    changes = {
                        { 'Improved', 'Character Frame: off-hand enchant shows below the item' },
                        { 'Improved', 'Bags: Keys section shows an empty keyring slot to move a key into' },
                        { 'Fixed',    'Action Bars: the game placing talent abilities on top of your bars when you swap specs' },
                        { 'Fixed',    'Action Bars: queue status eye sitting on the minimap where it could not be hovered. It now sits next to the micro menu and hides or fades with it, unless moved in Edit Mode' },
                        { 'Fixed',    'Action Bars: default experience bar showing up when tracking a reputation' },
                        { 'Fixed',    'Character Frame: Lua error when holding Alt over the ammo slot' },
                        { 'Fixed',    'Character Frame: Lua error when opening the Skills panel in restricted content, like battlegrounds' },
                        { 'Fixed',    'Character Frame: Lua error when opening the default character frame' },
                        { 'Fixed',    'Minimap: mail button showing at the top left until hovered' },
                    },
                },
            },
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
