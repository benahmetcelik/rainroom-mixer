import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../domain/models.dart';
import 'sleep_timer.dart';

/// One looping voice. Real impl: just_audio; tests use a fake.
abstract class LayerPlayer {
  Future<void> load(String asset, Duration startOffset);
  Future<void> play();
  Future<void> pause();
  Future<void> setVolume(double v);
  Future<void> dispose();
}

typedef PlayerFactory = LayerPlayer Function();

/// Mixes layers: per-layer gain with 80 ms smoothing, master volume, optional drift,
/// sleep-timer fade, 10 s preview for locked (Pro) layers.
class MixEngine extends ChangeNotifier {
  MixEngine(this.catalog, this._factory, this.timer, {this.isProUnlocked = _no, Random? random, this.previewSeconds = 10})
      : _random = random ?? Random();

  static bool _no() => false;

  final Catalog catalog;
  final PlayerFactory _factory;
  final SleepTimer timer;
  final bool Function() isProUnlocked;
  final Random _random;
  final int previewSeconds;

  final Map<int, LayerPlayer> _players = {};
  final Map<int, double> _current = {}; // smoothed 0..1
  final Map<int, double> _drift = {}; // multiplicative wander
  final Set<int> _missing = {};
  final Map<int, DateTime> _previewStart = {};
  Mix mix = Mix();
  double master = 0.8;
  bool drift = true;
  bool playing = false;

  /// Playing session that is temporarily silent (call/alarm, headphones out, notification Pause).
  bool paused = false;
  String? roomKey;
  DateTime _sessionStart = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _ticker;
  int _tickCount = 0;
  final StreamController<void> _ended = StreamController.broadcast();
  Stream<void> get onTimerEnded => _ended.stream;

  Duration get sessionLength => playing ? DateTime.now().difference(_sessionStart) : Duration.zero;
  Set<int> get missingLayers => _missing;
  bool isLocked(int layerId) {
    final l = catalog.layerById(layerId);
    return l != null && l.proOnly && !isProUnlocked() && _previewExpired(layerId);
  }

  bool _previewExpired(int id) {
    final s = _previewStart[id];
    return s != null && DateTime.now().difference(s).inSeconds >= previewSeconds;
  }

  /// Gain actually sent to a voice (0..1).
  double targetGain(MixLayer l) {
    if (l.muted || isLocked(l.layerId)) return 0;
    return (l.gain / 100) * master * timer.fade * (drift ? (_drift[l.layerId] ?? 1) : 1);
  }

  double currentGain(int id) => _current[id] ?? 0;

  Future<void> start(Mix m, {String? room}) async {
    await stop(notify: false);
    mix = m.copy();
    roomKey = room;
    playing = true;
    paused = false;
    _sessionStart = DateTime.now();
    for (final l in mix.layers) {
      await _addVoice(l);
    }
    _ticker = Timer.periodic(const Duration(milliseconds: 80), (_) => tick());
    notifyListeners();
  }

  Future<void> _addVoice(MixLayer l) async {
    final layer = catalog.layerById(l.layerId);
    if (layer == null) return;
    if (layer.proOnly && !isProUnlocked()) _previewStart[layer.id] = DateTime.now();
    _drift[layer.id] = 1.0;
    _current[layer.id] = 0;
    try {
      final p = _factory();
      await p.load(layer.file, Duration(seconds: _random.nextInt(20)));
      await p.setVolume(0);
      await p.play();
      _players[layer.id] = p;
    } catch (_) {
      _missing.add(layer.id);
    }
  }

  Future<void> addLayer(int layerId, [int? gain]) async {
    if (mix.layers.any((e) => e.layerId == layerId)) return;
    final layer = catalog.layerById(layerId);
    if (layer == null) return;
    final ml = MixLayer(layerId, gain ?? layer.gainDefault);
    mix.layers.add(ml);
    if (playing) await _addVoice(ml);
    notifyListeners();
  }

  Future<void> removeLayer(int layerId) async {
    mix.layers.removeWhere((e) => e.layerId == layerId);
    await _players.remove(layerId)?.dispose();
    _current.remove(layerId);
    notifyListeners();
  }

  void setGain(int layerId, int gain) {
    for (final l in mix.layers) {
      if (l.layerId == layerId) l.gain = gain.clamp(0, 100);
    }
    notifyListeners();
  }

  void setMuted(int layerId, bool m) {
    for (final l in mix.layers) {
      if (l.layerId == layerId) l.muted = m;
    }
    notifyListeners();
  }

  void setMaster(double v) {
    master = v.clamp(0.0, 1.0);
    notifyListeners();
  }

  /// Silences every voice and freezes the sleep timer; [resume] continues where it stopped.
  Future<void> pause() async {
    if (!playing || paused) return;
    paused = true;
    timer.pause();
    for (final p in _players.values) {
      await p.pause();
    }
    notifyListeners();
  }

  Future<void> resume() async {
    if (!playing || !paused) return;
    paused = false;
    timer.resume();
    for (final p in _players.values) {
      await p.play();
    }
    notifyListeners();
  }

  /// One 80 ms engine step; public so tests can drive it without real timers.
  void tick() {
    if (!playing || paused) return;
    _tickCount++;
    if (_tickCount % 37 == 0 && drift) {
      for (final id in _drift.keys.toList()) {
        _drift[id] = (1 + (_random.nextDouble() * 2 - 1) * 0.08).clamp(0.92, 1.08);
      }
    }
    if (timer.update()) {
      _ended.add(null);
    }
    for (final l in mix.layers) {
      final p = _players[l.layerId];
      if (p == null) continue;
      final t = targetGain(l);
      final c = (_current[l.layerId] ?? 0) + (t - (_current[l.layerId] ?? 0)) * 0.35;
      _current[l.layerId] = c;
      p.setVolume(c.clamp(0.0, 1.0));
    }
  }

  Future<void> stop({bool notify = true}) async {
    _ticker?.cancel();
    _ticker = null;
    playing = false;
    paused = false;
    for (final p in _players.values) {
      await p.pause();
      await p.dispose();
    }
    _players.clear();
    _current.clear();
    _previewStart.clear();
    if (notify) notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    for (final p in _players.values) {
      p.dispose();
    }
    _ended.close();
    super.dispose();
  }
}
