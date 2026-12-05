import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../audio.dart';
import '../game/painter.dart';
import '../game/world.dart';
import '../store.dart';
import '../ui.dart';
import 'game_screen.dart';
import 'gifts_screen.dart';
import 'hall_screen.dart';
import 'onboarding_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _Frame extends ChangeNotifier {
  void tick() => notifyListeners();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late World demo;
  late final Ticker ticker;
  final frame = _Frame();
  Duration last = Duration.zero;
  bool running = true;

  @override
  void initState() {
    super.initState();
    demo = _demo();
    ticker = createTicker(_tick)..start();
    Store.i.addListener(_changed);
  }

  World _demo() {
    final w = World(Store.i.runner, seed: 7, autopilot: true);
    w.nextMeet = 1e9;
    w.nextQuest = 1e9;
    return w;
  }

  void _changed() {
    if (demo.runner.id != Store.i.selected) demo = _demo();
    if (mounted) setState(() {});
  }

  void _tick(Duration now) {
    final dt = last == Duration.zero ? 0.0 : (now - last).inMicroseconds / 1e6;
    last = now;
    if (!running) return;
    demo.update(dt);
    demo.events.clear();
    demo.banners.clear();
    if (demo.over) demo = _demo();
    frame.tick();
  }

  @override
  void dispose() {
    Store.i.removeListener(_changed);
    ticker.dispose();
    super.dispose();
  }

  Future<void> _go(Widget page) async {
    running = false;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    last = Duration.zero;
    running = true;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    final r = s.runner;
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: night,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: 230 + pad.bottom,
            child: RepaintBoundary(child: CustomPaint(painter: GamePainter(demo, frame))),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xCC120D22), Color(0x33120D22), Color(0x00120D22), Color(0xDD120D22), Color(0xF2120D22)],
                  stops: [0, 0.3, 0.5, 0.75, 1],
                ),
              ),
            ),
          ),
          Positioned(
            top: pad.top + 10,
            left: 16,
            right: 16,
            child: Row(
              children: [
                MannaPill(s.manna),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'How to play',
                  onPressed: () => _go(const OnboardingScreen(replay: true)),
                  icon: const Icon(Icons.help_outline_rounded, color: cream, size: 24),
                  style: IconButton.styleFrom(backgroundColor: const Color(0x66000000)),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Sound',
                  onPressed: s.toggleSound,
                  icon: Icon(s.sound ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: cream, size: 22),
                  style: IconButton.styleFrom(backgroundColor: const Color(0x66000000)),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Music',
                  onPressed: () {
                    s.toggleMusic();
                    Audio.i.syncMusic();
                  },
                  icon: Icon(s.music ? Icons.music_note_rounded : Icons.music_off_rounded, color: cream, size: 22),
                  style: IconButton.styleFrom(backgroundColor: const Color(0x66000000)),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    'Best ${s.best}',
                    style: const TextStyle(color: cream, fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: pad.top + 64,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Text(
                  'NARROW',
                  textAlign: TextAlign.center,
                  style: display(54, color: gold).copyWith(letterSpacing: 8, shadows: _glow),
                ),
                Text(
                  'WAY',
                  textAlign: TextAlign.center,
                  style: display(54, color: cream).copyWith(letterSpacing: 14, shadows: _glow),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Run the race set before you',
                  style: TextStyle(color: cream, fontSize: 16, fontWeight: FontWeight.w700, fontStyle: FontStyle.italic, shadows: _glow),
                ),
                const Text(
                  'Hebrews 12:1',
                  style: TextStyle(color: faint, fontSize: 12, fontWeight: FontWeight.w700, shadows: _glow),
                ),
              ],
            ),
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: pad.bottom + 18,
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => _go(const HallScreen()),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xCC231A3D),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF3A2E5E), width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Portrait(r.look, size: 58, ring: gold),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.name, style: display(20)),
                              const SizedBox(height: 2),
                              Text(
                                '${r.power.name}: ${r.power.desc}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: faint, fontSize: 12.5, height: 1.3),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'CHANGE',
                          style: TextStyle(color: gold, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 0.8),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: gold),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                BigButton('RUN', height: 66, onTap: () => _go(const GameScreen())),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: BigButton(
                        'HALL OF FAITH',
                        height: 48,
                        color: const Color(0xFF3A2E5E),
                        shade: const Color(0xFF241B3D),
                        text: cream,
                        onTap: () => _go(const HallScreen()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BigButton(
                        'GIFTS & HELPERS',
                        height: 48,
                        color: const Color(0xFF3A2E5E),
                        shade: const Color(0xFF241B3D),
                        text: cream,
                        onTap: () => _go(const GiftsScreen()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _glow = [Shadow(blurRadius: 14, color: Color(0xCC000000))];
