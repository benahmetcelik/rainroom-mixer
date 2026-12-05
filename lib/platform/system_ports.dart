import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'ports.dart';

/// audio_session: music configuration, interruptions (call/alarm) and "becoming noisy" (headphones out).
class SystemAudioFocus implements AudioFocus {
  final _ctrl = StreamController<FocusEvent>.broadcast();
  AudioSession? _session;

  @override
  Stream<FocusEvent> get events => _ctrl.stream;

  Future<void> init() async {
    final s = await AudioSession.instance;
    await s.configure(const AudioSessionConfiguration.music());
    s.interruptionEventStream.listen((e) {
      // Ducking (e.g. a navigation prompt) keeps playing; anything else pauses.
      if (e.type == AudioInterruptionType.duck) return;
      _ctrl.add(e.begin ? FocusEvent.interruptBegin : FocusEvent.interruptEnd);
    });
    s.becomingNoisyEventStream.listen((_) => _ctrl.add(FocusEvent.becomingNoisy));
    _session = s;
  }

  @override
  Future<void> activate() async => _session?.setActive(true);
}

/// One media-playback foreground service (audio_service) that owns the notification and lock-screen controls.
/// The layer players live in the same isolate; the service keeps the process alive while the mix plays.
class _Handler extends BaseAudioHandler {
  _Handler(this.out);
  final StreamController<SessionCommand> out;
  @override
  Future<void> play() async => out.add(SessionCommand.play);
  @override
  Future<void> pause() async => out.add(SessionCommand.pause);
  @override
  Future<void> stop() async => out.add(SessionCommand.stop);
  @override
  Future<void> onTaskRemoved() async => out.add(SessionCommand.stop);
}

class SystemPlaybackSession implements PlaybackSession {
  final _out = StreamController<SessionCommand>.broadcast();
  late final _Handler _h;

  Future<void> init() async {
    _h = await AudioService.init(
      builder: () => _Handler(_out),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.benahmetcelik.rainroommixer.playback',
        androidNotificationChannelName: 'Playback',
        androidNotificationIcon: 'drawable/ic_stat_rain',
        // Stay foreground while paused (call, headphones out): resuming later from the background must not need a
        // new startForeground, which Android 12+ forbids for background apps.
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: false,
      ),
    );
  }

  @override
  Stream<SessionCommand> get commands => _out.stream;

  @override
  Future<void> show({required String title, required String subtitle, required bool playing, Duration? total, Duration? left}) async {
    _h.mediaItem.add(MediaItem(id: 'rainroom', title: title, artist: subtitle, album: 'Rainroom Mixer', duration: total));
    _h.playbackState.add(PlaybackState(
      controls: [playing ? MediaControl.pause : MediaControl.play, MediaControl.stop],
      androidCompactActionIndices: const [0, 1],
      systemActions: const {},
      processingState: AudioProcessingState.ready,
      playing: playing,
      updatePosition: (total != null && left != null) ? total - left : Duration.zero,
      speed: (total != null && playing) ? 1.0 : 0.0,
    ));
  }

  @override
  Future<void> hide() async {
    _h.playbackState.add(PlaybackState(processingState: AudioProcessingState.idle, playing: false));
  }
}

/// flutter_local_notifications: one daily inexact notification (no exact-alarm permission needed).
class SystemReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_rain'),
      iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
    ));
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    if (Platform.isAndroid) {
      final a = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await a?.requestNotificationsPermission() ?? false;
    }
    final i = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    return await i?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> scheduleDaily(int hour, int minute, String title, String body) async {
    await _init();
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      1,
      title,
      body,
      at,
      const NotificationDetails(
        android: AndroidNotificationDetails('com.benahmetcelik.rainroommixer.bedtime', 'Bedtime reminder',
            importance: Importance.defaultImportance, priority: Priority.defaultPriority),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(1);
  }
}
