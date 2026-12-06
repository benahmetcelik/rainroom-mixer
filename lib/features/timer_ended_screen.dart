import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme/app_theme.dart';
import 'mixer_screen.dart';

/// Natural pause: the only automatic interstitial placement (capped by app-core AdPolicy).
class TimerEndedScreen extends StatefulWidget {
  const TimerEndedScreen({super.key, required this.state, required this.minutes});
  final AppState state;
  final int minutes;
  @override
  State<TimerEndedScreen> createState() => _TimerEndedScreenState();
}

class _TimerEndedScreenState extends State<TimerEndedScreen> with WidgetsBindingObserver {
  bool _tried = false;
  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryAd());
  }

  void _tryAd() {
    if (_tried || !s.foreground) return; // screen off / backgrounded: wait for resume
    _tried = true;
    s.core.ads.naturalBreak('timer_end', adsRemoved: s.adsRemoved, foreground: s.foreground, screenOn: true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) _tryAd();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Gap.xl),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Spacer(flex: 2),
            Icon(Icons.bedtime_rounded, size: 64, color: cs.primary),
            const SizedBox(height: Gap.xl),
            Text(t(s, 'timer_ended_title'), textAlign: TextAlign.center, style: tt.headlineMedium),
            const SizedBox(height: Gap.sm),
            Text(t(s, 'timer_ended_sub', {'m': '${widget.minutes}'}),
                textAlign: TextAlign.center, style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant)),
            const Spacer(flex: 3),
            FilledButton.icon(
              key: const Key('btn_replay'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
              icon: const Icon(Icons.replay_rounded),
              onPressed: () async {
                final nav = Navigator.of(context);
                await s.playMix(s.engine.mix, room: s.engine.roomKey);
                await s.startTimer(widget.minutes);
                nav.pushReplacement(MaterialPageRoute(builder: (_) => MixerScreen(state: s)));
              },
              label: Text(t(s, 'timer_ended_replay')),
            ),
            const SizedBox(height: Gap.sm),
            OutlinedButton(
              key: const Key('btn_keep15'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () async {
                final nav = Navigator.of(context);
                await s.playMix(s.engine.mix, room: s.engine.roomKey);
                s.timer.start(15);
                nav.pushReplacement(MaterialPageRoute(builder: (_) => MixerScreen(state: s)));
              },
              child: Text(t(s, 'timer_ended_keep_15')),
            ),
            const SizedBox(height: Gap.sm),
            TextButton(
              key: const Key('btn_home'),
              style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t(s, 'home')),
            ),
          ]),
        ),
      ),
    );
  }
}
