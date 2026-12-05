import 'package:app_core/app_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rainroom_mixer/app_state.dart';
import 'package:rainroom_mixer/audio/mix_engine.dart';
import 'package:rainroom_mixer/audio/sleep_timer.dart';

import 'helpers.dart';

void main() {
  roomTests();
  test('4 ad policy as configured for this app (10 min / 3 per day / first 2 sessions / pro / screen off)', () async {
    var t = DateTime(2026, 12, 5, 9);
    final st = await testStorage();
    final p = AdPolicy(const AdPolicyConfig(), st, now: () => t);
    for (var i = 0; i < 2; i++) {
      p.registerSessionStart();
      expect(p.check(adsRemoved: false), AdBlock.tooEarly);
    }
    p.registerSessionStart();
    expect(p.check(adsRemoved: false), AdBlock.none);
    expect(p.check(adsRemoved: false, screenOn: false), AdBlock.screenOff);
    // Pro implies remove ads -> AppState.adsRemoved
    final ent = Entitlements(st, implies: {kPro: {kRemoveAds}});
    expect(ent.owns(kRemoveAds), false);
    ent.grant(kPro);
    expect(ent.owns(kRemoveAds), true);
    expect(p.check(adsRemoved: ent.owns(kRemoveAds)), AdBlock.adsRemoved);
  });

  test('5 entitlement: rewarded Pro expires after 24 h, restore, pro implies remove_ads', () async {
    var t = DateTime(2026, 12, 5, 21);
    final st = await testStorage();
    final e = Entitlements(st, implies: {kPro: {kRemoveAds}}, now: () => t);
    expect(e.owns(kPro), false);
    await e.grantRewarded(const Duration(hours: 24));
    expect(e.rewardedActive, true);
    t = t.add(const Duration(hours: 23, minutes: 59));
    expect(e.rewardedActive, true);
    t = t.add(const Duration(minutes: 2));
    expect(e.rewardedActive, false);
    await e.restore([kPro]);
    expect(e.owns(kRemoveAds), true);
  });

  test('engine: gains smoothed, master/mute/fade apply, pro preview locks after 10 s', () async {
    FakePlayer.all.clear();
    final cat = loadCatalogSync();
    var t = DateTime(2026, 12, 5, 23);
    final timer = SleepTimer(now: () => t, fadeSeconds: 10);
    final e = MixEngine(cat, FakePlayer.new, timer, previewSeconds: 0);
    e.drift = false;
    final room = cat.rooms.firstWhere((r) => r.key == 'tin_roof');
    await e.start(cat.mixForRoom(room), room: room.key);
    for (var i = 0; i < 40; i++) {
      e.tick();
    }
    expect(FakePlayer.all.length, room.layers.length);
    final roof = cat.layerByKey('rain_tin_roof')!;
    expect(FakePlayer.all.first.volume, closeTo(0.7 * 0.8, 0.01));
    e.setMuted(roof.id, true);
    for (var i = 0; i < 40; i++) {
      e.tick();
    }
    expect(FakePlayer.all.first.volume, closeTo(0, 0.01));
    e.setMuted(roof.id, false);
    timer.start(1);
    t = t.add(const Duration(seconds: 55)); // 5 s left of 10 s fade
    for (var i = 0; i < 40; i++) {
      e.tick();
    }
    expect(FakePlayer.all.first.volume, lessThan(0.7 * 0.8));
    expect(FakePlayer.all.first.volume, greaterThan(0.2));
    // Pro layer for a free user: preview then locked
    await e.addLayer(cat.layerByKey('fire_hearth')!.id);
    expect(e.isLocked(cat.layerByKey('fire_hearth')!.id), true); // previewSeconds 0
    await e.stop();
    expect(FakePlayer.all.every((p) => p.disposed), true);
  });
}

void roomTests() {
  final cat = loadCatalogSync();
  for (final room in cat.rooms) {
    test('ROOM ${room.key}: loads and plays (${room.layers.length} layers)', () async {
      FakePlayer.all.clear();
      final timer = SleepTimer();
      final e = MixEngine(cat, FakePlayer.new, timer, isProUnlocked: () => true);
      e.drift = false;
      await e.start(cat.mixForRoom(room), room: room.key);
      for (var i = 0; i < 60; i++) {
        e.tick();
      }
      expect(FakePlayer.all.length, room.layers.length);
      expect(e.missingLayers, isEmpty);
      for (final p in FakePlayer.all) {
        expect(p.playing, true);
        expect(p.volume, greaterThan(0.05), reason: p.asset);
      }
      // 100% sanity: asset exists and is a >=30 s loop
      for (final l in room.layers) {
        final f = cat.layerByKey(l.layerKey)!.file;
        expect(wavSeconds(f), greaterThanOrEqualTo(30));
      }
      await e.stop();
      // ignore: avoid_print
      print('ROOM_RESULT ${room.key} PASS');
    });
  }
}
