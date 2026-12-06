# Rainroom Mixer: design record (DESIGN_RULES.md, redesign 2026-12-06)

- **System:** Material 3 (`design-packs/systems/material3`). Theme built once in `lib/theme/app_theme.dart` with FlexColorScheme
  (`FlexThemeData.light/dark` + `FlexSubThemesData`). app-core v0.1.x screens import `package:flutter/material.dart`, so the app
  stays on the SDK Material 3 classes with FlexColorScheme 8 (same components and tokens as the guide; no `material_ui` mix).
- **Theme:** `rain-slate` (app-themes.json). Dark (default, bedtime): primary #8DA4EF / onPrimary #111113, secondary #23AFD0,
  surface #111113, surfaceVariant #18191B, outline #5A6169, text #F9F9FB, muted #80838D, error #F87171.
  Light: primary #3E63DD, secondary #107D98, surface #FFFFFF, surfaceVariant #F0F0F3, outline #8B8D98, text #18191B,
  muted #696E77, error #DC2626. Settings > Appearance: Dark / Light / Same as device.
- **Fonts:** Manrope 400/500/600/700 (OFL) for everything, Noto Sans Arabic as fallback. Material 3 type scale only.
- **Icons:** Material Symbols Rounded (`Icons.*_rounded`, the same family app-core uses), 24 dp in lists/bars, 32 dp on room cards.
  No emoji, no unicode symbols as icons.
- **Illustrations:** Open Doodles (CC0), one picture (`laying`) for the empty "Mixes" state, recoloured to the theme
  (`tools/art/recolor_doodle.py`, light + dark versions).
- **Radius:** 16 for buttons, cards, chips, inputs; 28 for sheets and dialogs. **Spacing:** 4/8/12/16/24/32/48 (`Gap`), screen margin 16.
- **Navigation:** NavigationBar with Rooms / Mixes / Settings; now-playing bar above it while sound plays.
- **Buttons:** one FilledButton per screen = the main action (Mixer: Sleep timer, bottom; Timer ended: Replay; Pro sheet: Buy;
  Rooms: Play on the Tonight card). Tonal/outlined/text buttons for the rest. Red (error) only for Delete.
- **Surfaces:** room = `Card.filled` (an object you act on); layers, mixes and settings are plain divided lists.
- **Words:** function words: Rooms, Mixes, Sleep timer, Add layer, Save mix, Share code, Import code, Delete, Remove.
- **Icon:** `Store/icon_brief.md` (mixer faders + rain-drop badge on an indigo gradient).
