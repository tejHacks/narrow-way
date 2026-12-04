import 'package:flutter_test/flutter_test.dart';
import 'package:narrow_way/game/tutorial.dart';

void tick(Tutorial t, double seconds, {bool play = false}) {
  for (var i = 0; i < seconds * 60; i++) {
    if (play && t.waiting) {
      switch (t.lesson) {
        case Lesson.left:
          t.left();
        case Lesson.right:
          t.right();
        case Lesson.jump:
          t.jump();
        case Lesson.slide:
          t.down();
        case Lesson.manna:
          break;
        case Lesson.power:
          t.power();
      }
    }
    t.update(1 / 60);
  }
}

void main() {
  test('a player who makes each move graduates without falling', () {
    final t = Tutorial();
    tick(t, 40, play: true);
    expect(t.finished, isTrue);
    expect(t.tries, 0);
    expect(t.world.over, isFalse);
    expect(t.world.obstacles.where((o) => !o.dead), isEmpty);
  });

  test('the world waits for you: no input, no fall', () {
    final t = Tutorial();
    tick(t, 20);
    expect(t.waiting, isTrue);
    expect(t.lesson, Lesson.left);
    expect(t.world.over, isFalse);
    expect(t.ahead, greaterThan(6));
  });

  test('the wrong move does not count', () {
    final t = Tutorial();
    tick(t, 8);
    expect(t.waiting, isTrue);
    t.right();
    tick(t, 3);
    expect(t.waiting, isTrue);
    expect(t.lesson, Lesson.left);
  });

  test('jumping far too early means a fall, then the lesson again', () {
    final t = Tutorial();
    tick(t, 40, play: true);
    expect(t.finished, isTrue);

    // A fresh run where the player jumps the instant the logs appear.
    final e = Tutorial();
    while (e.lesson != Lesson.jump) {
      tick(e, 1 / 60, play: true);
    }
    while (e.ahead > 25 || e.ahead < 0) {
      tick(e, 1 / 60);
    }
    e.jump();
    tick(e, 3);
    expect(e.tries, 1);
    expect(e.lesson, Lesson.jump);
    tick(e, 30, play: true);
    expect(e.finished, isTrue);
  });
}
