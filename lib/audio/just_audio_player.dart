import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'mix_engine.dart';

class JustAudioLayerPlayer implements LayerPlayer {
  final AudioPlayer _p = AudioPlayer();

  @override
  Future<void> load(String asset, Duration startOffset) async {
    await _p.setAudioSource(
      AudioSource.asset(asset, tag: const MediaItem(id: 'rainroom', title: 'Rainroom Mixer', artist: 'Rainroom')),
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
