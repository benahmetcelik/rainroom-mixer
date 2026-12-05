import 'package:flutter/material.dart';

import '../app_state.dart';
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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.nights_stay, size: 72),
              const SizedBox(height: 16),
              Text(t(s, 'timer_ended_title'), style: Theme.of(context).textTheme.headlineMedium),
              Text(t(s, 'timer_ended_sub', {'m': '${widget.minutes}'})),
              const SizedBox(height: 32),
              FilledButton(
                key: const Key('btn_replay'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: () async {
                  final nav = Navigator.of(context);
                  await s.playMix(s.engine.mix, room: s.engine.roomKey);
                  await s.startTimer(widget.minutes);
                  nav.pushReplacement(MaterialPageRoute(builder: (_) => MixerScreen(state: s)));
                },
                child: Text(t(s, 'timer_ended_replay')),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('btn_keep15'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: () async {
                  final nav = Navigator.of(context);
                  await s.playMix(s.engine.mix, room: s.engine.roomKey);
                  s.timer.start(15);
                  nav.pushReplacement(MaterialPageRoute(builder: (_) => MixerScreen(state: s)));
                },
                child: Text(t(s, 'timer_ended_keep_15')),
              ),
              const SizedBox(height: 8),
              TextButton(key: const Key('btn_home'), onPressed: () => Navigator.of(context).pop(), child: Text(t(s, 'home'))),
            ]),
          ),
        ),
      ),
    );
  }
}
