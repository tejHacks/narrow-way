# Narrow Way: roadmap

A Bible endless runner in Flutter. Three lanes, swipe to change lane, jump and slide, as 34 heroes of faith from Adam to Paul.

## Rules

- Game rules live in `lib/game/world.dart` (no widgets). Content lives in `lib/game/data.dart`. Screens only draw and pass input.
- Scripture is quoted only from public-domain translations (KJV or WEB), with the reference. Jesus is never a playable runner or a power-up.
- Tone: fun, energetic, always reverent.
- After every change: `flutter analyze` and `flutter test` must pass. Add an engine test for every new effect.
- One reviewable step at a time.

## Done

- Engine: lanes, jump, slide, collisions, timed and instant effects, autopilot, seeded runs.
- 34 runners with powers, 6 gifts, 11 helpers, 8 side quests, 6 lands with their own obstacles.
- Code-drawn art, particles, shake, flashes, haptics. Saved manna, best score, unlocks.
- **Onboarding** (`lib/screens/onboarding_screen.dart`, `lib/game/tutorial.dart`): title card, a guided run that waits for each move (left, right, jump, slide, manna, power), and a "you're ready" card. Shown on first launch; replay from the `?` on home.
- Game-over verses are KJV only, about running the race.

## Next

1. **Performance pass.** Profile on a mid-range Android in profile mode. Rebuild the HUD only when values change; cache each land's sky and hills; reuse `Paint` objects. Add a headless simulator test (every runner × 20 runs, average distance and deaths).
2. **Economy.** Unlock in story order. Unique powers for Andrew, Matthew, Bartholomew, James son of Alphaeus and Thaddeus (they currently share other runners' effects). Upgrades for gift durations.
3. **Worlds.** Add the Flood (rising water). Lands every ~2,000 cubits instead of 1,000. Music per land.
4. **Chasers.** Clipping the side of an obstacle makes you stumble and slows you down; two stumbles within 5 s and you are caught. Pharaoh's chariots in Egypt, Goliath in Elah.
5. **Sound.** Effects and music, plus an ability cut-in with the runner's name.
6. **Art.** More animation frames for the drawn runners (run, jump, slide, fly).
7. **Retention.** Daily missions, verse cards (one per quest), streaks, a word-of-the-day challenge.
8. **Release.** App icon, splash screen, signing, Google Play internal testing.

## Dev switches

`--dart-define=` values for screenshots and testing: `START=game|hall|gifts|onboard`, `ONBOARD=run|ready`, `DEMO=1`, `AT=<cubits>`, `FX=<gift or runner id>`, `MEET=<helper index>`, `QUEST=<quest index>`, `SEED=<n>`, `DEV_MANNA=<n>`, `DEV_UNLOCK=all`, `RUNNER=<id>`.
