import 'dart:async';
import 'dart:math';

import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rainroom_mixer/app_state.dart';
import 'package:rainroom_mixer/audio/mix_engine.dart';
import 'package:rainroom_mixer/audio/sleep_timer.dart';
import 'package:rainroom_mixer/features/mixer_screen.dart';
import 'package:rainroom_mixer/features/presets_screen.dart';
import 'package:rainroom_mixer/features/rooms_screen.dart';
import 'package:rainroom_mixer/features/settings_screen.dart';
import 'package:rainroom_mixer/main.dart';
import 'package:rainroom_mixer/platform/ports.dart';

import 'helpers.dart';

class FakeFocus implements AudioFocus {
  final ctrl = StreamController<FocusEvent>.broadcast();
  int activations = 0;
  @override
  Stream<FocusEvent> get events => ctrl.stream;
  @override
  Future<void> activate() async => activations++;
}

class FakeSession implements PlaybackSession {
  final ctrl = StreamController<SessionCommand>.broadcast();
  final shown = <String>[];
  bool visible = false, lastPlaying = false;
  @override
  Stream<SessionCommand> get commands => ctrl.stream;
  @override
  Future<void> show({required String title, required String subtitle, required bool playing, Duration? total, Duration? left}) async {
    shown.add('$title|$subtitle');
    visible = true;
    lastPlaying = playing;
  }

  @override
  Future<void> hide() async => visible = false;
}

class FakeReminders implements Reminders {
  FakeReminders(this.grant);
  bool grant;
  String? scheduled;
  @override
  Future<bool> requestPermission() async => grant;
  @override
  Future<void> scheduleDaily(int hour, int minute, String title, String body) async => scheduled = '$hour:$minute $title';
  @override
  Future<void> cancel() async => scheduled = null;
}

late DateTime clock;
late FakeFocus focus;
late FakeSession session;
late FakeReminders rem;

Future<AppState> make({bool grant = true, Map<String, Object> prefs = const {}}) async {
  final st = await testStorage(prefs);
  final core = await AppCore.boot(appCoreConfig, storage: st);
  focus = FakeFocus();
  session = FakeSession();
  rem = FakeReminders(grant);
  return AppState(core, loadCatalogSync(), FakePlayer.new, now: () => clock, focus: focus, session: session, reminders: rem);
}



void main() {
  setUp(() {
    FakePlayer.all.clear();
    clock = DateTime(2026, 12, 7, 23, 0);
  });

  testWidgets('playing shows the playback notification with room + minutes left; stop hides it', (t) async {
    final s = await make();
    final room = s.catalog.rooms.firstWhere((r) => r.key == 'tin_roof');
    await s.playRoom(room);
    expect(focus.activations, 1, reason: 'audio session activated before playing');
    expect(session.visible, true);
    expect(session.lastPlaying, true);
    expect(session.shown.last, 'Tin Roof|Playing, no timer');
    await s.startTimer(30);
    expect(session.shown.last, 'Tin Roof|30 min left, then fades out');
    clock = clock.add(const Duration(minutes: 10, seconds: 30));
    s.engine.tick();
    expect(session.shown.last, 'Tin Roof|20 min left, then fades out');
    final posts = session.shown.length;
    for (var i = 0; i < 20; i++) {
      s.engine.tick();
    }
    expect(session.shown.length, posts, reason: 'notification is not re-posted every tick');
    session.ctrl.add(SessionCommand.stop);
    await t.pump();
    await t.pump();
    expect(s.engine.playing, false);
    expect(s.timer.active, false);
    expect(session.visible, false);
    await s.engine.stop();
    s.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('call/alarm interruption pauses voices + timer and resumes after; headphones out pauses and stays paused', (t) async {
    final s = await make();
    await s.playRoom(s.catalog.rooms.first);
    await s.startTimer(30);
    final voices = FakePlayer.all.where((p) => !p.disposed).toList();
    expect(voices.every((p) => p.playing), true);

    focus.ctrl.add(FocusEvent.interruptBegin);
    await t.pump();
    expect(s.engine.paused, true);
    expect(voices.every((p) => !p.playing), true);
    expect(session.lastPlaying, false, reason: 'notification switches to Play');
    expect(session.shown.last, contains('Paused, 30 min left'));
    // 5 minutes of phone call: the sleep timer does not run while paused.
    clock = clock.add(const Duration(minutes: 5));
    s.engine.tick();
    expect(s.timer.remaining.inMinutes, 30);
    focus.ctrl.add(FocusEvent.interruptEnd);
    await t.pump();
    expect(s.engine.paused, false);
    expect(voices.every((p) => p.playing), true);
    expect(s.timer.remaining.inMinutes, 30);

    focus.ctrl.add(FocusEvent.becomingNoisy);
    await t.pump();
    expect(s.engine.paused, true);
    focus.ctrl.add(FocusEvent.interruptBegin);
    focus.ctrl.add(FocusEvent.interruptEnd);
    await t.pump();
    expect(s.engine.paused, true, reason: 'unplugged headphones: no automatic resume');
    session.ctrl.add(SessionCommand.play);
    await t.pump();
    await t.pump();
    expect(s.engine.paused, false, reason: 'resume from the notification');
    await s.engine.stop();
    await s.engine.stop();
    s.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  test('timer finishes while the app is backgrounded: fade to 0, ends exactly once, all voices silent', () async {
    // Engine level with a fake wall clock: nothing here depends on the UI being in the foreground
    // (the foreground media service keeps the isolate running; the end time is a wall-clock instant).
    final timer = SleepTimer(now: () => clock, fadeSeconds: 45);
    final e = MixEngine(loadCatalogSync(), FakePlayer.new, timer, random: Random(1));
    final room = loadCatalogSync().rooms.first;
    await e.start(loadCatalogSync().mixForRoom(room), room: room.key);
    timer.start(15);
    var ended = 0;
    final sub = e.onTimerEnded.listen((_) => ended++);
    clock = clock.add(const Duration(minutes: 14, seconds: 40)); // inside the 45 s fade
    for (var i = 0; i < 30; i++) {
      e.tick();
    }
    final l = e.mix.layers.first;
    final full = l.gain / 100 * e.master;
    expect(e.currentGain(l.layerId), lessThan(full));
    expect(e.currentGain(l.layerId), greaterThan(0));
    clock = clock.add(const Duration(minutes: 2)); // device slept through the end
    for (var i = 0; i < 40; i++) {
      e.tick();
    }
    await Future<void>.delayed(Duration.zero);
    expect(ended, 1);
    for (final x in e.mix.layers) {
      expect(e.targetGain(x), 0);
      expect(e.currentGain(x.layerId), lessThan(0.001));
    }
    await sub.cancel();
    await e.stop();
    e.dispose();
  });

  test('ads: the timer-end interstitial is never shown with the screen off', () async {
    final p = AdPolicy(const AdPolicyConfig(), await testStorage(), now: () => clock);
    for (var i = 0; i < 3; i++) {
      p.registerSessionStart();
    }
    expect(p.check(adsRemoved: false, screenOn: false), AdBlock.screenOff);
  });

  testWidgets('bedtime reminder: off by default, scheduled only after permission, off again when denied', (t) async {
    final s = await make();
    expect(s.reminderOn, false);
    expect(await s.setReminder(true, hour: 22, minute: 15), true);
    expect(s.reminderOn, true);
    expect(rem.scheduled, '22:15 Time to wind down');
    await s.setReminder(false);
    expect(rem.scheduled, isNull);
    rem.grant = false;
    expect(await s.setReminder(true), false);
    expect(s.reminderOn, false);
    expect(rem.scheduled, isNull);
    await s.engine.stop();
    s.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('weekly listened hours reset with the ISO week; rename mix; Tonight suggestion', (t) async {
    final s = await make();
    expect(AppState.isoWeek(DateTime(2026, 12, 7)), '2026-W50');
    expect(AppState.isoWeek(DateTime(2027, 1, 1)), '2026-W53');
    await s.logSession(90);
    expect(s.weeklyHours(), '1.5');
    clock = clock.add(const Duration(days: 3)); // same week (Thu)
    await s.logSession(30);
    expect(s.weeklyHours(), '2.0');
    clock = clock.add(const Duration(days: 5)); // next week
    expect(s.weeklyHours(), '0.0');
    await s.logSession(60);
    expect(s.weeklyHours(), '1.0');

    await s.playRoom(s.catalog.rooms.first);
    await s.saveCurrentMix('a');
    await s.renameMix(0, '  Rainy night ');
    expect(s.mixes.first.name, 'Rainy night');
    await s.renameMix(0, '   ');
    expect(s.mixes.first.name, 'Rainy night');

    // Tonight: last room; a Pro last room falls back to a free room for free users.
    expect(s.tonightRoom().key, s.catalog.rooms.first.key);
    s.lastRoom = 'attic_storm';
    expect(s.tonightRoom().pro, false);
    await s.engine.stop();
    await s.engine.stop();
    s.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('UI: Tonight card plays with last timer; custom wheel; pause button; rename; reminder switch', (t) async {
    final s = await make(prefs: {'rr.last_timer': 60});
    await t.binding.setSurfaceSize(const Size(420, 900));
    await t.pumpWidget(MaterialApp(theme: buildTheme(), home: RoomsScreen(state: s)));
    expect(find.byKey(const Key('tonight_card')), findsOneWidget);
    expect(find.text('Soft Rain · 60 min timer'), findsOneWidget);
    await t.tap(find.byKey(const Key('tonight_card')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(s.engine.playing, true);
    expect(s.engine.roomKey, 'soft_rain');
    expect(s.timer.totalMinutes, 60);
    expect(find.byType(MixerScreen), findsOneWidget);

    await t.tap(find.byKey(const Key('btn_pause')));
    await t.pump();
    expect(s.engine.paused, true);
    await t.tap(find.byKey(const Key('btn_pause')));
    await t.pump();
    expect(s.engine.paused, false);

    await t.tap(find.byKey(const Key('btn_timer')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('timer_custom')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('timer_wheel')), findsOneWidget);
    await t.drag(find.byKey(const Key('timer_wheel')), const Offset(0, -44 * 3.0));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('timer_wheel_ok')));
    await t.pumpAndSettle();
    expect(s.timer.active, true);
    expect(customTimerSteps.contains(s.timer.totalMinutes), true);
    expect(s.timer.totalMinutes, isNot(60), reason: 'wheel moved away from 60');

    final saved = await s.saveCurrentMix('first');
    await t.pumpWidget(MaterialApp(key: UniqueKey(), theme: buildTheme(), home: PresetsScreen(state: s)));
    await t.pumpAndSettle();
    expect(saved, true);
    await t.tap(find.byKey(const Key('mix_menu_0')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('rename_0')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('rename_field')), 'Attic nap');
    await t.tap(find.byKey(const Key('rename_ok')));
    await t.pumpAndSettle();
    expect(find.text('Attic nap'), findsOneWidget);

    await t.pumpWidget(MaterialApp(key: UniqueKey(), theme: buildTheme(), home: AppSettingsScreen(state: s)));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.byKey(const Key('sw_reminder')), 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.byKey(const Key('sw_reminder')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('reminder_continue')));
    await t.pumpAndSettle();
    expect(s.reminderOn, true);
    expect(rem.scheduled, isNotNull);

    s.engine.stop();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
