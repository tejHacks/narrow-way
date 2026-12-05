import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../audio.dart';
import '../game/data.dart';
import '../game/painter.dart';
import '../game/world.dart';
import '../store.dart';
import '../ui.dart';

/// Dev switches for screenshots: --dart-define=DEMO=1 and friends.
class Dev {
  static const demo = bool.fromEnvironment('DEMO');
  static const at = int.fromEnvironment('AT');
  static const fx = String.fromEnvironment('FX');
  static const meet = int.fromEnvironment('MEET', defaultValue: -1);
  static const quest = int.fromEnvironment('QUEST', defaultValue: -1);
  static const overAt = int.fromEnvironment('OVER_AT');
  static const seed = int.fromEnvironment('SEED');
}

const fellNames = {
  'rock': 'a rock',
  'rubble': 'rubble',
  'log': 'a log',
  'thorns': 'thorns',
  'serpent': 'a serpent',
  'jars': 'clay jars',
  'coral': 'coral',
  'shells': 'seaweed',
  'sheep': 'a sheep',
  'nets': 'fishing nets',
  'branch': 'a branch',
  'tentline': 'a washing line',
  'wave': 'a wave',
  'banner': 'a banner',
  'arch': 'an arch',
  'netline': 'a fishing net',
  'wall': 'the walls of Jericho',
  'rockwall': 'a rock wall',
  'cart': 'an ox cart',
  'stall': 'a market stall',
  'tent': 'a tent',
  'camel': 'a camel',
  'lion': 'a lion',
  'boat': 'a boat',
  'chariot': "Pharaoh's chariot",
  'pit': 'a pit',
  'puddle': 'deep water',
  'army': "Pharaoh's army",
  'spear': "Goliath's spear",
  'spearHigh': "Goliath's spear",
};

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _Frame extends ChangeNotifier {
  void tick() => notifyListeners();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late World world;
  late final Ticker ticker;
  final frame = _Frame();
  Duration last = Duration.zero;
  bool paused = false;
  bool banked = false;
  bool record = false;
  double overFor = 0;
  Offset? panStart;
  bool panUsed = false;
  final focus = FocusNode();

  @override
  void initState() {
    super.initState();
    world = _newWorld();
    ticker = createTicker(_tick)..start();
  }

  World _newWorld() {
    final w = World(Store.i.runner, seed: Dev.seed == 0 ? null : Dev.seed, autopilot: Dev.demo);
    if (Dev.at > 0) {
      w.distance = Dev.at.toDouble();
      w.score = Dev.at.toDouble();
      w.nextRow = Dev.at + 30;
      w.nextGift = Dev.at + 120;
      w.nextMeet = Dev.at + 400;
      w.nextQuest = Dev.at + 100;
      w.lastBiome = (Dev.at ~/ biomeLength) % biomes.length;
    }
    if (Dev.meet >= 0) {
      w.meet = Meet(helpers[Dev.meet], w.distance + 30, 1);
      w.nextMeet = w.distance + 900;
    }
    if (Dev.quest >= 0) w.nextQuest = 1e9;
    if (Dev.quest >= 0) {
      final q = quests[Dev.quest];
      w.quest = Quest(q, w.distance + 1400, 0, w.distance + 40);
    }
    if (Dev.fx.isNotEmpty) {
      if (Dev.fx == 'power') {
        w.meter = 1;
      } else {
        final g = Gift.values.where((g) => g.name == Dev.fx);
        if (g.isNotEmpty) {
          final info = gifts[g.first]!;
          w.apply(info.power, source: info.name, color: info.color);
          w.banners.last = Notice(info.name, info.desc, info.color);
        } else {
          final r = runners.firstWhere((r) => r.id == Dev.fx);
          w.apply(r.power, source: r.name, own: true);
        }
      }
    }
    return w;
  }

  void _tick(Duration now) {
    final dt = last == Duration.zero ? 0.0 : (now - last).inMicroseconds / 1e6;
    last = now;
    if (paused) return;
    world.update(dt);
    if (Dev.overAt > 0 && !world.over && world.distance > Dev.overAt && world.rises == 0) {
      final o = world.obstacles.firstWhere((o) => !o.dead, orElse: () => Obstacle(0, world.distance, ObKind.wall, 'chariot'));
      world.hit(o);
    }
    for (final e in world.events) {
      _sound(e);
      switch (e) {
        case 'gift' || 'power' || 'helper' || 'questDone' || 'rise':
          HapticFeedback.mediumImpact();
        case 'over':
          HapticFeedback.heavyImpact();
        case 'smash' || 'shield':
          HapticFeedback.lightImpact();
      }
    }
    world.events.clear();
    final a = Audio.i;
    a.musicRate((0.96 + world.speed / 28 * 0.1).clamp(0.96, 1.12));
    a.musicVolume(paused ? 0.15 : (world.over ? 0.25 : 0.55));
    if (world.over) {
      overFor += dt;
    } else {
      overFor = 0;
    }
    frame.tick();
  }

  void _sound(String e) {
    final a = Audio.i;
    if (e.startsWith('manna:')) {
      a.play('ding${e.substring(6)}', volume: 0.45);
      return;
    }
    if (e.startsWith('fx:')) {
      final parts = e.split(':');
      final fx = parts[1], style = parts[2];
      final name = switch (style) {
        'trumpet' || 'torch' => 'shofar',
        'thunder' => 'thunder',
        'lions' => 'roar',
        'fish' => 'water',
        _ => switch (fx) {
          'part' => 'water',
          'stampede' => 'roar',
          'ride' || 'chariot' => 'hooves',
          'revive' || 'refill' => 'rise',
          _ => 'choir',
        },
      };
      a.play(name, volume: 0.8);
      if (fx == 'chariot') a.play('choir', volume: 0.6);
      return;
    }
    switch (e) {
      case 'jump':
        a.play('jump', volume: 0.5);
      case 'slide':
        a.play('slide', volume: 0.5);
      case 'thud':
        a.play('land', volume: 0.4);
      case 'stumble':
        a.play('stumble');
      case 'chase':
        a.play('hooves', volume: 0.9);
      case 'over':
        a.play('crash');
      case 'smash':
        a.play('smash', volume: 0.7);
      case 'shield':
        a.play('clang', volume: 0.7);
      case 'gift':
        a.play('gift', volume: 0.8);
      case 'helper' || 'quest' || 'newland':
        a.play('harp', volume: 0.6);
      case 'questDone' || 'fanfare':
        a.play('fanfare', volume: 0.8);
      case 'rise':
        a.play('rise');
      case 'sling':
        a.play('sling');
      case 'spear':
        a.play('spear');
      case 'stomp':
        a.play('stomp');
      case 'giantfall':
        a.play('giantfall');
      case 'water':
        a.play('water');
      case 'item':
        a.play('ding7', volume: 0.5);
    }
  }

  @override
  void dispose() {
    Audio.i
      ..musicRate(1)
      ..musicVolume(0.55);
    ticker.dispose();
    focus.dispose();
    _bank();
    super.dispose();
  }

  void _bank() {
    if (banked) return;
    banked = true;
    record = Store.i.endRun(score: world.score.floor(), earned: world.manna, distance: world.distance.floor());
  }

  int get riseCost => 100 * pow(2, world.rises).toInt();

  void _rise() {
    final cost = riseCost;
    final have = world.manna + Store.i.manna;
    if (have < cost) return;
    if (world.manna >= cost) {
      world.manna -= cost;
    } else {
      Store.i.spend(cost - world.manna);
      world.manna = 0;
    }
    world.rise();
    HapticFeedback.mediumImpact();
  }

  void _again() {
    _bank();
    setState(() {
      world = _newWorld();
      banked = false;
      record = false;
      overFor = 0;
      paused = false;
    });
  }

  // Swipes.
  void _swipe(Offset d) {
    if (paused || world.over) return;
    if (d.dx.abs() > d.dy.abs()) {
      d.dx > 0 ? world.right() : world.left();
    } else {
      d.dy < 0 ? world.jump() : world.down();
    }
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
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
        world.usePower();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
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
                child: AnimatedBuilder(animation: frame, builder: (context, _) => _hud(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hud(BuildContext context) {
    final w = world;
    final pad = MediaQuery.paddingOf(context);
    final banner = w.banners.isEmpty ? null : w.banners.last;
    return Stack(
      children: [
        // Score and manna.
        Positioned(
          top: pad.top + 8,
          left: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${w.score.floor()}',
                style: display(34).copyWith(shadows: const [Shadow(blurRadius: 8, color: Color(0x88000000))]),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  MannaPill(w.manna),
                  const SizedBox(width: 6),
                  if (w.combo >= 5)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        '${w.combo} streak!',
                        style: TextStyle(
                          color: gold,
                          fontSize: 14.0 + min(w.combo, 30) * 0.2,
                          fontWeight: FontWeight.w900,
                          shadows: const [Shadow(blurRadius: 6, color: Color(0xCC000000))],
                        ),
                      ),
                    ),
                  if (w.mannaMult > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: const Color(0xFF7CE38B), borderRadius: BorderRadius.circular(12)),
                      child: Text(
                        '×${w.mannaMult}',
                        style: const TextStyle(color: ink, fontWeight: FontWeight.w900),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${w.distance.floor()} cubits',
                style: const TextStyle(
                  color: cream,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(blurRadius: 6, color: Color(0xAA000000))],
                ),
              ),
              const SizedBox(height: 8),
              for (final e in w.effects) _effectChip(e),
              if (w.shields > 0) _chip('Shield ×${w.shields}', 1, const Color(0xFFF2C14E)),
              if (w.slingShots > 0) _chip('Sling ×${w.slingShots}', 1, const Color(0xFFB9B4AA)),
              if (w.revives > 0) _chip('Mercy: rise once', 1, const Color(0xFF7CE38B)),
            ],
          ),
        ),
        // Pause.
        Positioned(
          top: pad.top + 8,
          right: 12,
          child: IconButton(
            onPressed: w.over ? null : () => setState(() => paused = true),
            icon: const Icon(Icons.pause_rounded, color: cream, size: 30),
            style: IconButton.styleFrom(backgroundColor: const Color(0x55000000)),
          ),
        ),
        // Side quest.
        if (w.quest != null) Positioned(top: pad.top + 64, right: 12, child: _questCard(w.quest!)),
        // Notice.
        if (banner != null && !w.over)
          Positioned(
            top: pad.top + 150,
            left: 24,
            right: 24,
            child: IgnorePointer(child: _banner(banner)),
          ),
        // First-run hint.
        if (w.time < 3.2 && !w.over && Dev.fx.isEmpty)
          Positioned(
            bottom: pad.bottom + 150,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Opacity(
                opacity: (3.2 - w.time).clamp(0.0, 1.0),
                child: const Column(
                  children: [
                    Text(
                      'Swipe to run',
                      style: TextStyle(
                        color: cream,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        shadows: [Shadow(blurRadius: 8, color: Color(0xAA000000))],
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '← → change lane   ↑ jump   ↓ slide',
                      style: TextStyle(
                        color: cream,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        shadows: [Shadow(blurRadius: 8, color: Color(0xAA000000))],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        // Power.
        if (!w.over) Positioned(right: 16, bottom: pad.bottom + 20, child: _powerButton(w)),
        if (paused) _pauseSheet(),
        if (w.over && overFor > 0.7) _overSheet(),
      ],
    );
  }

  Widget _chip(String label, double frac, Color color) => Container(
    margin: const EdgeInsets.only(bottom: 5),
    width: 150,
    padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
    decoration: BoxDecoration(color: const Color(0x77000000), borderRadius: BorderRadius.circular(10)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: cream, fontSize: 12, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: frac, minHeight: 4, color: color, backgroundColor: const Color(0x33FFFFFF)),
        ),
      ],
    ),
  );

  Widget _effectChip(Effect e) {
    final color = switch (e.fx) {
      Fx.chariot => const Color(0xFFFF7A2F),
      Fx.fly => const Color(0xFFFFFFFF),
      Fx.blessing => const Color(0xFF7CE38B),
      Fx.slowmo => const Color(0xFFB9A6FF),
      Fx.part || Fx.rain => const Color(0xFF8FD3FF),
      _ => gold,
    };
    return _chip(e.name, (e.t / e.total).clamp(0.0, 1.0), color);
  }

  Widget _questCard(Quest q) {
    final goal = q.def.goal;
    return Container(
      width: 170,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xCC231A3D),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFB9A6FF), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'SIDE QUEST',
            style: TextStyle(color: Color(0xFFB9A6FF), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2),
          ),
          const SizedBox(height: 2),
          Text(
            q.def.title,
            style: const TextStyle(color: cream, fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: (q.progress / goal).clamp(0.0, 1.0),
                    minHeight: 5,
                    color: const Color(0xFFB9A6FF),
                    backgroundColor: const Color(0x33FFFFFF),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${min(q.progress, goal)}/$goal',
                style: const TextStyle(color: cream, fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _banner(Notice b) {
    final age = b.total - b.t;
    final a = min(1.0, min(age / 0.25, b.t / 0.4));
    final double slide = (1 - min(1.0, age / 0.25)) * -20.0;
    return Opacity(
      opacity: a.clamp(0.0, 1.0).toDouble(),
      child: Transform.translate(
        offset: Offset(0, slide),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(color: const Color(0xB0120D22), borderRadius: BorderRadius.circular(18)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                b.title,
                textAlign: TextAlign.center,
                style: display(24, color: b.color).copyWith(shadows: const [Shadow(blurRadius: 10, color: Color(0xCC000000))]),
              ),
              const SizedBox(height: 4),
              Text(
                b.text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: cream,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(blurRadius: 8, color: Color(0xCC000000))],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _powerButton(World w) {
    final p = w.runner.power;
    return GestureDetector(
      onTap: w.usePower,
      child: Column(
        children: [
          SizedBox(
            width: 78,
            height: 78,
            child: CustomPaint(
              painter: _MeterPainter(w.meter, w.time),
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: Portrait(w.runner.look, size: 60, dim: !w.powerReady),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: w.powerReady ? gold : const Color(0x77000000), borderRadius: BorderRadius.circular(10)),
            child: Text(
              w.powerReady ? 'TAP: ${p.name}' : p.name,
              style: TextStyle(color: w.powerReady ? ink : cream, fontSize: 11, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pauseSheet() => Positioned.fill(
    child: Container(
      color: const Color(0xAA0C0818),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Paused', style: display(40)),
          const SizedBox(height: 8),
          const Text(
            'Be still, and know.',
            style: TextStyle(color: faint, fontSize: 15, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 28),
          BigButton('KEEP RUNNING', onTap: () => setState(() => paused = false)),
          const SizedBox(height: 12),
          BigButton(
            'HOME',
            color: const Color(0xFF3A2E5E),
            shade: const Color(0xFF241B3D),
            text: cream,
            height: 50,
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    ),
  );

  Widget _overSheet() {
    final w = world;
    final cost = riseCost;
    final canRise = w.manna + Store.i.manna >= cost && w.rises < 3;
    final best = max(Store.i.best, w.score.floor());
    final isBest = w.score.floor() >= best && w.score > Store.i.best;
    final verse = raceVerses[(Store.i.runs + w.rises) % raceVerses.length];
    return Positioned.fill(
      child: Container(
        color: const Color(0xB30C0818),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFF3A2E5E), width: 2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Portrait(w.runner.look, size: 84, ring: gold),
              const SizedBox(height: 12),
              Text(isBest ? 'New best!' : 'You fell', style: display(32, color: isBest ? gold : cream)),
              const SizedBox(height: 4),
              Text(
                '${w.runner.name} ran into ${fellNames[w.fellTo] ?? 'trouble'}.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: faint, fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [_stat('${w.score.floor()}', 'score'), _stat('${w.distance.floor()}', 'cubits'), _stat('${w.manna}', 'manna')],
              ),
              const SizedBox(height: 6),
              Text(
                'Best $best',
                style: const TextStyle(color: faint, fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              BigButton(
                'RISE AGAIN  $cost',
                leading: const MannaIcon(size: 22),
                color: const Color(0xFF7CE38B),
                shade: const Color(0xFF3F9A55),
                onTap: canRise ? _rise : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: BigButton(
                      'HOME',
                      height: 50,
                      color: const Color(0xFF3A2E5E),
                      shade: const Color(0xFF241B3D),
                      text: cream,
                      onTap: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: BigButton('RUN AGAIN', height: 50, onTap: _again)),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '"${verse.$1}"\n${verse.$2} (KJV)',
                textAlign: TextAlign.center,
                style: const TextStyle(color: faint, fontSize: 12, fontStyle: FontStyle.italic, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String v, String label) => Column(
    children: [
      Text(v, style: display(24)),
      const SizedBox(height: 2),
      Text(
        label,
        style: const TextStyle(color: faint, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _MeterPainter extends CustomPainter {
  final double v;
  final double t;
  _MeterPainter(this.v, this.t);
  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2;
    final ctr = Offset(r, r);
    final ready = v >= 1;
    if (ready) {
      c.drawCircle(ctr, r, Paint()..color = gold.withValues(alpha: 0.35 + 0.2 * sin(t * 8)));
    }
    c.drawCircle(ctr, r - 4, Paint()..color = const Color(0x88000000));
    c.drawArc(
      Rect.fromCircle(center: ctr, radius: r - 4),
      -pi / 2,
      pi * 2 * v,
      false,
      Paint()
        ..color = ready ? gold : const Color(0xFFFFE9A8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MeterPainter o) => o.v != v || o.t != t;
}
