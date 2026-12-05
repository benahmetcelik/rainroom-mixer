import 'package:app_core/app_core.dart';
import 'package:flutter/material.dart';

import '../app_state.dart';
import 'rooms_screen.dart' show ProSheet;

Future<void> buyPro(BuildContext context, AppState s) async {
  if (!s.core.iap.available) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.core.l10n.t('core.store_unavailable'))));
    return;
  }
  if (await ParentalGate.ask(context, s.core.l10n)) await s.core.iap.buy(kPro);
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
            leading: const Icon(Icons.workspace_premium_outlined),
            title: Text(t(s, 'pro_title')),
            subtitle: Text(s.isPro ? t(s, 'pro_active') : t(s, 'pro_summary')),
            trailing: s.isPro ? null : Text(s.core.iap.priceOf(kPro) ?? '…', key: const Key('price_pro')),
            onTap: s.isPro ? null : () => showModalBottomSheet<void>(context: context, builder: (_) => ProSheet(state: s)),
          ),
          SwitchListTile(
            key: const Key('sw_drift'),
            secondary: const Icon(Icons.auto_awesome_outlined),
            title: Text(t(s, 'drift_toggle')),
            value: s.engine.drift,
            onChanged: s.setDrift,
          ),
          SwitchListTile(
            key: const Key('sw_dim'),
            secondary: const Icon(Icons.nights_stay_outlined),
            title: Text(t(s, 'dim_screen')),
            value: s.core.storage.getBool('rr.dim', true),
            onChanged: (v) async {
              await s.core.storage.setBool('rr.dim', v);
              s.refresh();
            },
          ),
          ListTile(
            key: const Key('tile_tip'),
            leading: const Icon(Icons.emoji_food_beverage_outlined),
            title: Text(t(s, 'tip_tea')),
            subtitle: Text(s.tipCount > 0 ? t(s, 'tip_thanks', {'n': '${s.tipCount}'}) : t(s, 'tip_desc')),
            trailing: Text(s.core.iap.priceOf(kTip) ?? '…', key: const Key('price_tip')),
            onTap: () async {
              if (!s.core.iap.available) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.core.l10n.t('core.store_unavailable'))));
                return;
              }
              if (await ParentalGate.ask(context, s.core.l10n)) await s.core.iap.buy(kTip);
            },
          ),
          ListTile(leading: const Icon(Icons.timelapse), title: Text(t(s, 'listened_hours', {'h': s.weeklyHours()}))),
        ],
      ),
    );
  }
}
