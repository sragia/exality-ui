# Overnight AI work – branch `12.2-AI`

Nothing is pushed. One commit per feature; changelog entries are in 0.9.17.
Nothing was tested in game. Everything passed `tools/lint.sh` (no new warnings) and the headless wowless smoke
test (opens options, walks every module/item/tab in Simple and Advanced mode, toggles edit mode) on live Retail.
Forever could not be smoke-tested (wowless crashes on Forever data), so Forever relies on review only.

## Testing tools (`tools/`)
- `tools/lint.sh` – luacheck (syntax errors + global writes). luacheck installed for LuaJIT in `~/.luarocks`.
- `tools/wowless/run.sh [product] [savedvars.lua] [-v]` – wowless built natively at `../wowless`
  (`/Users/aigars/projects/WoW/wowless`). ~2 min per run. See `tools/wowless/README.md`.
- WoW on this Mac was not used (needs login).
- Smoke also loads `tools/wowless/FontCheck.lua` first: reports `SetText` on a FontString with no font and `SetFont`
  with a missing path (client errors wowless doesn't model).

## Features

### Unit Frames – vertical bars (#17)
- Orientation (Horizontal/Vertical) + Reverse Fill for health (Size & Position > Health Bar) and power (Power menu).
- Absorb / heal absorb / over-absorb indicators follow the health bar direction.
- Vertical power is a strip on the RIGHT edge; its "Height" option was renamed to "Size".
- Fixed Health.lua:67 nil `color` error for disconnected units.
- Not done: health background texture is not rotated for vertical bars.

### CDM – character ownership
- List: "Overview" row, then "This Character" (own / own class / all), then one section per other owner.
- Opens on your own first item or Overview, never on another character's group.
- Create / Create Group only nest into the selected group if it loads on this character, otherwise new top-level owned by you.
- Right click top-level: "Copy to This Character" (deep copy, same name) and "Make Visible to All".
- Other characters' groups show an "Owned by X, not loaded on this character" notice + Copy button.
- Known quirk: dragging a top-level node into another owner's section snaps it back into its own section.

### Options – Simple / Advanced mode
- Footer link "Advanced Options: On/Off". New installs start Off, existing installs On (stored in `ExalityUIData.optionsMode`).
- Off hides fine-tuning fields: by explicit `advanced = true`, or by field name heuristic (X/Y offsets, strata, frame level,
  padding, spacing X/Y, gap, margin, inset, zoom, glow frequency/alpha, shadow X/Y). Anchor points are always visible.
  Fields can opt out with `advanced = false` (done for aura editor positions and CDM text-position condition).
- Heuristic lives in `Options/Fields.lua` (`ADVANCED_NAME_PATTERNS`).

### Frame Strata / Level (#2)
- Shared helpers `EXUI.utils.frameStrataFields` / `EXUI.utils.applyFrameStrata` (Util.lua). Default = don't touch.
- Added to: unit frames (all units incl. party/raid headers), action bars, XP bar, notifications, data brokers,
  objective tracker, damage meters, raid tools, flight timer, bags/bank (strata only), aura displays (level).
- Secure frames are deferred until combat ends.
- Skipped: Minimap (pinned strata everywhere), Chat (messages live in Blizzard ChatFrame), Blizzard-owned bars.

### Text shadows (#12)
- Shadow toggle + X/Y + color wherever a font outline can be picked (Aura Displays, Nameplates incl. custom texts,
  Resource Displays, Damage Meters, Objective Tracker, M+ Timer, XP Bar, Notifications, Minimap, Data Brokers, Raid Tools).
  UF/Action Bars/CDM already had it.
- Objective Tracker and M+ Timer default to shadow ON (their texts already inherited a Blizzard shadow), rest OFF.
- Turning a shadow off now also clears inherited shadows (color alpha 0).
- Skipped: texts with hardcoded OUTLINE (raid tools pull/brez/ready check), OT item count, meter favourites grid.

### Localization (#4)
- Own locale files in `ExalityUI/Locales/` (no CurseForge). `local L = EXUI.L; L['English text']` – English text is the key,
  missing keys fall back to English. Use lookups when building UI, not in file-load tables (locale is chosen at ADDON_LOADED).
- General > Language: Auto (client) or any of 15 languages (WoW locales + Latvian, Polish, Ukrainian, Turkish). Needs reload.
- koKR/zhCN/zhTW switch the addon default font to Blizzard's locale font (DMSans has no CJK). Cyrillic/Latvian work in DMSans.
- `python3 tools/locale/check.py` – reports missing/unused/broken entries per locale.
- Option pages (module labels, tooltips, descriptions, dropdown entries, tabs) are translated at display time in
  `Options/Fields.lua` (`LocalizeOption` / `LocalizeTabs`) – module option tables are untouched, so new options are
  English until a translation is added. `tools/locale/extract.py` writes `tools/locale/keys.txt` (all keys, heuristic;
  includes a few non-option strings). `check.py` warns about untranslated option keys, `--strict` makes it fail.
- Not translated: split-view "+" button tooltips / right-click menu texts (ExalityFrames), ExalityFrames' own strings,
  Custom Windows / Skins internals. Dropdown lists sort by translated text in other languages.
  Known quirk: a user-typed name that exactly matches a key (e.g. a group called "General") shows translated; a
  `noTranslate` flag on such nodes would fix it if it bothers anyone.
- All translations are AI written, unreviewed.

### First-time setup wizard (#23)
- Shows once on a new install (after combat, ~2s after login); `/exui setup` or the "Setup" footer link reopens it.
  Existing installs never see it automatically and register no events for it.
- Modes: Guided (features toggles, fonts/bar texture, CDM prefill from Blizzard's layout on Retail, spec profiles),
  Preset (import string; `PRESET_STRING` in `Options/Onboarding/Preset.lua` is an empty placeholder for you to fill),
  Use existing profile, Minimal ("just checking": everything off), Revert to Blizzard UI.
- A snapshot of relevant CVars is taken before any module runs (`ExalityUIData.preExuiSnapshot`); Revert restores it,
  switches to a "Blizzard UI" profile with every module off (reused if it exists) and reloads.
- Fonts/bar textures apply via `Styles/Typography.lua` (scan profile for LSM font/statusbar keys and replace). This
  overwrites per-unit texture overrides too – "everywhere" means everywhere.
- Minimal by an existing user first copies the profile to "<name> (before setup)". Closing the wizard marks it done;
  /reload or logout while it's open doesn't (it shows again next login).
- Buttons/cards grow to fit translated text (German is longest); Features page width fixed on first open.
- In-game checks: snapshot values match your real CVars (`/run for k,v in pairs(ExalityUIData.preExuiSnapshot.cvars) do print(k,v) end`);
  Revert brings back Blizzard frames and CVars; Revert in combat only prints a message; Features page toggles visible on
  first open; CDM prefill with Blizzard CDM disabled gives groups or a message, no error; Forever: no CDM step.

### Styles – Fonts & Bar Textures
- Styles page has a "Fonts & Bar Textures" category: Fonts and Bar Textures items show what's in use (with counts),
  and replace "All" or one specific font/texture with another, for all or selected modules, then offer a reload.
- Uses the same scan as the setup wizard (`Styles/Typography.lua`): keys containing "font", or "texture" that aren't
  background/border/mask/icon/absorb. Anything it doesn't recognise isn't listed or changed.
- A full apply stores `globalFont` / `globalBarTexture`; newly created CDM items/texts, aura displays, resource displays,
  damage meter windows, custom texts and data brokers start with them (`typography:ApplyGlobalTo`). Existing data and
  merge defaults are untouched.

### Per-specialization profiles (multi-spec ease of use)
- Profiles window > "Specialization Profiles" (Retail only; Forever has no specs): toggle + one dropdown per spec.
- When on and the spec's profile differs: dialog "Switch & Reload" / "Not now" (reload only from the button click,
  deferred out of combat). Checked on spec change and on initial login (not on /reload). "None" = keep current profile.
- Stored per character in `ExalityUICharData.specProfiles`. No events registered while the toggle is off.

### Performance pass
- Action Bars: cooldown-debug events only while `/exui abcd` is on; pet/vehicle events filtered to pet/player units;
  disabled bars unregister their events.
- Nameplates: roster changes only rescan co-tanks (debounced) instead of restyling every plate; leaving combat only
  restyles if something was deferred; quest/classification updates recolor only what changed; cast events only
  registered while Color While Casting or Color Threat is on.
  Pre-existing risk noticed (not changed): co-tank/threat code compares UnitGroupRolesAssigned/UnitThreatSituation values
  that may be secret on 12.x in restricted content.
- Unit Frames: possess/vehicle cast watcher, boss range spellbook scan and party/raid selection highlight events only
  registered when the feature is in use. Open question: `[perhp:decimal]` runs gsub on a string formatted from
  `UnitHealthPercent`, which is secret on 12.2 – check the tag in combat inside an instance (pre-existing).
- Aura Displays: combat start/end skips displays without combat load conditions; mouseover only tracked when used.
  In-game check: with Friendly Show Realm on, friendly plates that appear during combat should still show the realm
  after combat (the full post-combat restyle that used to refresh tags is gone).
- Chat: composer sync throttled to 0.1s while the input is closed (every frame while typing). `Skin.lua` mixin OnUpdate
  hook found to be dead code (`skin:Install` is never called) – left alone.
  A Blizzard `SetAlpha` on the edit box forces an immediate resync (no flash for newcomer hints / IM chat style).
  In-game check: `chatStyle im`, open chat, Escape – no ghost edit box.
- Damage Meters: ticker runs only while there is something to update (stops 3s after combat), style keys cached.
- Resource Displays: curve caches moved out of SavedVariables (old keys are cleaned up), Essence text throttled,
  shapeshift only refreshes displays whose visibility changes. Druid check recommended.
- Raid Tools timer / Minimap coords redraw only on change.
- Skipped on purpose: Data Broker FPS/Clock tickers and Guild/Friends events run always. They are public LDB objects other
  addons may display, so gating them on ExalityUI displays needs your decision.
- In-game check: party mouseover highlight on a member in a vehicle (new early-out uses UnitPlayerOrPetInParty).
- Cooldown Manager: events (other than PLAYER_ENTERING_WORLD) only registered while some enabled node loads on this
  character; load-state checks early-out when spec/role/instance type didn't change; aura-tracking (bridge) changes
  only refresh items that read it; target changes only refresh ranged spell items; layout uses a child index built
  once per rebuild. In-game checks: items using "Only When Active", cooldown state "Effect", linked auras with
  Take Over and "Aura Is Active" rules still show/hide correctly in and out of combat; "Out of Range" rules on target
  change; collapsing groups close gaps; Aura Row debuffs. If anything looks stale, the bridge part is `OnBridgeChanged`
  in `Modules/CDM/CDM.lua`.

## Not done / skipped
- #19 Borders – closed, skipped.
- Shape styles were not extended with border width (you noted they don't go together).
- Preset: `PRESET_STRING` placeholder only.
- ExalityFrames: none of the features needed changes there. Its latest local commit (2046466 "changes", 01:43) isn't part of this work list – check whether it's yours.
- Health background texture not rotated for vertical health bars.

## Open questions for you
1. Data Broker FPS/Clock tickers and Guild/Friends events run always (public LDB objects) – gate them or not?
2. `[perhp:decimal]` tag runs gsub on a string formatted from a secret `UnitHealthPercent` (pre-existing) – check in an
   instance in combat.
3. Nameplate co-tank/threat code compares `UnitGroupRolesAssigned` / `UnitThreatSituation` results that may be secret on
   12.x in restricted content (pre-existing).
4. Translations are AI written. Native speakers should skim them, especially lvLV.

## In-game checklist (short)
- Login on a fresh SavedVariables: wizard appears after ~2s, each mode works, Revert restores Blizzard UI.
- Options: footer "Advanced Options" toggle hides/shows offsets, strata, etc.; nothing essential missing in Simple.
- Unit frames vertical health/power + absorbs; strata/level overrides on UF, action bars, data brokers.
- Text shadow toggles on a few modules; Objective Tracker shadow on by default.
- General > Language: Deutsch + reload; options, tooltips, dropdowns translated; values still save; CJK font on zhCN.
- Profiles > Specialization Profiles: switch spec → prompt → Switch & Reload.
- CDM: new character sees only its own groups first; Copy to This Character; bridge/range items update in combat.
- Styles > Fonts / Bar Textures: replace for selected modules, reload, verify.
- Druid shapeshift with Resource Displays; Evoker Essence text; Damage Meters while others fight; chat `im` style.
- Forever: load, open options, no Lua errors (Forever could not be smoke-tested).

## Secret-value fixes (pre-existing bugs)
- `[perhp:decimal]`: on 12.2 a secret health % is formatted with a numeric rule formatter (no gsub on secrets);
  non-secret output unchanged. Relies on `%g` in formatter breakpoints – unverified.
- Nameplates co-tank / threat colouring skip role/threat comparisons when the values are secret (falls back to normal
  colours). Not changed: `AuraDisplays/UnitResolver.lua` role compare and `AuraDisplays/LoadConditions.lua`.
- In-game test: `docs/exuitester/HealthThreatRoleSecrets.lua` (copy into EXUITester). Run in open world and in M+.

## Morning follow-ups (after your feedback)
- Spec profiles on Forever use dual spec (Primary / Secondary talent groups, `ACTIVE_TALENT_GROUP_CHANGED`).
  Check: `/run print(DUAL_SPEC_PRIMARY, DUAL_SPEC_SECONDARY, GetNumSpecGroups())` and that the prompt appears on switch.
- CDM options: no Overview row. List shows only groups/items; with nothing owned the right side shows an empty page
  with Create / Create Group / From Cooldown Manager / From Blizzard Default. A top "General" tab would need a shared
  options-framework change (top + inner tabs share `currTabID`), not done.
- CDM + Resource Displays: CDM item Source "Resource Display" (also in the group "+" menu, and "Add to Cooldown
  Manager Group" in the display's options). The display is re-parented into the group slot, keeps its own look/load/
  visibility; Close Gaps closes the spot while it's hidden (not for Totem/Stagger "Hide When Inactive", which hide by
  alpha). Two items on the same display: the oldest holds it. Edit Mode shows an empty gap for a hidden display.
- Secret-value fixes for `[perhp:decimal]` and nameplate threat/co-tank (see section above).
- Stagger (Brewmaster) display: no maths on secret `UnitStagger` on 12.2 – colour thresholds, percent text and
  Hide When No Stagger go through curves; fade-in is skipped when the display alpha is secret.
  Test: `docs/exuitester/StaggerSecret.lua` in a dungeon. Pre-existing, not changed: a display refresh sets alpha
  back to 1, so Hide When No Stagger only re-applies on the next stagger event.

## UX passes
- Pass 1 (options, all modules except CDM/RD): see `docs/SIMPLE-ADVANCED.md` for Simple/Advanced per field and how to
  mark fields (`advanced = true/false`); readable Font Flag/Strata dropdowns, consistent anchor/offset labels, settings
  hidden while their toggle is off, empty states for Aura Displays / Data Brokers, tooltips.
- Pass 2 (CDM + Resource Displays): labels/tooltips, Edit Mode placeholder for hosted hidden displays, RD empty state,
  Elemental new display bug.
- Pass 3 (outside options): profile create no longer overwrites an existing profile; disabled frames get no movers;
  Edit Mode refuses/auto-exits in combat, Escape exits it; Escape closes options/Profiles; `/exui edit`, `/exui help`;
  minimap tooltip, right-click = Edit Mode (one line in `Cmd.lua` to revert).
- Your call: "Paper Doll Improvements" (General) does nothing (`paperDoll.Init` returns early via `or true`);
  new Resource Displays start with the current power type, not the class resource (Ret → Mana, Evoker → Mana).
- In-game: Alt+Z twice with options open (should stay open); Escape on options in combat (no ADDON_ACTION_BLOCKED);
  drag Player frame in Edit Mode and press Escape mid-drag; `PLAYER_REGEN_DISABLED` fires before lockdown
  (`/run local f=CreateFrame('Frame') f:RegisterEvent('PLAYER_REGEN_DISABLED') f:SetScript('OnEvent',function() print(InCombatLockdown()) end)`).
