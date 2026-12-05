/// Thin ports to OS services so the app logic stays unit-testable.
library;

/// What the OS audio focus tells us.
enum FocusEvent { interruptBegin, interruptEnd, becomingNoisy }

/// Audio focus / session (call, alarm, headphones unplugged).
abstract class AudioFocus {
  Stream<FocusEvent> get events;
  Future<void> activate();
}

/// Commands that arrive from the playback notification / lock screen.
enum SessionCommand { play, pause, stop }

/// The media-playback foreground service + its notification (room, time left, Stop).
abstract class PlaybackSession {
  Stream<SessionCommand> get commands;

  /// Shows/updates the notification. [playing] true keeps the foreground service alive.
  Future<void> show({required String title, required String subtitle, required bool playing, Duration? total, Duration? left});

  /// Removes the notification and ends the foreground service.
  Future<void> hide();
}

/// Daily local bedtime notification (off by default).
abstract class Reminders {
  Future<bool> requestPermission();
  Future<void> scheduleDaily(int hour, int minute, String title, String body);
  Future<void> cancel();
}

/// No-op implementations (tests, unsupported platforms).
class NoFocus implements AudioFocus {
  @override
  Stream<FocusEvent> get events => const Stream.empty();
  @override
  Future<void> activate() async {}
}

class NoSession implements PlaybackSession {
  @override
  Stream<SessionCommand> get commands => const Stream.empty();
  @override
  Future<void> show({required String title, required String subtitle, required bool playing, Duration? total, Duration? left}) async {}
  @override
  Future<void> hide() async {}
}

class NoReminders implements Reminders {
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> scheduleDaily(int hour, int minute, String title, String body) async {}
  @override
  Future<void> cancel() async {}
}
