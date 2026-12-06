# Icon brief: Rainroom Mixer (2026-12-06)

Research: `farm/tools/competitor_icons.py "rain sounds"` and `"sleep sounds white noise"` (Apple search, US), sheets looked at.

| Competitor | Icon shows | Colours |
|---|---|---|
| Rain Rain Sleep Sounds | one big glossy water drop | blue on white |
| Rain Sounds HQ | outline rain cloud with rain strokes | white on teal |
| Rain Sounds - Sleep Sounds | cloud with music notes, rain strokes | light blue on navy |
| Rainfall: Sleep Sounds | glowing rain waveform | blue-white on black |
| Rain Sounds FREE | water ripples photo + "RAIN" sash | photo blue |
| BetterSleep | full moon over a green hill | navy, white, green |
| Sleep Sounds White Noise, Rain | moon with Zzz and clouds | purple gradient |
| Rain Sounds - Relax and Focus | outline cloud with drops | white on teal |
| Sleep Sounds by Sleep Pillow | sleepy owl | blue |
| White Noise Lite | stacked equaliser bars | white on magenta |
| Rain Sounds - Sleep Better | two outline drops | white on violet |
| White Noise - Sleep Sounds Fan | fan blades | white-green on green |

Conventions: one white subject on a saturated cool gradient (blue, teal, indigo, violet); subjects are cloud, drop, moon or
equaliser. Low detail, no text except one wordmark.

Ours: what the app DOES is mixing layers of rain sound, so the subject is three mixer faders (Material Symbols `instant_mix`,
filled) in white with a cyan rain-drop badge (`water_drop`) on an indigo gradient (#4F6BED to #1E1B5E, the app's primary hue).
No rival uses faders; the badge ties it to rain. Not a cloud (Rain Sounds HQ / Relax and Focus), not a moon, not bars.

Variants (`design-packs/tools/make_icon.py`, previews in `tools/art/icon/`):
- v1 deep-sea gradient, white rain cloud + yellow mixer badge: reads well, but a white rain cloud on teal is too close to Rain Sounds HQ.
- **v2 (chosen)** indigo gradient, white faders + cyan drop badge: clearest at 60 px, unique silhouette in the row, matches the app theme.
- v3 amber gradient, navy rain cloud + indigo mixer badge: stands out by colour, but the cloud is the category's most common subject.

Check: `competitor_icons.py "rain sounds" rivals.png --ours v2_icon_1024.png v3_icon_1024.png`: v2 holds its place and twins nobody.

Command (v2):
`python3 make_icon.py --out OUT --name v2 --bg "#4F6BED,#1E1B5E,70" --layer glyph=material-symbols:instant_mix size=0.58 color=#ffffff --layer shape=circle size=0.28 x=0.20 y=0.20 color=#22D3EE outline=16 outline_color=#1E1B5E shadow=0.3 --layer glyph=material-symbols:water_drop size=0.16 x=0.20 y=0.20 color=#ffffff shadow=0`
Installed with `tools/art/install_icon.py` (Assets/Art/Icon.png, Store/graphics/icon_512.png, Android legacy + adaptive, iOS AppIcon).
