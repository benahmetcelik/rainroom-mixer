import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../domain/models.dart';
import '../theme/app_theme.dart';
import 'rooms_screen.dart' show formatRemaining, showProSheet;
import 'sleep_clock_screen.dart';

class MixerScreen extends StatelessWidget {
  const MixerScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = state;
    return AnimatedBuilder(
      animation: Listenable.merge([s, s.engine, s.timer]),
      builder: (context, _) {
        final e = s.engine;
        final cs = Theme.of(context).colorScheme;
        final tt = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(
            title: Text(e.roomKey != null ? t(s, 'room_${e.roomKey}') : t(s, 'mixer_title')),
            actions: [
              IconButton(key: const Key('btn_save'), icon: const Icon(Icons.bookmark_add_rounded), tooltip: t(s, 'save_mix'), onPressed: () => _save(context)),
              IconButton(key: const Key('btn_share'), icon: const Icon(Icons.share_rounded), tooltip: t(s, 'share_code'), onPressed: () => _share(context)),
            ],
          ),
          body: ListView(padding: const EdgeInsets.symmetric(vertical: Gap.sm), children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, 0, Gap.sm, 0),
              child: Row(children: [
                IconButton.filledTonal(
                  key: const Key('btn_pause'),
                  iconSize: 28,
                  icon: Icon(e.playing && !e.paused ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  tooltip: t(s, e.playing && !e.paused ? 'pause' : 'resume'),
                  onPressed: () {
                    if (e.playing && !e.paused) {
                      e.pause();
                    } else if (e.paused) {
                      s.resume();
                    } else {
                      s.playMix(e.mix, room: e.roomKey);
                    }
                  },
                ),
                const SizedBox(width: Gap.sm),
                Icon(Icons.volume_up_rounded, color: cs.onSurfaceVariant),
                Expanded(
                  child: Slider(key: const Key('master_slider'), value: e.master, onChanged: e.setMaster, semanticFormatterCallback: (_) => t(s, 'master')),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, Gap.xl, Gap.lg, Gap.sm),
              child: Text(t(s, 'sounds_header'), style: tt.titleSmall?.copyWith(color: cs.primary)),
            ),
            for (final (i, l) in e.mix.layers.indexed) ...[
              if (i > 0) const Divider(indent: Gap.lg, endIndent: Gap.lg, height: 1),
              _LayerRow(state: s, layer: l),
            ],
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Gap.sm, Gap.sm, Gap.lg, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('btn_add_layer'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(t(s, 'layer_add')),
                  onPressed: () => _addLayer(context),
                ),
              ),
            ),
          ]),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, Gap.sm, Gap.lg, Gap.lg),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (s.core.storage.getBool('rr.dim', true) && s.timer.active)
                  TextButton.icon(
                    key: const Key('btn_dim'),
                    icon: const Icon(Icons.brightness_2_rounded),
                    label: Text(t(s, 'dim_screen')),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SleepClockScreen(state: s))),
                  ),
                FilledButton.icon(
                  key: const Key('btn_timer'),
                  icon: const Icon(Icons.bedtime_rounded),
                  label: Text(s.timer.active
                      ? (e.paused ? '${t(s, 'paused')} · ' : '') + t(s, 'timer_left', {'m': formatRemaining(s.timer.remaining)})
                      : t(s, 'timer_title')),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    showDragHandle: true,
                    useSafeArea: true,
                    isScrollControlled: true,
                    builder: (_) => TimerSheet(state: s),
                  ),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }

  Future<void> _save(BuildContext context) async {
    final ctrl = TextEditingController();
    final s = state;
    if (!s.canSaveMore) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(s, 'mix_limit'))));
      showProSheet(context, s);
      return;
    }
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(s, 'save_mix')),
        content: TextField(key: const Key('mix_name'), controller: ctrl, maxLength: 40, decoration: InputDecoration(labelText: t(s, 'mix_name_hint'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t(s, 'cancel'))),
          FilledButton(key: const Key('mix_save_ok'), onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(t(s, 'save_mix'))),
        ],
      ),
    );
    if (name != null) {
      await s.saveCurrentMix(name);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(s, 'mix_saved'))));
    }
  }

  Future<void> _share(BuildContext context) async {
    final s = state;
    final m = s.engine.mix.copy()..timerMinutes = s.timer.active ? s.timer.totalMinutes : null;
    final code = s.codeFor(m);
    await Clipboard.setData(ClipboardData(text: code));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${t(s, 'code_copied')}: $code')));
    try {
      await SharePlus.instance.share(ShareParams(text: code));
    } catch (_) {}
  }

  void _addLayer(BuildContext context) {
    final s = state;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final l in s.catalog.layers)
            if (!s.engine.mix.layers.any((m) => m.layerId == l.id))
              ListTile(
                key: Key('add_${l.key}'),
                leading: Icon(layerIcon(l.key)),
                title: Text(t(s, l.l10nKey)),
                trailing: l.proOnly && !s.isPro ? const Icon(Icons.lock_rounded) : null,
                onTap: () {
                  s.engine.addLayer(l.id);
                  Navigator.pop(ctx);
                },
              ),
        ]),
      ),
    );
  }
}

class _LayerRow extends StatelessWidget {
  const _LayerRow({required this.state, required this.layer});
  final AppState state;
  final MixLayer layer;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final def = s.catalog.layerById(layer.layerId);
    if (def == null) return const SizedBox.shrink();
    final locked = s.engine.isLocked(layer.layerId);
    final missing = s.engine.missingLayers.contains(layer.layerId);
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(Gap.lg, Gap.sm, Gap.xs, 0),
      child: Row(children: [
        Icon(_icon(def.key), color: layer.muted ? cs.onSurfaceVariant : cs.primary),
        const SizedBox(width: Gap.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(t(s, def.l10nKey), maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyLarge)),
              if (locked) ...[
                const SizedBox(width: Gap.sm),
                Icon(Icons.lock_rounded, size: 16, color: cs.onSurfaceVariant, semanticLabel: t(s, 'layer_locked')),
              ],
              if (missing) ...[
                const SizedBox(width: Gap.sm),
                Icon(Icons.warning_rounded, size: 16, color: cs.error, semanticLabel: t(s, 'layer_missing')),
              ],
            ]),
            Slider(
              key: Key('slider_${def.key}'),
              padding: const EdgeInsetsDirectional.only(end: Gap.sm, top: Gap.md, bottom: Gap.md),
              value: layer.gain.toDouble(),
              min: 0,
              max: 100,
              divisions: 20,
              label: '${layer.gain}',
              onChanged: (v) {
                final g = v.round();
                if (g % 25 == 0 && g != layer.gain) HapticFeedback.selectionClick();
                s.engine.setGain(layer.layerId, g);
              },
            ),
          ]),
        ),
        IconButton(
          key: Key('mute_${def.key}'),
          tooltip: t(s, 'layer_mute'),
          icon: Icon(layer.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
          onPressed: () => s.engine.setMuted(layer.layerId, !layer.muted),
        ),
        IconButton(
          key: Key('remove_${def.key}'),
          tooltip: t(s, 'remove'),
          icon: const Icon(Icons.close_rounded),
          onPressed: () => s.engine.removeLayer(layer.layerId),
        ),
      ]),
    );
  }

  IconData _icon(String k) => layerIcon(k);
}

class TimerSheet extends StatefulWidget {
  const TimerSheet({super.key, required this.state});
  final AppState state;
  @override
  State<TimerSheet> createState() => _TimerSheetState();
}

class _TimerSheetState extends State<TimerSheet> {
  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final fade = s.timer.fadeSeconds;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(Gap.xl, 0, Gap.xl, Gap.xl),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t(s, 'timer_title'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: Gap.md),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in [15, 30, 45, 60, 90])
              ChoiceChip(
                key: Key('timer_$m'),
                label: Text(t(s, 'timer_$m')),
                selected: s.timer.active && s.timer.totalMinutes == m,
                onSelected: (_) {
                  s.startTimer(m);
                  Navigator.pop(context);
                },
              ),
            ChoiceChip(
              key: const Key('timer_custom'),
              label: Text(s.timer.active && ![15, 30, 45, 60, 90].contains(s.timer.totalMinutes)
                  ? t(s, 'timer_minutes', {'m': '${s.timer.totalMinutes}'})
                  : t(s, 'timer_custom')),
              selected: s.timer.active && ![15, 30, 45, 60, 90].contains(s.timer.totalMinutes),
              onSelected: (_) async {
                final nav = Navigator.of(context);
                final m = await showCustomTimer(context, s);
                if (m == null) return;
                await s.startTimer(m);
                nav.pop();
              },
            ),
            ChoiceChip(
              key: const Key('timer_stop'),
              label: Text(t(s, 'timer_until_stop')),
              selected: !s.timer.active,
              onSelected: (_) {
                s.timer.cancel();
                Navigator.pop(context);
              },
            ),
          ]),
          const SizedBox(height: Gap.xl),
          Text(t(s, 'fade_length', {'s': '$fade'})),
          Slider(
            value: fade.toDouble(),
            min: 10,
            max: 120,
            divisions: 11,
            onChanged: (v) {
              s.setFade(v.round());
              setState(() {});
            },
          ),
        ]),
      ),
    );
  }
}

/// Custom timer wheel: 5 min to 8 h in 5-minute steps.
final customTimerSteps = [for (var m = 5; m <= 480; m += 5) m];

String timerLabel(AppState s, int m) =>
    m >= 60 ? t(s, 'timer_hm', {'h': '${m ~/ 60}', 'm': (m % 60).toString().padLeft(2, '0')}) : t(s, 'timer_minutes', {'m': '$m'});

Future<int?> showCustomTimer(BuildContext context, AppState s) {
  var idx = customTimerSteps.indexOf(s.lastTimerMinutes);
  if (idx < 0) idx = customTimerSteps.indexOf(45);
  return showDialog<int>(
    context: context,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;
      final tt = Theme.of(ctx).textTheme;
      return AlertDialog(
        title: Text(t(s, 'timer_custom_title')),
        content: SizedBox(
          height: 220,
          width: 240,
          child: Stack(alignment: Alignment.center, children: [
            // Selection band behind the centre row (tonal surface, the system's own colour role).
            Container(
              height: 48,
              decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(AppTheme.radius)),
            ),
            ListWheelScrollView.useDelegate(
              key: const Key('timer_wheel'),
              itemExtent: 44,
              diameterRatio: 1.6,
              physics: const FixedExtentScrollPhysics(),
              controller: FixedExtentScrollController(initialItem: idx),
              onSelectedItemChanged: (i) => idx = i,
              childDelegate: ListWheelChildBuilderDelegate(
                childCount: customTimerSteps.length,
                builder: (_, i) => Center(child: Text(timerLabel(s, customTimerSteps[i]), style: tt.titleLarge)),
              ),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t(s, 'cancel'))),
          FilledButton(key: const Key('timer_wheel_ok'), onPressed: () => Navigator.pop(ctx, customTimerSteps[idx]), child: Text(t(s, 'set_timer'))),
        ],
      );
    },
  );
}

/// One distinct icon per layer (12).
IconData layerIcon(String k) => switch (k) {
      'rain_light' => Icons.grain_rounded,
      'rain_heavy' => Icons.water_drop_rounded,
      'rain_tin_roof' => Icons.roofing_rounded,
      'rain_window' => Icons.window_rounded,
      'wind_soft' => Icons.air_rounded,
      'fan_box' => Icons.heat_pump_rounded,
      'stream_creek' => Icons.water_rounded,
      'crickets_night' => Icons.nightlight_rounded,
      'thunder_distant' => Icons.thunderstorm_rounded,
      'fire_hearth' => Icons.local_fire_department_rounded,
      'train_cabin' => Icons.train_rounded,
      'waves_shore' => Icons.waves_rounded,
      _ => Icons.graphic_eq_rounded,
    };
