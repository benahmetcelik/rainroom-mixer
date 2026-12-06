# Assets and licenses

Every layer is a real field recording released under CC0 1.0 on Freesound (license checked on each sound page on
2026-12-05: the page links to creativecommons.org/publicdomain/zero/1.0/). `tools/make_loops.py` converts each one
(mono 32 kHz, steadiest 40 s window, 3 s equal-power crossfade at the loop point, common loudness) into the WAV the
app ships. CC0 needs no attribution; the credits are kept here anyway.

| Asset | Source | License |
|---|---|---|
| assets/audio/rain_light.wav | Freesound #200273 "Rain light 2 (rural)" by jmbphilmes: https://freesound.org/s/200273/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/rain_heavy.wav | Freesound #200272 "Rain heavy 2 (rural)" by jmbphilmes: https://freesound.org/s/200272/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/rain_tin_roof.wav | Freesound #521773 "Indoors_Shed_RainOnTinRoof_01.wav" by MrFossy: https://freesound.org/s/521773/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/rain_window.wav | Freesound #648529 "RAIN on glass window.wav" by nicoproson: https://freesound.org/s/648529/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/wind_soft.wav | Freesound #181252 "a gentle breeze, wind 3" by mario1298: https://freesound.org/s/181252/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/fan_box.wav | Freesound #170870 "Electric Fan 01" by unfa: https://freesound.org/s/170870/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/stream_creek.wav | Freesound #433589 "Stream River Water Up Close" by jackthemurray: https://freesound.org/s/433589/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/crickets_night.wav | Freesound #333221 "Night Crickets Back Porch.aiff" by hdfreema: https://freesound.org/s/333221/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/thunder_distant.wav | Freesound #577846 "Rain and distant thunder 1" by vilmuhametshin: https://freesound.org/s/577846/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/train_cabin.wav | Freesound #525058 "Riding Train interior recording" by gecop: https://freesound.org/s/525058/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/waves_shore.wav | Freesound #531015 "Ocean Waves.wav" by Noted451: https://freesound.org/s/531015/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| assets/audio/fire_hearth.wav | Freesound #484338 "Fireplace crackling wood little flame.wav" by BonnyOrbit: https://freesound.org/s/484338/ (HQ preview, cut to a 40 s seamless loop by `tools/make_loops.py`) | CC0 1.0 (https://creativecommons.org/publicdomain/zero/1.0/) |
| Room card art | Drawn at runtime by `lib/features/room_art.dart` (CustomPainter), one distinct drawing per room | Own work |
| Icons | Flutter Material icons | Apache-2.0 |
| Fonts | Flutter default (Roboto) | Apache-2.0 |
| Assets/Art/Icon.png, Store/graphics/*, mipmap launcher icons | Drawn by `tools/art/make_icon.py` (PIL) and composed with PIL | Own work |
| Store screenshots en/tr | Captured from the release build on the QA emulator (no watermark) | Own work |

## Design (redesign 2026-12-06)

| Asset | Source | License |
|---|---|---|
| assets/fonts/Manrope-*.ttf | Manrope by Mikhail Sharanda, via `design-packs/fonts/manrope` | SIL OFL 1.1 (assets/fonts/OFL-Manrope.txt, shown in the licenses page) |
| assets/fonts/NotoSansArabic-*.ttf | Noto Sans Arabic (Google), via `design-packs/fonts/notosansarabic` | SIL OFL 1.1 (assets/fonts/OFL-NotoSansArabic.txt) |
| assets/illustrations/empty_mixes_{dark,light}.png | Open Doodles "laying" by Pablo Stanley, https://www.opendoodles.com/ , recoloured by `tools/art/recolor_doodle.py` | CC0 1.0 |
| App icon (Assets/Art/Icon.png, launcher icons, Store/graphics) | Material Symbols Rounded glyphs `instant_mix`, `water_drop` (Google) composed by `design-packs/tools/make_icon.py` | Apache-2.0 |
| Packages | flex_color_scheme 8 (BSD-3-Clause) | BSD-3-Clause |
