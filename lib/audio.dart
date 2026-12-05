import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'store.dart';

/// Sound effects and the music loop. All of it is made by scripts/make-sounds.py.
class Audio {
  Audio._();
  static final i = Audio._();

  static const _sfx = [
    'ding0', 'ding1', 'ding2', 'ding3', 'ding4', 'ding5', 'ding6', 'ding7', //
    'jump', 'slide', 'land', 'stumble', 'crash', 'smash', 'gift', 'choir', 'shofar', 'thunder',
    'roar', 'fanfare', 'sling', 'spear', 'stomp', 'giantfall', 'hooves', 'rise', 'harp', 'clang', 'water',
  ];

  final _pools = <String, AudioPool>{};
  AudioPlayer? _music;
  double _rate = 1;
  double _volume = 0.55;
  bool _playing = false;

  Future<void> init() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
      final music = AudioPlayer(playerId: 'music');
      await music.setReleaseMode(ReleaseMode.loop);
      await music.setSource(AssetSource('audio/music.m4a'));
      await music.setVolume(_volume);
      _music = music;
      syncMusic();
      for (final name in _sfx) {
        _pools[name] = await AudioPool.createFromAsset(
          path: 'audio/$name.wav',
          maxPlayers: name.startsWith('ding') ? 3 : 2,
        );
      }
    } catch (e) {
      debugPrint('audio: $e');
    }
  }

  void play(String name, {double volume = 1}) {
    if (!Store.i.sound) return;
    _pools[name]?.start(volume: volume);
  }

  /// Start or stop the music to match the setting.
  void syncMusic() {
    final m = _music;
    if (m == null) return;
    if (Store.i.music && !_playing) {
      m.resume();
      _playing = true;
    } else if (!Store.i.music && _playing) {
      m.pause();
      _playing = false;
    }
  }

  /// Speed the music up as the runner speeds up.
  void musicRate(double r) {
    if ((r - _rate).abs() < 0.02) return;
    _rate = r;
    _music?.setPlaybackRate(r);
  }

  void musicVolume(double v) {
    if ((v - _volume).abs() < 0.01) return;
    _volume = v;
    _music?.setVolume(v);
  }
}
