import 'package:flutter/material.dart';
import '../../app/theme/app_typography.dart';
import 'quixote_2d_character.dart';
import 'quixote_2d_engine.dart';

/// Duolingo-style animated Don Quixote empty-state showcase.
///
/// Renders Don Quixote wearing the user's currently equipped live Wardrobe
/// in a context-matched animation clip (`reading`, `thinking`, or `idle`)
/// and lets the user tap him for a playful reaction.
class QuixoteEmptyState extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Quixote2DPose pose;
  final Quixote2DExpression expression;
  final double mascotSize;
  final Widget? action;

  const QuixoteEmptyState({
    super.key,
    required this.title,
    this.subtitle,
    this.pose = Quixote2DPose.thinking,
    this.expression = Quixote2DExpression.thinking,
    this.mascotSize = 112,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DonQuixote2DCharacter(
              size: mascotSize,
              pose: pose,
              expression: expression,
              interactive: true,
              pauseTickerInTests: true,
              showShadow: true,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.titleMedium.copyWith(
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.onSurface,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.70),
                  height: 1.4,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
