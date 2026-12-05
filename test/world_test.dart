import 'package:flutter_test/flutter_test.dart';
import 'package:narrow_way/game/data.dart';
import 'package:narrow_way/game/world.dart';

World fresh([String id = 'adam', int seed = 1]) {
  final w = World(runnerById(id), seed: seed);
  w.nextRow = 1e9;
  w.nextGift = 1e9;
  w.nextMeet = 1e9;
  w.nextQuest = 1e9;
  w.nextGiant = 1e9;
  w.chase = 0;
  return w;
}

void run(World w, double seconds) {
  for (var i = 0; i < seconds * 60; i++) {
    w.update(1 / 60);
  }
}

void main() {
  test('34 runners from Adam to Paul, all twelve apostles', () {
    expect(runners.length, 34);
    expect(runners.first.id, 'adam');
    expect(runners.last.id, 'paul');
    expect(runners.where((r) => r.group == 'The Twelve').length, 12);
    expect(runners.map((r) => r.id).toSet().length, runners.length);
    expect(runners.first.cost, 0);
  });

  test('no row ever blocks all three lanes', () {
    for (var seed = 0; seed < 20; seed++) {
      final w = World(runnerById('adam'), seed: seed);
      for (var d = 0.0; d < 6000; d += 12) {
        w.distance = d;
        w.spawn();
      }
      final rows = <double, List<Obstacle>>{};
      for (final o in w.obstacles) {
        rows.putIfAbsent(o.d, () => []).add(o);
      }
      for (final r in rows.values) {
        expect(r.where((o) => o.kind == ObKind.wall).length, lessThan(3));
      }
    }
  });

  test('jumping clears a rock, running into a wall ends the run', () {
    final w = fresh();
    w.obstacles.add(Obstacle(0, 6, ObKind.wall, 'wall'));
    run(w, 1);
    expect(w.over, isTrue);
    expect(w.fellTo, 'wall');

    final j = fresh();
    j.obstacles.add(Obstacle(0, 6, ObKind.low, 'rock'));
    run(j, 0.2);
    j.jump();
    run(j, 1);
    expect(j.over, isFalse);
    expect(j.dodges, 1);
  });

  test('sliding goes under a branch', () {
    final w = fresh();
    w.obstacles.add(Obstacle(0, 8, ObKind.high, 'branch'));
    run(w, 0.25);
    w.down();
    run(w, 1);
    expect(w.over, isFalse);
  });

  test('changing lane avoids a wall', () {
    final w = fresh();
    w.obstacles.add(Obstacle(0, 8, ObKind.wall, 'wall'));
    w.left();
    run(w, 1.2);
    expect(w.over, isFalse);
  });

  test('a shield takes the hit', () {
    final w = fresh('joseph');
    w.apply(w.runner.power, source: 'Joseph', own: true);
    expect(w.shields, 3);
    w.obstacles.add(Obstacle(0, 6, ObKind.wall, 'wall'));
    run(w, 1);
    expect(w.over, isFalse);
    expect(w.shields, 2);
  });

  test('the hand of God smashes through', () {
    final w = fresh();
    final g = gifts[Gift.hand]!;
    w.apply(g.power, source: g.name);
    w.obstacles.add(Obstacle(0, 6, ObKind.wall, 'wall'));
    run(w, 1);
    expect(w.over, isFalse);
  });

  test('Paul rises once for free', () {
    final w = fresh('paul');
    w.obstacles.add(Obstacle(0, 6, ObKind.wall, 'wall'));
    run(w, 1);
    expect(w.over, isFalse);
    expect(w.paulRose, isTrue);
    run(w, 2.5);
    w.obstacles.add(Obstacle(0, w.distance + 6, ObKind.wall, 'wall'));
    run(w, 3);
    expect(w.over, isTrue);
  });

  test('manna fills the power meter and counts the multiplier', () {
    final w = fresh();
    for (var i = 0; i < mannaToCharge; i++) {
      w.pickups.add(Pickup(0, 3.0 + i * 0.5, 0.6, PickKind.manna));
    }
    run(w, 3);
    expect(w.manna, mannaToCharge);
    expect(w.powerReady, isTrue);
    w.usePower();
    expect(w.has(Fx.dominion), isTrue);
    w.apply(runnerById('solomon').power, source: 'Solomon');
    w.pickups.add(Pickup(0, w.distance + 3, 0.6, PickKind.manna));
    run(w, 0.5);
    expect(w.manna, mannaToCharge + 4);
  });

  test('every power and helper applies without trouble', () {
    for (final r in runners) {
      final w = World(r, seed: 3);
      w.meter = 1;
      w.usePower();
      run(w, 2);
    }
    for (final h in helpers) {
      final w = World(runnerById('adam'), seed: 4);
      w.apply(h.power, source: h.name, line: h.line);
      run(w, 2);
    }
  });

  test('a skip moves you down the road', () {
    final w = fresh('jonah');
    w.apply(w.runner.power, source: 'Jonah', own: true);
    expect(w.distance, greaterThanOrEqualTo(600));
  });

  test('a collect quest pays out', () {
    final w = fresh();
    w.quest = Quest(quests[2], 9999, 0, 0);
    for (var i = 0; i < 5; i++) {
      w.pickups.add(Pickup(0, 3.0 + i * 2, 0.8, PickKind.item, item: QuestItem.stone));
    }
    run(w, 2);
    expect(w.quest, isNull);
    expect(w.manna, quests[2].reward);
  });

  test('a helper on the roadside helps', () {
    final w = fresh();
    w.meet = Meet(helpers[0], 20, 1);
    run(w, 2);
    expect(w.has(Fx.ride), isTrue);
  });

  test('the autopilot can run a long way', () {
    var total = 0.0;
    for (var seed = 1; seed <= 8; seed++) {
      final w = World(runnerById('adam'), seed: seed, autopilot: true);
      for (var i = 0; i < 60 * 240 && !w.over; i++) {
        w.update(1 / 60);
      }
      total += w.distance;
    }
    // ignore: avoid_print
    print('autopilot average: ${(total / 8).round()} cubits');
    expect(total / 8, greaterThan(1500));
  });

  test('tripping on a rock brings the army; a second trip and they catch you', () {
    final w = fresh();
    w.obstacles.add(Obstacle(0, 6, ObKind.low, 'rock'));
    run(w, 1);
    expect(w.over, isFalse);
    expect(w.chase, greaterThan(0));
    expect(w.events, contains('chase'));
    w.obstacles.add(Obstacle(0, w.distance + 8, ObKind.low, 'rock'));
    run(w, 1.5);
    expect(w.over, isTrue);
    expect(w.fellTo, 'army');
  });

  test('the army drops back after five seconds', () {
    final w = fresh();
    w.obstacles.add(Obstacle(0, 6, ObKind.low, 'rock'));
    run(w, 6.5);
    expect(w.chase, 0);
    w.obstacles.add(Obstacle(0, w.distance + 8, ObKind.low, 'rock'));
    run(w, 1.5);
    expect(w.over, isFalse);
  });

  test('clipping a wall from the side is a stumble and puts you back', () {
    final w = fresh();
    w.obstacles.add(Obstacle(1, 3.5, ObKind.wall, 'cart'));
    run(w, 0.15);
    w.right();
    run(w, 0.5);
    expect(w.over, isFalse);
    expect(w.chase, greaterThan(0));
    expect(w.lane, 0);
  });

  test('Goliath throws three spears, then falls to one stone', () {
    final w = fresh();
    w.nextGiant = 0;
    var collected = false;
    for (var i = 0; i < 60 * 30 && !w.over; i++) {
      // Stay out of the warned lane, and run to the stone when it appears.
      final g = w.giant;
      if (g != null && g.warn > 0 && g.warnLane == w.lane) {
        w.lane = w.lane == 1 ? 0 : w.lane + 1;
      }
      for (final p in w.pickups) {
        if (p.kind == PickKind.sling) {
          w.lane = p.lane.round();
          collected = true;
        }
      }
      w.update(1 / 60);
      if (w.giant == null && collected) break;
    }
    expect(w.over, isFalse);
    expect(w.giant, isNull);
    expect(w.manna, greaterThanOrEqualTo(100));
  });

  test("David's sling fells Goliath at once", () {
    final w = fresh('david');
    w.nextGiant = 0;
    run(w, 1);
    expect(w.giant, isNotNull);
    w.apply(w.runner.power, source: 'David', own: true);
    expect(w.giant!.down, isTrue);
    run(w, 4);
    expect(w.giant, isNull);
  });

  test('no rows spawn while Goliath is on the road', () {
    final w = fresh();
    w.nextRow = 0;
    w.nextGiant = 0;
    run(w, 0.1);
    final before = w.obstacles.where((o) => !o.sprite.startsWith('spear')).length;
    run(w, 1.5);
    final after = w.obstacles.where((o) => !o.sprite.startsWith('spear')).length;
    expect(after, lessThanOrEqualTo(before));
  });

  test('manna in a row builds a streak that climbs the scale', () {
    final w = fresh();
    for (var i = 0; i < 6; i++) {
      w.pickups.add(Pickup(0, 3.0 + i * 2.2, 0.6, PickKind.manna));
    }
    final heard = <String>[];
    for (var i = 0; i < 90; i++) {
      w.update(1 / 60);
      heard.addAll(w.events.where((e) => e.startsWith('manna:')));
      w.events.clear();
    }
    expect(heard, ['manna:0', 'manna:1', 'manna:2', 'manna:3', 'manna:4', 'manna:5']);
    expect(w.combo, 6);
  });

  test('the Red Sea closes in at the end and speeds you up', () {
    final w = fresh();
    w.distance = 2000 + 760;
    expect(w.seaClosing, isTrue);
    expect(w.boost, closeTo(1.1, 0.001));
  });
}
