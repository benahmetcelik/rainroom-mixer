#!/usr/bin/env bash
# Signed release builds. Usage: tools/build_release.sh [android] [ios]   (default both)
# Android: upload key from /Volumes/MacSSD/games/keys/upload.env (env only, never written to the repo).
# Output layout matches game-core publish.sh: Builds/Android/<name>-<ver>(<build>).aab and Builds/iOS/App.xcarchive
set -eu
cd "$(dirname "$0")/.."
export PATH=/Volumes/MacSSD/Developer/flutter/bin:$PATH
export ANDROID_HOME=${ANDROID_HOME:-$HOME/Library/Android/sdk}
targets=("$@"); [ ${#targets[@]} -eq 0 ] && targets=(android ios)
eval "$(python3 - <<'PY'
import json
b = json.load(open('GameBuild.json'))
print(f"VER={b['version']}; NUM={b['buildNumber']}; TEAM={b['appleTeamId']}")
d = {'ADMOB_ANDROID_INTERSTITIAL': 'admobAndroidInterstitial', 'ADMOB_IOS_INTERSTITIAL': 'admobIosInterstitial',
     'ADMOB_ANDROID_REWARDED': 'admobAndroidRewarded', 'ADMOB_IOS_REWARDED': 'admobIosRewarded'}
print('DEFS="' + ' '.join(f'--dart-define={k}={b.get(v,"")}' for k, v in d.items()) + '"')
# AdMob app ids (real ones replace Google's test ids in the native files)
import re
for f, key, test in (('android/app/src/main/AndroidManifest.xml', 'admobAndroidAppId', 'ca-app-pub-3940256099942544~3347511713'),
                     ('ios/Runner/Info.plist', 'admobIosAppId', 'ca-app-pub-3940256099942544~1458002511')):
    v = b.get(key, '')
    if v:
        s = open(f).read()
        s = re.sub(r'ca-app-pub-\d+~\d+', v, s)
        open(f, 'w').write(s)
PY
)"
for t in "${targets[@]}"; do
  if [ "$t" = android ]; then
    set -a; . /Volumes/MacSSD/games/keys/upload.env; set +a
    flutter build appbundle --release --build-name "$VER" --build-number "$NUM" $DEFS
    mkdir -p Builds/Android
    cp build/app/outputs/bundle/release/app-release.aab "Builds/Android/RainroomMixer-$VER($NUM).aab"
    flutter build apk --release --build-name "$VER" --build-number "$NUM" $DEFS
    cp build/app/outputs/flutter-apk/app-release.apk "Builds/Android/RainroomMixer-$VER($NUM).apk"
  else
    flutter build ipa --release --build-name "$VER" --build-number "$NUM" $DEFS \
      --export-method app-store 2>&1 | tail -5 || true
    mkdir -p Builds/iOS; rm -rf Builds/iOS/App.xcarchive
    [ -d build/ios/archive/Runner.xcarchive ] && cp -R build/ios/archive/Runner.xcarchive Builds/iOS/App.xcarchive
  fi
done
echo "build_release done: $VER($NUM)"
