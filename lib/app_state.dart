import 'dart:async';
import 'dart:convert';

import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';

import 'audio/mix_engine.dart';
import 'audio/sleep_timer.dart';
import 'domain/models.dart';
import 'domain/preset_codec.dart';
import 'platform/ports.dart';

const kRemoveAds = 'rrm_remove_ads';
const kPro = 'rrm_pro';
const kTip = 'rrm_tip_small';
const kBundle = 'com.benahmetcelik.rainroommixer';
const kFreeSavedMixes = 5;

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState(this.core, this.catalog, PlayerFactory factory,
      {DateTime Function()? now, AudioFocus? focus, PlaybackSession? session, Reminders? reminders})
      : _now = now ?? DateTime.now,
        focus = focus ?? NoFocus(),
        session = session ?? NoSession(),
        reminders = reminders ?? NoReminders() {
    timer = SleepTimer(now: now, fadeSeconds: core.storage.getInt('rr.fade', 45));
    engine = MixEngine(catalog, factory, timer, isProUnlocked: () => isPro);
    engine.drift = core.storage.getBool('rr.drift', true);
    _mixes = [
      for (final s in core.storage.getList('rr.mixes')) Mix.fromJson(jsonDecode(s) as Map<String, dynamic>)
    ];
    lastRoom = core.storage.getString('rr.last_room');
    WidgetsBinding.instance.addObserver(this);
    engine.addListener(notifyListeners);
    timer.addListener(notifyListeners);
    core.iap.addListener(notifyListeners);
    engine.addListener(_syncSession);
    timer.addListener(_syncSession);
    _subs.add(this.focus.events.listen(_onFocus));
    _subs.add(this.session.commands.listen(_onCommand));
    core.iap.onConsumablePurchased = (id) async {
      if (id == kTip) {
        await core.storage.setInt('rr.tips', tipCount + 1);
        notifyListeners();
      }
    };
  }

  final AppCore core;
  final DateTime Function() _now;
  final AudioFocus focus;
  final PlaybackSession session;
  final Reminders reminders;
  final List<StreamSubscription<Object?>> _subs = [];
  bool _pausedByInterruption = false;
  String? _shown; // last notification content, to avoid re-posting every engine tick

  final Catalog catalog;
  late final SleepTimer timer;
  late final MixEngine engine;
  late List<Mix> _mixes;
  String? lastRoom;
  bool foreground = true;
  bool dimScreen = false;

  void refresh() => notifyListeners();

  /// Appearance: dark by default (the app is used at bedtime); light and system on request.
  late final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier(_themeFrom(core.storage.getString('rr.theme') ?? 'dark'));
  ThemeMode get themeMode => themeModeNotifier.value;
  static ThemeMode _themeFrom(String v) => switch (v) { 'light' => ThemeMode.light, 'system' => ThemeMode.system, _ => ThemeMode.dark };
  Future<void> setThemeMode(ThemeMode m) async {
    themeModeNotifier.value = m;
    await core.storage.setString('rr.theme', m.name);
    notifyListeners();
  }

  /// "Buy me a tea" purchases (cosmetic thanks badge only, no gameplay effect).
  int get tipCount => core.storage.getInt('rr.tips');

  List<Mix> get mixes => List.unmodifiable(_mixes);
  bool get isPro => core.entitlements.owns(kPro) || core.entitlements.rewardedActive;
  bool get adsRemoved => core.adsRemoved || core.entitlements.owns(kPro);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (foreground) timer.update();
  }

  // ---- background playback: notification + audio focus ----

  String get nowPlayingTitle =>
      engine.roomKey != null ? t(this, 'room_${engine.roomKey}') : t(this, 'now_playing');

  /// Notification text: minutes left (rounded up) so the notification is not re-posted every second.
  String get notificationSubtitle {
    if (!timer.active) return t(this, engine.paused ? 'paused' : 'notification_playing');
    final m = (timer.remaining.inSeconds / 60).ceil();
    return t(this, engine.paused ? 'notif_paused_left' : 'notif_left', {'m': '$m'});
  }

  void _syncSession() {
    if (!engine.playing) {
      if (_shown != null) {
        _shown = null;
        session.hide();
      }
      return;
    }
    final title = nowPlayingTitle, sub = notificationSubtitle;
    final key = '$title|$sub|${engine.paused}';
    if (key == _shown) return;
    _shown = key;
    session.show(
      title: title,
      subtitle: sub,
      playing: !engine.paused,
      total: timer.active ? Duration(minutes: timer.totalMinutes) : null,
      left: timer.active ? timer.remaining : null,
    );
  }

  Future<void> _onFocus(FocusEvent e) async {
    switch (e) {
      case FocusEvent.interruptBegin:
        if (engine.playing && !engine.paused) {
          _pausedByInterruption = true;
          await engine.pause();
        }
      case FocusEvent.interruptEnd:
        if (_pausedByInterruption) {
          _pausedByInterruption = false;
          await engine.resume();
        }
      case FocusEvent.becomingNoisy:
        // Headphones out: pause and stay paused (resume from the mixer or the notification).
        _pausedByInterruption = false;
        await engine.pause();
    }
  }

  Future<void> _onCommand(SessionCommand c) async {
    switch (c) {
      case SessionCommand.play:
        await resume();
      case SessionCommand.pause:
        _pausedByInterruption = false;
        await engine.pause();
      case SessionCommand.stop:
        timer.cancel();
        await engine.stop();
    }
  }

  Future<void> resume() async {
    _pausedByInterruption = false;
    await focus.activate();
    await engine.resume();
  }

  Future<void> playRoom(Room r) async {
    lastRoom = r.key;
    await core.storage.setString('rr.last_room', r.key);
    await focus.activate();
    await engine.start(catalog.mixForRoom(r), room: r.key);
    notifyListeners();
  }

  Future<void> playMix(Mix m, {String? room}) async {
    await focus.activate();
    await engine.start(m, room: room);
  }

  /// Starts the sleep timer and remembers the length for the "Tonight" card.
  Future<void> startTimer(int minutes) async {
    timer.start(minutes);
    await core.storage.setInt('rr.last_timer', minutes);
  }

  int get lastTimerMinutes => core.storage.getInt('rr.last_timer', 45);

  /// "Tonight" suggestion: the last room (if still unlocked), otherwise a free room picked by time of day.
  Room tonightRoom() {
    final last = catalog.rooms.where((r) => r.key == lastRoom && (!r.pro || isPro));
    if (last.isNotEmpty) return last.first;
    final h = _now().hour;
    final key = (h >= 19 || h < 6) ? 'soft_rain' : 'fan_drizzle';
    return catalog.rooms.firstWhere((r) => r.key == key, orElse: () => catalog.rooms.firstWhere((r) => !r.pro));
  }

  Future<void> playTonight() async {
    await playRoom(tonightRoom());
    await startTimer(lastTimerMinutes);
  }

  bool get canSaveMore => isPro || _mixes.length < kFreeSavedMixes;

  Future<bool> saveCurrentMix(String name) async {
    if (!canSaveMore) return false;
    final m = engine.mix.copy()..name = name.trim().isEmpty ? 'Mix ${_mixes.length + 1}' : name.trim();
    _mixes.add(m);
    await _persist();
    notifyListeners();
    return true;
  }

  Future<void> renameMix(int i, String name) async {
    final n = name.trim();
    if (n.isEmpty || i < 0 || i >= _mixes.length) return;
    _mixes[i].name = n;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteMix(int i) async {
    _mixes.removeAt(i);
    await _persist();
    notifyListeners();
  }

  Future<void> _persist() =>
      core.storage.setList('rr.mixes', [for (final m in _mixes) jsonEncode(m.toJson())]);

  String codeFor(Mix m) => PresetCodec.encode(m);

  Mix? importCode(String code) => PresetCodec.decode(code, knownIds: {for (final l in catalog.layers) l.id});

  Future<void> setDrift(bool v) async {
    engine.drift = v;
    await core.storage.setBool('rr.drift', v);
    notifyListeners();
  }

  Future<void> setFade(int s) async {
    timer.fadeSeconds = s;
    await core.storage.setInt('rr.fade', s);
    notifyListeners();
  }

  /// ISO-8601 week id like "2026-W49" for the local date.
  static String isoWeek(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    final thursday = day.add(Duration(days: 4 - day.weekday));
    final jan1 = DateTime(thursday.year, 1, 1);
    final week = (thursday.difference(jan1).inDays ~/ 7) + 1;
    return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
  }

  Future<void> logSession(int minutes) async {
    final wk = isoWeek(_now());
    final same = core.storage.getString('rr.week_id') == wk;
    await core.storage.setString('rr.week_id', wk);
    await core.storage.setInt('rr.week_min', (same ? core.storage.getInt('rr.week_min') : 0) + minutes);
  }

  /// Hours listened in the current ISO week (resets every Monday).
  String weeklyHours() {
    final same = core.storage.getString('rr.week_id') == isoWeek(_now());
    return ((same ? core.storage.getInt('rr.week_min') : 0) / 60).toStringAsFixed(1);
  }

  // ---- bedtime reminder (off by default; permission asked only when the user turns it on) ----

  bool get reminderOn => core.storage.getBool('rr.reminder', false);
  int get reminderHour => core.storage.getInt('rr.reminder_h', 22);
  int get reminderMinute => core.storage.getInt('rr.reminder_m', 30);

  /// Returns false when the OS refused the notification permission (switch stays off).
  Future<bool> setReminder(bool on, {int? hour, int? minute}) async {
    if (hour != null) await core.storage.setInt('rr.reminder_h', hour);
    if (minute != null) await core.storage.setInt('rr.reminder_m', minute);
    if (on) {
      if (!await reminders.requestPermission()) {
        await core.storage.setBool('rr.reminder', false);
        notifyListeners();
        return false;
      }
      await reminders.scheduleDaily(reminderHour, reminderMinute, t(this, 'reminder_title'), t(this, 'reminder_body'));
    } else {
      await reminders.cancel();
    }
    await core.storage.setBool('rr.reminder', on);
    notifyListeners();
    return true;
  }

  Future<bool> tryProTonight() async {
    final ok = await core.ads.showRewarded();
    if (ok) {
      await core.entitlements.grantRewarded(Duration(hours: core.remote.getInt('rewarded.hours', 24)));
      notifyListeners();
    }
    return ok;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final x in _subs) {
      x.cancel();
    }
    engine.dispose();
    super.dispose();
  }
}

String t(AppState s, String k, [Map<String, String> a = const {}]) => s.core.l10n.t(k, a);
