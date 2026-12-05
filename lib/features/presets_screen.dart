import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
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
            IconButton(key: const Key('btn_import'), icon: const Icon(Icons.file_download_outlined), tooltip: t(s, 'import_code'), onPressed: () => _import(context)),
          ],
        ),
        body: s.mixes.isEmpty
            ? Center(child: Text(t(s, 'no_mixes')))
            : ListView.builder(
                itemCount: s.mixes.length,
                itemBuilder: (_, i) {
                  final m = s.mixes[i];
                  return ListTile(
                    key: Key('mix_$i'),
                    title: Text(m.name),
                    subtitle: Text(s.codeFor(m)),
                    onTap: () async {
                      await s.playMix(m);
                      if (context.mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => MixerScreen(state: s)));
                    },
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(
                        icon: const Icon(Icons.copy),
                        tooltip: t(s, 'copy_code'),
                        onPressed: () => Clipboard.setData(ClipboardData(text: s.codeFor(m))),
                      ),
                      IconButton(
                        key: Key('rename_$i'),
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: t(s, 'rename'),
                        onPressed: () => _rename(context, i),
                      ),
                      IconButton(icon: const Icon(Icons.delete_outline), tooltip: t(s, 'delete'), onPressed: () => s.deleteMix(i)),
                    ]),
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
        content: TextField(key: const Key('import_field'), controller: ctrl, decoration: InputDecoration(hintText: t(s, 'import_hint'))),
        actions: [TextButton(key: const Key('import_ok'), onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(t(s, 'import_code')))],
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
