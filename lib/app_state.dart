import 'dart:convert';

import 'package:app_core/app_core.dart';
import 'package:flutter/widgets.dart';

import 'audio/mix_engine.dart';
import 'audio/sleep_timer.dart';
import 'domain/models.dart';
import 'domain/preset_codec.dart';

const kRemoveAds = 'rrm_remove_ads';
const kPro = 'rrm_pro';
const kTip = 'rrm_tip_small';
const kBundle = 'com.benahmetcelik.rainroommixer';
const kFreeSavedMixes = 5;

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  AppState(this.core, this.catalog, PlayerFactory factory, {DateTime Function()? now}) {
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
    core.iap.onConsumablePurchased = (id) async {
      if (id == kTip) {
        await core.storage.setInt('rr.tips', tipCount + 1);
        notifyListeners();
      }
    };
  }

  final AppCore core;
  final Catalog catalog;
  late final SleepTimer timer;
  late final MixEngine engine;
  late List<Mix> _mixes;
  String? lastRoom;
  bool foreground = true;
  bool dimScreen = false;

  void refresh() => notifyListeners();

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

  Future<void> playRoom(Room r) async {
    lastRoom = r.key;
    await core.storage.setString('rr.last_room', r.key);
    await engine.start(catalog.mixForRoom(r), room: r.key);
    notifyListeners();
  }

  Future<void> playMix(Mix m) => engine.start(m);

  bool get canSaveMore => isPro || _mixes.length < kFreeSavedMixes;

  Future<bool> saveCurrentMix(String name) async {
    if (!canSaveMore) return false;
    final m = engine.mix.copy()..name = name.trim().isEmpty ? 'Mix ${_mixes.length + 1}' : name.trim();
    _mixes.add(m);
    await _persist();
    notifyListeners();
    return true;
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

  Future<void> logSession(int minutes) async {
    final k = 'rr.week_min';
    await core.storage.setInt(k, core.storage.getInt(k) + minutes);
  }

  String weeklyHours() => (core.storage.getInt('rr.week_min') / 60).toStringAsFixed(1);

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
    engine.dispose();
    super.dispose();
  }
}

String t(AppState s, String k, [Map<String, String> a = const {}]) => s.core.l10n.t(k, a);
