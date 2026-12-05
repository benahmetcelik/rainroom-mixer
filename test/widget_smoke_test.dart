import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rainroom_mixer/app_state.dart';
import 'package:rainroom_mixer/domain/models.dart';
import 'package:rainroom_mixer/features/rooms_screen.dart';
import 'package:rainroom_mixer/main.dart';

import 'helpers.dart';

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
    await t.pumpWidget(MaterialApp(theme: buildTheme(), home: RoomsScreen(state: s)));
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
}
