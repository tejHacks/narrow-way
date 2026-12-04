# Narrow Way

An endless runner through the Bible. Run the road from the Garden of Eden to the Sea of Galilee as Adam, Moses, David, Esther, Peter, Paul or any of 34 runners, each with a power of their own. Built in Flutter, with every character, animal and land drawn in code.

> Run with endurance the race that is set before us. Hebrews 12:1

| | | | | |
|---|---|---|---|---|
| ![Home](docs/screenshots/01.png) | ![Red Sea](docs/screenshots/02.png) | ![Abraham's camel](docs/screenshots/03.png) | ![Noah's animals](docs/screenshots/04.png) | ![Lions' den](docs/screenshots/05.png) |
| ![Wings](docs/screenshots/06.png) | ![Part the sea](docs/screenshots/07.png) | ![Hall of Faith](docs/screenshots/08.png) | ![Gifts and helpers](docs/screenshots/09.png) | ![Rise again](docs/screenshots/10.png) |

## How it plays

- **Swipe** left and right to change lanes, up to jump, down to slide.
- **Gather manna** to fill your power meter, then tap your runner to use their power. Manna also unlocks new runners.
- **Six lands** in turn, 1,000 cubits each: the Garden of Eden, the Wilderness, through the Red Sea (between walls of water), Jericho, Jerusalem and the Sea of Galilee. Each has its own sky, landmark, roadside and obstacles: serpents, lions, camels, Pharaoh's chariots charging at you, the walls of Jericho, fishing nets and more.
- **When you fall**, rise again for manna. "Though the righteous fall seven times, they rise again."

## Runners (34)

Adam to Paul, including all twelve apostles. A few of their powers:

| Runner | Power |
|---|---|
| Adam | Dominion: every animal steps off the road |
| Noah | Call the Animals: animals run ahead two by two and clear the way |
| Abraham | Journey of Faith: ride a camel through anything |
| Joseph | Coat of Many Colours: shrug off three hits |
| Moses | Part the Sea: walls of water hold everything back |
| Joshua | Trumpets of Jericho: every wall in sight falls |
| David | Sling Stone: six stones knock down what's ahead |
| Elijah | Chariot of Fire: fly through the sky |
| Daniel | Lions' Den: lions run beside you, nothing can touch you |
| Jonah | The Great Fish: swallowed, then spat out 600 cubits on |
| Peter | Walk on Water |
| Matthias | Cast Lots: a random power every time |
| Paul | Road to Damascus: clears everything, and he rises once per run for free |

## Gifts on the road

Hand of God, Chariot of God, Sword of Truth, Wings of the Spirit, Double Blessings and the Pillar of Fire.

## People on the road

Every so often someone is waiting at the roadside to help: Abraham gives you a lift on his camel, Noah sends a stampede, Elijah's ravens drop manna, the Good Samaritan lets you rise from your next fall, Zacchaeus pays you back fourfold, Rahab lets down a scarlet cord for a shortcut, and more.

## Side quests

Feed the five thousand (gather 12 baskets), find the lost sheep, pick up five smooth stones for David, carry water for Rebekah's camels, and others, each for a manna reward.

## Built with

Flutter 3.47 and Dart 3.13. The game is a `CustomPainter` driven by a `Ticker`: a pseudo-3D road, with each object scaled by its distance and drawn back to front. There are no image assets. The only package is `shared_preferences`, for saved progress.

```
lib/game/data.dart     runners, powers, gifts, helpers, quests, lands
lib/game/world.dart    the game: lanes, physics, spawning, collisions, effects
lib/game/painter.dart  the road, sky, scenery and effects
lib/game/sprites.dart  people, animals, obstacles, gifts
lib/screens/           home, game, Hall of Faith, gifts and helpers
test/world_test.dart   game rules, fairness and an autopilot run
```

## Run it

```bash
flutter pub get
flutter run
flutter test
```
