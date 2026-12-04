import 'package:flutter/material.dart';

/// What a power, gift or helper does to the run.
enum Fx {
  fly, // up above everything, manna in the sky
  chariot, // fly, can't be hurt, faster
  ride, // on a camel: can't be hurt, faster
  guard, // can't be hurt (hand of God, lions, zeal)
  smash, // break whatever you run into
  part, // walls of water, nothing on the road
  magnet, // manna comes to you
  multiplier, // manna is worth more
  blessing, // manna and score both doubled
  slowmo, // the world slows down
  stampede, // animals run ahead and clear the road
  dominion, // animals step off the road
  rain, // manna everywhere
  // instant ones
  clearAll,
  skip,
  shield,
  sling,
  refill,
  revive,
  bonus,
  random,
}

const timedFx = {
  Fx.fly,
  Fx.chariot,
  Fx.ride,
  Fx.guard,
  Fx.smash,
  Fx.part,
  Fx.magnet,
  Fx.multiplier,
  Fx.blessing,
  Fx.slowmo,
  Fx.stampede,
  Fx.dominion,
  Fx.rain,
};

class Power {
  final String name;
  final String desc;
  final Fx fx;
  final double dur; // seconds for timed effects
  final double value; // multiplier, distance, hits, shots, bonus
  final String style; // picks the look: hand, lions, zeal, water, net...
  const Power(this.name, this.desc, this.fx, {this.dur = 0, this.value = 0, this.style = ''});
}

enum Head { none, headband, turban, crown, veil, hood, wreath }

enum Prop { none, staff, crook, sling, sword, net, keys, scroll, trumpet, torch, sheaf, lyre, basket, bag, dove, square }

class Look {
  final Color skin;
  final Color hair;
  final Color robe;
  final Color sash;
  final Color headColor;
  final Head head;
  final Prop prop;
  final bool beard;
  final bool longHair;
  final bool female;
  final bool striped; // Joseph
  final bool mantle; // Elijah, Elisha
  final bool young;
  const Look({
    this.skin = const Color(0xFFB9825B),
    this.hair = const Color(0xFF2B1D14),
    required this.robe,
    required this.sash,
    this.headColor = const Color(0xFFF1E6D0),
    this.head = Head.none,
    this.prop = Prop.none,
    this.beard = true,
    this.longHair = false,
    this.female = false,
    this.striped = false,
    this.mantle = false,
    this.young = false,
  });
}

class Runner {
  final String id;
  final String name;
  final String title;
  final String group;
  final String ref;
  final int cost;
  final Power power;
  final Look look;
  final String? passive;
  const Runner(this.id, this.name, this.title, this.group, this.ref, this.cost, this.power, this.look, {this.passive});
}

const _grey = Color(0xFFD9D4CC);
const _white = Color(0xFFF4EFE6);
const _skinLight = Color(0xFFC99A72);
const _skinDark = Color(0xFF8C5A3A);
const _skinMid = Color(0xFFA86F48);

const runners = <Runner>[
  // Beginnings
  Runner(
    'adam',
    'Adam',
    'The first man',
    'Beginnings',
    'Genesis 2:19',
    0,
    Power('Dominion', 'Name the animals: every beast steps off the road for 12s.', Fx.dominion, dur: 12),
    Look(robe: Color(0xFFB08654), sash: Color(0xFF6B8E3A), hair: Color(0xFF3A2414), head: Head.wreath, headColor: Color(0xFF5E9B3A)),
  ),
  Runner(
    'eve',
    'Eve',
    'Mother of all living',
    'Beginnings',
    'Genesis 3:20',
    150,
    Power('Garden Harvest', 'The trees of Eden rain manna on every lane for 8s.', Fx.rain, dur: 8, style: 'leaves'),
    Look(
      robe: Color(0xFFB08654),
      sash: Color(0xFF6B8E3A),
      hair: Color(0xFF4A2A16),
      female: true,
      longHair: true,
      beard: false,
      head: Head.wreath,
      headColor: Color(0xFFE76F8B),
    ),
  ),
  Runner(
    'abel',
    'Abel',
    'Keeper of sheep',
    'Beginnings',
    'Genesis 4:4',
    200,
    Power('Best of the Flock', 'Every manna counts three times for 10s.', Fx.multiplier, dur: 10, value: 3),
    Look(robe: _white, sash: Color(0xFF8FB3D9), prop: Prop.crook, young: true, beard: false, skin: _skinLight),
  ),
  Runner(
    'enoch',
    'Enoch',
    'Walked with God',
    'Beginnings',
    'Genesis 5:24',
    350,
    Power('Taken Up', 'Taken up and set down 400 cubits further on.', Fx.skip, value: 400),
    Look(robe: Color(0xFFE9E2F5), sash: Color(0xFF9C86D8), hair: _grey, prop: Prop.staff),
  ),
  Runner(
    'noah',
    'Noah',
    'Builder of the ark',
    'Beginnings',
    'Genesis 7:9',
    500,
    Power('Call the Animals', 'Animals run ahead two by two and clear the road for 8s.', Fx.stampede, dur: 8),
    Look(robe: Color(0xFF7A5A3A), sash: Color(0xFFD9B26B), hair: _grey, prop: Prop.dove, skin: _skinMid),
  ),
  // Patriarchs
  Runner(
    'abraham',
    'Abraham',
    'Father of many nations',
    'Patriarchs',
    'Genesis 12:1',
    700,
    Power('Journey of Faith', 'Ride a camel through anything for 9s.', Fx.ride, dur: 9),
    Look(robe: Color(0xFF8A3B2E), sash: Color(0xFFE2B04A), hair: _grey, head: Head.turban, headColor: Color(0xFFEDE0C8), prop: Prop.staff),
  ),
  Runner(
    'jacob',
    'Jacob',
    'Israel',
    'Patriarchs',
    'Genesis 28:12',
    800,
    Power("Jacob's Ladder", 'Climb into the sky above every obstacle for 8s.', Fx.fly, dur: 8, style: 'ladder'),
    Look(robe: Color(0xFF3F6E8C), sash: Color(0xFFCDA349), head: Head.headband, headColor: Color(0xFF7A3B2E), prop: Prop.staff),
  ),
  Runner(
    'joseph',
    'Joseph',
    'The dreamer',
    'Patriarchs',
    'Genesis 37:3',
    900,
    Power('Coat of Many Colours', 'Shrug off the next three hits.', Fx.shield, value: 3),
    Look(robe: Color(0xFFE05A47), sash: Color(0xFFF2C14E), striped: true, young: true, beard: false, skin: _skinLight),
  ),
  // Exodus
  Runner(
    'moses',
    'Moses',
    'The lawgiver',
    'Exodus',
    'Exodus 14:21',
    1200,
    Power('Part the Sea', 'Walls of water hold everything back for 9s.', Fx.part, dur: 9),
    Look(robe: Color(0xFFB5502E), sash: Color(0xFF2F4F6F), hair: _white, head: Head.hood, headColor: Color(0xFF6E5132), prop: Prop.staff),
  ),
  Runner(
    'joshua',
    'Joshua',
    'Captain of the host',
    'Exodus',
    'Joshua 6:20',
    1000,
    Power('Trumpets of Jericho', 'One blast and every wall in sight falls flat.', Fx.clearAll, value: 10, style: 'trumpet'),
    Look(robe: Color(0xFF5C6B3A), sash: Color(0xFFB8862F), head: Head.headband, headColor: Color(0xFFB8862F), prop: Prop.trumpet),
  ),
  // Judges
  Runner(
    'deborah',
    'Deborah',
    'Judge of Israel',
    'Judges',
    'Judges 4:5',
    1100,
    Power('Under the Palm', 'Calm judgement: the world slows for 10s.', Fx.slowmo, dur: 10),
    Look(
      robe: Color(0xFF2F7D6D),
      sash: Color(0xFFE8C46A),
      female: true,
      longHair: true,
      beard: false,
      head: Head.veil,
      headColor: Color(0xFFF2E3C2),
      prop: Prop.scroll,
    ),
  ),
  Runner(
    'gideon',
    'Gideon',
    'Mighty warrior',
    'Judges',
    'Judges 7:20',
    1100,
    Power('Torches and Trumpets', 'Jars smash, torches blaze, the road clears, +15 manna.', Fx.clearAll, value: 15, style: 'torch'),
    Look(robe: Color(0xFF8C6A3F), sash: Color(0xFFD94F2B), head: Head.headband, headColor: Color(0xFFD94F2B), prop: Prop.torch),
  ),
  Runner(
    'samson',
    'Samson',
    'The strong one',
    'Judges',
    'Judges 16:28',
    1300,
    Power('Strength', 'Smash straight through anything for 10s.', Fx.smash, dur: 10),
    Look(robe: Color(0xFF9B4A2C), sash: Color(0xFFE0B04F), longHair: true, hair: Color(0xFF1F140D), skin: _skinMid),
  ),
  Runner(
    'ruth',
    'Ruth',
    'Faithful gleaner',
    'Judges',
    'Ruth 2:2',
    900,
    Power('Gleaning', 'Every manna nearby comes to you for 14s.', Fx.magnet, dur: 14, style: 'sheaf'),
    Look(
      robe: Color(0xFFD9A441),
      sash: Color(0xFF7E5A9B),
      female: true,
      longHair: true,
      beard: false,
      head: Head.veil,
      headColor: Color(0xFFF4E7CB),
      prop: Prop.sheaf,
      skin: _skinLight,
    ),
  ),
  // Kings and queens
  Runner(
    'david',
    'David',
    'Shepherd king',
    'Kings & Queens',
    '1 Samuel 17:49',
    1400,
    Power('Sling Stone', 'Six smooth stones knock down whatever is ahead.', Fx.sling, value: 6),
    Look(
      robe: Color(0xFF3D5A9E),
      sash: Color(0xFFE6B84A),
      hair: Color(0xFF8A3E1E),
      young: true,
      beard: false,
      prop: Prop.sling,
      skin: _skinLight,
    ),
  ),
  Runner(
    'solomon',
    'Solomon',
    'The wise king',
    'Kings & Queens',
    '1 Kings 3:13',
    1600,
    Power('Riches of Wisdom', 'Every manna counts four times for 8s.', Fx.multiplier, dur: 8, value: 4),
    Look(robe: Color(0xFF6A3D8F), sash: Color(0xFFE9C15A), head: Head.crown, headColor: Color(0xFFF2C94C), prop: Prop.scroll),
  ),
  Runner(
    'esther',
    'Esther',
    'Queen of Persia',
    'Kings & Queens',
    'Esther 4:14',
    1400,
    Power('For Such a Time', 'Time slows for 9s and one hit is forgiven.', Fx.slowmo, dur: 9, value: 1),
    Look(
      robe: Color(0xFF8F2D56),
      sash: Color(0xFFF2C94C),
      female: true,
      longHair: true,
      beard: false,
      head: Head.crown,
      headColor: Color(0xFFF2C94C),
      skin: _skinLight,
    ),
  ),
  // Prophets
  Runner(
    'elijah',
    'Elijah',
    'Prophet of fire',
    'Prophets',
    '2 Kings 2:11',
    1800,
    Power('Chariot of Fire', 'A chariot of fire carries you through the sky for 8s.', Fx.chariot, dur: 8),
    Look(robe: Color(0xFF6B4A2E), sash: Color(0xFF3B2A1C), hair: _grey, mantle: true, prop: Prop.staff, skin: _skinMid),
  ),
  Runner(
    'elisha',
    'Elisha',
    'Double portion',
    'Prophets',
    '2 Kings 2:9',
    1500,
    Power('Double Portion', 'Score and manna both doubled for 16s.', Fx.blessing, dur: 16),
    Look(
      robe: Color(0xFF4F6A4A),
      sash: Color(0xFF6B4A2E),
      hair: Color(0xFF2B1D14),
      mantle: true,
      head: Head.hood,
      headColor: Color(0xFF6B4A2E),
    ),
  ),
  Runner(
    'daniel',
    'Daniel',
    'Faithful in exile',
    'Prophets',
    'Daniel 6:22',
    1600,
    Power("Lions' Den", 'Lions run at your side and nothing can touch you for 9s.', Fx.guard, dur: 9, style: 'lions'),
    Look(robe: Color(0xFF1F6F8B), sash: Color(0xFFE2B04A), head: Head.turban, headColor: Color(0xFFE2B04A), young: true, beard: false),
  ),
  Runner(
    'jonah',
    'Jonah',
    'The reluctant prophet',
    'Prophets',
    'Jonah 1:17',
    1200,
    Power('The Great Fish', 'Swallowed whole, then spat out 600 cubits on.', Fx.skip, value: 600, style: 'fish'),
    Look(robe: Color(0xFF5E7D8A), sash: Color(0xFF384A52), hair: Color(0xFF3A2A1C), head: Head.headband, headColor: Color(0xFF384A52)),
  ),
  // The Twelve
  Runner(
    'peter',
    'Peter',
    'The rock',
    'The Twelve',
    'Matthew 14:29',
    2000,
    Power('Walk on Water', 'Step out of the boat and over everything for 8s.', Fx.fly, dur: 8, style: 'water'),
    Look(robe: Color(0xFF2F5D8A), sash: Color(0xFFD9C49A), hair: _grey, prop: Prop.keys, skin: _skinMid),
  ),
  Runner(
    'andrew',
    'Andrew',
    'Fisher of men',
    'The Twelve',
    'Matthew 4:19',
    1600,
    Power('Cast the Net', 'A wide net pulls in every manna for 12s.', Fx.magnet, dur: 12, style: 'net'),
    Look(robe: Color(0xFF3E7C6B), sash: Color(0xFFC9A66B), prop: Prop.net),
  ),
  Runner(
    'james',
    'James',
    'Son of thunder',
    'The Twelve',
    'Mark 3:17',
    1700,
    Power('Thunder', 'Lightning strikes every obstacle in sight.', Fx.clearAll, value: 5, style: 'thunder'),
    Look(robe: Color(0xFF4A4E8F), sash: Color(0xFFE0C35A), prop: Prop.staff),
  ),
  Runner(
    'john',
    'John',
    'The beloved',
    'The Twelve',
    'John 13:23',
    1800,
    Power('Beloved', 'Love covers it: the next two hits do nothing.', Fx.shield, value: 2, style: 'heart'),
    Look(robe: Color(0xFFC94F4F), sash: Color(0xFFF0D9A8), young: true, beard: false, prop: Prop.scroll, skin: _skinLight),
  ),
  Runner(
    'philip',
    'Philip',
    'Carried by the Spirit',
    'The Twelve',
    'Acts 8:39',
    1600,
    Power('Caught Away', 'The Spirit carries you 500 cubits down the road.', Fx.skip, value: 500),
    Look(robe: Color(0xFF7A8F3F), sash: Color(0xFFE8D9B0), prop: Prop.basket),
  ),
  Runner(
    'bartholomew',
    'Bartholomew',
    'Seen under the fig tree',
    'The Twelve',
    'John 1:48',
    1600,
    Power('Seen from Afar', 'Everything ahead slows down for 10s.', Fx.slowmo, dur: 10),
    Look(robe: Color(0xFF8A5A9E), sash: Color(0xFF6B8E3A), head: Head.turban, headColor: Color(0xFFEDE0C8)),
  ),
  Runner(
    'matthew',
    'Matthew',
    'The tax collector',
    'The Twelve',
    'Matthew 9:9',
    1700,
    Power('Count Every Coin', 'Every manna counts three times for 12s.', Fx.multiplier, dur: 12, value: 3),
    Look(robe: Color(0xFF2E6E5A), sash: Color(0xFFE9C15A), head: Head.headband, headColor: Color(0xFFE9C15A), prop: Prop.bag),
  ),
  Runner(
    'thomas',
    'Thomas',
    'Touch and see',
    'The Twelve',
    'John 20:27',
    1700,
    Power('Touch and See', 'Hidden manna appears on every lane for 8s.', Fx.rain, dur: 8, style: 'sparkle'),
    Look(robe: Color(0xFF9E6B3A), sash: Color(0xFF3F5E7A), prop: Prop.square, skin: _skinDark),
  ),
  Runner(
    'james-a',
    'James',
    'Son of Alphaeus',
    'The Twelve',
    'Mark 3:18',
    1600,
    Power('Quiet Strength', 'Break through whatever is in the way for 8s.', Fx.smash, dur: 8),
    Look(robe: Color(0xFF6E6E6E), sash: Color(0xFFB59A6A), hair: Color(0xFF4A3424), prop: Prop.staff),
  ),
  Runner(
    'thaddeus',
    'Thaddeus',
    'Steadfast',
    'The Twelve',
    'Mark 3:18',
    1600,
    Power('Steadfast', 'Nothing can move you for 8s.', Fx.guard, dur: 8, style: 'hand'),
    Look(robe: Color(0xFF3A6E9E), sash: Color(0xFFD94F2B), head: Head.hood, headColor: Color(0xFF2C4D6E), skin: _skinDark),
  ),
  Runner(
    'simon',
    'Simon',
    'The zealot',
    'The Twelve',
    'Luke 6:15',
    1700,
    Power('Zeal', 'A burning dash: faster and untouchable for 8s.', Fx.guard, dur: 8, value: 1.35, style: 'zeal'),
    Look(
      robe: Color(0xFFA8322D),
      sash: Color(0xFF2B2B2B),
      head: Head.headband,
      headColor: Color(0xFF2B2B2B),
      prop: Prop.sword,
      skin: _skinMid,
    ),
  ),
  Runner(
    'matthias',
    'Matthias',
    'Chosen by lot',
    'The Twelve',
    'Acts 1:26',
    2000,
    Power('Cast Lots', 'A random gift every time.', Fx.random),
    Look(robe: Color(0xFFCF8B2E), sash: Color(0xFF5A3D2B), prop: Prop.bag),
  ),
  // Early church
  Runner(
    'paul',
    'Paul',
    'Apostle to the nations',
    'The Early Church',
    'Acts 9:3',
    2500,
    Power('Road to Damascus', 'A light from heaven: everything in sight is gone.', Fx.clearAll, value: 20, style: 'light'),
    Look(robe: Color(0xFF5B3A6E), sash: Color(0xFFD9C08A), hair: Color(0xFF3A2A1C), prop: Prop.scroll),
    passive: 'Shipwrecked and kept going: rises once per run for free.',
  ),
];

Runner runnerById(String id) => runners.firstWhere((h) => h.id == id, orElse: () => runners.first);

/// Gifts lying on the road.
enum Gift { hand, chariot, sword, wings, blessing, pillar }

class GiftInfo {
  final String name;
  final String desc;
  final String ref;
  final Color color;
  final Power power;
  const GiftInfo(this.name, this.desc, this.ref, this.color, this.power);
}

const gifts = <Gift, GiftInfo>{
  Gift.hand: GiftInfo(
    'Hand of God',
    'Nothing can touch you.',
    'Ezra 7:9',
    Color(0xFFF2C94C),
    Power('Hand of God', '', Fx.guard, dur: 8, style: 'hand'),
  ),
  Gift.chariot: GiftInfo(
    'Chariot of God',
    'Fly through the sky in fire.',
    '2 Kings 2:11',
    Color(0xFFFF7A2F),
    Power('Chariot of God', '', Fx.chariot, dur: 7),
  ),
  Gift.sword: GiftInfo(
    'Sword of Truth',
    'Cut through every obstacle.',
    'Ephesians 6:17',
    Color(0xFF8FD3FF),
    Power('Sword of Truth', '', Fx.smash, dur: 10, style: 'sword'),
  ),
  Gift.wings: GiftInfo(
    'Wings of the Spirit',
    'Mount up and soar over everything.',
    'Isaiah 40:31',
    Color(0xFFFFFFFF),
    Power('Wings of the Spirit', '', Fx.fly, dur: 8, style: 'wings'),
  ),
  Gift.blessing: GiftInfo(
    'Double Blessings',
    'Score and manna doubled.',
    'Isaiah 61:7',
    Color(0xFF7CE38B),
    Power('Double Blessings', '', Fx.blessing, dur: 15),
  ),
  Gift.pillar: GiftInfo(
    'Pillar of Fire',
    'Manna is drawn to you.',
    'Exodus 13:21',
    Color(0xFFFFA94D),
    Power('Pillar of Fire', '', Fx.magnet, dur: 12, style: 'pillar'),
  ),
};

/// People who meet you on the road.
class Helper {
  final String name;
  final String line;
  final Power power;
  final Look look;
  final String companion; // camel, animals, ravens, donkey, well, tree, basket, none
  const Helper(this.name, this.line, this.power, this.look, {this.companion = 'none'});
}

final helpers = <Helper>[
  Helper(
    'Abraham',
    'Climb up, child. The road is long!',
    const Power('A lift', '', Fx.ride, dur: 8),
    runnerById('abraham').look,
    companion: 'camel',
  ),
  Helper(
    'Noah',
    'Two by two, clear the way!',
    const Power('Stampede', '', Fx.stampede, dur: 7),
    runnerById('noah').look,
    companion: 'animals',
  ),
  Helper(
    "Elijah's ravens",
    'Bread from the sky!',
    const Power('Ravens', '', Fx.rain, dur: 7, style: 'ravens'),
    runnerById('elijah').look,
    companion: 'ravens',
  ),
  const Helper(
    'The Good Samaritan',
    "I'll bind your wounds. If you fall, you'll rise.",
    Power('Mercy', '', Fx.revive, value: 1),
    Look(robe: Color(0xFF3F7F9E), sash: Color(0xFFE8D9B0), head: Head.turban, headColor: Color(0xFFE8D9B0)),
    companion: 'donkey',
  ),
  const Helper(
    'Boaz',
    'Glean all you like. Leave none behind!',
    Power('Gleaning', '', Fx.magnet, dur: 12, style: 'sheaf'),
    Look(robe: Color(0xFF7A5A2E), sash: Color(0xFFD9A441), head: Head.headband, headColor: Color(0xFFD9A441), prop: Prop.sheaf),
  ),
  const Helper(
    'Woman at the well',
    'Living water! Your power is full.',
    Power('Living water', '', Fx.refill),
    Look(
      robe: Color(0xFF2F7D9E),
      sash: Color(0xFFF2E3C2),
      female: true,
      longHair: true,
      beard: false,
      head: Head.veil,
      headColor: Color(0xFFF2E3C2),
    ),
    companion: 'well',
  ),
  const Helper(
    'Zacchaeus',
    'Fourfold back to you!',
    Power('Fourfold', '', Fx.multiplier, dur: 8, value: 4),
    Look(robe: Color(0xFF6A3D8F), sash: Color(0xFFE9C15A), prop: Prop.bag),
    companion: 'tree',
  ),
  Helper('Moses', 'Stand firm. The way is open.', const Power('Parted', '', Fx.part, dur: 7), runnerById('moses').look),
  const Helper(
    'A boy with loaves',
    'Five loaves, two fish, and plenty to spare!',
    Power('Loaves', '', Fx.bonus, value: 50),
    Look(robe: Color(0xFFD9C08A), sash: Color(0xFF8A5A3A), young: true, beard: false, skin: _skinLight),
    companion: 'basket',
  ),
  const Helper(
    'Rahab',
    'Take the scarlet cord. A shortcut!',
    Power('Shortcut', '', Fx.skip, value: 300),
    Look(
      robe: Color(0xFFB8322D),
      sash: Color(0xFFF2C94C),
      female: true,
      longHair: true,
      beard: false,
      head: Head.veil,
      headColor: Color(0xFFB8322D),
    ),
  ),
  Helper('Samson', "Stand back. I'll knock them down!", const Power('Strength', '', Fx.smash, dur: 8), runnerById('samson').look),
];

/// Side quests.
enum QuestItem { none, basket, lamb, stone, jar }

enum QuestKind { collect, manna, jumps, slides, dodges }

class QuestDef {
  final String giver;
  final String title;
  final String line;
  final QuestKind kind;
  final QuestItem item;
  final int goal;
  final int reward;
  const QuestDef(this.giver, this.title, this.line, this.kind, this.item, this.goal, this.reward);
}

const quests = <QuestDef>[
  QuestDef('Andrew', 'Feed the five thousand', 'Gather twelve baskets of leftovers!', QuestKind.collect, QuestItem.basket, 12, 120),
  QuestDef('The Shepherd', 'The lost sheep', 'One of my lambs wandered onto the road. Find it!', QuestKind.collect, QuestItem.lamb, 1, 70),
  QuestDef('David', 'Five smooth stones', 'Pick up five stones for my sling.', QuestKind.collect, QuestItem.stone, 5, 80),
  QuestDef('Rebekah', 'Water for the camels', 'Bring six jars of water.', QuestKind.collect, QuestItem.jar, 6, 90),
  QuestDef('Ruth', 'A full basket', 'Glean 80 manna.', QuestKind.manna, QuestItem.none, 80, 60),
  QuestDef('Caleb', 'Leap of faith', 'Jump 15 times.', QuestKind.jumps, QuestItem.none, 15, 60),
  QuestDef('Zacchaeus', 'Come down low', 'Slide 10 times.', QuestKind.slides, QuestItem.none, 10, 60),
  QuestDef('Nehemiah', "Don't stop building", 'Get past 25 obstacles.', QuestKind.dodges, QuestItem.none, 25, 70),
];

/// The lands you run through.
class Biome {
  final String name;
  final String verse;
  final Color skyTop;
  final Color skyBottom;
  final Color hills;
  final Color hillsFar;
  final Color ground;
  final Color ground2;
  final Color road;
  final Color road2;
  final Color edge;
  final String side; // eden, desert, sea, jericho, temple, galilee
  final List<String> low; // jump over
  final List<String> high; // slide under
  final List<String> walls; // go around
  const Biome(
    this.name,
    this.verse,
    this.skyTop,
    this.skyBottom,
    this.hills,
    this.hillsFar,
    this.ground,
    this.ground2,
    this.road,
    this.road2,
    this.edge,
    this.side,
    this.low,
    this.high,
    this.walls,
  );
}

const biomes = <Biome>[
  Biome(
    'The Garden of Eden',
    'Genesis 2:8',
    Color(0xFF6EC6FF),
    Color(0xFFE6F7FF),
    Color(0xFF4F9A5A),
    Color(0xFF9BC9A8),
    Color(0xFF5DB565),
    Color(0xFF52A75A),
    Color(0xFFD7B57C),
    Color(0xFFC9A66B),
    Color(0xFF8A6A3E),
    'eden',
    ['log', 'thorns', 'serpent', 'rock'],
    ['branch'],
    ['lion', 'rockwall'],
  ),
  Biome(
    'The Wilderness',
    'Exodus 16:4',
    Color(0xFFF2A65A),
    Color(0xFFFFE6BF),
    Color(0xFFC98B4F),
    Color(0xFFE4B884),
    Color(0xFFE6BC78),
    Color(0xFFDDB06A),
    Color(0xFFC8975A),
    Color(0xFFBB8A4F),
    Color(0xFF8E6234),
    'desert',
    ['rock', 'serpent', 'jars', 'thorns'],
    ['tentline'],
    ['camel', 'tent', 'rockwall'],
  ),
  Biome(
    'Through the Red Sea',
    'Exodus 14:22',
    Color(0xFF3D8FD1),
    Color(0xFFBFE6FF),
    Color(0xFF2C6FA8),
    Color(0xFF7FB8E0),
    Color(0xFFD8C08A),
    Color(0xFFCDB37C),
    Color(0xFFCDB585),
    Color(0xFFC0A774),
    Color(0xFF8E7A52),
    'sea',
    ['rock', 'coral', 'shells'],
    ['wave'],
    ['chariot', 'rockwall'],
  ),
  Biome(
    'Jericho',
    'Joshua 6:20',
    Color(0xFFE9824A),
    Color(0xFFFFD39A),
    Color(0xFFB3683A),
    Color(0xFFDDA26F),
    Color(0xFFCB9254),
    Color(0xFFC0884C),
    Color(0xFFB99B76),
    Color(0xFFAE8F6A),
    Color(0xFF6E5236),
    'jericho',
    ['rubble', 'jars', 'log'],
    ['banner'],
    ['wall', 'cart', 'chariot'],
  ),
  Biome(
    'Jerusalem',
    'Psalm 122:2',
    Color(0xFF8FB8E8),
    Color(0xFFFFF1D6),
    Color(0xFFB9A27F),
    Color(0xFFD9CBB0),
    Color(0xFFD8C3A0),
    Color(0xFFCFB892),
    Color(0xFFEDE3CE),
    Color(0xFFE2D5BB),
    Color(0xFF9C8A6A),
    'temple',
    ['jars', 'rubble', 'sheep'],
    ['arch', 'banner'],
    ['cart', 'stall', 'wall'],
  ),
  Biome(
    'By the Sea of Galilee',
    'Matthew 4:18',
    Color(0xFF5DB7E8),
    Color(0xFFDDF4FF),
    Color(0xFF5E9E5A),
    Color(0xFFA5CDA0),
    Color(0xFF6DB25F),
    Color(0xFF62A655),
    Color(0xFFCFAE7C),
    Color(0xFFC2A06D),
    Color(0xFF7E643E),
    'galilee',
    ['nets', 'sheep', 'rock', 'jars'],
    ['netline', 'branch'],
    ['boat', 'cart'],
  ),
];

const animalSprites = {'serpent', 'lion', 'camel', 'sheep'};

const biomeLength = 1000.0;

/// Shown when a run ends. King James Version (public domain) only.
const raceVerses = <(String, String)>[
  ('Let us run with patience the race that is set before us.', 'Hebrews 12:1'),
  ('So run, that ye may obtain.', '1 Corinthians 9:24'),
  ('They shall run, and not be weary; and they shall walk, and not faint.', 'Isaiah 40:31'),
  ('I press toward the mark for the prize of the high calling of God in Christ Jesus.', 'Philippians 3:14'),
  ('I have fought a good fight, I have finished my course, I have kept the faith.', '2 Timothy 4:7'),
  ('For a just man falleth seven times, and riseth up again.', 'Proverbs 24:16'),
  ('I will run the way of thy commandments, when thou shalt enlarge my heart.', 'Psalm 119:32'),
];
