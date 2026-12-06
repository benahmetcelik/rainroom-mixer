import 'package:app_core/app_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'app_state.dart';
import 'audio/just_audio_player.dart';
import 'domain/models.dart';
import 'platform/system_ports.dart';
import 'features/home_shell.dart';
import 'theme/app_theme.dart';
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
  registerFontLicenses();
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

/// Dark rain-slate theme (bedtime default); kept as a function for tests.
ThemeData buildTheme() => AppTheme.dark();

void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final f in const ['Manrope', 'NotoSansArabic']) {
      yield LicenseEntryWithLineBreaks([f], await rootBundle.loadString('assets/fonts/OFL-$f.txt'));
    }
  });
}

class RainroomApp extends StatelessWidget {
  const RainroomApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([state.core.l10n, state.themeModeNotifier]),
      builder: (context, _) => MaterialApp(
        title: 'Rainroom Mixer',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: state.themeMode,
        locale: state.core.l10n.locale,
        supportedLocales: const [Locale('en'), Locale('tr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: HomeShell(state: state),
      ),
    );
  }
}
