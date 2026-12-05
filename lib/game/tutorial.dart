import 'dart:math';

import 'data.dart';
import 'world.dart';

/// One lesson on the first run.
enum Lesson { left, right, jump, slide, manna, power }

class LessonInfo {
  final String title;
  final String text;
  const LessonInfo(this.title, this.text);
}

const lessons = <Lesson, LessonInfo>{
  Lesson.left: LessonInfo('Swipe left', 'Rock walls ahead. Change lanes to go around them.'),
  Lesson.right: LessonInfo('Swipe right', 'Find the gap and slip through.'),
  Lesson.jump: LessonInfo('Swipe up to jump', 'Leap over logs, rocks and pits.'),
  Lesson.slide: LessonInfo('Swipe down to slide', 'Duck under branches and lines.'),
  Lesson.manna: LessonInfo('Gather the manna', 'Manna fills your power and unlocks new runners.'),
  Lesson.power: LessonInfo('Tap your power', 'Adam names the animals, and they step off the road.'),
};

const _praise = ['Well run!', 'Nice!', 'Mighty!', 'Faithful!', 'Swift!', 'Excellent!'];

/// The guided first run. It drives a real [World] with Adam: each lesson puts
/// one row on the road, time eases to a stop just before it, and the world
/// waits until you make the right move. No widgets here, so it can be tested.
class Tutorial {
  final World world;
  Tutorial({int seed = 11}) : world = World(runnerById('adam'), seed: seed) {
    world.nextRow = 1e9;
    world.nextGift = 1e9;
    world.nextMeet = 1e9;
    world.nextQuest = 1e9;
    world.nextGiant = 1e9;
    world.stumbles = false; // no army while you're learning
    world.chase = 0;
    world.chaseShow = 0;
    _gap = 1.6; // a short run-up before the first lesson
  }

  int index = 0;
  bool finished = false;
  int tries = 0;

  /// Feedback after a lesson ("Nice!") or a fall ("Try again").
  String? toast;
  double toastT = 0;
  bool toastGood = true;

  double _gap = 0;
  bool _active = false;
  double _rowD = 0;
  int _jumps0 = 0;
  int _slides0 = 0;
  double _scale = 1;

  Lesson get lesson => Lesson.values[min(index, Lesson.values.length - 1)];
  LessonInfo get info => lessons[lesson]!;
  int get total => Lesson.values.length;

  /// Distance from the runner to this lesson's row.
  double get ahead => _rowD - world.distance;

  /// How close to the row time stops, in cubits.
  double get _freezeAt => lesson == Lesson.power ? 11 : 6.5;

  /// The move this lesson asks for has been made.
  bool get done => switch (lesson) {
    Lesson.left => world.lane == -1,
    Lesson.right => world.lane == 0,
    Lesson.jump => world.jumps > _jumps0,
    Lesson.slide => world.slides > _slides0,
    Lesson.manna => true,
    Lesson.power => world.has(Fx.dominion),
  };

  /// True while the world is held still, waiting for the player.
  bool get waiting => _active && !done && _scale < 0.2;

  /// 0 = frozen, 1 = normal speed.
  double get timeScale => _scale;

  // Input, passed straight to the world.
  void left() => world.left();
  void right() => world.right();
  void jump() => world.jump();
  void down() => world.down();
  void power() => world.usePower();

  void update(double dt) {
    toastT = max(0, toastT - dt);

    if (world.over) {
      _retry();
      return;
    }
    if (finished || !_active) {
      _scale = 1;
      world.update(dt);
      if (!finished) {
        _gap -= dt;
        if (_gap <= 0) _start();
      }
      _tidy();
      return;
    }

    // Ease to a stop as the row comes close, unless the move has been made.
    final target = done ? 1.0 : ((ahead - _freezeAt) / 3).clamp(0.0, 1.0);
    _scale = done ? 1 : target;
    world.update(dt * _scale);
    _tidy();

    if (!world.over && ahead < -1.5) _pass();
  }

  void _start() {
    _active = true;
    _rowD = world.distance + 30;
    _jumps0 = world.jumps;
    _slides0 = world.slides;
    final d = _rowD;
    switch (lesson) {
      case Lesson.left:
        _row(d, [0, 1], ObKind.wall, 'rockwall');
        world.mannaLine(-1, d, n: 4);
      case Lesson.right:
        _row(d, [-1, 1], ObKind.wall, 'rockwall');
        world.mannaLine(0, d, n: 4);
      case Lesson.jump:
        _row(d, [-1, 0, 1], ObKind.low, 'log');
        world.mannaArc(world.lane, d);
      case Lesson.slide:
        _row(d, [-1, 0, 1], ObKind.high, 'branch');
      case Lesson.manna:
        for (var i = 0; i < 14; i++) {
          world.pickups.add(Pickup(world.lane.toDouble(), d - 24 + i * 1.8, 0.6 + 0.9 * sin(i / 13 * pi), PickKind.manna));
        }
      case Lesson.power:
        world.meter = 1;
        _row(d, [-1, 0, 1], ObKind.wall, 'lion');
    }
  }

  void _row(double d, List<int> lanes, ObKind kind, String sprite) {
    for (final l in lanes) {
      world.obstacles.add(Obstacle(l, d, kind, sprite));
    }
  }

  void _pass() {
    _active = false;
    if (lesson == Lesson.manna) {
      world.meter = 1;
      _say('Your power is full!');
    } else {
      _say(_praise[index % _praise.length]);
    }
    index++;
    world.events.add('lesson');
    if (index >= Lesson.values.length) {
      finished = true;
      index = Lesson.values.length - 1;
      world.events.add('graduated');
    } else {
      _gap = 0.7;
    }
  }

  void _retry() {
    tries++;
    world.rise();
    world.grace = 0;
    world.obstacles.clear();
    world.pickups.clear();
    _active = false;
    _gap = 0.9;
    _say('Try again', good: false);
  }

  void _say(String text, {bool good = true}) {
    toast = text;
    toastT = 1.3;
    toastGood = good;
  }

  void _tidy() => world.banners.clear();
}
