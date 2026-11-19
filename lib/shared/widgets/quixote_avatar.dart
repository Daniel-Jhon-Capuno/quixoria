import 'package:flutter/material.dart';
import 'quixote_2d_character.dart';
import 'quixote_2d_engine.dart';

enum QuixoteMood {
  proud,
  inquiring,
  caution,
  triumphant,
  sad,
}

/// Upgraded QuixoteAvatar powered by the Duolingo-style 2D animated vector rig.
///
/// Runs live 60 FPS animations across all pop-ups, sheets, and headers in the app
/// while automatically pausing unbounded tickers during automated widget tests
/// that call `pumpAndSettle()`.
class QuixoteAvatar extends StatelessWidget {
  final double size;
  final QuixoteMood mood;
  final bool showGoldBorder;
  final Quixote2DPose? poseOverride;
  final Quixote2DExpression? expressionOverride;
  final bool animate;
  final bool interactive;
  final bool showShadow;

  const QuixoteAvatar({
    super.key,
    this.size = 80,
    this.mood = QuixoteMood.proud,
    this.showGoldBorder = true,
    this.poseOverride,
    this.expressionOverride,
    this.animate = true,
    this.interactive = false,
    this.showShadow = true,
  });

  Quixote2DExpression get _expression {
    if (expressionOverride != null) return expressionOverride!;
    switch (mood) {
      case QuixoteMood.proud:
        return Quixote2DExpression.happy;
      case QuixoteMood.inquiring:
        return Quixote2DExpression.thinking;
      case QuixoteMood.caution:
        return Quixote2DExpression.determined;
      case QuixoteMood.triumphant:
        return Quixote2DExpression.excited;
      case QuixoteMood.sad:
        return Quixote2DExpression.sad;
    }
  }

  Quixote2DPose get _pose {
    if (poseOverride != null) return poseOverride!;
    switch (mood) {
      case QuixoteMood.proud:
        return Quixote2DPose.idle;
      case QuixoteMood.inquiring:
        return Quixote2DPose.thinking;
      case QuixoteMood.caution:
        return Quixote2DPose.idle;
      case QuixoteMood.triumphant:
        return Quixote2DPose.celebration;
      case QuixoteMood.sad:
        return Quixote2DPose.idle;
    }
  }

  @override
  Widget build(BuildContext context) {
    return DonQuixote2DCharacter(
      size: size,
      pose: _pose,
      expression: _expression,
      animate: animate,
      pauseTickerInTests: true,
      interactive: interactive,
      showShadow: showShadow,
    );
  }
}
