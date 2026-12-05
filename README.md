# Rainroom Mixer

Flutter app on [app-core](https://github.com/benahmetcelik/app-core): layered rain/wind/fan soundscape mixer, sleep timer with
equal-power fade-out, offline `RR1-` share codes, non-personalized AdMob at natural pauses, Pro IAP.

- Tests: `flutter test` (codec, fade, timer, ad policy, entitlements, rooms data/loop length, l10n parity, per-room play, widget smoke)
- Release: `tools/build_release.sh [android] [ios]` (upload key from keys/upload.env, team 25TA6879NG); AdMob ids from `GameBuild.json`
- Publish: `game-core/tools/publish.sh ... rainroom-mixer` (entry in tools/publish/games.json, `flutter: true`)
- Placeholder audio: `python3 tools/gen_audio.py assets/audio`
