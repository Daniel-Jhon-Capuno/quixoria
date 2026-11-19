import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../models/achievement.dart';
import 'duo_button.dart';
import 'reward_celebration.dart';
import 'themed_card.dart';

/// Reading Analytics & 30-Day Activity Heatmap Card for the Profile screen.
class ReadingStatsHeatmapCard extends StatelessWidget {
  const ReadingStatsHeatmapCard({super.key});

  static String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activity = state.profile.activityByDay;

    final today = DateTime.now();
    final last30Days = List<DateTime>.generate(
      30,
      (i) => DateTime(today.year, today.month, today.day).subtract(Duration(days: 29 - i)),
    );

    return ThemedCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _statTile(
                'Chapters',
                '${state.totalChaptersRead}',
                Icons.menu_book_rounded,
                AppColors.antiqueGold,
                theme,
              ),
              const SizedBox(width: 8),
              _statTile(
                'Accuracy',
                '${state.quizAccuracyPercent.round()}%',
                Icons.verified_rounded,
                AppColors.successGreen,
                theme,
              ),
              const SizedBox(width: 8),
              _statTile(
                'Words',
                '${state.masteredWordsCount}',
                Icons.spellcheck_rounded,
                AppColors.practiceBlue,
                theme,
              ),
              const SizedBox(width: 8),
              _statTile(
                'Books',
                '${state.profile.booksCompleted}',
                Icons.vpn_key_rounded,
                AppColors.streakOrange,
                theme,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  '30-Day Streak Grid',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                children: [
                  Text(
                    'Less',
                    style: TextStyle(fontSize: 9.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.55)),
                  ),
                  const SizedBox(width: 4),
                  for (final alpha in [0.12, 0.35, 0.65, 1.0])
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: alpha < 0.2
                            ? (isDark ? Colors.white12 : Colors.black12)
                            : theme.colorScheme.primary.withValues(alpha: alpha),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Text(
                    'More',
                    style: TextStyle(fontSize: 9.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.55)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 10,
              mainAxisSpacing: 5,
              crossAxisSpacing: 5,
            ),
            itemCount: last30Days.length,
            itemBuilder: (context, idx) {
              final day = last30Days[idx];
              final count = activity[_dayKey(day)] ?? 0;
              final isToday = idx == last30Days.length - 1;

              Color cellColor;
              if (count == 0) {
                cellColor = isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.07);
              } else if (count <= 2) {
                cellColor = theme.colorScheme.primary.withValues(alpha: 0.38);
              } else if (count <= 4) {
                cellColor = theme.colorScheme.primary.withValues(alpha: 0.70);
              } else {
                cellColor = theme.colorScheme.primary;
              }

              return Tooltip(
                message: '${day.month}/${day.day}: $count activities',
                child: Container(
                  decoration: BoxDecoration(
                    color: cellColor,
                    borderRadius: BorderRadius.circular(5),
                    border: isToday
                        ? Border.all(color: AppColors.antiqueGold, width: 1.5)
                        : null,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _statTile(String label, String value, IconData icon, Color color, ThemeData theme) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 4),
            Text(
              value,
              style: AppTypography.titleSmall.copyWith(
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.onSurface,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                fontSize: 10,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact Duolingo-style 2D Illustrated Achievement Medals Grid.
/// Displays crisp bespoke medals for every achievement — tap any medal to
/// inspect its full title, description, progress bar, and claim gem rewards!
class AchievementsTrophyCaseCard extends StatelessWidget {
  const AchievementsTrophyCaseCard({super.key});

  void _showAchievementDetailSheet(
    BuildContext context,
    AchievementItem ach,
  ) {
    HapticService.instance.light();
    SoundService.instance.play(Sfx.tap);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Consumer<AppState>(
          builder: (sheetCtx, state, _) {
            final liveAch = state.achievements.firstWhere(
              (a) => a.id == ach.id,
              orElse: () => ach,
            );
            final theme = Theme.of(sheetCtx);
            final isDark = theme.brightness == Brightness.dark;
            final accent = liveAch.accentColor;

            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(sheetCtx).size.height * 0.86,
              ),
              child: Container(
                key: Key('achievement_detail_sheet_${liveAch.id}'),
                decoration: BoxDecoration(
                  color: theme.scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.16),
                      blurRadius: 24,
                      offset: const Offset(0, -6),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                    Container(
                      width: 44,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _AchievementMedalBadge(
                      achievement: liveAch,
                      size: 94,
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                      decoration: BoxDecoration(
                        color: (liveAch.isUnlocked
                                ? accent
                                : theme.colorScheme.onSurfaceVariant)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        liveAch.isClaimed
                            ? 'MEDAL EARNED & CLAIMED'
                            : (liveAch.canClaim
                                ? 'READY TO CLAIM • +${liveAch.gemReward} GEMS'
                                : (liveAch.isUnlocked
                                    ? 'UNLOCKED'
                                    : 'LOCKED • +${liveAch.gemReward} GEMS')),
                        style: AppTypography.labelSmall.copyWith(
                          color: liveAch.isUnlocked
                              ? accent
                              : theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      liveAch.title,
                      textAlign: TextAlign.center,
                      style: AppTypography.displaySmall.copyWith(
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      liveAch.description,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Progress',
                          style: AppTypography.labelMedium.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          '${liveAch.currentCount} / ${liveAch.targetCount}',
                          style: AppTypography.labelMedium.copyWith(
                            color: liveAch.isUnlocked
                                ? accent
                                : theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: liveAch.progress,
                        minHeight: 10,
                        backgroundColor: theme.dividerColor.withValues(alpha: 0.35),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          liveAch.isUnlocked ? accent : theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (liveAch.canClaim)
                      DuoButton(
                        key: Key('achievement_claim_btn_${liveAch.id}'),
                        text: 'Claim +${liveAch.gemReward} Gems',
                        icon: Icons.diamond_rounded,
                        variant: DuoButtonVariant.gold,
                        height: 50,
                        onPressed: () {
                          final claimed = state.claimAchievement(liveAch.id);
                          if (claimed) {
                            HapticService.instance.heavy();
                            SoundService.instance.play(Sfx.reward);
                            RewardCelebrationOverlay.instance?.launchFlight(
                              gems: liveAch.gemReward,
                            );
                          }
                        },
                      )
                    else
                      DuoButton(
                        text: liveAch.isClaimed ? 'Awesome!' : 'Keep Reading',
                        variant: DuoButtonVariant.primary,
                        height: 48,
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final allItems = state.achievements;
    final unclaimedCount = state.unclaimedAchievementsCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (unclaimedCount > 0) ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome_rounded,
                  color: AppColors.antiqueGold,
                  size: 17,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '$unclaimedCount medal${unclaimedCount > 1 ? 's' : ''} ready to claim — tap to open!',
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'Tap any medal to view its story & rewards',
              style: AppTypography.bodySmall.copyWith(
                fontSize: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: allItems.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 10,
            crossAxisSpacing: 8,
            mainAxisExtent: 104,
          ),
          itemBuilder: (context, index) {
            final ach = allItems[index];
            return InkWell(
              key: Key('achievement_medal_${ach.id}'),
              borderRadius: BorderRadius.circular(18),
              onTap: () => _showAchievementDetailSheet(context, ach),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _AchievementMedalBadge(achievement: ach, size: 62),
                  const SizedBox(height: 5),
                  Text(
                    ach.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: ach.isUnlocked ? FontWeight.w800 : FontWeight.w600,
                      color: ach.isUnlocked
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Custom-painted 2D cartoony 3D-shaded Heraldic Achievement Medal with ribbon
/// tails, metallic beveled rim, progress ring, and achievement-specific emblem.
class _AchievementMedalBadge extends StatelessWidget {
  final AchievementItem achievement;
  final double size;

  const _AchievementMedalBadge({
    required this.achievement,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final unlocked = achievement.isUnlocked;
    final accent = achievement.accentColor;

    return SizedBox(
      width: size,
      height: size + 8,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          CustomPaint(
            size: Size(size, size + 8),
            painter: _MedalCrestPainter(
              color: accent,
              isUnlocked: unlocked,
              canClaim: achievement.canClaim,
              progress: achievement.progress,
              isDark: isDark,
            ),
          ),
          Positioned(
            top: size * 0.18,
            child: Icon(
              achievement.icon,
              size: size * 0.40,
              color: unlocked
                  ? Colors.white
                  : theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.34 : 0.30),
            ),
          ),
          if (achievement.canClaim)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFB800),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: theme.scaffoldBackgroundColor,
                    width: 1.6,
                  ),
                ),
                child: const Text(
                  '!',
                  style: TextStyle(
                    color: Color(0xFF2B1B00),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                  ),
                ),
              ),
            )
          else if (achievement.isClaimed)
            Positioned(
              right: -1,
              top: -1,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: AppColors.successGreen,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.scaffoldBackgroundColor,
                    width: 1.6,
                  ),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 11,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MedalCrestPainter extends CustomPainter {
  final Color color;
  final bool isUnlocked;
  final bool canClaim;
  final double progress;
  final bool isDark;

  const _MedalCrestPainter({
    required this.color,
    required this.isUnlocked,
    required this.canClaim,
    required this.progress,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final discR = w * 0.42;
    final center = Offset(w * 0.5, discR + 2);

    final baseColor = isUnlocked
        ? color
        : (isDark ? const Color(0xFF343844) : const Color(0xFFD5D9E2));
    final darker = Color.alphaBlend(Colors.black.withValues(alpha: 0.28), baseColor);
    final lighter = Color.alphaBlend(Colors.white.withValues(alpha: 0.28), baseColor);

    // 1. V-Notched Heraldic Ribbon Tails below the medal
    final ribbonLeft = Path()
      ..moveTo(center.dx - discR * 0.46, center.dy + discR * 0.55)
      ..lineTo(center.dx - discR * 0.62, size.height)
      ..lineTo(center.dx - discR * 0.26, size.height - 6)
      ..lineTo(center.dx - discR * 0.04, size.height)
      ..lineTo(center.dx - discR * 0.04, center.dy + discR * 0.65)
      ..close();

    final ribbonRight = Path()
      ..moveTo(center.dx + discR * 0.46, center.dy + discR * 0.55)
      ..lineTo(center.dx + discR * 0.62, size.height)
      ..lineTo(center.dx + discR * 0.26, size.height - 6)
      ..lineTo(center.dx + discR * 0.04, size.height)
      ..lineTo(center.dx + discR * 0.04, center.dy + discR * 0.65)
      ..close();

    final ribbonPaint = Paint()..color = darker;
    canvas.drawPath(ribbonLeft, ribbonPaint);
    canvas.drawPath(ribbonRight, ribbonPaint);

    // 2. 3D Extruded Bottom Rim (Duolingo tactile coin depth)
    canvas.drawCircle(
      Offset(center.dx, center.dy + 3.2),
      discR,
      Paint()..color = darker,
    );

    // 3. Outer Metallic Bevel Ring
    final rimColor = canClaim
        ? const Color(0xFFFFD54F)
        : (isUnlocked
            ? lighter
            : (isDark ? const Color(0xFF474C5C) : const Color(0xFFE3E7EE)));
    canvas.drawCircle(center, discR, Paint()..color = rimColor);

    // 4. Inner Colored Medallion Core
    canvas.drawCircle(
      center,
      discR * 0.84,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [lighter, baseColor, darker],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: discR * 0.84)),
    );

    // 5. Crisp 2D Cartoony Specular Crescent on upper-left rim
    if (isUnlocked) {
      final sheenPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = discR * 0.14
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: discR * 0.68),
        -math.pi * 0.82,
        math.pi * 0.44,
        false,
        sheenPaint,
      );
    }

    // 6. Progress arc for in-progress locked medals
    if (!isUnlocked && progress > 0.02) {
      final progPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: discR * 0.92),
        -math.pi * 0.5,
        math.pi * 2 * progress.clamp(0.0, 1.0),
        false,
        progPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MedalCrestPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.isUnlocked != isUnlocked ||
        oldDelegate.canClaim != canClaim ||
        oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark;
  }
}
