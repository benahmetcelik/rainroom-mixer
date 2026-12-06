import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import 'mixer_screen.dart';

class PresetsScreen extends StatelessWidget {
  const PresetsScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = state;
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(t(s, 'presets_title')),
          actions: [
            IconButton(key: const Key('btn_import'), icon: const Icon(Icons.content_paste_rounded), tooltip: t(s, 'import_code'), onPressed: () => _import(context)),
          ],
        ),
        body: s.mixes.isEmpty
            ? _EmptyMixes(state: s, onImport: () => _import(context))
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: Gap.sm),
                itemCount: s.mixes.length,
                separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                itemBuilder: (_, i) {
                  final m = s.mixes[i];
                  return ListTile(
                    key: Key('mix_$i'),
                    leading: Icon(Icons.queue_music_rounded, color: Theme.of(context).colorScheme.primary),
                    title: Text(m.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      '${t(s, 'room_sounds', {'n': '${m.layers.length}'})}${m.timerMinutes != null ? ' · ${t(s, 'timer_minutes', {'m': '${m.timerMinutes}'})}' : ''}',
                    ),
                    onTap: () async {
                      await s.playMix(m);
                      if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => MixerScreen(state: s)));
                    },
                    trailing: PopupMenuButton<String>(
                      key: Key('mix_menu_$i'),
                      tooltip: t(s, 'more'),
                      icon: const Icon(Icons.more_vert_rounded),
                      onSelected: (v) async {
                        switch (v) {
                          case 'copy':
                            await Clipboard.setData(ClipboardData(text: s.codeFor(m)));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${t(s, 'code_copied')}: ${s.codeFor(m)}')));
                            }
                          case 'rename':
                            if (context.mounted) await _rename(context, i);
                          case 'delete':
                            await s.deleteMix(i);
                        }
                      },
                      itemBuilder: (ctx) => [
                        PopupMenuItem(
                          value: 'copy',
                          child: ListTile(leading: const Icon(Icons.content_copy_rounded), title: Text(t(s, 'copy_code')), contentPadding: EdgeInsets.zero),
                        ),
                        PopupMenuItem(
                          key: Key('rename_$i'),
                          value: 'rename',
                          child: ListTile(leading: const Icon(Icons.edit_rounded), title: Text(t(s, 'rename')), contentPadding: EdgeInsets.zero),
                        ),
                        PopupMenuItem(
                          key: Key('delete_$i'),
                          value: 'delete',
                          child: ListTile(
                            leading: Icon(Icons.delete_rounded, color: Theme.of(ctx).colorScheme.error),
                            title: Text(t(s, 'delete'), style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _rename(BuildContext context, int i) async {
    final s = state;
    final ctrl = TextEditingController(text: s.mixes[i].name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(s, 'rename')),
        content: TextField(key: const Key('rename_field'), controller: ctrl, autofocus: true, maxLength: 40),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t(s, 'cancel'))),
          FilledButton(key: const Key('rename_ok'), onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(t(s, 'rename'))),
        ],
      ),
    );
    if (name != null) await s.renameMix(i, name);
  }

  Future<void> _import(BuildContext context) async {
    final s = state;
    final clip = (await Clipboard.getData('text/plain'))?.text ?? '';
    final ctrl = TextEditingController(text: clip.trim().toUpperCase().startsWith('RR1-') ? clip.trim() : '');
    if (!context.mounted) return;
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t(s, 'import_code')),
        content: TextField(key: const Key('import_field'), controller: ctrl, decoration: InputDecoration(labelText: t(s, 'import_code'), hintText: t(s, 'import_hint'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t(s, 'cancel'))),
          FilledButton(key: const Key('import_ok'), onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(t(s, 'import_code'))),
        ],
      ),
    );
    if (code == null) return;
    final m = s.importCode(code);
    if (!context.mounted) return;
    if (m == null || m.layers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(s, 'code_invalid'))));
      return;
    }
    await s.playMix(m);
    if (m.timerMinutes != null) await s.startTimer(m.timerMinutes!);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t(s, 'code_imported'))));
    Navigator.push(context, MaterialPageRoute(builder: (_) => MixerScreen(state: s)));
  }
}

/// Empty state: one illustration (Open Doodles, CC0, recoloured to the theme), one sentence, one button.
class _EmptyMixes extends StatelessWidget {
  const _EmptyMixes({required this.state, required this.onImport});
  final AppState state;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final tt = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ListView(
      key: const Key('mixes_empty'),
      padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.xxl, Gap.xl, Gap.xl),
      children: [
        Image.asset(dark ? 'assets/illustrations/empty_mixes_dark.png' : 'assets/illustrations/empty_mixes_light.png', height: 160),
        const SizedBox(height: Gap.xl),
        Text(t(s, 'no_mixes'), textAlign: TextAlign.center, style: tt.titleMedium),
        const SizedBox(height: Gap.sm),
        Text(
          t(s, 'no_mixes_body'),
          textAlign: TextAlign.center,
          style: tt.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: Gap.xl),
        Center(
          child: FilledButton.tonalIcon(
            key: const Key('btn_import_empty'),
            onPressed: onImport,
            icon: const Icon(Icons.content_paste_rounded),
            label: Text(t(s, 'import_code')),
          ),
        ),
      ],
    );
  }
}
