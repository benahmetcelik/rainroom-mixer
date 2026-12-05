import 'package:flutter/foundation.dart';

import 'fade.dart';

/// Wall-clock based sleep timer (survives background: it stores the end instant,
/// not a tick count). Call [update] from any periodic tick or on app resume.
class SleepTimer extends ChangeNotifier {
  SleepTimer({DateTime Function()? now, this.fadeSeconds = 45}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  int fadeSeconds;
  DateTime? _end;
  DateTime? _pausedAt;
  int totalMinutes = 0;
  bool _finished = false;

  bool get active => _end != null && !_finished;
  bool get finished => _finished;
  bool get paused => _pausedAt != null;

  void start(int minutes) {
    totalMinutes = minutes;
    _finished = false;
    _pausedAt = null;
    _end = minutes <= 0 ? null : _now().add(Duration(minutes: minutes));
    notifyListeners();
  }

  void cancel() {
    _end = null;
    _finished = false;
    _pausedAt = null;
    notifyListeners();
  }

  void pause() {
    if (active && _pausedAt == null) _pausedAt = _now();
  }

  void resume() {
    if (_pausedAt != null && _end != null) {
      _end = _end!.add(_now().difference(_pausedAt!));
      _pausedAt = null;
    }
  }

  Duration get remaining {
    if (_end == null) return Duration.zero;
    final ref = _pausedAt ?? _now();
    final r = _end!.difference(ref);
    return r.isNegative ? Duration.zero : r;
  }

  /// Gain multiplier 0..1 for the current instant.
  double get fade => _end == null ? 1.0 : fadeGain(remaining.inMilliseconds / 1000, fadeSeconds.toDouble());

  /// Returns true exactly once, when the timer reaches zero.
  bool update() {
    if (!active || _pausedAt != null) return false;
    if (remaining == Duration.zero) {
      _finished = true;
      notifyListeners();
      return true;
    }
    notifyListeners();
    return false;
  }
}
