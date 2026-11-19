import 'package:flutter/material.dart';
import 'quixote_2d_character.dart';
import 'quixote_2d_engine.dart';

enum CharacterPose {
  idle,
  greeting,
  walking,
  celebration,
  encouraging,
  thinking,
  reading,
  lessonComplete,
  jump,
  checklist,
}

enum CharacterEmotion {
  neutral,
  happy,
  excited,
  thinking,
  encouraging,
  determined,
  surprised,
  sad,
}

/// Upgraded animated Don Quixote character powered by the Duolingo-style
/// 2D lineless vector rig ([DonQuixote2DCharacter]) with real-time spring
/// physics, 2.5D head-turn parallax, fluid Bezier cape, and all 7 clips &
/// 7 layerable expressions.
///
/// Retains 100% API compatibility with existing call sites across Quixoria.
class DonQuixote3DCharacter extends StatelessWidget {
  final double size;
  final CharacterPose pose;
  final CharacterEmotion emotion;
  final double idleValue;
  final double bounceValue;
  final double blinkValue;
  final double yaw;
  final double pitch;
  final bool showShadow;
  final bool animate;
  final bool pauseTickerInTests;
  final bool interactive;

  const DonQuixote3DCharacter({
    super.key,
    required this.size,
    this.pose = CharacterPose.idle,
    this.emotion = CharacterEmotion.happy,
    this.idleValue = 0.0,
    this.bounceValue = 0.0,
    this.blinkValue = 0.0,
    this.yaw = 0.0,
    this.pitch = 0.0,
    this.showShadow = true,
    this.animate = true,
    this.pauseTickerInTests = false,
    this.interactive = false,
  });

  Quixote2DPose get _mappedPose {
    switch (pose) {
      case CharacterPose.idle:
      case CharacterPose.encouraging:
        return Quixote2DPose.idle;
      case CharacterPose.greeting:
      case CharacterPose.jump:
        return Quixote2DPose.jump;
      case CharacterPose.walking:
        return Quixote2DPose.walking;
      case CharacterPose.celebration:
        return Quixote2DPose.celebration;
      case CharacterPose.thinking:
        return Quixote2DPose.thinking;
      case CharacterPose.reading:
        return Quixote2DPose.reading;
      case CharacterPose.lessonComplete:
      case CharacterPose.checklist:
        return Quixote2DPose.checklist;
    }
  }

  Quixote2DExpression get _mappedExpression {
    switch (emotion) {
      case CharacterEmotion.neutral:
        return Quixote2DExpression.neutral;
      case CharacterEmotion.happy:
      case CharacterEmotion.encouraging:
        return Quixote2DExpression.happy;
      case CharacterEmotion.excited:
        return Quixote2DExpression.excited;
      case CharacterEmotion.thinking:
        return Quixote2DExpression.thinking;
      case CharacterEmotion.determined:
        return Quixote2DExpression.determined;
      case CharacterEmotion.surprised:
        return Quixote2DExpression.surprised;
      case CharacterEmotion.sad:
        return Quixote2DExpression.sad;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DonQuixote2DCharacter(
      size: size,
      pose: _mappedPose,
      expression: _mappedExpression,
      animate: animate,
      pauseTickerInTests: pauseTickerInTests,
      interactive: interactive,
      showShadow: showShadow,
      lookX: (yaw * 2.5).clamp(-1.0, 1.0),
      lookY: (-pitch * 2.5).clamp(-1.0, 1.0),
    );
  }
}
