import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import 'quixote_2d_character.dart';
import 'quixote_2d_engine.dart';

enum MascotPose {
  idle,          // 1. IDLE: Gentle breathing chest rise, spear & windmill book
  greeting,      // 2. GREETING / JUMP: Joyful leap with raised fist & dust puffs
  walking,       // 3. WALKING: Bouncy double-bounce march, step dust, billowing cape
  celebration,   // 4. CELEBRATION: Double-hop hoisting Windmill Book overhead, star eyes
  encouraging,   // 5. ENCOURAGING: Warm supportive stance & happy expression
  thinking,      // 6. THINKING / HINT: Hand under beard, cocked brow, glowing lightbulb
  reading,       // 7. READING: Cozy seated pose with animated page-turning storybook
  lessonComplete,// 8. LESSON COMPLETE / CHECKLIST: Green-checkmark clipboard & happy smile
  jump,          // Explicit alias for joyful high leap clip
  checklist,     // Explicit alias for green-checkmark clipboard clip
}

enum QuixoteExpression {
  idle,
  thinking,
  triumphant,
  encouraging,
  vigilant,
  sad,
  surprised,
  happy,
}

/// Interactive Duolingo-grade 2D animated Don Quixote companion.
///
/// Features all 7 fluid animation clips (`idle`, `walking`, `jump`,
/// `celebration`, `reading`, `thinking`, `checklist`), all 7 layerable
/// expressions (`neutral`, `happy`, `excited`, `thinking`, `sad`,
/// `surprised`, `determined`), zone-aware tap reactions (hat, mustache,
/// book, spear, cape, face, plus 4x rapid-tap Super Streak Easter egg),
/// and 2.5D head-turn parallax look-at tracking.
class QuixoteMascot extends StatefulWidget {
  final String activeBookTitle;
  final int streakDays;
  final QuixoteExpression expression;
  final MascotPose? poseOverride;
  final Quixote2DExpression? expressionOverride;
  final double size;
  final bool interactive;
  final bool showSpeechBubble;
  final String? customSpeech;
  final bool stationary;
  final bool showShadow;
  final bool pauseTickerInTests;

  const QuixoteMascot({
    super.key,
    this.activeBookTitle = 'Quixoria',
    this.streakDays = 1,
    this.expression = QuixoteExpression.idle,
    this.poseOverride,
    this.expressionOverride,
    this.size = 82,
    this.interactive = true,
    this.showSpeechBubble = true,
    this.customSpeech,
    this.stationary = false,
    this.showShadow = true,
    this.pauseTickerInTests = false,
  });

  @override
  State<QuixoteMascot> createState() => _QuixoteMascotState();
}

class _QuixoteMascotState extends State<QuixoteMascot>
    with SingleTickerProviderStateMixin {
  late Quixote2DStateMachine _machine;
  late AnimationController _bubbleController;

  bool _showBubble = true;
  int _quoteIndex = 0;
  String? _reactionSpeech;

  MascotPose get currentPose {
    if (widget.poseOverride != null) return widget.poseOverride!;
    switch (widget.expression) {
      case QuixoteExpression.thinking:
        return MascotPose.thinking;
      case QuixoteExpression.triumphant:
        return MascotPose.celebration;
      case QuixoteExpression.encouraging:
        return MascotPose.encouraging;
      case QuixoteExpression.vigilant:
      case QuixoteExpression.sad:
      case QuixoteExpression.surprised:
      case QuixoteExpression.happy:
      case QuixoteExpression.idle:
        return MascotPose.idle;
    }
  }

  Quixote2DPose get _mapped2DPose {
    switch (currentPose) {
      case MascotPose.idle:
      case MascotPose.encouraging:
        return Quixote2DPose.idle;
      case MascotPose.greeting:
      case MascotPose.jump:
        return Quixote2DPose.jump;
      case MascotPose.walking:
        return Quixote2DPose.walking;
      case MascotPose.celebration:
        return Quixote2DPose.celebration;
      case MascotPose.thinking:
        return Quixote2DPose.thinking;
      case MascotPose.reading:
        return Quixote2DPose.reading;
      case MascotPose.lessonComplete:
      case MascotPose.checklist:
        return Quixote2DPose.checklist;
    }
  }

  Quixote2DExpression get _mapped2DExpression {
    if (widget.expressionOverride != null) return widget.expressionOverride!;
    switch (widget.expression) {
      case QuixoteExpression.thinking:
        return Quixote2DExpression.thinking;
      case QuixoteExpression.triumphant:
        return Quixote2DExpression.excited;
      case QuixoteExpression.encouraging:
      case QuixoteExpression.happy:
        return Quixote2DExpression.happy;
      case QuixoteExpression.vigilant:
        return Quixote2DExpression.determined;
      case QuixoteExpression.sad:
        return Quixote2DExpression.sad;
      case QuixoteExpression.surprised:
        return Quixote2DExpression.surprised;
      case QuixoteExpression.idle:
        return kQuixote2DClips[_mapped2DPose]!.defaultExpression;
    }
  }

  List<String> get _quotes {
    if (widget.customSpeech != null) {
      return [widget.customSpeech!];
    }
    switch (currentPose) {
      case MascotPose.thinking:
        return const [
          '“Ponder the motives carefully, noble scholar.”',
          '“The memory of chapters past holds the secret key!”',
          '“Steady thy gaze; true wisdom demands reflection.”',
          '“Let not tricky phrasing confound thy knightly intellect!”',
        ];
      case MascotPose.celebration:
        return const [
          '“Splendid! Thy knightly stroke strikes true!”',
          '“Honor and glory to thy sharp scholarship!”',
          '“A triumph worthy of the chronicles of chivalry!”',
          '“Even Dulcinea herself would marvel at thy erudition!”',
        ];
      case MascotPose.lessonComplete:
      case MascotPose.checklist:
        return const [
          '“Every objective checked and mastered! Well done, scholar!”',
          '“Thy quest scroll is complete with knightly precision!”',
        ];
      case MascotPose.encouraging:
        return const [
          '“Valiant effort, Sir Knight! A true warrior learns from every duel.”',
          '“Steady thy lance! We shall master this trial together.”',
          '“A stumbled step is not defeat; stand resolute and press on!”',
          '“Every master of letters was once a squire in training.”',
        ];
      case MascotPose.greeting:
      case MascotPose.jump:
        return const [
          '“Greetings, noble traveler! Ready to explore today’s chronicles?”',
          '“Welcome back! The path of chivalry and wisdom awaits!”',
        ];
      case MascotPose.reading:
        return const [
          '“Ah, the magic of the written page! Every word opens a new kingdom.”',
          '“Quietude and wonder... the greatest treasures of an errant reader.”',
        ];
      case MascotPose.walking:
        return const [
          '“Step by step, chapter by chapter, we march toward greatness!”',
          '“Onward, brave companion! The road of adventure calls!”',
        ];
      case MascotPose.idle:
        return [
          '“He who reads much and walks much, goes far and knows much. Press forward!”',
          '“Dost thou sense giants on the horizon? Nay, only grand chapters in ${widget.activeBookTitle}!”',
          '“Thy ${widget.streakDays}-day campfire burns bright! Complete today\'s quest before midnight.”',
          '“Sancho would urge us to take a siesta, but honor and glory call us to read!”',
          '“Too much sanity is madness! Dare to dream with every passage turned.”',
          '“Keep thy lance steady, noble reader. Every quest conquered awards precious gems!”',
        ];
    }
  }

  @override
  void initState() {
    super.initState();
    _machine = Quixote2DStateMachine(
      initialPose: _mapped2DPose,
      initialExpression: _mapped2DExpression,
    );
    _machine.onSpeech = _handleReactionSpeech;

    _bubbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant QuixoteMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newPose = _mapped2DPose;
    final newExpr = _mapped2DExpression;
    if (widget.poseOverride != oldWidget.poseOverride ||
        widget.expression != oldWidget.expression ||
        widget.expressionOverride != oldWidget.expressionOverride) {
      _reactionSpeech = null;
      if (_machine.pose != newPose) {
        _machine.setPose(newPose, newExpression: newExpr);
      } else if (_machine.expression != newExpr) {
        _machine.setExpression(newExpr);
      }
    }
    if (widget.customSpeech != oldWidget.customSpeech) {
      _reactionSpeech = null;
    }
  }

  @override
  void dispose() {
    _machine.dispose();
    _bubbleController.dispose();
    super.dispose();
  }

  void _handleReactionSpeech(String text) {
    if (!mounted || !widget.showSpeechBubble) return;
    setState(() {
      if (widget.customSpeech == null) {
        _reactionSpeech = '“$text”';
      } else {
        _quoteIndex = (_quoteIndex + 1) % _quotes.length;
      }
      _showBubble = true;
      if (!_bubbleController.isAnimating) {
        _bubbleController.forward(from: 0.0);
      }
    });
  }

  void _handleTapZone(Quixote2DTapZone zone) {
    if (!mounted || !widget.showSpeechBubble) return;
    if (widget.customSpeech != null) {
      setState(() {
        _quoteIndex = (_quoteIndex + 1) % _quotes.length;
        _showBubble = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final mascotWidget = DonQuixote2DCharacter(
      size: widget.size,
      pose: _mapped2DPose,
      expression: _mapped2DExpression,
      controller: _machine,
      animate: !widget.stationary,
      pauseTickerInTests: widget.pauseTickerInTests,
      interactive: widget.interactive,
      showShadow: widget.showShadow && !widget.stationary,
      onTapZone: _handleTapZone,
    );

    if (!widget.showSpeechBubble) {
      return mascotWidget;
    }

    final displaySpeech =
        _reactionSpeech ?? _quotes[_quoteIndex % _quotes.length];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_showBubble)
          FadeTransition(
            opacity: _bubbleController,
            child: ScaleTransition(
              scale: CurvedAnimation(
                parent: _bubbleController,
                curve: Curves.easeOutBack,
              ),
              alignment: Alignment.bottomCenter,
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                constraints: const BoxConstraints(maxWidth: 320),
                decoration: BoxDecoration(
                  color: theme.cardTheme.color ?? theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.antiqueGold.withValues(alpha: 0.8),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.antiqueGold
                          .withValues(alpha: isDark ? 0.2 : 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.record_voice_over_rounded,
                              size: 14,
                              color: AppColors.antiqueGold,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'DON QUIXOTE SPEAKS',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.antiqueGold,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          displaySpeech,
                          style: AppTypography.bodySmall.copyWith(
                            fontStyle: FontStyle.italic,
                            color: theme.colorScheme.onSurface,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tap his hat, mustache, spear, or book to play!',
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 9.5,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      top: -6,
                      right: -6,
                      child: IconButton(
                        icon: const Icon(Icons.close_rounded, size: 16),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.5),
                        onPressed: () {
                          setState(() {
                            _showBubble = false;
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        mascotWidget,
      ],
    );
  }
}
