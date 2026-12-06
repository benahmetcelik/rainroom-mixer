import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import 'rooms_screen.dart' show showProSheet;

Future<void> restorePurchases(BuildContext context, AppState s) async {
  if (await ParentalGate.ask(context, s.core.l10n)) await s.core.iap.restore();
}

Future<void> _pickTheme(BuildContext context, AppState s) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => RadioGroup<ThemeMode>(
        groupValue: s.themeMode,
        onChanged: (m) {
          if (m != null) s.setThemeMode(m);
          Navigator.pop(ctx);
        },
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final m in const [ThemeMode.dark, ThemeMode.light, ThemeMode.system])
            RadioListTile<ThemeMode>(key: Key('theme_${m.name}'), value: m, title: Text(t(s, _themeLabel(m)))),
          const SizedBox(height: 16),
        ]),
      ),
    );

String _themeLabel(ThemeMode m) => switch (m) { ThemeMode.light => 'theme_light', ThemeMode.system => 'theme_system', _ => 'theme_dark' };

Future<void> buyPro(BuildContext context, AppState s) async {
  if (!s.core.iap.available) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.core.l10n.t('core.store_unavailable'))));
    return;
  }
  if (await ParentalGate.ask(context, s.core.l10n)) await s.core.iap.buy(kPro);
}

/// Turning the reminder on: short explanation first, then the OS permission prompt; degrades to "off" if denied.
Future<void> _toggleReminder(BuildContext context, AppState s, bool on) async {
  if (!on) {
    await s.setReminder(false);
    return;
  }
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(t(s, 'bedtime_reminder')),
      content: Text(t(s, 'reminder_explain')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t(s, 'cancel'))),
        FilledButton(key: const Key('reminder_continue'), onPressed: () => Navigator.pop(ctx, true), child: Text(t(s, 'continue'))),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  final msg = ScaffoldMessenger.of(context);
  final ok = await s.setReminder(true);
  if (!ok) msg.showSnackBar(SnackBar(content: Text(t(s, 'reminder_denied'))));
}

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final s = state;
    return AnimatedBuilder(
      animation: s,
      builder: (context, _) => CoreSettingsScreen(
        l10n: s.core.l10n,
        iap: s.core.iap,
        ads: s.core.ads,
        crossPromo: s.core.crossPromo,
        removeAdsId: kRemoveAds,
        adsRemoved: () => s.adsRemoved,
        extra: [
          ListTile(
            key: const Key('tile_theme'),
            leading: const Icon(Icons.dark_mode_rounded),
            title: Text(t(s, 'theme')),
            subtitle: Text(t(s, _themeLabel(s.themeMode))),
            onTap: () => _pickTheme(context, s),
          ),
          const Divider(),
          SettingsHeader(t(s, 'section_sleep')),
          SwitchListTile(
            key: const Key('sw_dim'),
            secondary: const Icon(Icons.brightness_2_rounded),
            title: Text(t(s, 'dim_screen')),
            value: s.core.storage.getBool('rr.dim', true),
            onChanged: (v) async {
              await s.core.storage.setBool('rr.dim', v);
              s.refresh();
            },
          ),
          SwitchListTile(
            key: const Key('sw_drift'),
            secondary: const Icon(Icons.graphic_eq_rounded),
            title: Text(t(s, 'drift_toggle')),
            value: s.engine.drift,
            onChanged: s.setDrift,
          ),
          SwitchListTile(
            key: const Key('sw_reminder'),
            secondary: const Icon(Icons.alarm_rounded),
            title: Text(t(s, 'bedtime_reminder')),
            subtitle: Text(s.reminderOn
                ? t(s, 'reminder_time', {'t': TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute).format(context)})
                : t(s, 'reminder_off')),
            value: s.reminderOn,
            onChanged: (v) => _toggleReminder(context, s, v),
          ),
          if (s.reminderOn)
            ListTile(
              key: const Key('tile_reminder_time'),
              leading: const Icon(Icons.schedule_rounded),
              title: Text(TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute).format(context)),
              trailing: const Icon(Icons.edit_rounded),
              onTap: () async {
                final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: s.reminderHour, minute: s.reminderMinute));
                if (picked != null) await s.setReminder(true, hour: picked.hour, minute: picked.minute);
              },
            ),
          ListTile(leading: const Icon(Icons.timelapse_rounded), title: Text(t(s, 'listened_hours', {'h': s.weeklyHours()}))),
          const Divider(),
          SettingsHeader(t(s, 'section_pro')),
          ListTile(
            key: const Key('tile_pro'),
            leading: const Icon(Icons.workspace_premium_rounded),
            title: Text(t(s, 'pro_title')),
            subtitle: Text(s.isPro ? t(s, 'pro_active') : t(s, 'pro_summary')),
            trailing: s.isPro || s.core.iap.priceOf(kPro) == null ? null : Text(s.core.iap.priceOf(kPro)!, key: const Key('price_pro')),
            onTap: s.isPro ? null : () => showProSheet(context, s),
          ),
          ListTile(
            key: const Key('tile_tip'),
            leading: const Icon(Icons.local_cafe_rounded),
            title: Text(t(s, 'tip_tea')),
            subtitle: Text(s.tipCount > 0 ? t(s, 'tip_thanks', {'n': '${s.tipCount}'}) : t(s, 'tip_desc')),
            trailing: s.core.iap.priceOf(kTip) == null ? null : Text(s.core.iap.priceOf(kTip)!, key: const Key('price_tip')),
            onTap: () async {
              if (!s.core.iap.available) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.core.l10n.t('core.store_unavailable'))));
                return;
              }
              if (await ParentalGate.ask(context, s.core.l10n)) await s.core.iap.buy(kTip);
            },
          ),
        ],
      ),
    );
  }
}
