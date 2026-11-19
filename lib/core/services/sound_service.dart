import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

enum Sfx {
  correct,
  wrong,
  tap,
  levelComplete,
  streak,
  reward,
  pageTurn,
  purchase,
  dialog,
  notification,
  appOpen,
  bookAcquired,
  guide,
  welcome,
  streakRekindle,
  themeDownload,
  toggle,
}

/// Plays Quixoria's short UI sound effects.
///
/// All sounds are original or user-provided files in assets/sounds/. Failures
/// (e.g. no audio device, unsupported platform, tests) are swallowed so a
/// sound can never crash the app or fail unit tests.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  bool enabled = true;

  final Map<Sfx, AudioPlayer> _players = {};

  static const Map<Sfx, String> _files = {
    Sfx.correct: 'sounds/correct.wav',
    Sfx.wrong: 'sounds/wrong.wav',
    Sfx.tap: 'sounds/tap.wav',
    Sfx.levelComplete: 'sounds/level_complete.wav',
    Sfx.streak: 'sounds/streak.wav',
    Sfx.reward: 'sounds/reward.wav',
    Sfx.pageTurn: 'sounds/page_turn.wav',
    Sfx.purchase: 'sounds/purchase.wav',
    Sfx.dialog: 'sounds/dialog.wav',
    Sfx.notification: 'sounds/notification.wav',
    Sfx.appOpen: 'sounds/app_open.wav',
    Sfx.bookAcquired: 'sounds/book_acquired.wav',
    Sfx.guide: 'sounds/guide.wav',
    Sfx.welcome: 'sounds/welcome.wav',
    Sfx.streakRekindle: 'sounds/streak_rekindle.wav',
    Sfx.themeDownload: 'sounds/theme_download.wav',
    Sfx.toggle: 'sounds/toggle.mp3',
  };

  bool get _isFlutterTest {
    final binding = WidgetsBinding.instance;
    return binding.runtimeType.toString().contains('TestWidgetsFlutterBinding') ||
        binding.runtimeType.toString().contains('AutomatedTestWidgetsFlutterBinding');
  }

  /// Computes Duolingo-style ascending musical pitch ladder for answer combos
  /// (streak 1 -> 1.00x, 2 -> 1.07x, 3 -> 1.14x, 4 -> 1.22x, 5 -> 1.30x, 6+ -> 1.38x).
  static double comboPitchForStreak(int streak) {
    const steps = [1.0, 1.07, 1.14, 1.22, 1.30, 1.38];
    if (streak <= 1) return steps.first;
    final idx = (streak - 1).clamp(0, steps.length - 1);
    return steps[idx];
  }

  /// Plays [Sfx.correct] with an escalating celebratory pitch based on [streak].
  Future<void> playComboCorrect(int streak) =>
      play(Sfx.correct, pitch: comboPitchForStreak(streak));

  Future<void> play(Sfx sfx, {double pitch = 1.0}) async {
    if (!enabled || _isFlutterTest) return;
    final clampedPitch = pitch.clamp(0.7, 1.8).toDouble();
    await runZonedGuarded(() async {
      try {
        var player = _players[sfx];
        if (player == null) {
          player = AudioPlayer();
          _players[sfx] = player;
          await player.setReleaseMode(ReleaseMode.stop);
        }
        if (player.state == PlayerState.playing) {
          await player.stop();
        }
        await player.setPlaybackRate(clampedPitch);
        await player.play(AssetSource(_files[sfx]!), volume: 0.85);
      } catch (e) {
        if (kDebugMode) debugPrint('SoundService: could not play $sfx ($e)');
      }
    }, (error, stack) {
      if (kDebugMode) debugPrint('SoundService async error: $error');
    });
  }
}
