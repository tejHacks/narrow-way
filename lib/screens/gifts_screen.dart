import 'package:flutter/material.dart';

import '../game/data.dart';
import '../ui.dart';

class GiftsScreen extends StatelessWidget {
  const GiftsScreen({super.key});

  String _helperDoes(Helper h) => switch (h.power.fx) {
    Fx.ride => 'Gives you a lift on a camel. Nothing can stop you.',
    Fx.stampede => 'Sends animals two by two to clear the road ahead.',
    Fx.rain => 'Ravens drop manna on every lane.',
    Fx.revive => 'Binds your wounds: the next fall, you get straight back up.',
    Fx.magnet => 'Lets you glean: manna flies to you.',
    Fx.refill => 'Living water fills your power right up.',
    Fx.multiplier => 'Pays you back fourfold: manna counts four times.',
    Fx.part => 'Parts the way: walls of water hold everything back.',
    Fx.bonus => 'Shares loaves and fish: +50 manna.',
    Fx.skip => 'Lets down a scarlet cord: a 300 cubit shortcut.',
    Fx.smash => 'Knocks every obstacle flat for a while.',
    _ => h.power.name,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: night,
      appBar: AppBar(
        backgroundColor: night,
        foregroundColor: cream,
        title: Text('Gifts & Helpers', style: display(22)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          _head('HOW TO RUN'),
          _row(
            const Icon(Icons.swap_horiz_rounded, color: cream, size: 30),
            'Swipe left or right',
            'Change lanes. Go round walls, carts, camels and lions.',
          ),
          _row(const Icon(Icons.arrow_upward_rounded, color: cream, size: 30), 'Swipe up', 'Jump over rocks, serpents, jars and pits.'),
          _row(
            const Icon(Icons.arrow_downward_rounded, color: cream, size: 30),
            'Swipe down',
            'Slide under branches, banners, arches and nets.',
          ),
          _row(const MannaIcon(size: 34), 'Manna', 'Gather it to fill your power, then tap your runner. Manna also unlocks new runners.'),
          _head('GIFTS ON THE ROAD'),
          for (final g in Gift.values) _row(GiftIcon(g, size: 46), gifts[g]!.name, '${gifts[g]!.desc}  ${gifts[g]!.ref}'),
          _head('WHO YOU MIGHT MEET'),
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'Keep running and someone may be waiting at the roadside to help.',
              style: TextStyle(color: faint, fontSize: 13, height: 1.4),
            ),
          ),
          for (final h in helpers) _row(Portrait(h.look, size: 46), h.name, _helperDoes(h)),
          _head('SIDE QUESTS'),
          for (final q in quests)
            _row(
              const Icon(Icons.flag_rounded, color: Color(0xFFB9A6FF), size: 28),
              '${q.title} (${q.giver})',
              '${q.line} Reward: ${q.reward} manna.',
            ),
          _head('THE ROAD'),
          for (final b in biomes)
            _row(
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: b.skyTop,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: b.ground, width: 4),
                ),
              ),
              b.name,
              b.verse,
            ),
        ],
      ),
    );
  }

  Widget _head(String t) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 22, 0, 10),
    child: Text(
      t,
      style: const TextStyle(color: gold, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.6),
    ),
  );

  Widget _row(Widget icon, String title, String body) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(16)),
    child: Row(
      children: [
        SizedBox(width: 50, child: Center(child: icon)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: cream, fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(body, style: const TextStyle(color: faint, fontSize: 13, height: 1.35)),
            ],
          ),
        ),
      ],
    ),
  );
}
