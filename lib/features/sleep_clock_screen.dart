import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';

/// Black OLED screen with a tiny clock. Tap to leave.
class SleepClockScreen extends StatefulWidget {
  const SleepClockScreen({super.key, required this.state});
  final AppState state;
  @override
  State<SleepClockScreen> createState() => _SleepClockScreenState();
}

class _SleepClockScreenState extends State<SleepClockScreen> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _t = Timer.periodic(const Duration(seconds: 20), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = DateTime.now();
    final hm = '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.pop(context),
        // OLED black with the clock in the theme's outline colour: readable in the dark, no glare.
        child: Center(child: Text(hm, style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Theme.of(context).colorScheme.outline))),
      ),
    );
  }
}
