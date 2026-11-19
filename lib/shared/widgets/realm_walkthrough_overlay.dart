import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import 'blur_dissolve_transition.dart';
import 'duo_button.dart';
import 'quixote_2d_character.dart';
import 'quixote_2d_engine.dart';

class _WalkthroughStep {
  final int tabIndex;
  final String tabLabel;
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;
  final Quixote2DPose pose;
  final Quixote2DExpression expression;
  final List<(IconData, String)> highlights;

  const _WalkthroughStep({
    required this.tabIndex,
    required this.tabLabel,
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.pose,
    required this.expression,
    required this.highlights,
  });
}

/// Interactive 6-tab walkthrough tutorial presented automatically to new
/// Quixoria accounts after onboarding (and replayable anytime from Settings).
///
/// Switches the live app tab behind a translucent scrim while Don Quixote
/// introduces each tab (`Quest`, `Library`, `Notes`, `Bazaar`, `Feed`, `Profile`)
/// with an animated pointer directly above the corresponding bottom navigation tab.
class RealmWalkthroughOverlay extends StatefulWidget {
  final int currentTabIndex;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onComplete;

  const RealmWalkthroughOverlay({
    super.key,
    required this.currentTabIndex,
    required this.onNavigateTab,
    required this.onComplete,
  });

  @override
  State<RealmWalkthroughOverlay> createState() => _RealmWalkthroughOverlayState();
}

class _RealmWalkthroughOverlayState extends State<RealmWalkthroughOverlay>
    with SingleTickerProviderStateMixin {
  int _stepIndex = 0;
  int _slideDirection = 1;
  late AnimationController _pointerBounceController;
  late Animation<double> _pointerBounce;

  static const List<_WalkthroughStep> _steps = [
    _WalkthroughStep(
      tabIndex: 0,
      tabLabel: 'Quest',
      title: 'Thy Quest Map',
      description:
          'Follow the winding path to read chapters, conquer recall quizzes, chat at Campfire Parleys, and battle chapter bosses. Tap the top flame icon anytime to view your Streak Board!',
      icon: Icons.explore_rounded,
      accentColor: AppColors.streakOrange,
      pose: Quixote2DPose.idle,
      expression: Quixote2DExpression.excited,
      highlights: [
        (Icons.route_rounded, 'Story Path'),
        (Icons.local_fire_department_rounded, 'Streaks & Quests'),
        (Icons.local_fire_department_outlined, 'Campfire Parleys'),
      ],
    ),
    _WalkthroughStep(
      tabIndex: 1,
      tabLabel: 'Library',
      title: 'The Grand Library',
      description:
          'Browse your owned classic volumes, switch your active reading expedition anytime, and track chapter mastery across every book in your collection.',
      icon: Icons.auto_stories_rounded,
      accentColor: AppColors.antiqueGold,
      pose: Quixote2DPose.reading,
      expression: Quixote2DExpression.happy,
      highlights: [
        (Icons.menu_book_rounded, 'Owned Classics'),
        (Icons.swap_horiz_rounded, 'Switch Books'),
        (Icons.verified_rounded, 'Track Mastery'),
      ],
    ),
    _WalkthroughStep(
      tabIndex: 2,
      tabLabel: 'Notes',
      title: 'Thy Reading Notebook',
      description:
          'Review saved vocabulary in your Spaced-Repetition Word Bank (+5 Gems each), organize chapter reflections by book, collect Quote Cards, and jot notes even offline — they auto-sync once online!',
      icon: Icons.book_rounded,
      accentColor: AppColors.successGreen,
      pose: Quixote2DPose.thinking,
      expression: Quixote2DExpression.happy,
      highlights: [
        (Icons.style_rounded, 'Word Bank (+5 Gems)'),
        (Icons.format_quote_rounded, 'Notes & Quotes'),
        (Icons.cloud_done_rounded, 'Works Offline'),
      ],
    ),
    _WalkthroughStep(
      tabIndex: 3,
      tabLabel: 'Bazaar',
      title: 'The Bazaar Shop',
      description:
          'Claim your Daily Chest and spend earned Gems or Golden Keys on new Classic Literature, Realm Themes, Animated Frames & Banners, Streak Freezes, and Don Quixote\'s Wardrobe.',
      icon: Icons.storefront_rounded,
      accentColor: AppColors.gemCyan,
      pose: Quixote2DPose.celebration,
      expression: Quixote2DExpression.excited,
      highlights: [
        (Icons.card_giftcard_rounded, 'Daily Chest'),
        (Icons.palette_rounded, 'Books & Themes'),
        (Icons.checkroom_rounded, 'Cosmetics'),
      ],
    ),
    _WalkthroughStep(
      tabIndex: 4,
      tabLabel: 'Feed',
      title: 'Community & Messages',
      description:
          'Share literary thoughts in All Users (filter between Global Feed and Following Feed), follow fellow scholars, and exchange private 1-on-1 messages with mutual followers in the Following tab.',
      icon: Icons.forum_rounded,
      accentColor: Color(0xFF1CB0F6),
      pose: Quixote2DPose.jump,
      expression: Quixote2DExpression.happy,
      highlights: [
        (Icons.filter_list_rounded, 'Global / Following'),
        (Icons.person_add_alt_1_rounded, 'Follow Scholars'),
        (Icons.chat_bubble_rounded, 'Private Chats'),
      ],
    ),
    _WalkthroughStep(
      tabIndex: 5,
      tabLabel: 'Profile',
      title: 'Thy Knight\'s Profile',
      description:
          'Track your Scholar Rank, tap 2D Achievement Medals, pin Boss Trophies, dress Don Quixote up close in the Wardrobe Studio, and adjust themes or replay this walkthrough anytime in Settings.',
      icon: Icons.shield_rounded,
      accentColor: Color(0xFF9B5DE5),
      pose: Quixote2DPose.celebration,
      expression: Quixote2DExpression.happy,
      highlights: [
        (Icons.military_tech_rounded, '2D Medals & Rank'),
        (Icons.auto_awesome_rounded, 'Wardrobe & Style'),
        (Icons.settings_rounded, 'Settings & Replay'),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pointerBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
    _pointerBounce = Tween<double>(begin: 0.0, end: 6.0).animate(
      CurvedAnimation(
        parent: _pointerBounceController,
        curve: Curves.easeInOutSine,
      ),
    );

    // Ensure the walkthrough opens directly on Tab 0 (Quest)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.currentTabIndex != _steps[0].tabIndex) {
        widget.onNavigateTab(_steps[0].tabIndex);
      }
    });
  }

  @override
  void didUpdateWidget(covariant RealmWalkthroughOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentTabIndex != widget.currentTabIndex) {
      final matchingIdx =
          _steps.indexWhere((s) => s.tabIndex == widget.currentTabIndex);
      if (matchingIdx != -1 && matchingIdx != _stepIndex) {
        setState(() {
          _slideDirection = matchingIdx > _stepIndex ? 1 : -1;
          _stepIndex = matchingIdx;
        });
      }
    }
  }

  @override
  void dispose() {
    _pointerBounceController.dispose();
    super.dispose();
  }

  void _goToStep(int targetIndex) {
    final clamped = targetIndex.clamp(0, _steps.length - 1);
    if (clamped == _stepIndex) return;
    HapticService.instance.light();
    SoundService.instance.play(Sfx.tap);
    setState(() {
      _slideDirection = clamped > _stepIndex ? 1 : -1;
      _stepIndex = clamped;
    });
    widget.onNavigateTab(_steps[clamped].tabIndex);
  }

  void _finishTour({bool celebratory = false}) {
    HapticService.instance.medium();
    SoundService.instance.play(celebratory ? Sfx.reward : Sfx.tap);
    widget.onNavigateTab(0);
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final cardBg = isDark
        ? const Color(0xFF1A1D24)
        : (theme.cardTheme.color ?? const Color(0xFFFAF8F3));
    final textPrimary = isDark ? const Color(0xFFFDFBF7) : const Color(0xFF1A1C19);
    final textMuted = isDark ? const Color(0xFFC5CEC8) : const Color(0xFF565E58);
    final border = theme.dividerColor.withValues(alpha: isDark ? 0.42 : 0.5);

    final step = _steps[_stepIndex];
    final isFirst = _stepIndex == 0;
    final isLast = _stepIndex == _steps.length - 1;
    final rawName = state.profile.name.trim();
    final scholarName = rawName.isEmpty || rawName == 'Alonso Quijano'
        ? 'Valiant Scholar'
        : rawName.split(' ').first;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (_stepIndex > 0) {
            _goToStep(_stepIndex - 1);
          } else {
            _finishTour();
          }
        }
      },
      child: Material(
        key: const Key('realm_walkthrough_overlay'),
        color: Colors.black.withValues(alpha: isDark ? 0.58 : 0.44),
        child: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final tabWidth = constraints.maxWidth / _steps.length;
                final pointerCenterX = (step.tabIndex * tabWidth) + (tabWidth / 2);
                const pillWidth = 104.0;
                final clampedPointerLeft =
                    (pointerCenterX - (pillWidth / 2)).clamp(
                  8.0,
                  (constraints.maxWidth - pillWidth - 8.0).clamp(8.0, double.infinity),
                );

                return Column(
                  children: [
                    // Top translucent breathing room so user clearly sees the live tab!
                    const Spacer(),

                    // Main Quixoria Storybook Walkthrough Card
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 460,
                        maxHeight: constraints.maxHeight * 0.72,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: step.accentColor.withValues(alpha: isDark ? 0.85 : 0.78),
                              width: 2.4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: step.accentColor.withValues(alpha: isDark ? 0.28 : 0.22),
                                offset: const Offset(0, 6),
                                blurRadius: 0,
                              ),
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.32),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // Pinned Header Row: Tab Pill + Skip Tour (overflow-safe at 360px)
                                Row(
                                  children: [
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: step.accentColor.withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(
                                            color: step.accentColor.withValues(alpha: 0.55),
                                            width: 1.3,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              step.icon,
                                              size: 14,
                                              color: step.accentColor,
                                            ),
                                            const SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                'TAB ${_stepIndex + 1}/${_steps.length} • ${step.tabLabel.toUpperCase()}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.labelSmall.copyWith(
                                                  color: step.accentColor,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 10.5,
                                                  letterSpacing: 0.4,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      key: const Key('walkthrough_skip_btn'),
                                      onPressed: () => _finishTour(),
                                      style: TextButton.styleFrom(
                                        foregroundColor: textMuted,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(
                                        'Skip Tour',
                                        style: AppTypography.labelSmall.copyWith(
                                          color: textMuted,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 10),

                                // Interactive 6-Tab Progress Stepper
                                Row(
                                  children: List.generate(_steps.length, (i) {
                                    final active = i == _stepIndex;
                                    final passed = i < _stepIndex;
                                    return Expanded(
                                      child: GestureDetector(
                                        key: Key('walkthrough_step_dot_$i'),
                                        onTap: () => _goToStep(i),
                                        child: Padding(
                                          padding: EdgeInsets.only(
                                            right: i == _steps.length - 1 ? 0 : 5,
                                          ),
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 220),
                                            height: active ? 7 : 5,
                                            decoration: BoxDecoration(
                                              color: active
                                                  ? step.accentColor
                                                  : (passed
                                                      ? primary.withValues(alpha: 0.55)
                                                      : border.withValues(alpha: 0.45)),
                                              borderRadius: BorderRadius.circular(99),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ),

                                const SizedBox(height: 14),

                                // Scrollable Middle Body so Back / Next buttons stay ALWAYS visible on compact screens!
                                Flexible(
                                  child: SingleChildScrollView(
                                    child: FluidSlideFadeSwitcher(
                                      duration: const Duration(milliseconds: 240),
                                      slideDirection: _slideDirection,
                                      child: KeyedSubtree(
                                        key: ValueKey<int>(_stepIndex),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                // Medallion Stage with Live 2D Don Quixote
                                                Container(
                                                  width: 82,
                                                  height: 82,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: step.accentColor.withValues(
                                                      alpha: isDark ? 0.18 : 0.13,
                                                    ),
                                                    border: Border.all(
                                                      color: step.accentColor.withValues(alpha: 0.65),
                                                      width: 2.0,
                                                    ),
                                                  ),
                                                  child: Center(
                                                    child: DonQuixote2DCharacter(
                                                      size: 68,
                                                      pose: step.pose,
                                                      expression: step.expression,
                                                      wardrobe: state.equippedMascotWardrobe,
                                                      interactive: true,
                                                      showShadow: false,
                                                      pauseTickerInTests: true,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      if (isFirst)
                                                        Padding(
                                                          padding: const EdgeInsets.only(bottom: 2),
                                                          child: Text(
                                                            'Greetings, $scholarName!',
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: AppTypography.labelSmall.copyWith(
                                                              color: AppColors.antiqueGold,
                                                              fontWeight: FontWeight.w900,
                                                              letterSpacing: 0.4,
                                                            ),
                                                          ),
                                                        ),
                                                      Text(
                                                        step.title,
                                                        key: const Key('walkthrough_step_title'),
                                                        style: AppTypography.titleLarge.copyWith(
                                                          color: textPrimary,
                                                          fontWeight: FontWeight.w900,
                                                          fontSize: 19,
                                                          height: 1.15,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 5),
                                                      Text(
                                                        step.description,
                                                        style: AppTypography.bodySmall.copyWith(
                                                          color: textMuted,
                                                          fontSize: 12.5,
                                                          height: 1.4,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),

                                            const SizedBox(height: 12),

                                            // 3 Crisp Highlight Pills for this Tab
                                            Wrap(
                                              spacing: 7,
                                              runSpacing: 7,
                                              children: [
                                                for (final h in step.highlights)
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: step.accentColor.withValues(
                                                        alpha: isDark ? 0.16 : 0.11,
                                                      ),
                                                      borderRadius: BorderRadius.circular(12),
                                                      border: Border.all(
                                                        color: step.accentColor.withValues(alpha: 0.4),
                                                        width: 1.2,
                                                      ),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          h.$1,
                                                          size: 13.5,
                                                          color: step.accentColor,
                                                        ),
                                                        const SizedBox(width: 5),
                                                        Text(
                                                          h.$2,
                                                          style: AppTypography.labelSmall.copyWith(
                                                            color: textPrimary,
                                                            fontWeight: FontWeight.w800,
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 14),

                                // Pinned Tactile Duolingo-style 3D Navigation Buttons
                                Row(
                                  children: [
                                    if (!isFirst) ...[
                                      SizedBox(
                                        width: 92,
                                        child: DuoButton(
                                          key: const Key('walkthrough_back_btn'),
                                          text: 'Back',
                                          variant: DuoButtonVariant.outline,
                                          height: 46,
                                          onPressed: () => _goToStep(_stepIndex - 1),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                    ],
                                    Expanded(
                                      child: DuoButton(
                                        key: const Key('walkthrough_next_btn'),
                                        text: isLast ? 'Begin Thy Quest!' : 'Next Tab',
                                        icon: isLast
                                            ? Icons.auto_awesome_rounded
                                            : Icons.arrow_forward_rounded,
                                        variant: isLast
                                            ? DuoButtonVariant.gold
                                            : DuoButtonVariant.primary,
                                        height: 46,
                                        onPressed: isLast
                                            ? () => _finishTour(celebratory: true)
                                            : () => _goToStep(_stepIndex + 1),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Animated Bottom Tab Spotlight Pointer aligned directly over the active tab!
                    SizedBox(
                      height: 52,
                      width: constraints.maxWidth,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutBack,
                            left: clampedPointerLeft,
                            top: 0,
                            width: pillWidth,
                            child: AnimatedBuilder(
                              animation: _pointerBounce,
                              builder: (context, child) => Transform.translate(
                                offset: Offset(0, _pointerBounce.value),
                                child: child,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    key: Key('walkthrough_tab_pointer_${step.tabIndex}'),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: step.accentColor,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.9),
                                        width: 1.6,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: step.accentColor.withValues(alpha: 0.55),
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      step.tabLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: Colors.white.withValues(alpha: 0.95),
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
    );
  }
}
