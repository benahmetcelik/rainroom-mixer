import 'package:flutter/cupertino.dart' show CupertinoPicker;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../domain/models.dart';
import 'rooms_screen.dart' show formatRemaining, ProSheet;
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
        return Scaffold(
          appBar: AppBar(
            title: Text(e.roomKey != null ? t(s, 'room_${e.roomKey}') : t(s, 'mixer_title')),
            actions: [
              if (e.playing)
                IconButton(
                  key: const Key('btn_pause'),
                  icon: Icon(e.paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
                  tooltip: t(s, e.paused ? 'resume' : 'pause'),
                  onPressed: () => e.paused ? s.resume() : e.pause(),
                ),
              IconButton(key: const Key('btn_save'), icon: const Icon(Icons.bookmark_add_outlined), tooltip: t(s, 'save_mix'), onPressed: () => _save(context)),
              IconButton(key: const Key('btn_share'), icon: const Icon(Icons.ios_share), tooltip: t(s, 'share_code'), onPressed: () => _share(context)),
            ],
          ),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [
              const Icon(Icons.volume_up_outlined),
              Expanded(
                child: Slider(key: const Key('master_slider'), value: e.master, onChanged: e.setMaster, semanticFormatterCallback: (_) => t(s, 'master')),
              ),
            ]),
            for (final l in e.mix.layers) _LayerRow(state: s, layer: l),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('btn_add_layer'),
              icon: const Icon(Icons.add),
              label: Text(t(s, 'layer_add')),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: () => _addLayer(context),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('btn_timer'),
              icon: const Icon(Icons.bedtime_outlined),
              label: Text(s.timer.active
                  ? (e.paused ? '${t(s, 'paused')} · ' : '') + t(s, 'timer_left', {'m': formatRemaining(s.timer.remaining)})
                  : t(s, 'timer_title')),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              onPressed: () => showModalBottomSheet<void>(context: context, builder: (_) => TimerSheet(state: s)),
            ),
            if (s.core.storage.getBool('rr.dim', true) && s.timer.active) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('btn_dim'),
                icon: const Icon(Icons.nights_stay_outlined),
                label: Text(t(s, 'dim_screen')),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SleepClockScreen(state: s))),
              ),
            ],
          ]),
        );
      },
    );
  }

  Future<void> _save(BuildContext context) async {
    final ctrl = TextEditingController();
    final s = state;
    if (!s.canSaveMore) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(s, 'mix_limit'))));
      showModalBottomSheet<void>(context: context, builder: (_) => ProSheet(state: s));
      return;
    }
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(s, 'save_mix')),
        content: TextField(key: const Key('mix_name'), controller: ctrl, decoration: InputDecoration(hintText: t(s, 'mix_name_hint'))),
        actions: [TextButton(key: const Key('mix_save_ok'), onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(t(s, 'save_mix')))],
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
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          for (final l in s.catalog.layers)
            if (!s.engine.mix.layers.any((m) => m.layerId == l.id))
              ListTile(
                key: Key('add_${l.key}'),
                leading: Icon(layerIcon(l.key)),
                title: Text(t(s, l.l10nKey)),
                trailing: l.proOnly && !s.isPro ? const Icon(Icons.lock_outline) : null,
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(children: [
          Icon(_icon(def.key), color: layer.muted ? Colors.white30 : null),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t(s, def.l10nKey) + (locked ? '  🔒' : '') + (missing ? '  ⚠' : '')),
              Slider(
                key: Key('slider_${def.key}'),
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
            icon: Icon(layer.muted ? Icons.volume_off : Icons.volume_up_outlined),
            onPressed: () => s.engine.setMuted(layer.layerId, !layer.muted),
          ),
          IconButton(icon: const Icon(Icons.close), onPressed: () => s.engine.removeLayer(layer.layerId)),
        ]),
      ),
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
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t(s, 'timer_title'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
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
          const SizedBox(height: 16),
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

Future<int?> showCustomTimer(BuildContext context, AppState s) {
  var idx = customTimerSteps.indexOf(s.lastTimerMinutes);
  if (idx < 0) idx = customTimerSteps.indexOf(45);
  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(t(s, 'timer_custom_title')),
      content: SizedBox(
        height: 200,
        width: 220,
        child: CupertinoPicker(
          key: const Key('timer_wheel'),
          itemExtent: 44,
          scrollController: FixedExtentScrollController(initialItem: idx),
          onSelectedItemChanged: (i) => idx = i,
          children: [
            for (final m in customTimerSteps)
              Center(
                child: Text(
                  m >= 60 ? '${m ~/ 60} h ${(m % 60).toString().padLeft(2, '0')} min' : t(s, 'timer_minutes', {'m': '$m'}),
                  style: const TextStyle(fontSize: 20),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t(s, 'cancel'))),
        FilledButton(key: const Key('timer_wheel_ok'), onPressed: () => Navigator.pop(ctx, customTimerSteps[idx]), child: Text(t(s, 'set_timer'))),
      ],
    ),
  );
}

/// One distinct icon per layer (12).
IconData layerIcon(String k) => switch (k) {
      'rain_light' => Icons.water_drop_outlined,
      'rain_heavy' => Icons.water_drop,
      'rain_tin_roof' => Icons.roofing,
      'rain_window' => Icons.window_outlined,
      'wind_soft' => Icons.air,
      'fan_box' => Icons.mode_fan_off_outlined,
      'stream_creek' => Icons.water,
      'crickets_night' => Icons.nightlight_outlined,
      'thunder_distant' => Icons.thunderstorm_outlined,
      'fire_hearth' => Icons.local_fire_department_outlined,
      'train_cabin' => Icons.train_outlined,
      'waves_shore' => Icons.waves,
      _ => Icons.graphic_eq,
    };
