import 'dart:async';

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
  StreamSubscription<void>? _endedSub;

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

  Future<void> _playTonight() async {
    await s.playTonight();
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => MixerScreen(state: s)));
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
            itemCount: rooms.length + 1,
            itemBuilder: (_, idx) {
              if (idx == 0) return _TonightCard(state: s, onTap: _playTonight);
              final r = rooms[idx - 1];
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
                        // Bottom scrim keeps the room title readable over any art (long Turkish names too).
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00000000), Color(0x00000000), Color(0xB3000000)],
                              stops: [0, 0.35, 1],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(children: [
                            Expanded(
                              child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(
                                  t(s, r.l10nKey),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 6)],
                                  ),
                                ),
                                if (s.lastRoom == r.key) Text(t(s, 'last_used'), style: Theme.of(context).textTheme.bodySmall),
                              ]),
                            ),
                            if (r.pro) _ProBadge(key: Key('pro_badge_${r.key}'), locked: locked, label: t(s, 'pro_badge')),
                            if (!locked) const Icon(Icons.play_circle_outline, size: 32),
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

/// "Tonight" suggestion: last room (or a free room for the time of day) with the last timer length.
class _TonightCard extends StatelessWidget {
  const _TonightCard({required this.state, required this.onTap});
  final AppState state;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final s = state;
    final r = s.tonightRoom();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        color: const Color(0xFF1B2433),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ListTile(
          key: const Key('tonight_card'),
          minVerticalPadding: 14,
          leading: const Icon(Icons.bedtime_outlined, size: 32, color: Color(0xFFE7B75F)),
          title: Text(t(s, 'tonight_title'), style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(t(s, 'tonight_sub', {'room': t(s, r.l10nKey), 'm': '${s.lastTimerMinutes}'})),
          trailing: const Icon(Icons.play_circle_fill, size: 36),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _ProBadge extends StatelessWidget {
  const _ProBadge({super.key, required this.locked, required this.label});
  final bool locked;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: const Color(0xFFE7B75F), borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (locked) const Icon(Icons.lock, size: 14, color: Color(0xFF1B1408)),
          if (locked) const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Color(0xFF1B1408), fontWeight: FontWeight.w700, fontSize: 12)),
        ]),
      );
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
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              key: const Key('mini_pause'),
              icon: Icon(s.engine.paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
              tooltip: t(s, s.engine.paused ? 'resume' : 'pause'),
              onPressed: () => s.engine.paused ? s.resume() : s.engine.pause(),
            ),
            IconButton(icon: const Icon(Icons.stop_circle_outlined), tooltip: t(s, 'stop'), onPressed: () {
              s.timer.cancel();
              s.engine.stop();
            }),
          ]),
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
            child: Text('${t(s, 'buy_pro')} · ${s.core.iap.priceOf(kPro) ?? '…'}'),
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
