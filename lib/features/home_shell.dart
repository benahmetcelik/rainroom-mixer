import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import 'mixer_screen.dart';
import 'presets_screen.dart';
import 'rooms_screen.dart';
import 'settings_screen.dart';
import 'timer_ended_screen.dart';

/// Top level: Material 3 NavigationBar with three destinations (Rooms, Mixes, Settings) and the now-playing bar.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});
  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  AppState get s => widget.state;
  StreamSubscription<void>? _endedSub;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _endedSub = s.engine.onTimerEnded.listen((_) => _onEnded());
  }

  @override
  void dispose() {
    _endedSub?.cancel();
    super.dispose();
  }

  Future<void> _onEnded() async {
    final minutes = s.timer.totalMinutes;
    await s.engine.stop();
    await s.logSession(minutes);
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => TimerEndedScreen(state: s, minutes: minutes)));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) => Scaffold(
        body: IndexedStack(index: _tab, children: [
          RoomsScreen(state: s),
          PresetsScreen(state: s),
          AppSettingsScreen(state: s),
        ]),
        bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
          if (s.engine.playing) NowPlayingBar(state: s),
          NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(
                key: const Key('btn_rooms'),
                icon: const Icon(Icons.home_rounded),
                selectedIcon: const Icon(Icons.home_rounded),
                label: t(s, 'tab_rooms'),
              ),
              NavigationDestination(
                key: const Key('btn_mixes'),
                icon: const Icon(Icons.bookmarks_rounded),
                selectedIcon: const Icon(Icons.bookmarks_rounded),
                label: t(s, 'tab_mixes'),
              ),
              NavigationDestination(
                key: const Key('btn_settings'),
                icon: const Icon(Icons.settings_rounded),
                selectedIcon: const Icon(Icons.settings_rounded),
                label: t(s, 'tab_settings'),
              ),
            ],
          ),
        ]),
      ),
    );
  }
}

/// The sound that is playing now: room, time left, pause and stop. Tapping it opens the mixer.
class NowPlayingBar extends StatelessWidget {
  const NowPlayingBar({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHigh,
      child: ListTile(
        key: const Key('mini_player'),
        contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 8),
        leading: Icon(Icons.graphic_eq_rounded, color: cs.primary),
        title: Text(
          s.engine.roomKey != null ? t(s, 'room_${s.engine.roomKey}') : t(s, 'now_playing'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: s.timer.active ? Text(t(s, 'timer_left', {'m': formatRemaining(s.timer.remaining)})) : null,
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            key: const Key('mini_pause'),
            icon: Icon(s.engine.paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
            tooltip: t(s, s.engine.paused ? 'resume' : 'pause'),
            onPressed: () => s.engine.paused ? s.resume() : s.engine.pause(),
          ),
          IconButton(
            key: const Key('mini_stop'),
            icon: const Icon(Icons.stop_rounded),
            tooltip: t(s, 'stop'),
            onPressed: () {
              s.timer.cancel();
              s.engine.stop();
            },
          ),
        ]),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MixerScreen(state: s))),
      ),
    );
  }
}
