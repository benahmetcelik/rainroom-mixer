import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rainroom_mixer/app_state.dart';
import 'package:rainroom_mixer/features/home_shell.dart';
import 'package:rainroom_mixer/features/presets_screen.dart';
import 'package:rainroom_mixer/features/rooms_screen.dart';
import 'package:rainroom_mixer/features/settings_screen.dart';
import 'package:rainroom_mixer/main.dart';
import 'package:rainroom_mixer/theme/app_theme.dart';

import 'helpers.dart';

String t2(AppState s, String k) => s.core.l10n.t(k);

Future<AppState> makeState(DateTime Function() now) async {
  final st = await testStorage();
  final core = await AppCore.boot(appCoreConfig, storage: st);
  return AppState(core, loadCatalogSync(), FakePlayer.new, now: now);
}

void main() {
  testWidgets('8 smoke: Rooms -> Mixer -> Timer -> Timer-ended on stubbed audio', (t) async {
    FakePlayer.all.clear();
    var clock = DateTime(2026, 12, 5, 23);
    final s = await makeState(() => clock);
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(MaterialApp(theme: buildTheme(), home: HomeShell(state: s)));
    expect(find.byKey(const Key('room_tin_roof')), findsOneWidget);
    await t.tap(find.byKey(const Key('room_tin_roof')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('slider_rain_tin_roof')), findsOneWidget);
    expect(s.engine.playing, true);
    await t.tap(find.byKey(const Key('btn_timer')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('timer_15')));
    await t.pumpAndSettle();
    expect(s.timer.active, true);
    // add a layer through the sheet
    await t.tap(find.byKey(const Key('btn_add_layer')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('add_fan_box')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('slider_fan_box')), findsOneWidget);
    // time passes: timer ends, engine stops, ended screen appears
    clock = clock.add(const Duration(minutes: 16));
    await t.pump(const Duration(milliseconds: 200));
    await t.pump(const Duration(milliseconds: 600));
    expect(s.engine.playing, false);
    expect(find.byKey(const Key('btn_replay')), findsOneWidget);
    await t.tap(find.byKey(const Key('btn_replay')));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(s.engine.playing, true);
    s.engine.stop();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('pro room asks for Pro; save, share code and import round trip', (t) async {
    FakePlayer.all.clear();
    final s = await makeState(DateTime.now);
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(MaterialApp(theme: buildTheme(), home: RoomsScreen(state: s)));
    await t.scrollUntilVisible(find.byKey(const Key('room_attic_storm')), 300, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const Key('room_attic_storm')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('btn_buy_pro')), findsOneWidget);
    expect(s.engine.playing, false);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();

    await s.playRoom(s.catalog.rooms.first);
    final code = s.codeFor(s.engine.mix);
    final back = s.importCode(code)!;
    expect(back.layers.length, s.engine.mix.layers.length);
    // free limit of 5 saved mixes
    for (var i = 0; i < 5; i++) {
      expect(await s.saveCurrentMix('m$i'), true);
    }
    expect(await s.saveCurrentMix('over'), false);
    await s.engine.stop();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('pro badges on Pro rooms; settings show prices (fallback) and the tea tip', (t) async {
    FakePlayer.all.clear();
    final s = await makeState(DateTime.now);
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(MaterialApp(theme: buildTheme(), home: RoomsScreen(state: s)));
    final pro = s.catalog.rooms.where((r) => r.pro).toList();
    expect(pro.length, 6);
    for (final r in pro) {
      await t.scrollUntilVisible(find.byKey(Key('pro_badge_${r.key}')), 300, scrollable: find.byType(Scrollable).first);
      expect(find.byKey(Key('pro_badge_${r.key}')), findsOneWidget, reason: r.key);
    }
    for (final r in s.catalog.rooms.where((r) => !r.pro)) {
      expect(find.byKey(Key('pro_badge_${r.key}')), findsNothing, reason: r.key);
    }
    await t.pumpWidget(MaterialApp(theme: buildTheme(), home: AppSettingsScreen(state: s)));
    await t.pumpAndSettle();
    // No store in tests: no placeholder price text while the store price is unknown.
    expect(find.byKey(const Key('price_pro')), findsNothing);
    expect(find.byKey(const Key('price_remove_ads')), findsNothing);
    expect(find.text('…'), findsNothing);
    expect(find.text(t2(s, 'pro_summary')), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const Key('tile_tip')), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text(t2(s, 'tip_tea')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('design: bottom navigation, empty mixes state, theme switch, light and dark build at 1.3x text', (t) async {
    FakePlayer.all.clear();
    final s = await makeState(DateTime.now);
    await t.binding.setSurfaceSize(const Size(400, 860));
    await t.pumpWidget(RainroomApp(state: s));
    await t.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    await t.tap(find.byKey(const Key('btn_mixes')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('mixes_empty')), findsOneWidget);
    await t.tap(find.byKey(const Key('btn_settings')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tile_theme')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('theme_light')));
    await t.pumpAndSettle();
    expect(s.themeMode, ThemeMode.light);
    expect(Theme.of(t.element(find.byType(NavigationBar))).brightness, Brightness.light);
    // Large system text must not overflow the room grid or the mixer.
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      await s.setThemeMode(mode);
      await t.pumpWidget(MaterialApp(
        key: UniqueKey(),
        theme: mode == ThemeMode.light ? AppTheme.light() : AppTheme.dark(),
        builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!),
        home: HomeShell(state: s),
      ));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.tap(find.byKey(const Key('room_tin_roof')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('btn_timer')), findsOneWidget);
      expect(t.takeException(), isNull);
      await s.engine.stop();
    }
    await t.pumpWidget(MaterialApp(theme: buildTheme(), home: PresetsScreen(state: s)));
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
