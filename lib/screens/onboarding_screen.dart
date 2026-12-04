import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../game/data.dart';
import '../game/painter.dart';
import '../game/tutorial.dart';
import '../game/world.dart';
import '../store.dart';
import '../ui.dart';
import 'home_screen.dart';

enum _Stage { intro, run, ready }

class _Frame extends ChangeNotifier {
  void tick() => notifyListeners();
}

/// First launch: a title card, a guided run that waits for each move, and a
/// short "you're ready". [replay] is true when opened from the home screen.
class OnboardingScreen extends StatefulWidget {
  final bool replay;
  const OnboardingScreen({super.key, this.replay = false});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  /// Dev switch for screenshots: --dart-define=ONBOARD=run or ready.
  static const _devStage = String.fromEnvironment('ONBOARD');
  _Stage stage = switch (_devStage) {
    'run' => _Stage.run,
    'ready' => _Stage.ready,
    _ => _Stage.intro,
  };
  late World demo = _demo();
  late Tutorial tut = Tutorial();
  late final Ticker ticker;
  late final AnimationController enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..forward();
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();
  final frame = _Frame();
  final focus = FocusNode();
  Duration last = Duration.zero;
  double finishedFor = 0;
  Offset? panStart;
  bool panUsed = false;

  World get world => stage == _Stage.run ? tut.world : demo;

  @override
  void initState() {
    super.initState();
    ticker = createTicker(_tick)..start();
  }

  World _demo() {
    final w = World(runnerById('adam'), seed: 5, autopilot: true);
    w.nextMeet = 1e9;
    w.nextQuest = 1e9;
    return w;
  }

  @override
  void dispose() {
    ticker.dispose();
    enter.dispose();
    pulse.dispose();
    focus.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    final dt = last == Duration.zero ? 0.0 : (now - last).inMicroseconds / 1e6;
    last = now;
    if (stage == _Stage.run) {
      tut.update(dt);
      for (final e in tut.world.events) {
        switch (e) {
          case 'lesson' || 'power':
            HapticFeedback.mediumImpact();
          case 'over':
            HapticFeedback.heavyImpact();
          case 'jump' || 'slide':
            HapticFeedback.selectionClick();
        }
      }
      tut.world.events.clear();
      if (tut.finished) {
        finishedFor += dt;
        if (finishedFor > 1.4) _to(_Stage.ready);
      }
    } else {
      demo.update(dt);
      demo.events.clear();
      demo.banners.clear();
      if (demo.over) demo = _demo();
    }
    frame.tick();
  }

  void _to(_Stage s) {
    if (stage == s) return;
    setState(() {
      stage = s;
      if (s == _Stage.run) {
        tut = Tutorial();
        finishedFor = 0;
      }
      if (s == _Stage.ready) demo = _demo();
    });
    enter.forward(from: 0);
    focus.requestFocus();
  }

  void _finish() {
    Store.i.finishOnboarding();
    if (widget.replay) {
      Navigator.pop(context);
      return;
    }
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => const HomeScreen(),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ),
    );
  }

  // Input.
  void _swipe(Offset d) {
    if (stage != _Stage.run) return;
    if (d.dx.abs() > d.dy.abs()) {
      d.dx > 0 ? tut.right() : tut.left();
    } else {
      d.dy < 0 ? tut.jump() : tut.down();
    }
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent || stage != _Stage.run) return KeyEventResult.ignored;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        _swipe(const Offset(-1, 0));
      case LogicalKeyboardKey.arrowRight:
        _swipe(const Offset(1, 0));
      case LogicalKeyboardKey.arrowUp:
        _swipe(const Offset(0, -1));
      case LogicalKeyboardKey.arrowDown:
        _swipe(const Offset(0, 1));
      case LogicalKeyboardKey.space:
        tut.power();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: night,
      body: Focus(
        focusNode: focus,
        autofocus: true,
        onKeyEvent: _key,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) {
            panStart = d.localPosition;
            panUsed = false;
          },
          onPanUpdate: (d) {
            if (panUsed || panStart == null) return;
            final delta = d.localPosition - panStart!;
            if (delta.distance > 22) {
              panUsed = true;
              _swipe(delta);
            }
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(child: CustomPaint(painter: GamePainter(world, frame))),
              ),
              Positioned.fill(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 450),
                  child: KeyedSubtree(
                    key: ValueKey(stage),
                    child: switch (stage) {
                      _Stage.intro => _intro(pad),
                      _Stage.run => AnimatedBuilder(animation: frame, builder: (_, _) => _run(pad)),
                      _Stage.ready => _ready(pad),
                    },
                  ),
                ),
              ),
              Positioned(
                top: pad.top + 6,
                right: 8,
                child: TextButton(
                  onPressed: _finish,
                  child: Text(
                    widget.replay ? 'CLOSE' : 'SKIP',
                    style: const TextStyle(color: faint, fontWeight: FontWeight.w900, letterSpacing: 1.2, shadows: _glow),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Fades and lifts a child in, in turn with the others.
  Widget _rise(int i, Widget child) {
    final a = CurvedAnimation(
      parent: enter,
      curve: Interval(min(0.9, i * 0.12), min(1.0, i * 0.12 + 0.45), curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: a,
      builder: (_, c) => Opacity(
        opacity: a.value,
        child: Transform.translate(offset: Offset(0, 24 * (1 - a.value)), child: c),
      ),
      child: child,
    );
  }

  // Stage 1: the title card.
  Widget _intro(EdgeInsets pad) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xDD120D22), Color(0x55120D22), Color(0x22120D22), Color(0xE6120D22), Color(0xFA120D22)],
          stops: [0, 0.32, 0.48, 0.66, 1],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, pad.top + 56, 24, pad.bottom + 20),
        // Fills tall screens; scrolls on short ones instead of overflowing.
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    _rise(
                      0,
                      Text(
                        'NARROW',
                        style: display(56, color: gold).copyWith(letterSpacing: 8, shadows: _glow),
                      ),
                    ),
                    _rise(1, Text('WAY', style: display(56).copyWith(letterSpacing: 14, shadows: _glow))),
                    const SizedBox(height: 14),
                    _rise(
                      2,
                      const Text(
                        '"Because strait is the gate, and narrow is the way, which leadeth unto life, and few there be that find it."',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: cream,
                          fontSize: 15,
                          height: 1.4,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w600,
                          shadows: _glow,
                        ),
                      ),
                    ),
                    _rise(
                      2,
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'Matthew 7:14',
                          style: TextStyle(color: faint, fontSize: 12, fontWeight: FontWeight.w800, shadows: _glow),
                        ),
                      ),
                    ),
                    const Spacer(),
                    _rise(3, _promise(_faces(), 'Run as 34 heroes of faith', 'From Adam in the garden to Paul on the road.')),
                    _rise(
                      4,
                      _promise(
                        const GiftIcon(Gift.chariot, size: 46),
                        'Catch gifts from heaven',
                        'Hand of God, Chariot of God, Wings of the Spirit.',
                      ),
                    ),
                    _rise(5, _promise(const MannaIcon(size: 40), 'Gather manna', 'It charges your power and unlocks new runners.')),
                    const SizedBox(height: 16),
                    _rise(6, BigButton('LEARN TO RUN', height: 64, onTap: () => _to(_Stage.run))),
                    const SizedBox(height: 8),
                    _rise(
                      7,
                      const Text(
                        'About a minute. The road waits for you.',
                        style: TextStyle(color: faint, fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _faces() {
    final looks = [runnerById('moses').look, runnerById('esther').look, runnerById('adam').look];
    return SizedBox(
      width: 64,
      height: 46,
      child: Stack(
        children: [
          for (var i = 0; i < looks.length; i++)
            Positioned(
              left: i * 10.0,
              top: i.isEven ? 4 : 0,
              child: Portrait(looks[i], size: 36, ring: i == 2 ? gold : null),
            ),
        ],
      ),
    );
  }

  Widget _promise(Widget icon, String title, String text) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
    decoration: BoxDecoration(
      color: const Color(0xB3231A3D),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF3A2E5E), width: 1.5),
    ),
    child: Row(
      children: [
        SizedBox(width: 56, child: Center(child: icon)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: display(17)),
              const SizedBox(height: 2),
              Text(text, style: const TextStyle(color: faint, fontSize: 12.5, height: 1.3)),
            ],
          ),
        ),
      ],
    ),
  );

  // Stage 2: the guided run.
  Widget _run(EdgeInsets pad) {
    final t = tut;
    final waiting = t.waiting;
    final p = pulse.value;
    return Stack(
      children: [
        // Progress.
        Positioned(
          top: pad.top + 18,
          left: 20,
          child: Row(
            children: [
              for (var i = 0; i < t.total; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.only(right: 6),
                  width: i == t.index && !t.finished ? 26 : 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: i < t.index || t.finished ? gold : (i == t.index ? cream : const Color(0x66FFFFFF)),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
            ],
          ),
        ),
        // What to do.
        if (!t.finished)
          Positioned(
            top: pad.top + 64,
            left: 24,
            right: 24,
            child: IgnorePointer(
              child: Transform.scale(
                scale: waiting ? 1 + 0.03 * sin(p * pi * 2) : 1,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                  decoration: BoxDecoration(
                    color: const Color(0xC0120D22),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: waiting ? gold : const Color(0x553A2E5E), width: 2),
                    boxShadow: waiting ? [BoxShadow(color: gold.withValues(alpha: 0.35), blurRadius: 24)] : null,
                  ),
                  child: Column(
                    children: [
                      Text(
                        t.info.title,
                        textAlign: TextAlign.center,
                        style: display(26, color: waiting ? gold : cream),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t.info.text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: cream, fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.3),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        // The finger that shows the swipe.
        if (waiting && t.lesson != Lesson.power && t.lesson != Lesson.manna)
          Positioned.fill(child: IgnorePointer(child: _finger(t.lesson, p))),
        // Feedback.
        if (t.toast != null && t.toastT > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: Align(
                alignment: const Alignment(0, -0.05),
                child: Transform.scale(
                  scale: 0.8 + 0.3 * Curves.elasticOut.transform((1.3 - t.toastT).clamp(0.0, 0.6) / 0.6),
                  child: Opacity(
                    opacity: (t.toastT / 0.3).clamp(0.0, 1.0),
                    child: Text(
                      t.toast!,
                      style: display(40, color: t.toastGood ? gold : const Color(0xFFFF8A7A)).copyWith(shadows: _glow),
                    ),
                  ),
                ),
              ),
            ),
          ),
        // Power button, once it matters.
        if (t.index >= Lesson.manna.index) Positioned(right: 16, bottom: pad.bottom + 20, child: _powerButton(t, p)),
      ],
    );
  }

  Widget _finger(Lesson l, double p) {
    final dir = switch (l) {
      Lesson.left => const Offset(-1, 0),
      Lesson.right => const Offset(1, 0),
      Lesson.jump => const Offset(0, -1),
      _ => const Offset(0, 1),
    };
    final arrow = switch (l) {
      Lesson.left => Icons.keyboard_double_arrow_left_rounded,
      Lesson.right => Icons.keyboard_double_arrow_right_rounded,
      Lesson.jump => Icons.keyboard_double_arrow_up_rounded,
      _ => Icons.keyboard_double_arrow_down_rounded,
    };
    final move = Curves.easeInOut.transform((p / 0.75).clamp(0.0, 1.0));
    final fade = p < 0.75 ? 1.0 : 1 - (p - 0.75) / 0.25;
    return Align(
      alignment: const Alignment(0, 0.42),
      child: SizedBox(
        width: 220,
        height: 220,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: dir * 64,
              child: Icon(arrow, size: 64, color: gold.withValues(alpha: 0.5 + 0.5 * fade)),
            ),
            Transform.translate(
              offset: dir * (-50 + 100 * move),
              child: Opacity(
                opacity: fade,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0x55FFF4DC),
                    shape: BoxShape.circle,
                    border: Border.all(color: cream, width: 3),
                    boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 10)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _powerButton(Tutorial t, double p) {
    final w = t.world;
    final ready = w.powerReady;
    final ask = t.lesson == Lesson.power && !t.finished;
    return GestureDetector(
      onTap: t.power,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ask && ready)
            Transform.translate(
              offset: Offset(0, -6 * sin(p * pi * 2).abs()),
              child: const Icon(Icons.touch_app_rounded, color: gold, size: 40, shadows: _glow),
            ),
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: ready
                  ? [BoxShadow(color: gold.withValues(alpha: 0.3 + 0.3 * sin(p * pi * 2).abs()), blurRadius: 22, spreadRadius: 2)]
                  : null,
            ),
            child: CustomPaint(
              painter: _Ring(w.meter),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Portrait(w.runner.look, size: 62, dim: !ready),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: ready ? gold : const Color(0x77000000), borderRadius: BorderRadius.circular(10)),
            child: Text(
              ready ? 'TAP: ${w.runner.power.name}' : w.runner.power.name,
              style: TextStyle(color: ready ? ink : cream, fontSize: 11, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  // Stage 3: ready.
  Widget _ready(EdgeInsets pad) {
    final adam = runnerById('adam');
    return Container(
      color: const Color(0xB30C0818),
      alignment: Alignment.center,
      padding: EdgeInsets.fromLTRB(22, pad.top + 40, 22, pad.bottom + 20),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFF3A2E5E), width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _rise(0, Portrait(adam.look, size: 88, ring: gold)),
              const SizedBox(height: 12),
              _rise(1, Text("You're ready!", style: display(32, color: gold))),
              const SizedBox(height: 4),
              _rise(
                1,
                const Text(
                  'Adam runs first. Everyone else is waiting\nin the Hall of Faith.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: faint, fontSize: 14, fontWeight: FontWeight.w600, height: 1.35),
                ),
              ),
              const SizedBox(height: 16),
              _rise(2, _tip(const GiftIcon(Gift.hand, size: 40), 'Gifts', 'Glowing gifts lie on the road. Run into them.')),
              _rise(
                3,
                _tip(
                  Portrait(runnerById('abraham').look, size: 40),
                  'Helpers',
                  'Abraham, Rahab, the Good Samaritan and others meet you on the way.',
                ),
              ),
              _rise(
                4,
                _tip(
                  const Icon(Icons.auto_stories_rounded, color: Color(0xFFB9A6FF), size: 34),
                  'Side quests',
                  'Find the lost sheep, gather the baskets, bring water for the camels.',
                ),
              ),
              const SizedBox(height: 14),
              _rise(
                5,
                const Text(
                  '"Let us run with patience the race that is set before us."\nHebrews 12:1',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: faint, fontSize: 12.5, fontStyle: FontStyle.italic, height: 1.4),
                ),
              ),
              const SizedBox(height: 16),
              _rise(6, BigButton(widget.replay ? 'BACK TO THE ROAD' : 'START RUNNING', height: 60, onTap: _finish)),
              if (!widget.replay) ...[
                const SizedBox(height: 4),
                _rise(
                  7,
                  TextButton(
                    onPressed: () => _to(_Stage.run),
                    child: const Text(
                      'Practise again',
                      style: TextStyle(color: faint, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tip(Widget icon, String title, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        SizedBox(width: 48, child: Center(child: icon)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: display(16)),
              const SizedBox(height: 1),
              Text(text, style: const TextStyle(color: faint, fontSize: 12.5, height: 1.3)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Ring extends CustomPainter {
  final double v;
  _Ring(this.v);
  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2;
    final ctr = Offset(r, r);
    c.drawCircle(ctr, r - 4, Paint()..color = const Color(0x88000000));
    c.drawArc(
      Rect.fromCircle(center: ctr, radius: r - 4),
      -pi / 2,
      pi * 2 * v,
      false,
      Paint()
        ..color = v >= 1 ? gold : const Color(0xFFFFE9A8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _Ring o) => o.v != v;
}

const _glow = [Shadow(blurRadius: 14, color: Color(0xCC000000))];
