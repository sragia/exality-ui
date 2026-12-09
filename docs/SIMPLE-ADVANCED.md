# Simple / Advanced options

**How to mark a field.** Put `advanced = true` on any option table to hide it while Advanced Options is Off, or
`advanced = false` to always show it. The explicit flag wins over the name heuristic. It works on every field type
(toggle, range, dropdown, color, anchor point, button, edit box, description, disclaimer, `info`), on layout nodes
(`row`, `stack`, `columns`, `section`, `optionGroup`) and on `type = 'title'` (the flag moves to the group the title
becomes, so the whole group hides). CDM builder specs take it as `spec(..., { advanced = true })`.

- A hidden group hides everything in it. `advanced = false` on a group does not force its children visible; each
  child still uses its own flag or the heuristic.
- A group or row whose children are all hidden is not drawn at all.
- `info` entries (group hover text) honour the flag too; it is folded into their `depends`.
- No flag: the field is hidden when its `name` matches `ADVANCED_NAME_PATTERNS` in `ExalityUI/Options/Fields.lua`
  (case-insensitive): `[xy]off$`, `[xy]offset$`, `offset[xy]?$`, `off[xy]$`, `strata`, `framelevel`, `padding`,
  `spacing[xy]$`, `gap[xy]?$`, `margin`, `inset`, `zoom`, `frequency`, `minalpha`, `maxalpha`, `shadow`,
  `fontflag$`, `thickness$`, `angle`, `absorbtexture$`, `reversefill$`, `maxwidth$`, `overlap[hv]$`,
  `occludedalpha`, `interrupthold$`, `lightenamount$`, `dimalpha$`.
  Dropdowns with `isFontDropdown = true` are hidden too: Styles > Fonts changes fonts everywhere, so per-element
  font faces are fine tuning. Font size and colour stay in Simple.
  Titles and fields without a `name` are never caught by the heuristic. Anchor points are never hidden.
- `depends` and `advanced` are independent: a field shows only when its `depends` returns true and it is not hidden
  by Simple mode.
- To hide everything after a feature toggle while it is off, use `optionsFields:DependOn(fields, isOn)` (copies the
  fields, chains their own `depends`) and call `optionsFields:RefreshOptions()` from the toggle's `onChange`.
  Unit Frames and Nameplates do this automatically for pages whose first field is an element Enable toggle
  (`isElementToggle = true`, set by `uf-options-generic-enable` and `helpers.ElementToggle`).

## What Simple mode hides, per module

Collected by walking every options page in wowless with the default profile (Retail). Aura Displays, Data Brokers and
the Unit Frame / Nameplate aura and custom text editors have no items on a new profile, so they come from reading the
code. Cooldown Manager and Resource Displays were walked in wowless with a group holding one item per source type
(and a bar item), and one display per resource type.

Every module also hides, by heuristic: per-text Font and Font Flag, every Shadow setting (toggle, X/Y, colour), border Thickness, Reverse Fill and glow/orbit angles (Minimap button Orbit Angle keeps `advanced = false`, those buttons can't be dragged). The table lists the rest.

| Module | Hidden by heuristic | Hidden by explicit `advanced = true` |
| --- | --- | --- |
| Action Bars | X/Y offsets (bar position and hotkey/count/macro/cooldown text offsets); Frame Strata; Frame Level, Glow Frame Level; Horizontal/Vertical Padding; Icon Zoom; Glow Frequency | Hide Cooldown Charge; Pixel Lines/Length/Border; Autocast Particles/Scale; Proc Duration, Proc Start Animation |
| Aura Displays | Screen Position and text X/Y offsets, dispel icon X/Y; Frame Strata; Frame Level; Spacing X/Y, Gap X/Y, Icon Gap (`barIconGap`); Padding Left/Right/Top/Bottom; Item Enchant spacing/gap; Icon Zoom | - |
| Bags | Frame Strata (bags and bank) | Spacing, Bank Spacing |
| Cooldown Manager | group and free item X/Y Offset; Frame Strata; Frame Level; group Horizontal/Vertical Spacing (`layout.spacingX/Y`); icon Zoom; bar icon Gap and Zoom; text X/Y Offset | text Update Every (sec), Icon Alpha When Missing (`advanced = false`: Text Position rule X/Y Offset) |
| Chat | X/Y Offset | - |
| Custom Windows | Loot roll frames X/Y Offset | Hide After Finished (sec) |
| Damage Meters | window, icon and text X/Y offsets; text Shadow X/Y; Frame Strata; Frame Level; icon Zoom | Update Interval |
| Data Brokers | X/Y Offset, text X/Y offsets | - |
| General, Styles | nothing (Styles margins and Fonts > To use `advanced = false`) | Styles Target Glow group |
| M+ Timer | X/Y Offset; Frame Strata; Frame Level | Also use previous key level (-1) |
| Minimap | X/Y offsets (minimap, clock, coordinates, difficulty, zone, drawer, addon compartment); text Shadow X/Y | - |
| Nameplates | text and cast bar text X/Y offsets, cast bar Y Offset, raid target X/Y; raid target Frame Strata / Frame Level; Name Max Width %; absorb textures; Overlap H/V, Occluded Alpha; Interrupted Hold Duration; Lighten Amount; Dim Alpha | Cast Bar Spark Width, Target Behind Distance |
| Nameplates aura editor | text X/Y offsets, dispel icon X/Y; Frame Strata; Frame Level; Spacing X/Y, Gap X/Y, Icon Gap; Padding; Icon Zoom | - (`advanced = false`: position on nameplate X/Y) |
| Nameplates custom texts | X/Y Offset | - |
| Notifications | X/Y Offset; Frame Strata; Frame Level; Icon Zoom; icon shadow | Spacing |
| Objective Tracker | X/Y Offset; Frame Strata; Frame Level | Category Spacing |
| Raid Tools | X/Y offsets for each tool; text Shadow X/Y; Frame Strata; Frame Level | - |
| Resource Displays | X/Y Offset; Frame Strata; Frame Level; text, rune and essence text X/Y Offset; text Shadow X/Y | - |
| Tweaks/Bugfixes | Flight Timer Frame Strata / Frame Level | - |
| Unit Frames | frame position X/Y, cast bar X/Y, text and indicator X/Y offsets; Frame Strata; Frame Level (frame, texts, indicators); Name Max Width %; absorb textures | detached cast bar X/Y Offset (`castbarXOffUIParent`, `castbarYOffUIParent` were missed by the heuristic), Empowered Stage Width, Spark Width (`advanced = false`: raid Spacing X/Y, to match party/arena/boss Spacing) |
| Unit Frames aura editor | text X/Y offsets, dispel icon X/Y; Frame Strata; Frame Level; Spacing X/Y, Gap X/Y, Icon Gap; Padding; Icon Zoom; glow Min/Max Alpha | Hide When Unit Not Visible, glow Blend, glow Pulse Interval (`advanced = false`: position on unit frame X/Y) |
| Unit Frames custom texts | X/Y Offset; Frame Level | - |
| XP Bar | X/Y Offset; text Shadow X/Y; Frame Strata; Frame Level | - |

Every top-level frame whose position offsets are hidden (bars, unit frames, cast bars, chat, minimap, tracker,
meters, timers, notifications, brokers, aura displays, roll frames) is registered with `editor:RegisterFrameForEditor`,
so in Simple mode it can still be placed by dragging it in the editor. Offsets of texts and icons inside a frame
(unit frame texts, minimap clock, nameplate texts and so on) only keep their anchor points in Simple mode.

## Changed in this pass

- `castbarXOffUIParent` / `castbarYOffUIParent` (Unit Frames, cast bar not anchored to the frame): shown in Simple
  while the anchored cast bar's offsets were hidden. The `UIParent` suffix slipped past `[xy]off$`. Now
  `advanced = true`.
- Unit Frames cast bar Empowered Stage Width and Spark Width, Nameplates cast bar Spark Width: fine tuning sliders shown
  in Simple. Now `advanced = true`.
- Damage Meters Update Interval: performance tuning shown in Simple. Now `advanced = true` with a tooltip.
- `info` fields and the disclaimers made from them ignored `advanced`. They honour it now.

- Cooldown Manager text Update Every (sec): performance tuning shown in Simple, like Damage Meters Update Interval
  was. Now `advanced = true` with a tooltip.

Cooldown Manager and Resource Displays build their pages per item: dependent settings (swipe colors, fade times,
bar icon options, text shadow, load lists, Resource Display text and segment colors) are only added, or have
`depends`, while their toggle is on, and the page re-mounts when it changes.

## Considered, not changed

- Action Bars Horizontal/Vertical Padding and Unit Frames party/raid Spacing X/Y are hidden while Bags, Notifications
  and Damage Meters spacing (single value, no axis) is shown. Button spacing is arguably basic layout; mark the
  Action Bars ones `advanced = false` if Simple users should see them.
- Aura Displays Spacing X/Y and Gap X/Y (space between auras) are hidden for the same reason.
- Action Bars glow Pixel Lines/Length/Thickness, Autocast Particles/Scale and Proc Duration are shown while Glow
  Frequency is hidden. They only appear after picking that glow type, so they were left visible.
- Notifications Icon Shadow Size, Objective Tracker border/underline thickness and Minimap button angles are shown.
  They are style choices rather than offsets, so they were left visible.
- Unit frame / nameplate text and indicator X/Y offsets are hidden in Simple and cannot be dragged in the editor; only
  the anchor points are available. This follows the heuristic as designed. Flip with `advanced = false` in
  `GenericText`, `GenericPosition` and the nameplate helpers if wanted.
- Cooldown Manager group Horizontal/Vertical Spacing is hidden like Aura Displays Spacing X/Y. In Simple the
  Spacing heading then only holds Items Per Line (Grid and Aura Row). Mark them `advanced = false` in
  `nodeOptions:GetLayoutFields` if the gap between icons should be basic.
- Resource Display segment Spacing (`hpSpacing`, `runeSpacing` and so on) is shown in Simple, the same as the single
  Spacing of Bags and Notifications.
- Cooldown Manager text settings stay visible while the text's Show toggle is off: a Show / Hide Text rule under
  Conditions can still show it, so its look still matters.
- Cooldown Manager and Resource Displays positions (offsets) are hidden in Simple. Top-level groups, free items and
  displays not placed in a group are registered with the editor, so they can be dragged.
