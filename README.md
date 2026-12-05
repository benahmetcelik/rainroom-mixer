# Rainroom Mixer

Flutter app on [app-core](https://github.com/benahmetcelik/app-core): layered rain/wind/fan soundscape mixer, sleep timer with
equal-power fade-out, offline `RR1-` share codes, non-personalized AdMob at natural pauses, Pro IAP.

- Tests: `flutter test` (codec, fade, timer, ad policy, entitlements, rooms data/loop length, l10n parity, per-room play, widget smoke)
- Release: `tools/build_release.sh [android] [ios]` (upload key from keys/upload.env, team 25TA6879NG); AdMob ids from `GameBuild.json`
- Publish: `game-core/tools/publish.sh ... rainroom-mixer` (entry in tools/publish/games.json, `flutter: true`)
- Audio: CC0 Freesound recordings (see assets/licenses/ASSETS.md) turned into loops with `tools/make_loops.py <src> assets/audio` (numpy + imageio-ffmpeg)
- Background: `audio_service` media foreground service (notification: room + minutes left, Pause/Play/Stop), `audio_session` focus (call/alarm pause + auto-resume, headphones out = pause); ports in `lib/platform/` (fakes in tests)
- Bedtime reminder: `flutter_local_notifications` daily inexact notification, off by default, permission asked only when turned on
