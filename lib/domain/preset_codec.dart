import 'models.dart';

/// Share code: `RR1-` + Crockford base32 of
/// [version, layerCount, (layerId, gain, flags)*, timerMinutes, crc8].
class PresetCodec {
  static const prefix = 'RR1-';
  static const version = 1;
  static const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static const maxLayers = 12;

  static int crc8(List<int> data) {
    var c = 0;
    for (final b in data) {
      c ^= b;
      for (var i = 0; i < 8; i++) {
        c = (c & 0x80) != 0 ? ((c << 1) ^ 0x07) & 0xFF : (c << 1) & 0xFF;
      }
    }
    return c;
  }

  static String encode(Mix m) {
    final layers = m.layers.take(maxLayers).toList();
    final b = <int>[version, layers.length];
    for (final l in layers) {
      b..add(l.layerId & 0xFF)..add(l.gain.clamp(0, 100))..add(l.muted ? 1 : 0);
    }
    b.add((m.timerMinutes ?? 0).clamp(0, 255));
    b.add(crc8(b));
    return prefix + _b32(b);
  }

  /// Returns null when the code is malformed, has a bad checksum or unknown version.
  /// Unknown layer ids are dropped (when [knownIds] is given).
  static Mix? decode(String code, {Set<int>? knownIds}) {
    var s = code.trim().toUpperCase().replaceAll(RegExp(r'\s'), '');
    if (!s.startsWith(prefix)) return null;
    s = s.substring(prefix.length).replaceAll('-', '').replaceAll('O', '0').replaceAll('I', '1').replaceAll('L', '1');
    final b = _unb32(s);
    if (b == null || b.length < 4) return null;
    final body = b.sublist(0, b.length - 1);
    if (crc8(body) != b.last) return null;
    if (body[0] != version) return null;
    final n = body[1];
    if (body.length != 2 + n * 3 + 1) return null;
    final layers = <MixLayer>[];
    for (var i = 0; i < n; i++) {
      final o = 2 + i * 3;
      final id = body[o], g = body[o + 1];
      if (g > 100) return null;
      if (knownIds != null && !knownIds.contains(id)) continue;
      layers.add(MixLayer(id, g, muted: body[o + 2] & 1 == 1));
    }
    final t = body.last;
    return Mix(layers: layers, timerMinutes: t == 0 ? null : t);
  }

  static String _b32(List<int> bytes) {
    final out = StringBuffer();
    var buf = 0, bits = 0;
    for (final x in bytes) {
      buf = (buf << 8) | x;
      bits += 8;
      while (bits >= 5) {
        out.write(_alphabet[(buf >> (bits - 5)) & 31]);
        bits -= 5;
      }
      buf &= (1 << bits) - 1;
    }
    if (bits > 0) out.write(_alphabet[(buf << (5 - bits)) & 31]);
    return out.toString();
  }

  static List<int>? _unb32(String s) {
    final out = <int>[];
    var buf = 0, bits = 0;
    for (final ch in s.split('')) {
      final v = _alphabet.indexOf(ch);
      if (v < 0) return null;
      buf = (buf << 5) | v;
      bits += 5;
      if (bits >= 8) {
        out.add((buf >> (bits - 8)) & 0xFF);
        bits -= 8;
        buf &= (1 << bits) - 1;
      }
    }
    return out;
  }
}
