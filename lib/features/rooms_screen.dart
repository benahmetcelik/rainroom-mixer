import 'package:flutter/material.dart';

import '../app_state.dart';
import '../domain/models.dart';
import 'mixer_screen.dart';
import 'presets_screen.dart';
import 'room_art.dart';
import 'settings_screen.dart';
import 'timer_ended_screen.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key, required this.state});
  final AppState state;

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    s.engine.onTimerEnded.listen((_) => _onEnded());
  }

  Future<void> _onEnded() async {
    final minutes = s.timer.totalMinutes;
    await s.engine.stop();
    await s.logSession(minutes);
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => TimerEndedScreen(state: s, minutes: minutes)));
  }

  Future<void> _open(Room r) async {
    if (r.pro && !s.isPro) {
      await showModalBottomSheet<void>(context: context, builder: (_) => ProSheet(state: s));
      if (!s.isPro) return;
    }
    await s.playRoom(r);
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => MixerScreen(state: s)));
    // Natural break: back to Rooms after a long session.
    if (s.engine.sessionLength.inMinutes >= 10) {
      await s.core.ads.naturalBreak('mixer_to_rooms',
          adsRemoved: s.adsRemoved, foreground: s.foreground, sessionMinutes: s.engine.sessionLength.inMinutes);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) {
        final rooms = s.catalog.rooms;
        return Scaffold(
          appBar: AppBar(
            title: Text(t(s, 'rooms_title')),
            actions: [
              IconButton(
                key: const Key('btn_mixes'),
                icon: const Icon(Icons.library_music_outlined),
                tooltip: t(s, 'presets_title'),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PresetsScreen(state: s))),
              ),
              IconButton(
                key: const Key('btn_settings'),
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AppSettingsScreen(state: s))),
              ),
            ],
          ),
          body: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: rooms.length,
            itemBuilder: (_, i) {
              final r = rooms[i];
              final locked = r.pro && !s.isPro;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  key: Key('room_${r.key}'),
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _open(r),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: SizedBox(
                      height: 112,
                      child: Stack(fit: StackFit.expand, children: [
                        CustomPaint(painter: RoomArt(r.id, r.key)),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(children: [
                            Expanded(
                              child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(t(s, r.l10nKey), style: Theme.of(context).textTheme.titleLarge),
                                if (s.lastRoom == r.key) Text(t(s, 'last_used'), style: Theme.of(context).textTheme.bodySmall),
                              ]),
                            ),
                            if (locked) const Icon(Icons.lock_outline) else const Icon(Icons.play_circle_outline, size: 32),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              );
            },
          ),
          bottomNavigationBar: s.engine.playing ? _MiniPlayer(state: s) : null,
        );
      },
    );
  }
}

class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    final s = state;
    return Material(
      color: const Color(0xFF1B2433),
      child: SafeArea(
        child: ListTile(
          key: const Key('mini_player'),
          leading: const Icon(Icons.graphic_eq),
          title: Text(s.engine.roomKey != null ? t(s, 'room_${s.engine.roomKey}') : t(s, 'now_playing')),
          subtitle: s.timer.active ? Text(t(s, 'timer_left', {'m': _fmt(s.timer.remaining)})) : null,
          trailing: IconButton(icon: const Icon(Icons.stop_circle_outlined), tooltip: t(s, 'stop'), onPressed: s.engine.stop),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MixerScreen(state: s))),
        ),
      ),
    );
  }
}

String _fmt(Duration d) =>
    '${d.inHours > 0 ? '${d.inHours}:' : ''}${(d.inMinutes % 60).toString().padLeft(d.inHours > 0 ? 2 : 1, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

String formatRemaining(Duration d) => _fmt(d);

class ProSheet extends StatelessWidget {
  const ProSheet({super.key, required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) {
    final s = state;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t(s, 'pro_title'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text('• ${t(s, 'pro_feature_layers')}\n• ${t(s, 'pro_feature_rooms')}\n• ${t(s, 'pro_feature_mixes')}'),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('btn_buy_pro'),
            onPressed: () async {
              final nav = Navigator.of(context);
              await buyPro(context, s);
              nav.maybePop();
            },
            child: Text(t(s, 'buy_pro')),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('btn_try_pro'),
            onPressed: () async {
              final nav = Navigator.of(context);
              final msg = ScaffoldMessenger.of(context);
              final ok = await s.tryProTonight();
              msg.showSnackBar(SnackBar(content: Text(t(s, ok ? 'rewarded_unlocked' : 'rewarded_failed'))));
              if (ok) nav.pop();
            },
            child: Text(t(s, 'try_pro_tonight')),
          ),
        ]),
      ),
    );
  }
}
