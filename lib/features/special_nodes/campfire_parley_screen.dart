import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../data/special_nodes_data.dart';
import '../../models/app_theme_preset.dart';
import '../../models/literature.dart';
import '../../models/quest_level.dart';
import '../../shared/widgets/blur_dissolve_transition.dart';
import '../../shared/widgets/duo_button.dart';
import '../../shared/widgets/duo_quiz_widgets.dart';
import '../../shared/widgets/parley_2d_character.dart';
import '../../shared/widgets/reward_celebration.dart';

/// Full-screen interactive Campfire Parley experience featuring:
/// - Starlit animated campfire sky with flickering flames & rising embers
/// - Alive, breathing, blinking Duolingo-style 2D cel-shaded character portrait
///   tailored to the book's archetype (and live Don Quixote wearing your wardrobe!)
/// - Book-authentic bounded emotion ranges (e.g., brooding Gothic leads stay
///   melancholy/solemn/resolved, while bright heroes beam with enthusiasm!)
/// - Pointed Duolingo speech bubble + chunky tactile 3D pressable choice buttons
class CampfireParleyScreen extends StatefulWidget {
  final Literature literature;
  final QuestLevel level;

  const CampfireParleyScreen({
    super.key,
    required this.literature,
    required this.level,
  });

  @override
  State<CampfireParleyScreen> createState() => _CampfireParleyScreenState();
}

class _CampfireParleyScreenState extends State<CampfireParleyScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fireController;
  late CampfireParleyScenario _scenario;
  late ParleyEmotion _currentEmotion;
  ParleyChoice? _selectedChoice;

  @override
  void initState() {
    super.initState();
    _scenario = SpecialNodesData.parleyForBook(widget.literature);
    _currentEmotion = _scenario.clampEmotion(_scenario.openingEmotion);
    _fireController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant CampfireParleyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.literature.id != widget.literature.id ||
        oldWidget.level.id != widget.level.id) {
      _scenario = SpecialNodesData.parleyForBook(widget.literature);
      _currentEmotion = _scenario.clampEmotion(_scenario.openingEmotion);
      _selectedChoice = null;
    }
  }

  @override
  void dispose() {
    _fireController.dispose();
    super.dispose();
  }

  void _cycleAllowedEmotion() {
    final allowed = _scenario.allowedEmotions;
    if (allowed.length <= 1) return;
    HapticService.instance.light();
    SoundService.instance.play(Sfx.toggle);
    setState(() {
      final idx = allowed.indexOf(_currentEmotion);
      _currentEmotion = allowed[(idx + 1) % allowed.length];
    });
  }

  void _selectChoice(ParleyChoice choice) {
    if (_selectedChoice != null) return;
    HapticService.instance.celebration();
    SoundService.instance.play(Sfx.reward);
    setState(() {
      _selectedChoice = choice;
      _currentEmotion = _scenario.emotionForChoice(choice);
    });
  }

  void _claimAndReturn() {
    final choice = _selectedChoice;
    if (choice == null) return;
    final state = context.read<AppState>();
    state.completeQuestLevel(
      literatureId: widget.literature.id,
      levelId: widget.level.id,
      isPerfectScore: true,
    );
    if (state.isOnline) {
      state.addGems(choice.bonusGems);
      state.addLeaderboardXp(35);
    }
    Navigator.pop(context);
    RewardCelebrationOverlay.instance?.launchFlight(gems: choice.bonusGems);
  }

  IconData _traitIcon(String tag) {
    final lower = tag.toLowerCase();
    if (lower.contains('courage') || lower.contains('chivalry') || lower.contains('honor')) {
      return Icons.shield_rounded;
    }
    if (lower.contains('wisdom') || lower.contains('deduction') || lower.contains('insight')) {
      return Icons.auto_awesome_rounded;
    }
    if (lower.contains('empathy') || lower.contains('kind') || lower.contains('warm') || lower.contains('compassion')) {
      return Icons.favorite_rounded;
    }
    if (lower.contains('loyalty') || lower.contains('team') || lower.contains('humility')) {
      return Icons.handshake_rounded;
    }
    if (lower.contains('accountability') || lower.contains('integrity')) {
      return Icons.balance_rounded;
    }
    return Icons.local_fire_department_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _selectedChoice;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final portraitSize = screenWidth < 380 ? 156.0 : 172.0;

    return Scaffold(
      backgroundColor: const Color(0xFF0E1120),
      body: Stack(
        children: [
          // 1. Animated Starlit Campfire Sky & Rising Embers
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _fireController,
              builder: (_, _) => CustomPaint(
                painter: _CampfireSkyPainter(
                  t: _fireController.value,
                  accentColor: _scenario.accentColor,
                ),
              ),
            ),
          ),

          // 2. Foreground Interactive Story Content
          SafeArea(
            child: Column(
              children: [
                // Top Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Colors.white70),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              'CAMPFIRE PARLEY',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.antiqueGold,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.4,
                                fontSize: 10.5,
                              ),
                            ),
                            Text(
                              _scenario.campfireSetting,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18, 2, 18, 28),
                    child: Column(
                      children: [
                        // Alive 2D Duolingo Character Portrait with Firelit Halo & Status Badge
                        AnimatedBuilder(
                          animation: _fireController,
                          builder: (_, child) {
                            final glowPulse = 0.26 + 0.14 * math.sin(_fireController.value * 2 * math.pi);
                            return SizedBox(
                              width: portraitSize + 24,
                              height: portraitSize + 14,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Warm campfire radial halo behind character
                                  Container(
                                    width: portraitSize + 22,
                                    height: portraitSize + 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          const Color(0xFFFF8F00).withValues(alpha: glowPulse),
                                          _scenario.accentColor.withValues(alpha: 0.16),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                  // Crisp Duolingo circular stage frame
                                  Container(
                                    width: portraitSize - 10,
                                    height: portraitSize - 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          const Color(0xFF252242),
                                          _scenario.cloakColor.withValues(alpha: 0.72),
                                        ],
                                      ),
                                      border: Border.all(
                                        color: chosen != null
                                            ? chosen.traitColor
                                            : AppColors.antiqueGold,
                                        width: 3.4,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: (chosen != null
                                                  ? chosen.traitColor
                                                  : const Color(0xFFFF9800))
                                              .withValues(alpha: 0.38),
                                          blurRadius: 20,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: ClipOval(child: child),
                                  ),
                                  // Status Badge Pill (Preserves exact 'LISTENING' / 'INSPIRED' labels!)
                                  Positioned(
                                    bottom: 0,
                                    child: AnimatedContainer(
                                      duration: QuixoriaMotion.micro,
                                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3.5),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: chosen != null
                                              ? [
                                                  chosen.traitColor,
                                                  Color.alphaBlend(
                                                    Colors.black.withValues(alpha: 0.22),
                                                    chosen.traitColor,
                                                  ),
                                                ]
                                              : const [Color(0xFFFF6D00), Color(0xFFD4A338)],
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: Colors.white.withValues(alpha: 0.85),
                                          width: 1.4,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.42),
                                            offset: const Offset(0, 2.5),
                                            blurRadius: 0,
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            chosen != null
                                                ? Icons.auto_awesome_rounded
                                                : Icons.local_fire_department_rounded,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            chosen != null ? 'INSPIRED' : 'LISTENING',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9.8,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.8,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                          child: Parley2DCharacter(
                            characterName: _scenario.characterName,
                            archetype: _scenario.archetype,
                            cloakColor: _scenario.cloakColor,
                            accentColor: _scenario.accentColor,
                            emotion: _currentEmotion,
                            size: portraitSize - 10,
                            onTap: _cycleAllowedEmotion,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Character Name, Role & Book-Authentic Emotion Pill
                        Text(
                          _scenario.characterName,
                          textAlign: TextAlign.center,
                          style: AppTypography.displaySmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              _scenario.characterRole,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.antiqueGold.withValues(alpha: 0.92),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            GestureDetector(
                              key: const Key('parley_emotion_pill'),
                              onTap: _cycleAllowedEmotion,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _scenario.accentColor.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _scenario.accentColor.withValues(alpha: 0.60),
                                    width: 1.2,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _currentEmotion.icon,
                                      size: 12.5,
                                      color: _scenario.accentColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _currentEmotion.label,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                        color: Color.lerp(_scenario.accentColor, Colors.white, 0.35),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Duolingo Pointed Speech Bubble pointing up to the Character!
                        FluidSlideFadeSwitcher(
                          duration: QuixoriaMotion.phaseSwitch,
                          slideDirection: 1,
                          child: CustomPaint(
                            key: ValueKey(chosen?.traitTag ?? 'opening'),
                            painter: _TopPointerBubblePainter(
                              fillColor: const Color(0xFF1A1D33),
                              borderColor: chosen != null
                                  ? chosen.traitColor.withValues(alpha: 0.72)
                                  : _scenario.accentColor.withValues(alpha: 0.48),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  if (chosen != null) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: chosen.traitColor.withValues(alpha: 0.22),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: chosen.traitColor.withValues(alpha: 0.55),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _traitIcon(chosen.traitTag),
                                            size: 13,
                                            color: chosen.traitColor,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            chosen.traitTag.toUpperCase(),
                                            style: AppTypography.labelMedium.copyWith(
                                              color: Color.lerp(
                                                chosen.traitColor,
                                                Colors.white,
                                                0.28,
                                              ),
                                              fontWeight: FontWeight.w900,
                                              fontSize: 11,
                                              letterSpacing: 0.8,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                  Text(
                                    chosen != null
                                        ? chosen.characterReaction
                                        : _scenario.openingLine,
                                    textAlign: TextAlign.center,
                                    style: AppTypography.bodyLarge.copyWith(
                                      color: const Color(0xFFFAF6EE),
                                      fontSize: 16.5,
                                      height: 1.44,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Smooth Phase Transition: 3 Duolingo 3D Choice Buttons -> Insight & Claim
                        FluidSlideFadeSwitcher(
                          duration: QuixoriaMotion.phaseSwitch,
                          slideDirection: 1,
                          child: chosen == null
                              ? Column(
                                  key: const ValueKey('parley_choices_phase'),
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(left: 2, bottom: 12),
                                      child: Text(
                                        _scenario.dilemmaQuestion,
                                        style: AppTypography.titleMedium.copyWith(
                                          color: const Color(0xFFFDF3D0),
                                          fontSize: 16.5,
                                          height: 1.32,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    for (int i = 0; i < _scenario.choices.length; i++)
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 13),
                                        child: DuoStaggeredEntrance(
                                          index: i,
                                          child: _DuoParleyChoiceButton(
                                            choice: _scenario.choices[i],
                                            traitIcon: _traitIcon(_scenario.choices[i].traitTag),
                                            onTap: () => _selectChoice(_scenario.choices[i]),
                                          ),
                                        ),
                                      ),
                                  ],
                                )
                              : Column(
                                  key: const ValueKey('parley_reaction_phase'),
                                  children: [
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF191D34),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: AppColors.antiqueGold.withValues(alpha: 0.42),
                                          width: 1.8,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.48),
                                            offset: const Offset(0, 4),
                                            blurRadius: 0,
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              const Icon(
                                                Icons.menu_book_rounded,
                                                size: 15,
                                                color: AppColors.antiqueGold,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                'LITERARY INSIGHT',
                                                style: AppTypography.labelSmall.copyWith(
                                                  color: AppColors.antiqueGold,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 1.1,
                                                  fontSize: 10.5,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            chosen.bonusInsight,
                                            textAlign: TextAlign.center,
                                            style: AppTypography.bodyMedium.copyWith(
                                              color: const Color(0xFFF3EFE6),
                                              fontSize: 14.5,
                                              height: 1.45,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: [
                                        _rewardChip(
                                          '+${chosen.bonusGems} Gems',
                                          Icons.diamond_rounded,
                                          AppColors.gemCyan,
                                        ),
                                        _rewardChip(
                                          '+35 Leaderboard XP',
                                          Icons.emoji_events_rounded,
                                          AppColors.antiqueGold,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    DuoButton(
                                      text: 'Claim Bounty & Continue',
                                      icon: Icons.auto_awesome_rounded,
                                      variant: DuoButtonVariant.gold,
                                      isFullWidth: true,
                                      height: 54,
                                      onPressed: _claimAndReturn,
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rewardChip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.65), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Color.alphaBlend(Colors.black.withValues(alpha: 0.45), color),
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: Color.lerp(color, Colors.white, 0.25),
              fontWeight: FontWeight.w900,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chunky, physical press-down Duolingo 3D button tailored for Campfire Parley moral choices.
class _DuoParleyChoiceButton extends StatefulWidget {
  final ParleyChoice choice;
  final IconData traitIcon;
  final VoidCallback onTap;

  const _DuoParleyChoiceButton({
    required this.choice,
    required this.traitIcon,
    required this.onTap,
  });

  @override
  State<_DuoParleyChoiceButton> createState() => _DuoParleyChoiceButtonState();
}

class _DuoParleyChoiceButtonState extends State<_DuoParleyChoiceButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.choice;
    final lipColor = Color.alphaBlend(Colors.black.withValues(alpha: 0.48), c.traitColor);
    final badgeFg = AppThemePreset.contrastOn(c.traitColor);
    final fillColor = _isPressed
        ? Color.alphaBlend(c.traitColor.withValues(alpha: 0.18), const Color(0xFF1F233D))
        : const Color(0xFF1C2038);

    return GestureDetector(
      onTapDown: (_) {
        HapticService.instance.light();
        setState(() => _isPressed = true);
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 85),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _isPressed ? 4.0 : 0.0, 0),
        margin: const EdgeInsets.only(bottom: 4.5),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: c.traitColor.withValues(alpha: _isPressed ? 0.95 : 0.68),
            width: 2.2,
          ),
          boxShadow: [
            BoxShadow(
              color: lipColor,
              offset: Offset(0, _isPressed ? 0.5 : 4.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Tactile 3D Trait Medallion
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: c.traitColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.30),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color.alphaBlend(Colors.black.withValues(alpha: 0.35), c.traitColor),
                    offset: const Offset(0, 2.8),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Icon(widget.traitIcon, color: badgeFg, size: 21),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    c.traitTag.toUpperCase(),
                    style: AppTypography.labelSmall.copyWith(
                      color: Color.lerp(c.traitColor, Colors.white, 0.30),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.85,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    c.label,
                    style: AppTypography.bodyLarge.copyWith(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      height: 1.32,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: c.traitColor.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_forward_rounded,
                color: Color.lerp(c.traitColor, Colors.white, 0.32),
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Duolingo-style rounded speech bubble with a top-center upward pointer aiming at the speaker.
class _TopPointerBubblePainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  const _TopPointerBubblePainter({
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const tailH = 10.0;
    const tailHalfW = 10.0;
    const r = 20.0;
    final cx = size.width * 0.5;
    final top = tailH;
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(r, top)
      ..lineTo(cx - tailHalfW, top)
      ..lineTo(cx, 0)
      ..lineTo(cx + tailHalfW, top)
      ..lineTo(w - r, top)
      ..quadraticBezierTo(w, top, w, top + r)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, top + r)
      ..quadraticBezierTo(0, top, r, top)
      ..close();

    // Subtle 3D bottom lip for Duolingo tactility
    canvas.save();
    canvas.translate(0, 3.5);
    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.restore();

    canvas.drawPath(path, Paint()..color = fillColor);
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _TopPointerBubblePainter oldDelegate) =>
      oldDelegate.fillColor != fillColor || oldDelegate.borderColor != borderColor;
}

class _CampfireSkyPainter extends CustomPainter {
  final double t;
  final Color accentColor;

  _CampfireSkyPainter({required this.t, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    // Deep nocturnal sky gradient transitioning to warm campfire floor glow
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF0A0D1D),
          Color(0xFF151932),
          Color(0xFF221A2C),
          Color(0xFF2B1B18),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), skyPaint);

    // Twinkling stars
    final starPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 36; i++) {
      final sx = ((i * 73.17) % 1.0) * size.width;
      final sy = ((i * 41.31) % 0.55) * size.height;
      final twinkle = 0.25 + 0.75 * (0.5 + 0.5 * math.sin((t * 2 * math.pi) + i * 1.1));
      starPaint.color = Colors.white.withValues(alpha: twinkle * 0.65);
      canvas.drawCircle(Offset(sx, sy), (i % 3 == 0) ? 1.8 : 1.1, starPaint);
    }

    // Bottom warm campfire ambient bloom
    final glowRadius = size.width * (0.65 + 0.06 * math.sin(t * 2 * math.pi));
    final fireGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFF7A00).withValues(alpha: 0.28),
          accentColor.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.5, size.height * 0.96),
          radius: glowRadius,
        ),
      );
    canvas.drawCircle(Offset(size.width * 0.5, size.height * 0.96), glowRadius, fireGlow);

    // Rising campfire embers
    final emberPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 16; i++) {
      final phase = (t + i * 0.0625) % 1.0;
      final ex = size.width * (0.15 + ((i * 37) % 70) / 100.0) +
          math.sin(phase * 2 * math.pi + i) * 14;
      final ey = size.height * (0.98 - phase * 0.75);
      final alpha = (1.0 - phase) * 0.72;
      emberPaint.color = (i % 2 == 0 ? const Color(0xFFFFA726) : const Color(0xFFFFE082))
          .withValues(alpha: alpha);
      canvas.drawCircle(Offset(ex, ey), 2.2 * (1.0 - phase * 0.5), emberPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CampfireSkyPainter old) => old.t != t;
}
