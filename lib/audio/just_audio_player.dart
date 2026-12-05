import 'package:just_audio/just_audio.dart';

import 'mix_engine.dart';

class JustAudioLayerPlayer implements LayerPlayer {
  // Interruptions are handled once for the whole mix (AppState + AudioFocus), not per voice.
  final AudioPlayer _p = AudioPlayer(handleInterruptions: false);

  @override
  Future<void> load(String asset, Duration startOffset) async {
    await _p.setAudioSource(
      AudioSource.asset(asset),
      initialPosition: startOffset,
    );
    await _p.setLoopMode(LoopMode.one);
  }

  @override
  Future<void> play() async {
    _p.play();
  }

  @override
  Future<void> pause() => _p.pause();

  @override
  Future<void> setVolume(double v) => _p.setVolume(v);

  @override
  Future<void> dispose() => _p.dispose();
}
