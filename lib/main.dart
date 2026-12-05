import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio.dart';
import 'screens/game_screen.dart';
import 'screens/gifts_screen.dart';
import 'screens/hall_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'store.dart';
import 'ui.dart';

const _start = String.fromEnvironment('START');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  await Store.i.load();
  Audio.i.init();
  runApp(const NarrowWay());
}

class NarrowWay extends StatelessWidget {
  const NarrowWay({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Narrow Way',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: night,
        colorScheme: ColorScheme.fromSeed(seedColor: gold, brightness: Brightness.dark),
      ),
      home: switch (_start) {
        'game' => const GameScreen(),
        'hall' => const HallScreen(),
        'gifts' => const GiftsScreen(),
        'onboard' => const OnboardingScreen(),
        _ => Store.i.onboarded ? const HomeScreen() : const OnboardingScreen(),
      },
    );
  }
}
