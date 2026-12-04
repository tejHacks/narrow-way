import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narrow_way/screens/home_screen.dart';
import 'package:narrow_way/screens/onboarding_screen.dart';
import 'package:narrow_way/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> frames(WidgetTester t, double seconds) async {
  for (var i = 0; i < seconds * 30; i++) {
    await t.pump(const Duration(milliseconds: 33));
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Store.i.load();
  });

  testWidgets('new players see onboarding, can run the lessons and reach home', (t) async {
    expect(Store.i.onboarded, isFalse);
    await t.binding.setSurfaceSize(const Size(640, 1100));
    await t.pumpWidget(const MaterialApp(home: OnboardingScreen()));
    await frames(t, 2);
    expect(find.text('LEARN TO RUN'), findsOneWidget);

    await t.tap(find.text('LEARN TO RUN'));
    await frames(t, 4);
    expect(find.text('Swipe left'), findsOneWidget);

    // Swipe left on the road when the world is waiting.
    await t.dragFrom(const Offset(200, 500), const Offset(-120, 0));
    await frames(t, 3);
    expect(find.text('Swipe right'), findsOneWidget);

    await t.tap(find.text('SKIP'));
    await frames(t, 1);
    expect(Store.i.onboarded, isTrue);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('players who already ran skip onboarding', (t) async {
    SharedPreferences.setMockInitialValues({'runs': 3});
    await Store.i.load();
    expect(Store.i.onboarded, isTrue);
  });
}
