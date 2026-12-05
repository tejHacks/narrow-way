import 'dart:math';

import 'package:flutter/painting.dart' show Color;

import 'data.dart';

enum ObKind { low, high, wall, pit }

class Obstacle {
  final int lane;
  double d; // distance along the road, in cubits
  final ObKind kind;
  final String sprite;
  final double speed; // extra speed toward the runner (chariots)
  bool dead = false;
  double deadT = 0;
  bool passed = false;
  Obstacle(this.lane, this.d, this.kind, this.sprite, {this.speed = 0});
  bool get animal => animalSprites.contains(sprite);
}

enum PickKind { manna, gift, item, sling }

class Pickup {
  double lane;
  double d;
  double h;
  final PickKind kind;
  final Gift? gift;
  final QuestItem item;
  bool taken = false;
  bool pulled = false;
  Pickup(this.lane, this.d, this.h, this.kind, {this.gift, this.item = QuestItem.none});
}

class Effect {
  final Fx fx;
  final String name;
  final String style;
  final double total;
  final double value;
  double t;
  Effect(this.fx, this.name, this.style, this.total, this.value) : t = total;
}

class Particle {
  double lane, d, h, vl, vd, vh, life;
  final double max;
  final Color color;
  final double size;
  Particle(this.lane, this.d, this.h, this.vl, this.vd, this.vh, this.max, this.color, this.size) : life = max;
}

class Notice {
  final String title;
  final String text;
  final Color color;
  final double total;
  double t;
  Notice(this.title, this.text, this.color, [this.total = 2.6]) : t = total;
}

class Meet {
  final Helper helper;
  final double d;
  final int side;
  bool done = false;
  Meet(this.helper, this.d, this.side);
}

class Quest {
  final QuestDef def;
  final double endsAt;
  final int base;
  int progress = 0;
  double lambAt;
  Quest(this.def, this.endsAt, this.base, this.lambAt);
}

class Stone {
  final double fromLane;
  final double fromH;
  final Obstacle target;
  double t = 0;
  Stone(this.fromLane, this.fromH, this.target);
}

/// Goliath: walks in, throws spears, falls to one stone.
class Giant {
  String phase = 'enter';
  double t = 0;
  double z = 75;
  int thrown = 0;
  double wait = 1;
  double warn = 0;
  int warnLane = 0;
  bool warnHigh = false;
  double sling = 0;
  double fall = 0;
  double fade = 0;
  bool get down => phase == 'sling' || phase == 'fall' || phase == 'gone';
}

const zView = 75.0;
const mannaToCharge = 45;
const kGold = Color(0xFFF2C94C);

class World {
  final Runner runner;
  final Random rnd;
  final bool autopilot;
  World(this.runner, {int? seed, this.autopilot = false}) : rnd = Random(seed);

  // The runner.
  int lane = 0;
  double x = 0;
  double y = 0;
  double vy = 0;
  double slide = 0;
  double grace = 0;
  double phase = 0;

  // The run.
  double distance = 0;
  double score = 0;
  int manna = 0;
  double time = 0;
  double speed = 15;
  double meter = 0;
  int shields = 0;
  int revives = 0;
  int slingShots = 0;
  double slingWait = 0;
  bool over = false;
  bool paulRose = false;
  int rises = 0;
  String? fellTo;
  int jumps = 0, slides = 0, dodges = 0, mannaCount = 0;

  // Pharaoh's army: right behind you at the start, and again after a stumble.
  /// Off in the tutorial: every hit there is a plain fall.
  bool stumbles = true;
  double chase = 3.2;
  double chaseShow = 1;
  double stagger = 0;
  int prevLane = 0;
  int combo = 0;
  double comboT = 9;
  Giant? giant;
  double nextGiant = 1500;
  int seaWarned = -1;

  final obstacles = <Obstacle>[];
  final pickups = <Pickup>[];
  final effects = <Effect>[];
  final particles = <Particle>[];
  final banners = <Notice>[];
  final stones = <Stone>[];
  final events = <String>[];
  Meet? meet;
  Quest? quest;

  double nextRow = 34;
  double nextGift = 240;
  double nextMeet = 380;
  double nextQuest = 160;
  int lastFree = 0;
  int lastHelper = -1;
  int lastQuest = -1;
  int lastBiome = 0;
  double flash = 0;
  Color flashColor = const Color(0xFFFFFFFF);
  double shake = 0;

  Biome biomeAt(double d) => biomes[(d ~/ biomeLength) % biomes.length];
  Biome get biome => biomeAt(distance);

  /// 0..1 through the current land, for blending into the next one.
  double get biomeT => (distance % biomeLength) / biomeLength;

  bool has(Fx fx) => effects.any((e) => e.fx == fx);
  Effect? effect(Fx fx) {
    for (final e in effects) {
      if (e.fx == fx) return e;
    }
    return null;
  }

  bool get flying => has(Fx.fly) || has(Fx.chariot);
  bool get untouchable => has(Fx.guard) || has(Fx.ride) || has(Fx.chariot) || has(Fx.smash);
  bool get airborne => y > 0.05;
  bool get sliding => slide > 0 && y < 0.6;
  double get slowFactor => has(Fx.slowmo) ? 0.55 : 1.0;

  int get mannaMult {
    var m = (effect(Fx.multiplier)?.value ?? 1).round();
    if (has(Fx.blessing)) m *= 2;
    return m;
  }

  double get baseSpeed => 15 + 13 * (1 - exp(-distance / 3200));

  /// The last stretch of the Red Sea: the water is coming down behind you.
  bool get seaClosing => biome.side == 'sea' && biomeT > 0.72;

  double get boost => _boost * (stagger > 0 ? 0.7 : 1.0) * (seaClosing ? 1.1 : 1.0);

  double get _boost {
    if (has(Fx.chariot)) return 1.6;
    if (has(Fx.ride)) return 1.35;
    final g = effect(Fx.guard);
    if (g != null && g.value > 1) return g.value;
    return 1;
  }

  // Controls.
  void left() {
    if (over) return;
    prevLane = lane;
    lane = max(-1, lane - 1);
  }

  void right() {
    if (over) return;
    prevLane = lane;
    lane = min(1, lane + 1);
  }

  void jump() {
    if (over || flying || airborne) return;
    vy = 12;
    slide = 0;
    jumps++;
    events.add('jump');
  }

  void down() {
    if (over || flying) return;
    if (airborne) vy = -30;
    if (slide <= 0) slides++;
    slide = 0.75;
    events.add('slide');
  }

  bool get powerReady => meter >= 1;

  void usePower() {
    if (over || meter < 1) return;
    meter = 0;
    events.add('power');
    apply(runner.power, source: runner.name, own: true);
  }

  void apply(Power p, {required String source, String? line, bool own = false, Color color = kGold}) {
    var power = p;
    if (p.fx == Fx.random) {
      final pool = runners.where((r) => r.power.fx != Fx.random).toList();
      final pick = pool[rnd.nextInt(pool.length)];
      power = pick.power;
      banners.add(Notice('The lot falls on ${pick.name}', '${power.name}: ${power.desc}', color));
    } else if (line != null) {
      banners.add(Notice(source, line, color));
    } else if (own) {
      banners.add(Notice(power.name, power.desc, color));
    } else {
      banners.add(Notice(power.name, p.desc.isEmpty ? source : p.desc, color));
    }

    if (own || line != null) events.add('fx:${power.fx.name}:${power.style}');

    if (timedFx.contains(power.fx)) {
      effects.removeWhere((e) => e.fx == power.fx);
      effects.add(Effect(power.fx, power.name, power.style, power.dur, power.value));
      switch (power.fx) {
        case Fx.part:
          clearAhead(zView, splash: true);
        case Fx.dominion:
          for (final o in obstacles) {
            if (!o.dead && o.animal) destroy(o);
          }
        case Fx.slowmo:
          if (power.value > 0) shields += power.value.round();
        case Fx.fly || Fx.chariot:
          vy = 0;
          slide = 0;
        default:
      }
      return;
    }
    switch (power.fx) {
      case Fx.clearAll:
        clearAhead(zView);
        manna += power.value.round();
        flash = 0.5;
        flashColor = const Color(0xFFFFF4D6);
      case Fx.skip:
        skip(power.value);
      case Fx.shield:
        shields += power.value.round();
      case Fx.sling:
        slingShots += power.value.round();
        // David against Goliath: the first stone goes straight for the giant.
        if (giant != null && !giant!.down) {
          slingShots--;
          slayGiant();
        }
      case Fx.refill:
        meter = 1;
      case Fx.revive:
        revives += power.value.round();
      case Fx.bonus:
        manna += power.value.round();
        for (var i = 0; i < 14; i++) {
          sparkle(x, distance + 1, 1.2, kGold);
        }
      default:
    }
  }

  void clearAhead(double range, {bool splash = false}) {
    for (final o in obstacles) {
      final z = o.d - distance;
      if (!o.dead && z > -0.5 && z < range) destroy(o, water: splash);
    }
  }

  void skip(double by) {
    distance += by;
    score += by * (has(Fx.blessing) ? 2 : 1);
    manna += (by / 10).round();
    obstacles.clear();
    pickups.clear();
    nextRow = distance + 30;
    nextGift = max(nextGift, distance + 120);
    if (meet != null && !meet!.done) meet = null;
    nextMeet = max(nextMeet, distance + 200);
    flash = 0.8;
    flashColor = const Color(0xFFFFFFFF);
    grace = 1.5;
  }

  void destroy(Obstacle o, {bool water = false}) {
    if (o.dead) return;
    o.dead = true;
    o.deadT = 0;
    if (!o.passed) {
      o.passed = true;
      dodges++;
    }
    final c = water ? const Color(0xFF8FD3FF) : _debrisColor(o.sprite);
    for (var i = 0; i < 12; i++) {
      particles.add(
        Particle(
          o.lane + (rnd.nextDouble() - 0.5) * 0.5,
          o.d,
          0.4 + rnd.nextDouble(),
          (rnd.nextDouble() - 0.5) * 2.4,
          rnd.nextDouble() * 6 + 2,
          rnd.nextDouble() * 6 + 3,
          0.7,
          c,
          0.12 + rnd.nextDouble() * 0.12,
        ),
      );
    }
  }

  void sparkle(double l, double d, double h, Color c) {
    particles.add(Particle(l, d, h, (rnd.nextDouble() - 0.5) * 1.6, rnd.nextDouble() * 3, rnd.nextDouble() * 4 + 1, 0.5, c, 0.08));
  }

  Color _debrisColor(String s) => switch (s) {
    'log' || 'cart' || 'branch' || 'boat' || 'stall' || 'tent' || 'tentline' => const Color(0xFF8A5A2E),
    'thorns' || 'nets' || 'netline' => const Color(0xFF4F7A3A),
    'jars' => const Color(0xFFC8743E),
    'lion' || 'camel' => const Color(0xFFD9A441),
    'sheep' => const Color(0xFFF4EFE6),
    'serpent' => const Color(0xFF6B8E3A),
    'chariot' => const Color(0xFFB08A3E),
    'banner' || 'arch' => const Color(0xFFB8322D),
    'wave' || 'coral' || 'shells' => const Color(0xFF8FD3FF),
    _ => const Color(0xFF9A8F80),
  };

  /// Called when a hit is not absorbed.
  void hit(Obstacle o, {bool caught = false}) {
    if (revives > 0 || (runner.id == 'paul' && !paulRose)) {
      if (revives > 0) {
        revives--;
      } else {
        paulRose = true;
      }
      destroy(o);
      clearAhead(20);
      chase = 0;
      grace = 2;
      shake = 0.3;
      banners.add(Notice('Rise again!', 'Though you fall, you rise.', const Color(0xFF7CE38B)));
      events.add('rise');
      return;
    }
    over = true;
    fellTo = caught ? 'army' : o.sprite;
    shake = 0.5;
    flash = 0.4;
    flashColor = const Color(0xFFFF6B5A);
    events.add('over');
  }

  /// Tripped on something small or clipped a wall from the side: you live,
  /// but Pharaoh's army closes in. Stumble again while they're close and
  /// they catch you.
  void stumble(Obstacle o, {bool side = false}) {
    if (chase > 0) {
      hit(o, caught: true);
      return;
    }
    destroy(o);
    if (side) lane = prevLane;
    chase = 5;
    stagger = 0.6;
    grace = 0.8;
    shake = 0.25;
    combo = 0;
    banners.add(Notice("Pharaoh's army!", "They're on your heels. Don't stumble again!", const Color(0xFFFF8A5A)));
    events
      ..add('stumble')
      ..add('chase');
  }

  /// Paid continue from the game-over screen.
  void rise() {
    over = false;
    rises++;
    clearAhead(35);
    grace = 2.5;
    y = 0;
    vy = 0;
    slide = 0;
    chase = 0;
    fellTo = null;
  }

  // The main step.
  void update(double rawDt) {
    final dt = min(rawDt, 1 / 20);
    updateParticles(dt);
    flash = max(0, flash - dt);
    shake = max(0, shake - dt);
    for (final b in banners) {
      b.t -= dt;
    }
    banners.removeWhere((b) => b.t <= 0);
    if (over) return;

    time += dt;
    if (autopilot) think();

    speed = baseSpeed * boost;
    final step = speed * slowFactor * dt;
    distance += step;
    score += step * (has(Fx.blessing) ? 2 : 1);
    phase += step * 0.5;

    final wasFlying = flying;
    for (final e in effects) {
      e.t -= dt;
    }
    effects.removeWhere((e) => e.t <= 0);
    if (wasFlying && !flying) grace = max(grace, 1.0);
    if (meter > 1) meter = 1;

    // Runner.
    x += (lane - x) * min(1.0, dt * 14);
    if (flying) {
      y += (3.0 - y) * min(1.0, dt * 5);
      vy = 0;
    } else {
      vy -= 34 * dt;
      y += vy * dt;
      if (y <= 0) {
        if (vy < -6) {
          events.add('thud');
          for (var i = 0; i < 8; i++) {
            particles.add(Particle(x + (rnd.nextDouble() - 0.5) * 0.6, distance + 0.2, 0.05, (rnd.nextDouble() - 0.5) * 3,
                rnd.nextDouble() * 2, rnd.nextDouble() * 2 + 0.5, 0.45, const Color(0xCCD9C4A0), 0.14));
          }
        }
        y = 0;
        vy = 0;
      }
    }
    slide = max(0, slide - dt);
    grace = max(0, grace - dt);
    chase = max(0, chase - dt);
    stagger = max(0, stagger - dt);
    chaseShow += ((chase > 0 ? 1.0 : 0.0) - chaseShow) * min(1.0, dt * (chase > 0 ? 4 : 1.2));
    comboT += dt;
    if (comboT > 0.9) combo = 0;

    final seg = distance ~/ biomeLength;
    if (seaClosing && seaWarned != seg) {
      seaWarned = seg;
      banners.add(Notice('The sea is closing in!', 'Run!', const Color(0xFF8FD3FF)));
      events.add('water');
    }

    runGiant(dt);
    spawn();

    for (final o in obstacles) {
      if (o.speed > 0 && !o.dead) o.d -= o.speed * slowFactor * dt;
      if (o.dead) o.deadT += dt;
    }

    if (has(Fx.stampede)) {
      for (final o in obstacles) {
        final z = o.d - distance;
        if (!o.dead && z > 0 && z < 14) destroy(o);
      }
    }
    if (has(Fx.dominion)) {
      for (final o in obstacles) {
        if (!o.dead && o.animal && o.d - distance < 30) destroy(o);
      }
    }

    // David's sling.
    slingWait = max(0, slingWait - dt);
    if (slingShots > 0 && slingWait <= 0) {
      Obstacle? target;
      for (final o in obstacles) {
        final z = o.d - distance;
        if (o.dead || z < 3 || z > 32) continue;
        if (stones.any((s) => s.target == o)) continue;
        if (target == null || o.d < target.d) target = o;
      }
      if (target != null) {
        stones.add(Stone(x, y + 1.4, target));
        slingShots--;
        slingWait = 0.3;
        events.add('sling');
      }
    }
    for (final s in stones) {
      s.t += dt * 4;
      if (s.t >= 1) destroy(s.target);
    }
    stones.removeWhere((s) => s.t >= 1);

    collide();
    collect(dt);

    obstacles.removeWhere((o) => o.d - distance < -5 || (o.dead && o.deadT > 0.6));
    pickups.removeWhere((p) => p.taken || p.d - distance < -4);

    meetHelpers();
    runQuest();

    final b = (distance ~/ biomeLength) % biomes.length;
    if (b != lastBiome) {
      lastBiome = b;
      banners.add(Notice(biomes[b].name, biomes[b].verse, const Color(0xFFFFFFFF), 3));
      events.add('newland');
    }
  }

  void collide() {
    for (final o in obstacles) {
      if (o.dead) continue;
      final z = o.d - distance;
      if (!o.passed && z < -0.8) {
        o.passed = true;
        dodges++;
      }
      if (z.abs() > 0.55 || (o.lane - x).abs() > 0.55) continue;
      final side = (o.lane - x).abs() > 0.3;
      final clear =
          flying ||
          switch (o.kind) {
            ObKind.low => y > 0.85,
            ObKind.pit => y > 0.2,
            ObKind.high => sliding,
            ObKind.wall => false,
          };
      if (clear) continue;
      if (untouchable) {
        destroy(o);
        shake = 0.12;
        events.add('smash');
      } else if (grace > 0) {
        continue;
      } else if (shields > 0) {
        shields--;
        destroy(o);
        grace = 1.0;
        shake = 0.2;
        events.add('shield');
      } else if (stumbles && (side || o.kind == ObKind.low)) {
        stumble(o, side: side);
        return;
      } else {
        hit(o);
        return;
      }
    }
  }

  void collect(double dt) {
    final magnet = has(Fx.magnet);
    for (final p in pickups) {
      if (p.taken) continue;
      final z = p.d - distance;
      if (magnet && p.kind == PickKind.manna && z < 16 && z > -1) p.pulled = true;
      if (p.pulled) {
        final k = min(1.0, dt * 9);
        p.lane += (x - p.lane) * k;
        p.d += (distance - p.d) * k;
        p.h += (y + 0.8 - p.h) * k;
      }
      final reach = p.pulled ? 1.2 : 0.75;
      if (z.abs() > reach || (p.lane - x).abs() > 0.55) continue;
      final top = sliding ? 1.0 : 2.0;
      if (p.h < y - 0.6 || p.h > y + top) continue;
      p.taken = true;
      switch (p.kind) {
        case PickKind.manna:
          manna += mannaMult;
          mannaCount++;
          combo++;
          comboT = 0;
          if (meter < 1) meter = min(1.0, meter + 1 / mannaToCharge);
          sparkle(p.lane, p.d, p.h, kGold);
          events.add('manna:${min(combo - 1, 7)}');
        case PickKind.gift:
          final g = gifts[p.gift]!;
          apply(g.power, source: g.name, color: g.color);
          banners.last = Notice(g.name, g.desc, g.color);
          events.add('gift');
        case PickKind.sling:
          slayGiant();
        case PickKind.item:
          final q = quest;
          if (q != null && q.def.item == p.item) q.progress++;
          for (var i = 0; i < 8; i++) {
            sparkle(p.lane, p.d, p.h, const Color(0xFF8FD3FF));
          }
          events.add('item');
      }
    }
  }

  void updateParticles(double dt) {
    for (final p in particles) {
      p.life -= dt;
      p.lane += p.vl * dt;
      p.d += p.vd * dt;
      p.h += p.vh * dt;
      p.vh -= 12 * dt;
      if (p.h < 0) {
        p.h = 0;
        p.vh = 0;
      }
    }
    particles.removeWhere((p) => p.life <= 0);
  }

  // Building the road.
  bool get _clearRoad => flying || has(Fx.part);

  void spawn() {
    if (giant != null) return;
    while (nextRow < distance + zView) {
      makeRow(nextRow);
      var secs = 0.62 + rnd.nextDouble() * 0.48 - min(0.18, distance / 24000);
      if (distance < 150) secs *= 1.4;
      nextRow += max(9.0, baseSpeed * secs);
    }
  }

  String _pick(List<String> list, {bool animals = true}) {
    var l = list;
    if (!animals || has(Fx.dominion)) l = list.where((s) => !animalSprites.contains(s)).toList();
    if (l.isEmpty) return list == biome.walls ? 'rockwall' : 'rock';
    return l[rnd.nextInt(l.length)];
  }

  void mannaLine(int lane, double d, {double h = 0.6, int n = 5}) {
    for (var i = 0; i < n; i++) {
      pickups.add(Pickup(lane.toDouble(), d - 4 + i * 2.2, h, PickKind.manna));
    }
  }

  void mannaArc(int lane, double d) {
    for (var i = 0; i < 5; i++) {
      pickups.add(Pickup(lane.toDouble(), d - 4.4 + i * 2.2, 0.7 + 1.5 * sin(pi * i / 4), PickKind.manna));
    }
  }

  void makeRow(double d) {
    final bio = biomeAt(d);
    final lanes = [-1, 0, 1];
    final free = <int>[];

    if (_clearRoad) {
      final l = lanes[rnd.nextInt(3)];
      mannaLine(l, d, h: flying ? 3.0 : 0.6, n: 6);
      _maybeGift(d, [l == 1 ? 0 : l + 1]);
      return;
    }
    if (has(Fx.rain)) {
      for (final l in lanes) {
        mannaLine(l, d, n: 4);
      }
      return;
    }

    final early = d < 220;
    final roll = rnd.nextDouble();
    int pattern;
    if (early) {
      pattern = roll < 0.75 ? 0 : 8;
    } else if (roll < 0.26) {
      pattern = 0;
    } else if (roll < 0.44) {
      pattern = 1;
    } else if (roll < 0.52) {
      pattern = 2;
    } else if (roll < 0.6 && d > 320) {
      pattern = 3;
    } else if (roll < 0.7 && d > 420) {
      pattern = 4;
    } else if (roll < 0.8) {
      pattern = 5;
    } else if (roll < 0.87 && d > 500 && bio.walls.contains('chariot')) {
      pattern = 6;
    } else if (roll < 0.94) {
      pattern = 7;
    } else {
      pattern = 8;
    }

    void add(int l, ObKind k, [double speed = 0]) {
      final sprite = switch (k) {
        ObKind.low => _pick(bio.low),
        ObKind.high => _pick(bio.high),
        ObKind.wall => speed > 0 ? 'chariot' : _pick(bio.walls.where((s) => s != 'chariot').toList()),
        ObKind.pit => bio.side == 'sea' ? 'puddle' : 'pit',
      };
      obstacles.add(Obstacle(l, d, k, sprite, speed: speed));
    }

    ObKind any() {
      final r = rnd.nextDouble();
      if (r < 0.4) return ObKind.low;
      if (r < 0.62) return ObKind.high;
      return ObKind.wall;
    }

    switch (pattern) {
      case 0:
        final l = lanes[rnd.nextInt(3)];
        add(l, early ? (rnd.nextBool() ? ObKind.low : ObKind.wall) : any());
        free.addAll(lanes.where((e) => e != l));
        mannaLine(free[rnd.nextInt(free.length)], d);
      case 1:
        // Two walls: keep the gap within one lane of the last one.
        final options = lanes.where((l) => (l - lastFree).abs() <= 1).toList();
        final gap = options[rnd.nextInt(options.length)];
        for (final l in lanes) {
          if (l != gap) add(l, ObKind.wall);
        }
        free.add(gap);
        mannaLine(gap, d);
      case 2:
        for (final l in lanes) {
          add(l, ObKind.low);
        }
        mannaArc(lanes[rnd.nextInt(3)], d);
      case 3:
        for (final l in lanes) {
          add(l, ObKind.high);
        }
      case 4:
        final kinds = [ObKind.wall, ObKind.low, ObKind.high]..shuffle(rnd);
        for (var i = 0; i < 3; i++) {
          add(lanes[i], kinds[i]);
          if (kinds[i] != ObKind.wall) free.add(lanes[i]);
        }
      case 5:
        final l = lanes[rnd.nextInt(3)];
        add(l, ObKind.low);
        mannaArc(l, d);
        final w = lanes.where((e) => e != l).toList()[rnd.nextInt(2)];
        add(w, ObKind.wall);
        free.addAll(lanes.where((e) => e != w));
      case 6:
        final l = lanes[rnd.nextInt(3)];
        add(l, ObKind.wall, 10);
        free.addAll(lanes.where((e) => e != l));
        mannaLine(free.first, d);
      case 7:
        final l = lanes[rnd.nextInt(3)];
        add(l, ObKind.pit);
        mannaArc(l, d);
        free.addAll(lanes.where((e) => e != l));
      default:
        var l = lanes[rnd.nextInt(3)];
        for (var i = 0; i < 3; i++) {
          mannaLine(l, d + i * 11, n: 5);
          l = (l + (rnd.nextBool() ? 1 : -1)).clamp(-1, 1);
        }
        free.addAll(lanes);
    }
    if (free.isEmpty) free.addAll(lanes);
    lastFree = free.contains(lastFree) ? lastFree : free[rnd.nextInt(free.length)];
    if (pattern == 1) lastFree = free.first;

    _maybeGift(d, free);
    _maybeQuestItem(d, free);
  }

  void _maybeGift(double d, List<int> free) {
    if (d < nextGift || free.isEmpty) return;
    final g = Gift.values[rnd.nextInt(Gift.values.length)];
    pickups.add(Pickup(free[rnd.nextInt(free.length)].toDouble(), d + 6, 0.9, PickKind.gift, gift: g));
    nextGift = d + 380 + rnd.nextDouble() * 420;
  }

  void _maybeQuestItem(double d, List<int> free) {
    final q = quest;
    if (q == null || q.def.kind != QuestKind.collect || free.isEmpty) return;
    final item = q.def.item;
    if (item == QuestItem.lamb) {
      if (d >= q.lambAt) {
        pickups.add(Pickup(free[rnd.nextInt(free.length)].toDouble(), d + 5, 0.5, PickKind.item, item: item));
        q.lambAt = d + 260;
      }
      return;
    }
    if (rnd.nextDouble() < 0.4) {
      pickups.add(Pickup(free[rnd.nextInt(free.length)].toDouble(), d + 5, 0.8, PickKind.item, item: item));
    }
  }

  void meetHelpers() {
    final m = meet;
    if (m == null) {
      if (distance + 70 >= nextMeet) {
        var i = rnd.nextInt(helpers.length);
        if (i == lastHelper) i = (i + 1) % helpers.length;
        lastHelper = i;
        meet = Meet(helpers[i], distance + 70, rnd.nextBool() ? -1 : 1);
        nextMeet += 650 + rnd.nextDouble() * 600;
      }
      return;
    }
    final z = m.d - distance;
    if (!m.done && z < 4) {
      m.done = true;
      apply(m.helper.power, source: m.helper.name, line: m.helper.line, color: const Color(0xFF9EE6FF));
      events.add('helper');
    }
    if (z < -8) meet = null;
  }

  int _questCounter(QuestKind k) => switch (k) {
    QuestKind.manna => mannaCount,
    QuestKind.jumps => jumps,
    QuestKind.slides => slides,
    QuestKind.dodges => dodges,
    QuestKind.collect => 0,
  };

  void runQuest() {
    final q = quest;
    if (q == null) {
      if (distance >= nextQuest) {
        var i = rnd.nextInt(quests.length);
        if (i == lastQuest) i = (i + 1) % quests.length;
        lastQuest = i;
        final def = quests[i];
        quest = Quest(def, distance + 1400, _questCounter(def.kind), distance + 120 + rnd.nextDouble() * 160);
        banners.add(Notice('${def.giver}: ${def.title}', def.line, const Color(0xFFB9A6FF), 3));
        events.add('quest');
      }
      return;
    }
    if (q.def.kind != QuestKind.collect) q.progress = _questCounter(q.def.kind) - q.base;
    if (q.progress >= q.def.goal) {
      manna += q.def.reward;
      meter = min(1, meter + 0.25);
      banners.add(Notice('Quest complete!', '${q.def.title}: +${q.def.reward} manna', const Color(0xFF7CE38B)));
      events.add('questDone');
      quest = null;
      nextQuest = distance + 350 + rnd.nextDouble() * 400;
    } else if (distance > q.endsAt) {
      banners.add(Notice('Quest faded', q.def.title, const Color(0xFFBBBBBB), 2));
      quest = null;
      nextQuest = distance + 300;
    }
  }

  void runGiant(double dt) {
    var g = giant;
    if (g == null) {
      if (distance >= nextGiant && !flying && !has(Fx.part)) {
        g = giant = Giant();
        obstacles.removeWhere((o) => o.d - distance > 16);
        pickups.removeWhere((p) => p.d - distance > 16 && p.kind != PickKind.manna);
        banners.add(Notice('Goliath!', 'Dodge his spears, then grab a stone.', const Color(0xFFFF8A5A), 3));
        events.add('stomp');
        shake = 0.3;
      }
      return;
    }
    g.t += dt;
    switch (g.phase) {
      case 'enter':
        g.z += (22 - g.z) * min(1.0, dt * 1.6);
        if ((g.t * 1.6).floor() != ((g.t - dt) * 1.6).floor()) {
          events.add('stomp');
          shake = max(shake, 0.15);
        }
        if (g.t > 2.4) {
          g.phase = 'throw';
          g.wait = 0.5;
        }
      case 'throw':
        if (g.warn > 0) {
          g.warn -= dt;
          if (g.warn <= 0) {
            obstacles.add(Obstacle(g.warnLane, distance + g.z - 3, g.warnHigh ? ObKind.high : ObKind.low,
                g.warnHigh ? 'spearHigh' : 'spear',
                speed: 18));
            g.thrown++;
            g.wait = max(0.8, 1.4 - g.thrown * 0.1);
            events.add('spear');
          }
        } else if (g.thrown >= 3) {
          if (!obstacles.any((o) => !o.dead && o.sprite.startsWith('spear'))) {
            g.phase = 'stone';
            pickups.add(Pickup((rnd.nextInt(3) - 1).toDouble(), distance + 24, 0.7, PickKind.sling));
            banners.add(Notice('Grab the stone!', 'One smooth stone is all it takes.', kGold));
          }
        } else {
          g.wait -= dt;
          if (g.wait <= 0) {
            g.warn = 0.75;
            g.warnLane = rnd.nextDouble() < 0.6 ? lane : rnd.nextInt(3) - 1;
            g.warnHigh = rnd.nextDouble() < 0.35;
          }
        }
      case 'stone':
        if (!pickups.any((p) => p.kind == PickKind.sling)) {
          g.phase = 'throw';
          g.thrown = 1;
          g.wait = 0.8;
          banners.add(Notice('Missed it!', 'He has more spears. Try again.', const Color(0xFFFF8A5A)));
        }
      case 'sling':
        g.sling += dt * 1.8;
        if (g.sling >= 1) {
          g.phase = 'fall';
          g.t = 0;
          events.add('giantfall');
          shake = 0.7;
          flash = 0.3;
          flashColor = const Color(0xFFFFFFFF);
        }
      case 'fall':
        g.fall = min(1.0, g.t / 1.3);
        if (g.t > 1.7) {
          manna += 100;
          banners.add(Notice('The giant falls!', '1 Samuel 17:49   +100 manna', kGold, 3));
          events.add('fanfare');
          g.phase = 'gone';
          g.t = 0;
        }
      default:
        g.fade = min(1.0, g.t / 0.8);
        if (g.t > 0.8) {
          giant = null;
          nextRow = distance + 30;
          nextGiant = distance + 3000 + rnd.nextDouble() * 1500;
        }
    }
  }

  void slayGiant() {
    final g = giant;
    if (g == null || g.down) return;
    g.phase = 'sling';
    g.sling = 0;
    g.warn = 0;
    // Mark rather than remove: this can run while collect() walks the list.
    for (final p in pickups) {
      if (p.kind == PickKind.sling) p.taken = true;
    }
    events.add('sling');
  }

  // A simple runner that plays by itself (home screen and demos).
  void think() {
    if (powerReady) usePower();
    final closing = speed * slowFactor;
    Obstacle? next;
    for (final o in obstacles) {
      if (o.dead || o.lane != lane) continue;
      final z = o.d - distance;
      if (z < 0.2 || z > closing * 1.0) continue;
      if (next == null || o.d < next.d) next = o;
    }
    if (flying || untouchable) next = null;

    double firstWall(int l) {
      var best = 999.0;
      for (final o in obstacles) {
        if (o.dead || o.lane != l) continue;
        final z = o.d - distance;
        if (z < -0.6 || z > 40) continue;
        final rel = z * (closing / (closing + o.speed * slowFactor));
        final cost = o.kind == ObKind.wall ? rel : rel + 6;
        if (cost < best) best = cost;
      }
      return best;
    }

    if (next != null) {
      final z = next.d - distance;
      final close = closing + next.speed * slowFactor;
      if (next.kind == ObKind.wall) {
        // Head for the lane whose first wall is furthest away, one step at a time.
        final options = [-1, 0, 1]..sort((a, b) => firstWall(b).compareTo(firstWall(a)));
        final best = options.first;
        if (best != lane && firstWall(best) > firstWall(lane)) {
          final step = lane + (best > lane ? 1 : -1);
          // Don't step into a wall that is about to arrive.
          if (firstWall(step) > 1.2 || step == best) lane = step;
        }
      } else if ((next.kind == ObKind.low || next.kind == ObKind.pit) && z < close * 0.36 && z > close * 0.1) {
        jump();
      } else if (next.kind == ObKind.high && z < close * 0.42) {
        down();
      }
      return;
    }
    // Nothing in the way: drift toward manna and gifts.
    Pickup? want;
    for (final p in pickups) {
      final z = p.d - distance;
      if (p.taken || z < 2 || z > 14) continue;
      if ((p.lane - lane).abs() > 1.1) continue;
      if (want == null || p.d < want.d) want = p;
    }
    if (want != null) {
      final l = want.lane.round();
      if (l != lane && firstWall(l) > 12) lane = l;
    }
  }
}
