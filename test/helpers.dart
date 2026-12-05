import 'dart:typed_data';
import 'dart:io';

import 'package:app_core/app_core.dart';
import 'package:rainroom_mixer/audio/mix_engine.dart';
import 'package:rainroom_mixer/domain/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

Catalog loadCatalogSync() => Catalog.parse(
    File('assets/data/layers.json').readAsStringSync(), File('assets/data/rooms.json').readAsStringSync());

class FakePlayer implements LayerPlayer {
  static final List<FakePlayer> all = [];
  FakePlayer() {
    all.add(this);
  }
  String? asset;
  double volume = 0;
  bool playing = false, disposed = false;
  @override
  Future<void> load(String a, Duration o) async => asset = a;
  @override
  Future<void> play() async => playing = true;
  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> setVolume(double v) async => volume = v;
  @override
  Future<void> dispose() async => disposed = true;
}

Future<Storage> testStorage([Map<String, Object> init = const {}]) async {
  SharedPreferences.setMockInitialValues(init);
  return Storage.open();
}

/// Duration in seconds of a PCM WAV file from its header.
double wavSeconds(String path) {
  final b = File(path).readAsBytesSync();
  final bd = ByteData.sublistView(b);
  final byteRate = bd.getUint32(28, Endian.little);
  var o = 12;
  while (o + 8 <= b.length) {
    final id = String.fromCharCodes(b.sublist(o, o + 4));
    final size = bd.getUint32(o + 4, Endian.little);
    if (id == 'data') return size / byteRate;
    o += 8 + size;
  }
  return 0;
}
