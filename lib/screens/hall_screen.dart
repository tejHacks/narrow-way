import 'package:flutter/material.dart';

import '../game/data.dart';
import '../store.dart';
import '../ui.dart';

class HallScreen extends StatefulWidget {
  const HallScreen({super.key});
  @override
  State<HallScreen> createState() => _HallScreenState();
}

class _HallScreenState extends State<HallScreen> {
  @override
  void initState() {
    super.initState();
    Store.i.addListener(_changed);
  }

  @override
  void dispose() {
    Store.i.removeListener(_changed);
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final s = Store.i;
    final groups = <String, List<Runner>>{};
    for (final r in runners) {
      groups.putIfAbsent(r.group, () => []).add(r);
    }
    final owned = runners.where((r) => s.has(r.id)).length;
    return Scaffold(
      backgroundColor: night,
      appBar: AppBar(
        backgroundColor: night,
        foregroundColor: cream,
        title: Text('Hall of Faith', style: display(22)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(child: MannaPill(s.manna)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          Text(
            '$owned of ${runners.length} runners. Collect manna on the road to unlock more.',
            style: const TextStyle(color: faint, fontSize: 13.5, height: 1.4),
          ),
          const Text(
            '"...so great a cloud of witnesses." Hebrews 12:1',
            style: TextStyle(color: faint, fontSize: 12.5, fontStyle: FontStyle.italic, height: 1.6),
          ),
          for (final g in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 22, 0, 10),
              child: Text(
                g.key.toUpperCase(),
                style: const TextStyle(color: gold, fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.6),
              ),
            ),
            for (final r in g.value) _card(r),
          ],
        ],
      ),
    );
  }

  Widget _card(Runner r) {
    final s = Store.i;
    final owned = s.has(r.id);
    final chosen = s.selected == r.id;
    final afford = s.manna >= r.cost;
    return GestureDetector(
      onTap: owned ? () => s.select(r.id) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: chosen ? gold : const Color(0xFF33285A), width: chosen ? 2.5 : 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Portrait(r.look, size: 74, dim: !owned, ring: chosen ? gold : null),
                if (!owned)
                  const Positioned.fill(
                    child: Center(child: Icon(Icons.lock_rounded, color: cream, size: 26)),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(r.name, style: display(19))),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          r.title,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: faint, fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    r.power.name,
                    style: const TextStyle(color: gold, fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(r.power.desc, style: const TextStyle(color: cream, fontSize: 13, height: 1.35)),
                  if (r.passive != null) ...[
                    const SizedBox(height: 4),
                    Text('Also: ${r.passive}', style: const TextStyle(color: Color(0xFF7CE38B), fontSize: 12.5, height: 1.35)),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        r.ref,
                        style: const TextStyle(color: faint, fontSize: 12, fontStyle: FontStyle.italic),
                      ),
                      const Spacer(),
                      if (chosen)
                        _tag('RUNNING', gold, ink)
                      else if (owned)
                        _tag('SELECT', const Color(0xFF3A2E5E), cream)
                      else
                        GestureDetector(
                          onTap: afford ? () => s.unlock(r) : null,
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
                            decoration: BoxDecoration(
                              color: afford ? const Color(0xFF7CE38B) : const Color(0xFF3A3150),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const MannaIcon(size: 15),
                                const SizedBox(width: 4),
                                Text(
                                  '${r.cost}',
                                  style: TextStyle(color: afford ? ink : faint, fontWeight: FontWeight.w900, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tag(String t, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
    child: Text(
      t,
      style: TextStyle(color: fg, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 0.6),
    ),
  );
}
