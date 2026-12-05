import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'audio/just_audio_player.dart';
import 'domain/models.dart';
import 'platform/system_ports.dart';
import 'features/rooms_screen.dart';
import 'strings.dart';

const appCoreConfig = AppCoreConfig(
  bundleId: kBundle,
  removeAdsId: kRemoveAds,
  productIds: {kRemoveAds, kPro},
  consumableIds: {kTip},
  implies: {kPro: {kRemoveAds}},
  strings: appStrings,
  // Real AdMob unit ids are injected by tools/build_release.sh from GameBuild.json (--dart-define);
  // empty means app-core falls back to Google test units.
  androidInterstitial: String.fromEnvironment('ADMOB_ANDROID_INTERSTITIAL'),
  iosInterstitial: String.fromEnvironment('ADMOB_IOS_INTERSTITIAL'),
  androidRewarded: String.fromEnvironment('ADMOB_ANDROID_REWARDED'),
  iosRewarded: String.fromEnvironment('ADMOB_IOS_REWARDED'),
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final core = await AppCore.boot(appCoreConfig);
  final catalog = await Catalog.load();
  final focus = SystemAudioFocus();
  final session = SystemPlaybackSession();
  try {
    await focus.init();
    await session.init();
  } catch (e) {
    debugPrint('audio service init failed: $e');
  }
  final state = AppState(core, catalog, JustAudioLayerPlayer.new, focus: focus, session: session, reminders: SystemReminders());
  runApp(RainroomApp(state: state));
}

ThemeData buildTheme() => ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF5A7BA8), brightness: Brightness.dark, surface: const Color(0xFF10151F)),
      scaffoldBackgroundColor: const Color(0xFF0C111A),
      useMaterial3: true,
      materialTapTargetSize: MaterialTapTargetSize.padded,
    );

class RainroomApp extends StatelessWidget {
  const RainroomApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state.core.l10n,
      builder: (context, _) => MaterialApp(
        title: 'Rainroom Mixer',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: state.core.l10n.locale,
        supportedLocales: const [Locale('en'), Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: RoomsScreen(state: state),
      ),
    );
  }
}
