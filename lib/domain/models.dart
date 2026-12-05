import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class Layer {
  const Layer({required this.id, required this.key, required this.file, required this.proOnly, required this.gainDefault});
  final int id;
  final String key, file;
  final bool proOnly;
  final int gainDefault;
  String get l10nKey => 'layer_$key';

  factory Layer.fromJson(Map<String, dynamic> j) => Layer(
      id: j['id'] as int, key: j['key'] as String, file: j['file'] as String, proOnly: j['proOnly'] as bool, gainDefault: j['gainDefault'] as int);
}

class MixLayer {
  MixLayer(this.layerId, this.gain, {this.muted = false});
  final int layerId;
  int gain; // 0..100
  bool muted;
  MixLayer copy() => MixLayer(layerId, gain, muted: muted);
  Map<String, dynamic> toJson() => {'id': layerId, 'g': gain, 'm': muted};
  factory MixLayer.fromJson(Map<String, dynamic> j) => MixLayer(j['id'] as int, j['g'] as int, muted: j['m'] as bool? ?? false);
}

class Mix {
  Mix({this.name = '', List<MixLayer>? layers, this.timerMinutes}) : layers = layers ?? [];
  String name;
  final List<MixLayer> layers;
  int? timerMinutes; // 0 / null = until stopped
  Mix copy() => Mix(name: name, layers: layers.map((e) => e.copy()).toList(), timerMinutes: timerMinutes);
  Map<String, dynamic> toJson() => {'name': name, 'layers': layers.map((e) => e.toJson()).toList(), 'timer': timerMinutes};
  factory Mix.fromJson(Map<String, dynamic> j) => Mix(
      name: j['name'] as String? ?? '',
      layers: [for (final l in (j['layers'] as List)) MixLayer.fromJson(l as Map<String, dynamic>)],
      timerMinutes: j['timer'] as int?);
}

class RoomLayer {
  const RoomLayer(this.layerKey, this.gain);
  final String layerKey;
  final int gain;
}

class Room {
  const Room({required this.id, required this.key, required this.pro, required this.layers});
  final int id;
  final String key;
  final bool pro;
  final List<RoomLayer> layers;
  String get l10nKey => 'room_$key';
}

class Catalog {
  Catalog(this.layers, this.rooms);
  final List<Layer> layers;
  final List<Room> rooms;

  Layer? layerById(int id) {
    for (final l in layers) {
      if (l.id == id) return l;
    }
    return null;
  }

  Layer? layerByKey(String k) {
    for (final l in layers) {
      if (l.key == k) return l;
    }
    return null;
  }

  Mix mixForRoom(Room r) => Mix(layers: [
        for (final rl in r.layers)
          if (layerByKey(rl.layerKey) != null) MixLayer(layerByKey(rl.layerKey)!.id, rl.gain)
      ]);

  static Catalog parse(String layersJson, String roomsJson) {
    final ls = [for (final l in (jsonDecode(layersJson)['layers'] as List)) Layer.fromJson(l as Map<String, dynamic>)];
    final rs = [
      for (final r in (jsonDecode(roomsJson)['rooms'] as List))
        Room(
          id: (r as Map)['id'] as int,
          key: r['key'] as String,
          pro: r['pro'] as bool,
          layers: [for (final l in (r['layers'] as List)) RoomLayer(l['layer'] as String, l['gain'] as int)],
        )
    ];
    return Catalog(ls, rs);
  }

  static Future<Catalog> load() async => parse(
      await rootBundle.loadString('assets/data/layers.json'), await rootBundle.loadString('assets/data/rooms.json'));
}
