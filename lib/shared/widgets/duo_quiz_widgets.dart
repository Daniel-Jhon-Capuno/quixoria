import 'dart:math';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/sound_service.dart';
import 'duo_button.dart';
import 'quixote_2d_character.dart';
import 'quixote_2d_engine.dart';

/// Prominent Duolingo-style asking mascot paired with a clean pointed speech
/// bubble holding the quiz question.
class DuoMascotSpeechPrompt extends StatelessWidget {
  final String prompt;
  final String? speakerLabel;
  final Quixote2DStateMachine? controller;
  final Quixote2DPose pose;
  final Quixote2DExpression expression;
  final bool darkCanvas;
  final Color? accentColor;
  final Widget? leadingMascotOverride;

  const DuoMascotSpeechPrompt({
    super.key,
    required this.prompt,
    this.speakerLabel,
    this.controller,
    this.pose = Quixote2DPose.thinking,
    this.expression = Quixote2DExpression.thinking,
    this.darkCanvas = false,
    this.accentColor,
    this.leadingMascotOverride,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = darkCanvas || theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final mascotSize = screenWidth < 380 ? 104.0 : 122.0;

    final bubbleFill = darkCanvas
        ? Colors.white.withValues(alpha: 0.09)
        : (theme.cardTheme.color ?? theme.colorScheme.surface);
    final bubbleBorder = darkCanvas
        ? (accentColor ?? Colors.white).withValues(alpha: 0.28)
        : theme.dividerColor.withValues(alpha: isDark ? 0.45 : 0.65);
    final textColor = darkCanvas ? Colors.white : theme.colorScheme.onSurface;
    final labelColor = accentColor ?? theme.colorScheme.primary;

    final mascotWidget = leadingMascotOverride ??
        DonQuixote2DCharacter(
          key: const Key('duo_asking_mascot'),
          size: mascotSize,
          controller: controller,
          pose: pose,
          expression: expression,
          interactive: true,
          pauseTickerInTests: true,
          showShadow: false,
        );

    return Row(
      key: const Key('duo_mascot_speech_prompt'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        mascotWidget,
        const SizedBox(width: 4),
        // Speech bubble with left-pointing tail toward Don Quixote
        Expanded(
          child: CustomPaint(
            painter: _SpeechBubblePainter(
              fillColor: bubbleFill,
              borderColor: bubbleBorder,
              borderWidth: 1.8,
              tailWidth: 11,
              tailHeight: 16,
              radius: 20,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 15, 16, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (speakerLabel != null && speakerLabel!.isNotEmpty) ...[
                    Text(
                      speakerLabel!,
                      style: AppTypography.labelMedium.copyWith(
                        color: labelColor,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    prompt,
                    style: AppTypography.titleLarge.copyWith(
                      fontSize: screenWidth < 380 ? 17.5 : 19.0,
                      fontWeight: FontWeight.w900,
                      color: textColor,
                      height: 1.32,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SpeechBubblePainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;
  final double borderWidth;
  final double tailWidth;
  final double tailHeight;
  final double radius;

  const _SpeechBubblePainter({
    required this.fillColor,
    required this.borderColor,
    required this.borderWidth,
    required this.tailWidth,
    required this.tailHeight,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final left = tailWidth;
    final right = size.width;
    final top = 0.0;
    final bottom = size.height;
    if (right <= left + 4 || bottom <= 4) return;

    final maxTailHalf = max(0.0, (bottom - 8) / 2);
    final halfTail = min(tailHeight / 2, maxTailHalf);
    final maxR = max(0.0, min((right - left) / 2, (bottom / 2) - halfTail));
    final r = radius.clamp(0.0, maxR);
    final midY = bottom * 0.5;

    final path = Path()
      ..moveTo(left + r, top)
      ..lineTo(right - r, top)
      ..quadraticBezierTo(right, top, right, top + r)
      ..lineTo(right, bottom - r)
      ..quadraticBezierTo(right, bottom, right - r, bottom)
      ..lineTo(left + r, bottom)
      ..quadraticBezierTo(left, bottom, left, bottom - r)
      // Tail pointing left toward mascot
      ..lineTo(left, midY + halfTail)
      ..lineTo(0, midY)
      ..lineTo(left, midY - halfTail)
      ..lineTo(left, top + r)
      ..quadraticBezierTo(left, top, left + r, top)
      ..close();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _SpeechBubblePainter oldDelegate) {
    return fillColor != oldDelegate.fillColor ||
        borderColor != oldDelegate.borderColor ||
        borderWidth != oldDelegate.borderWidth;
  }
}

/// Chunky Duolingo-proportioned tactile 3D pressable choice button.
/// Supports both stacked full-width buttons and 2x2 short-option cards with
/// physical press-down depth (no white gloss strips).
class DuoChoiceButton extends StatefulWidget {
  final String text;
  final String? badgeLabel;
  final bool isSelected;
  final bool isAnswered;
  final bool isCorrectOption;
  final bool isGridCard;
  final bool darkCanvas;
  final Color? selectedColor;
  final Color? successColor;
  final Color? errorColor;
  final Color? textColorOverride;
  final Color? backgroundOverride;
  final Color? borderOverride;
  final VoidCallback? onTap;
  final Animation<double>? shakeAnimation;
  final Animation<double>? bounceAnimation;
  final Widget? trailing;

  const DuoChoiceButton({
    super.key,
    required this.text,
    this.badgeLabel,
    this.isSelected = false,
    this.isAnswered = false,
    this.isCorrectOption = false,
    this.isGridCard = false,
    this.darkCanvas = false,
    this.selectedColor,
    this.successColor,
    this.errorColor,
    this.textColorOverride,
    this.backgroundOverride,
    this.borderOverride,
    this.onTap,
    this.shakeAnimation,
    this.bounceAnimation,
    this.trailing,
  });

  @override
  State<DuoChoiceButton> createState() => _DuoChoiceButtonState();
}

class _DuoChoiceButtonState extends State<DuoChoiceButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = widget.darkCanvas || theme.brightness == Brightness.dark;
    final isCompactHeight = MediaQuery.sizeOf(context).height < 680;
    const double bevelDepth = 4.2;

    final activeColor = widget.selectedColor ?? theme.colorScheme.primary;
    final okColor = widget.successColor ?? AppColors.successGreen;
    final badColor = widget.errorColor ?? AppColors.energyRed;

    Color bg = widget.backgroundOverride ??
        (widget.darkCanvas
            ? Colors.white.withValues(alpha: 0.08)
            : (theme.cardTheme.color ?? theme.colorScheme.surface));
    Color borderColor = widget.borderOverride ??
        (widget.darkCanvas
            ? Colors.white.withValues(alpha: 0.22)
            : theme.dividerColor.withValues(alpha: isDark ? 0.52 : 0.65));
    Color textColor = widget.textColorOverride ??
        (widget.darkCanvas ? Colors.white : theme.colorScheme.onSurface);

    if (widget.isAnswered) {
      if (widget.isCorrectOption) {
        bg = okColor.withValues(alpha: isDark ? 0.24 : 0.14);
        borderColor = okColor;
        textColor = widget.textColorOverride ??
            (isDark ? okColor : (widget.darkCanvas ? Colors.white : theme.colorScheme.onSurface));
      } else if (widget.isSelected) {
        bg = badColor.withValues(alpha: isDark ? 0.24 : 0.14);
        borderColor = badColor;
        textColor = widget.textColorOverride ??
            (isDark ? const Color(0xFFFEB2B2) : badColor);
      }
    } else if (widget.isSelected) {
      bg = activeColor.withValues(alpha: isDark ? 0.22 : 0.14);
      borderColor = activeColor;
      textColor = widget.textColorOverride ??
          (widget.darkCanvas ? Colors.white : activeColor);
    }

    final lipColor = (widget.isSelected || widget.isAnswered)
        ? Color.alphaBlend(Colors.black.withValues(alpha: 0.22), borderColor)
        : (widget.darkCanvas
            ? Colors.black.withValues(alpha: 0.45)
            : Color.alphaBlend(Colors.black.withValues(alpha: isDark ? 0.35 : 0.16), borderColor));

    final isDown = _pressed && widget.onTap != null;

    Widget tile = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) {
              HapticService.instance.light();
              setState(() => _pressed = true);
            },
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            },
      onTapCancel: () {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 65),
        curve: Curves.easeOut,
        margin: EdgeInsets.only(
          top: isDown ? bevelDepth : 0,
          bottom: isDown ? 0 : bevelDepth,
        ),
        constraints: BoxConstraints(
          minHeight: widget.isGridCard
              ? (isCompactHeight ? 90 : 116)
              : (isCompactHeight ? 58 : 66),
        ),
        padding: widget.isGridCard
            ? EdgeInsets.fromLTRB(12, isCompactHeight ? 8 : 12, 12, isCompactHeight ? 10 : 14)
            : EdgeInsets.symmetric(horizontal: 18, vertical: isCompactHeight ? 13 : 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: borderColor,
            width: widget.isSelected || widget.isAnswered ? 2.4 : 1.8,
          ),
          boxShadow: isDown
              ? const []
              : [
                  BoxShadow(
                    color: lipColor,
                    offset: const Offset(0, bevelDepth),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: widget.isGridCard
            ? _buildGridContent(theme, isDark, activeColor, okColor, badColor, textColor)
            : _buildRowContent(theme, isDark, activeColor, okColor, badColor, textColor),
      ),
    );

    if (widget.isAnswered && widget.isSelected && !widget.isCorrectOption && widget.shakeAnimation != null) {
      tile = AnimatedBuilder(
        animation: widget.shakeAnimation!,
        builder: (context, child) {
          final val = widget.shakeAnimation!.value;
          final wobble = sin(val * pi * 4) * (1.0 - val) * 9.0;
          return Transform.translate(offset: Offset(wobble, 0), child: child);
        },
        child: tile,
      );
    } else if (widget.isAnswered && widget.isCorrectOption && widget.bounceAnimation != null) {
      tile = AnimatedBuilder(
        animation: widget.bounceAnimation!,
        builder: (context, child) {
          final val = widget.bounceAnimation!.value;
          final scale = 1.0 + (sin(val * pi) * 0.035);
          return Transform.scale(scale: scale, child: child);
        },
        child: tile,
      );
    }

    return tile;
  }

  Widget _buildGridContent(
    ThemeData theme,
    bool isDark,
    Color activeColor,
    Color okColor,
    Color badColor,
    Color textColor,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (widget.badgeLabel != null)
              _buildBadge(theme, isDark, activeColor, okColor, badColor, size: 28)
            else
              const SizedBox(width: 28, height: 28),
            if (widget.isAnswered && widget.isCorrectOption)
              Icon(Icons.check_circle_rounded, color: okColor, size: 22)
            else if (widget.isAnswered && widget.isSelected && !widget.isCorrectOption)
              Icon(Icons.cancel_rounded, color: badColor, size: 22),
          ],
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            widget.text,
            textAlign: TextAlign.center,
            style: AppTypography.titleSmall.copyWith(
              fontSize: 17,
              color: textColor,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _buildRowContent(
    ThemeData theme,
    bool isDark,
    Color activeColor,
    Color okColor,
    Color badColor,
    Color textColor,
  ) {
    return Row(
      children: [
        if (widget.badgeLabel != null) ...[
          _buildBadge(theme, isDark, activeColor, okColor, badColor, size: 36),
          const SizedBox(width: 14),
        ],
        Expanded(
          child: Text(
            widget.text,
            style: AppTypography.bodyLarge.copyWith(
              fontSize: 17.5,
              color: textColor,
              fontWeight: widget.isSelected ? FontWeight.w900 : FontWeight.w700,
              height: 1.32,
            ),
          ),
        ),
        if (widget.trailing != null) ...[
          const SizedBox(width: 8),
          widget.trailing!,
        ] else if (widget.isAnswered && widget.isCorrectOption) ...[
          const SizedBox(width: 10),
          Icon(Icons.check_circle_rounded, color: okColor, size: 26),
        ] else if (widget.isAnswered && widget.isSelected && !widget.isCorrectOption) ...[
          const SizedBox(width: 10),
          Icon(Icons.cancel_rounded, color: badColor, size: 26),
        ],
      ],
    );
  }

  Widget _buildBadge(
    ThemeData theme,
    bool isDark,
    Color activeColor,
    Color okColor,
    Color badColor, {
    required double size,
  }) {
    Color badgeBg = widget.darkCanvas
        ? Colors.white.withValues(alpha: 0.14)
        : (isDark ? Colors.white.withValues(alpha: 0.10) : AppColors.parchmentWarm);
    Color badgeFg = widget.darkCanvas ? Colors.white : theme.colorScheme.onSurface;

    if (widget.isAnswered && widget.isCorrectOption) {
      badgeBg = okColor;
      badgeFg = Colors.white;
    } else if (widget.isAnswered && widget.isSelected && !widget.isCorrectOption) {
      badgeBg = badColor;
      badgeFg = Colors.white;
    } else if (widget.isSelected) {
      badgeBg = activeColor;
      badgeFg = theme.colorScheme.onPrimary;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(11),
      ),
      alignment: Alignment.center,
      child: Text(
        widget.badgeLabel!,
        style: AppTypography.labelLarge.copyWith(
          fontWeight: FontWeight.w900,
          fontSize: size >= 34 ? 15 : 13,
          color: badgeFg,
        ),
      ),
    );
  }
}

/// Chunky Duolingo-style 3D tactile word / phrase chip for Cloze, Reorder, and Quote Shrine.
class DuoWordChip extends StatefulWidget {
  final String label;
  final bool isPlaced;
  final bool darkCanvas;
  final Color? accentColor;
  final VoidCallback? onTap;

  const DuoWordChip({
    super.key,
    required this.label,
    this.isPlaced = false,
    this.darkCanvas = false,
    this.accentColor,
    this.onTap,
  });

  @override
  State<DuoWordChip> createState() => _DuoWordChipState();
}

class _DuoWordChipState extends State<DuoWordChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = widget.darkCanvas || theme.brightness == Brightness.dark;
    final accent = widget.accentColor ?? theme.colorScheme.primary;
    const double bevelDepth = 3.5;
    final isDown = _pressed && widget.onTap != null;

    final bg = widget.isPlaced
        ? accent.withValues(alpha: isDark ? 0.30 : 0.16)
        : (widget.darkCanvas
            ? Colors.white.withValues(alpha: 0.12)
            : (isDark ? const Color(0xFF23262E) : Colors.white));
    final border = widget.isPlaced
        ? accent
        : (widget.darkCanvas
            ? Colors.white.withValues(alpha: 0.25)
            : theme.dividerColor.withValues(alpha: 0.65));
    final lip = widget.isPlaced
        ? Color.alphaBlend(Colors.black.withValues(alpha: 0.25), accent)
        : Color.alphaBlend(Colors.black.withValues(alpha: isDark ? 0.40 : 0.18), border);
    final fg = widget.isPlaced
        ? (widget.darkCanvas ? Colors.white : accent)
        : (widget.darkCanvas ? Colors.white : theme.colorScheme.onSurface);

    return GestureDetector(
      onTapDown: widget.onTap == null
          ? null
          : (_) {
              HapticService.instance.light();
              setState(() => _pressed = true);
            },
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onTap?.call();
            },
      onTapCancel: () {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        margin: EdgeInsets.only(
          top: isDown ? bevelDepth : 0,
          bottom: isDown ? 0 : bevelDepth,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: widget.isPlaced ? 2.2 : 1.7),
          boxShadow: isDown
              ? const []
              : [
                  BoxShadow(
                    color: lip,
                    offset: const Offset(0, bevelDepth),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Text(
          widget.label,
          style: AppTypography.titleSmall.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 15.5,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// Snappy staggered entrance used for Duolingo quiz answer buttons.
class DuoStaggeredEntrance extends StatelessWidget {
  final int index;
  final Widget child;

  const DuoStaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final durationMs = (200 + (index * 45)).clamp(200, 420);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: durationMs),
      curve: Curves.easeOutCubic,
      builder: (context, t, inner) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * 14.0),
            child: inner,
          ),
        );
      },
      child: child,
    );
  }
}

/// Full-screen Duolingo-style pacing intermission shown mid-lesson for hot
/// streaks (3 / 5 in a row!) or right before the Mistake Review round.
class DuoPhaseIntermission extends StatelessWidget {
  final Key? screenKey;
  final String badgeText;
  final String title;
  final String subtitle;
  final String buttonText;
  final Color accentColor;
  final Quixote2DPose pose;
  final Quixote2DExpression expression;
  final VoidCallback onContinue;

  const DuoPhaseIntermission({
    super.key,
    this.screenKey,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.accentColor,
    required this.pose,
    required this.expression,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      key: screenKey,
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  badgeText.toUpperCase(),
                  style: AppTypography.labelMedium.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.86, end: 1.0),
                duration: const Duration(milliseconds: 380),
                curve: Curves.elasticOut,
                builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
                child: DonQuixote2DCharacter(
                  size: 168,
                  pose: pose,
                  expression: expression,
                  interactive: true,
                  pauseTickerInTests: true,
                  showShadow: true,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.displaySmall.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppTypography.bodyLarge.copyWith(
                  fontSize: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const Spacer(),
              DuoButton(
                key: const Key('duo_intermission_continue_btn'),
                text: buttonText,
                variant: DuoButtonVariant.primary,
                height: 54,
                onPressed: () {
                  HapticService.instance.medium();
                  SoundService.instance.play(Sfx.tap);
                  onContinue();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
