import 'package:flutter/material.dart';

import '../app_state.dart';
import '../domain/models.dart';
import '../theme/app_theme.dart';
import 'mixer_screen.dart';
import 'settings_screen.dart' show buyPro, restorePurchases;

/// Rooms: ready-made sound scenes. "Tonight" card on top, then a two-column grid of rooms.
class RoomsScreen extends StatelessWidget {
  const RoomsScreen({super.key, required this.state});
  final AppState state;

  AppState get s => state;

  Future<void> _playTonight(BuildContext context) async {
    await s.playTonight();
    if (!context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => MixerScreen(state: s)));
  }

  Future<void> _open(BuildContext context, Room r) async {
    if (r.pro && !s.isPro) {
      await showProSheet(context, s);
      if (!s.isPro) return;
    }
    await s.playRoom(r);
    if (!context.mounted) return;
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
          body: CustomScrollView(slivers: [
            SliverAppBar.large(title: Text(t(s, 'rooms_title'))),
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, 0, Gap.lg, Gap.md),
              sliver: SliverToBoxAdapter(child: _TonightCard(state: s, onPlay: () => _playTonight(context))),
            ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, 0, Gap.lg, Gap.xl),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 240,
                  mainAxisExtent: 132,
                  crossAxisSpacing: Gap.md,
                  mainAxisSpacing: Gap.md,
                ),
                delegate: SliverChildBuilderDelegate(
                  childCount: rooms.length,
                  (_, i) => _RoomCard(state: s, room: rooms[i], onTap: () => _open(context, rooms[i])),
                ),
              ),
            ),
          ]),
        );
      },
    );
  }
}

/// "Tonight" suggestion: last room (or a free room for the time of day) with the last timer length.
class _TonightCard extends StatelessWidget {
  const _TonightCard({required this.state, required this.onPlay});
  final AppState state;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final r = s.tonightRoom();
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Card.filled(
      margin: EdgeInsets.zero,
      color: cs.primaryContainer,
      child: InkWell(
        key: const Key('tonight_card'),
        onTap: onPlay,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, Gap.lg, Gap.md, Gap.lg),
          child: Row(children: [
            Icon(Icons.bedtime_rounded, size: 32, color: cs.onPrimaryContainer),
            const SizedBox(width: Gap.lg),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(t(s, 'tonight_title'), style: tt.titleMedium?.copyWith(color: cs.onPrimaryContainer)),
                const SizedBox(height: Gap.xs),
                Text(
                  t(s, 'tonight_sub', {'room': t(s, r.l10nKey), 'm': '${s.lastTimerMinutes}'}),
                  style: tt.bodyMedium?.copyWith(color: cs.onPrimaryContainer),
                ),
              ]),
            ),
            const SizedBox(width: Gap.sm),
            FilledButton.icon(
              key: const Key('tonight_play'),
              onPressed: onPlay,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(t(s, 'play')),
            ),
          ]),
        ),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.state, required this.room, required this.onTap});
  final AppState state;
  final Room room;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final r = room;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final locked = r.pro && !s.isPro;
    final last = s.lastRoom == r.key;
    return Card.filled(
      margin: EdgeInsets.zero,
      child: InkWell(
        key: Key('room_${r.key}'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Gap.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(roomIcon(r.key), size: 32, color: locked ? cs.onSurfaceVariant : cs.primary),
              const Spacer(),
              if (r.pro)
                Badge(
                  key: Key('pro_badge_${r.key}'),
                  backgroundColor: cs.secondaryContainer,
                  textColor: cs.onSecondaryContainer,
                  padding: const EdgeInsets.symmetric(horizontal: Gap.sm),
                  label: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (locked) Icon(Icons.lock_rounded, size: 12, color: cs.onSecondaryContainer),
                    if (locked) const SizedBox(width: Gap.xs),
                    Text(t(s, 'pro_badge')),
                  ]),
                ),
            ]),
            const Spacer(),
            Text(t(s, r.l10nKey), maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleMedium),
            const SizedBox(height: Gap.xs),
            Text(
              last ? t(s, 'last_used') : t(s, 'room_sounds', {'n': '${r.layers.length}'}),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.bodySmall?.copyWith(color: last ? cs.primary : cs.onSurfaceVariant),
            ),
          ]),
        ),
      ),
    );
  }
}

/// One glyph per room (Material Symbols Rounded), showing what the room sounds like.
IconData roomIcon(String key) => switch (key) {
      'tin_roof' => Icons.roofing_rounded,
      'cabin_window' => Icons.window_rounded,
      'soft_rain' => Icons.water_drop_rounded,
      'fan_drizzle' => Icons.heat_pump_rounded,
      'creek_camp' => Icons.forest_rounded,
      'night_crickets' => Icons.nightlight_rounded,
      'attic_storm' => Icons.thunderstorm_rounded,
      'hearth_rain' => Icons.fireplace_rounded,
      'night_train' => Icons.train_rounded,
      'shoreline' => Icons.waves_rounded,
      'deep_focus' => Icons.headphones_rounded,
      'thunder_nap' => Icons.bolt_rounded,
      _ => Icons.graphic_eq_rounded,
    };

String _fmt(Duration d) =>
    '${d.inHours > 0 ? '${d.inHours}:' : ''}${(d.inMinutes % 60).toString().padLeft(d.inHours > 0 ? 2 : 1, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

String formatRemaining(Duration d) => _fmt(d);

Future<void> showProSheet(BuildContext context, AppState s) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ProSheet(state: s),
    );

/// Paywall: what Pro includes, the price and that it is a one-time purchase, restore, and the rewarded trial.
class ProSheet extends StatelessWidget {
  const ProSheet({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final price = s.core.iap.priceOf(kPro);
    Widget benefit(String k) => ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.check_circle_rounded, color: cs.primary),
          title: Text(t(s, k), style: tt.bodyLarge),
        );
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(Gap.xl, 0, Gap.xl, Gap.xl),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t(s, 'pro_title'), style: tt.headlineSmall),
        const SizedBox(height: Gap.sm),
        benefit('pro_feature_layers'),
        benefit('pro_feature_rooms'),
        benefit('pro_feature_mixes'),
        const SizedBox(height: Gap.lg),
        FilledButton(
          key: const Key('btn_buy_pro'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
          onPressed: () async {
            final nav = Navigator.of(context);
            await buyPro(context, s);
            nav.maybePop();
          },
          child: Text(price == null ? t(s, 'buy_pro') : '${t(s, 'buy_pro')} · $price'),
        ),
        const SizedBox(height: Gap.sm),
        Text(t(s, 'pro_once'), textAlign: TextAlign.center, style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
        const SizedBox(height: Gap.md),
        OutlinedButton.icon(
          key: const Key('btn_try_pro'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          icon: const Icon(Icons.smart_display_rounded),
          onPressed: () async {
            final nav = Navigator.of(context);
            final msg = ScaffoldMessenger.of(context);
            final ok = await s.tryProTonight();
            msg.showSnackBar(SnackBar(content: Text(t(s, ok ? 'rewarded_unlocked' : 'rewarded_failed'))));
            if (ok) nav.pop();
          },
          label: Text(t(s, 'try_pro_tonight')),
        ),
        TextButton(
          key: const Key('btn_restore'),
          onPressed: () => restorePurchases(context, s),
          child: Text(s.core.l10n.t('core.restore')),
        ),
      ]),
    );
  }
}
