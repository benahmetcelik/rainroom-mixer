import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rainroom_mixer/audio/fade.dart';
import 'package:rainroom_mixer/audio/sleep_timer.dart';
import 'package:rainroom_mixer/domain/models.dart';
import 'package:rainroom_mixer/domain/preset_codec.dart';
import 'package:rainroom_mixer/strings.dart';

import 'helpers.dart';

void main() {
  test('1 preset codec: round trip 1000 random mixes', () {
    final r = Random(7);
    for (var i = 0; i < 1000; i++) {
      final n = 1 + r.nextInt(12);
      final ids = List.generate(12, (k) => k + 1)..shuffle(r);
      final m = Mix(
        layers: [for (var k = 0; k < n; k++) MixLayer(ids[k], r.nextInt(101), muted: r.nextBool())],
        timerMinutes: r.nextBool() ? null : 1 + r.nextInt(120),
      );
      final d = PresetCodec.decode(PresetCodec.encode(m))!;
      expect(d.layers.length, n);
      for (var k = 0; k < n; k++) {
        expect(d.layers[k].layerId, m.layers[k].layerId);
        expect(d.layers[k].gain, m.layers[k].gain);
        expect(d.layers[k].muted, m.layers[k].muted);
      }
      expect(d.timerMinutes, m.timerMinutes);
    }
  });

  test('1b codec: CRC failure, unknown ids, bad version, length, lenient input', () {
    final m = Mix(layers: [for (var i = 1; i <= 6; i++) MixLayer(i, 50)], timerMinutes: 45);
    final code = PresetCodec.encode(m);
    expect(code.length, lessThanOrEqualTo(40));
    expect(code, startsWith('RR1-'));
    // corrupt a char
    final body = code.substring(4);
    final alt = body[3] == 'A' ? 'B' : 'A';
    expect(PresetCodec.decode('RR1-${body.substring(0, 3)}$alt${body.substring(4)}'), isNull);
    expect(PresetCodec.decode('XX-123'), isNull);
    expect(PresetCodec.decode('RR1-'), isNull);
    expect(PresetCodec.decode('RR1-!!!!'), isNull);
    // unknown layer ids dropped
    final withUnknown = PresetCodec.encode(Mix(layers: [MixLayer(1, 10), MixLayer(99, 10)]));
    expect(PresetCodec.decode(withUnknown, knownIds: {1})!.layers.length, 1);
    // lower case and whitespace tolerated
    expect(PresetCodec.decode(' ${code.toLowerCase()} ')!.layers.length, 6);
    // version mismatch (build payload with version 2 and valid crc)
    final bytes = [2, 0, 0];
    bytes.add(PresetCodec.crc8(bytes));
    expect(PresetCodec.decode('RR1-${_enc(bytes)}'), isNull);
  });

  test('2 fade curve: monotone, equal-power endpoints, 0 at end', () {
    expect(fadeGain(100, 45), 1);
    expect(fadeGain(45, 45), 1);
    expect(fadeGain(0, 45), 0);
    expect(fadeGain(-3, 45), 0);
    var prev = 1.1;
    for (var s = 45.0; s >= 0; s -= 0.5) {
      final g = fadeGain(s, 45);
      expect(g, lessThanOrEqualTo(prev + 1e-9));
      prev = g;
    }
    // equal power: g(t)^2 + g(1-t)^2 == 1
    for (final x in [0.1, 0.3, 0.5, 0.8]) {
      expect(pow(fadeGain(45 * x, 45), 2) + pow(fadeGain(45 * (1 - x), 45), 2), closeTo(1, 1e-9));
    }
  });

  test('3 sleep timer: end time, pause/resume, background wake delta', () {
    var t = DateTime(2026, 12, 5, 23);
    final timer = SleepTimer(now: () => t, fadeSeconds: 30);
    timer.start(15);
    expect(timer.active, true);
    expect(timer.remaining, const Duration(minutes: 15));
    t = t.add(const Duration(minutes: 5));
    expect(timer.update(), false);
    expect(timer.remaining, const Duration(minutes: 10));
    timer.pause();
    t = t.add(const Duration(minutes: 30));
    expect(timer.remaining, const Duration(minutes: 10));
    expect(timer.update(), false);
    timer.resume();
    expect(timer.remaining, const Duration(minutes: 10));
    t = t.add(const Duration(minutes: 9, seconds: 45));
    expect(timer.fade, lessThan(1));
    expect(timer.fade, greaterThan(0));
    // app was in background for hours: wake delta handled by wall clock
    t = t.add(const Duration(hours: 3));
    expect(timer.update(), true);
    expect(timer.finished, true);
    expect(timer.update(), false); // only once
    expect(timer.fade, 0);
    timer.start(0);
    expect(timer.active, false);
  });

  test('6 rooms data: ids, gains, 6 free / 6 pro, layer files, loop >= 30 s', () {
    final c = loadCatalogSync();
    expect(c.layers.length, 12);
    expect(c.rooms.length, 12);
    expect(c.rooms.where((r) => !r.pro).length, 6);
    expect(c.rooms.where((r) => r.pro).length, 6);
    expect(c.layers.where((l) => l.proOnly).length, 4);
    final pub = File('pubspec.yaml').readAsStringSync();
    expect(pub, contains('assets/audio/'));
    expect(pub, contains('assets/data/'));
    for (final l in c.layers) {
      expect(File(l.file).existsSync(), true, reason: l.file);
      expect(wavSeconds(l.file), greaterThanOrEqualTo(30), reason: l.file);
    }
    // Every loop is a logged CC0 recording, no placeholder left (QA 2026-12-05 finding 1).
    final lic = File('assets/licenses/ASSETS.md').readAsStringSync();
    expect(lic.toLowerCase(), isNot(contains('placeholder')));
    for (final l in c.layers) {
      final row = lic.split('\n').firstWhere((r) => r.contains(l.file), orElse: () => '');
      expect(row, contains('https://freesound.org/s/'), reason: l.file);
      expect(row, contains('CC0'), reason: l.file);
    }
    final free = c.layers.where((l) => !l.proOnly).map((l) => l.key).toSet();
    for (final r in c.rooms) {
      expect(r.layers.length, inInclusiveRange(2, 5), reason: r.key);
      for (final rl in r.layers) {
        expect(c.layerByKey(rl.layerKey), isNotNull, reason: '${r.key}:${rl.layerKey}');
        expect(rl.gain, inInclusiveRange(0, 100));
        if (!r.pro) expect(free.contains(rl.layerKey), true, reason: 'free room ${r.key} uses pro layer');
      }
    }
  });

  test('7 l10n: en/tr key parity and every layer/room has a name', () {
    expect(appStrings['en']!.keys.toSet(), appStrings['tr']!.keys.toSet());
    final c = loadCatalogSync();
    for (final l in c.layers) {
      expect(appStrings['en']!.containsKey(l.l10nKey), true, reason: l.l10nKey);
    }
    for (final r in c.rooms) {
      expect(appStrings['tr']!.containsKey(r.l10nKey), true, reason: r.l10nKey);
    }
  });
}

String _enc(List<int> bytes) {
  const a = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  final o = StringBuffer();
  var buf = 0, bits = 0;
  for (final x in bytes) {
    buf = (buf << 8) | x;
    bits += 8;
    while (bits >= 5) {
      o.write(a[(buf >> (bits - 5)) & 31]);
      bits -= 5;
    }
    buf &= (1 << bits) - 1;
  }
  if (bits > 0) o.write(a[(buf << (5 - bits)) & 31]);
  return o.toString();
}
