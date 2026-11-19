import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/sound_service.dart';
import '../../core/services/haptic_service.dart';
import '../../core/state/app_state.dart';
import '../../models/app_theme_preset.dart';
import '../../models/daily_quest.dart';
import '../../models/literature.dart';
import '../../models/quest_level.dart';
import '../../shared/widgets/currency_bar.dart';
import '../../shared/widgets/live_leaderboard_sheet.dart';
import '../../shared/widgets/duo_level_preview_sheet.dart';
import '../../shared/widgets/guide_dialog.dart';
import '../../shared/widgets/loading_dialog.dart';
import '../../shared/widgets/offline_warning_dialog.dart';
import '../../shared/widgets/quixote_avatar.dart';
import '../../shared/widgets/streak_lost_dialog.dart';
import '../../shared/widgets/themed_card.dart';
import '../../shared/widgets/winding_path_canvas.dart';
import '../../shared/routes/quixoria_page_route.dart';
import '../../shared/widgets/blur_dissolve_transition.dart';
import '../../shared/widgets/reward_celebration.dart';
import '../../core/services/learning_session_engine.dart';
import '../quiz/quiz_screen.dart';
import '../reader/reader_screen.dart';
import '../special_nodes/campfire_parley_screen.dart';
import '../special_nodes/lightning_duel_screen.dart';
import '../special_nodes/milestone_chest_dialog.dart';
import '../special_nodes/quote_shrine_screen.dart';
import '../special_nodes/word_match_blitz_screen.dart';
import '../special_nodes/zone_gatekeeper_screen.dart';

class QuestScreen extends StatefulWidget {
  final VoidCallback? onSwitchToShop;
  final VoidCallback? onGemsTap;

  const QuestScreen({
    super.key,
    this.onSwitchToShop,
    this.onGemsTap,
  });

  @override
  State<QuestScreen> createState() => _QuestScreenState();
}

class _QuestScreenState extends State<QuestScreen> {
  bool _isGuidebookExpanded = false;
  String? _selectedVocabWord;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final activeWork = state.activeLiterature;
    final theme = Theme.of(context);

    // Check if player lost their streak (e.g. 12:00 AM midnight passed)
    if (state.hasLostStreakPending) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (state.hasLostStreakPending && context.mounted) {
          state.clearLostStreakPending();
          StreakLostDialog.show(
            context: context,
            previousStreak: state.previousStreak,
            onRekindle: () => state.rekindleStreak(),
            onRestore: () => state.restoreStreakWithGems(),
            onDismiss: () {},
          );
        }
      });
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Currency Top Bar
            CurrencyBar(
              onGemsTap: widget.onGemsTap ?? widget.onSwitchToShop,
              onKeysTap: widget.onSwitchToShop,
            ),

            // Scrollable Quest Path & Header
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    // Clean Duolingo Unit Banner + Collapsible Unit Guidebook Dropdown
                    _buildDuolingoSectionHeader(context, activeWork, state),

                    // Daily Quests & Weekly League Quick Strip
                    _buildQuestsAndLeagueStrip(context, state),

                    const SizedBox(height: 12),

                    // Winding Path Canvas (With Don Quixote standing at the Active Mission Node!)
                    WindingPathView(
                      levels: activeWork.questLevels,
                      onLevelTap: (level) => _handleLevelTap(context, state, activeWork, level),
                    ),

                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDuolingoSectionHeader(BuildContext context, Literature work, AppState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeLevelIndex = work.questLevels.indexWhere((l) => !l.isCompleted && !l.isLocked);
    final activeLevel = activeLevelIndex != -1
        ? work.questLevels[activeLevelIndex]
        : (work.questLevels.isNotEmpty ? work.questLevels.last : null);
    final completedCount = work.questLevels.where((l) => l.isCompleted).length;
    final totalCount = work.questLevels.length;
    final progress = totalCount > 0 ? (completedCount / totalCount).clamp(0.0, 1.0) : 0.0;
    final currentUnit = (activeLevel?.chapterIndex ?? 0) + 1;

    final isMedieval = state.activeThemePreset.interfaceStyle == ThemeInterfaceStyle.medieval;
    final onPrimary =
        ThemeData.estimateBrightnessForColor(theme.colorScheme.primary) == Brightness.light
            ? const Color(0xFF141414)
            : Colors.white;
    final glossary = _bookGlossaryMap(work);
    final activeVocabKey = (_selectedVocabWord != null && glossary.containsKey(_selectedVocabWord))
        ? _selectedVocabWord
        : null;

    return ThemedCard(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      showBattlementHeader: isMedieval,
      battlementTitle: 'Unit $currentUnit',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Clean Unit Pill + Collapsible Unit Guidebook Dropdown Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.map_rounded, size: 13, color: theme.colorScheme.primary),
                            const SizedBox(width: 5),
                            Text(
                              'UNIT $currentUnit',
                              style: AppTypography.labelSmall.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$completedCount/$totalCount',
                        style: AppTypography.labelSmall.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: InkWell(
                    key: const Key('quest_unit_guidebook_toggle'),
                    onTap: () {
                      HapticService.instance.light();
                      SoundService.instance.play(Sfx.toggle);
                      setState(() {
                        _isGuidebookExpanded = !_isGuidebookExpanded;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _isGuidebookExpanded
                            ? theme.colorScheme.primary
                            : theme.colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.menu_book_rounded,
                            size: 14,
                            color: _isGuidebookExpanded
                                ? onPrimary
                                : theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Unit Guidebook',
                            style: AppTypography.labelSmall.copyWith(
                              color: _isGuidebookExpanded
                                  ? onPrimary
                                  : theme.colorScheme.primary,
                              fontWeight: FontWeight.w900,
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(width: 3),
                          AnimatedRotation(
                            turns: _isGuidebookExpanded ? 0.5 : 0.0,
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: _isGuidebookExpanded
                                  ? onPrimary
                                  : theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Concise 1-Line Objective Title + Quick Resume Button (No wordy description dumped here!)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeLevel != null ? activeLevel.title : 'Book Completed!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: theme.dividerColor.withValues(alpha: 0.25),
                        valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                      ),
                    ),
                  ],
                ),
              ),
              if (activeLevel != null) ...[
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.play_arrow_rounded, size: 17),
                  label: const Text('Resume'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: onPrimary,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.3,
                      fontSize: 12.5,
                    ),
                  ),
                  onPressed: () => _handleLevelTap(context, state, work, activeLevel),
                ),
              ],
            ],
          ),

          // Collapsible Inline Unit Guidebook Dropdown (tap Unit Guidebook to reveal descriptions & terms)
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _isGuidebookExpanded
                ? Container(
                    key: const Key('quest_unit_guidebook_dropdown'),
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: isDark ? 0.42 : 0.55),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Current Step Description (revealed cleanly on demand)
                        if (activeLevel != null) ...[
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  activeLevel.typeLabel.toUpperCase(),
                                  style: AppTypography.labelSmall.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Current Step',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            activeLevel.description,
                            style: AppTypography.bodySmall.copyWith(
                              color: theme.colorScheme.onSurface,
                              height: 1.42,
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        // 2. Concise Book Summary + Subtle Book Switcher
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Story Overview',
                                style: AppTypography.labelMedium.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () => _showBookSwitchSheet(context, state),
                              icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                              label: const Text('Switch Book'),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: AppTypography.labelSmall.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          work.description,
                          style: AppTypography.bodySmall.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                            height: 1.42,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // 3. Compact Tappable Key Words (tap a word to peek its definition!)
                        Text(
                          'Key Words (tap to peek)',
                          style: AppTypography.labelMedium.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: glossary.keys.map((word) {
                            final selected = activeVocabKey == word;
                            return InkWell(
                              key: Key('guidebook_vocab_${word.toLowerCase().replaceAll(' ', '_')}'),
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                HapticService.instance.light();
                                setState(() {
                                  _selectedVocabWord = selected ? null : word;
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  word,
                                  style: AppTypography.labelSmall.copyWith(
                                    color: selected
                                        ? onPrimary
                                        : theme.colorScheme.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        if (activeVocabKey != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$activeVocabKey — ${glossary[activeVocabKey]}',
                              style: AppTypography.bodySmall.copyWith(
                                color: theme.colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                                height: 1.38,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),

                        // 4. Short Theme Takeaway
                        Text(
                          _bookThemeTakeaway(work),
                          style: AppTypography.bodySmall.copyWith(
                            fontStyle: FontStyle.italic,
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.38,
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Map<String, String> _bookGlossaryMap(Literature work) {
    final title = work.title.toLowerCase();
    if (title.contains('prophet') || title.contains('gibran')) {
      return {
        'Almustafa': 'The chosen prophet who waited twelve years in Orphalese.',
        'Orphalese': 'The coastal city where the prophet shared poetic wisdom.',
        'Almitra': 'The seeress who first questions Almustafa on love and life.',
        'Pilgrim': 'A seeker of spiritual truth and inner illumination.',
      };
    } else if (title.contains('quixote')) {
      return {
        'Hidalgo': 'A Spanish nobleman or gentleman of honorable lineage.',
        'Rocinante': 'Don Quixote’s faithful, weary steed of adventure.',
        'Chivalry': 'The medieval code of knightly honor, valor, and devotion.',
        'Buckler': 'A small, round shield used in chivalric jousting.',
      };
    } else if (title.contains('secret garden')) {
      return {
        'Ayah': 'A native nursemaid or governess in colonial households.',
        'Yorkshire Moor': 'Vast, wild upland landscape overgrown with heather.',
        'Tyrannical': 'Ruling harshly with imperious demands for obedience.',
        'Misselthwaite': 'The historic, hundred-room gothic manor of mysteries.',
      };
    } else if (title.contains('scarlet') || title.contains('holmes')) {
      return {
        'Deduction': 'Drawing conclusions from subtle clues and observation.',
        '221B Baker St': 'Famous London consulting quarters of Sherlock Holmes.',
        'Trichinopoly': 'A variety of cheroot cigar identified forensically.',
        'Forensics': 'Scientific observation applied to solving mysteries.',
      };
    } else if (title.contains('frankenstein')) {
      return {
        'Galvanism': 'Chemical electricity once thought to impart life.',
        'Ingolstadt': 'The university town of Victor’s feverish experiments.',
        'Promethean': 'Daringly creative or defiant, testing boundaries.',
        'Catastrophe': 'A sudden culmination of unchecked ambition.',
      };
    } else {
      return {
        work.author: 'Author of this classical work.',
        work.genres.isNotEmpty ? work.genres.first : 'Classic':
            'Primary literary genre and style of this work.',
        'Subtext': 'The implicit meaning beneath the literal story.',
        'Cadence': 'The rhythmic flow of language and prose.',
      };
    }
  }

  String _bookThemeTakeaway(Literature work) {
    final title = work.title.toLowerCase();
    if (title.contains('secret garden')) {
      return 'Theme: Care and curiosity revive both forgotten gardens and lonely hearts.';
    } else if (title.contains('quixote')) {
      return 'Theme: Noble imagination collides with reality in pursuit of ideals.';
    } else if (title.contains('prophet')) {
      return 'Theme: Everyday joy, love, and sorrow reveal quiet timeless wisdom.';
    } else if (title.contains('frankenstein')) {
      return 'Theme: Ambition without responsibility leaves deep human consequences.';
    } else if (title.contains('scarlet') || title.contains('holmes')) {
      return 'Theme: Patient observation uncovers truth hidden in plain sight.';
    }
    return 'Theme: Pay close attention to character choices, motifs, and turning points.';
  }

  Widget _buildQuestsAndLeagueStrip(BuildContext context, AppState state) {
    final theme = Theme.of(context);
    final quests = state.dailyQuests;
    final claimableQuests = quests.where((q) => q.canClaim).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
      child: Row(
        children: [
          // Daily Quests Minimal Pill
          Expanded(
            child: InkWell(
              onTap: () => _showDailyQuestsSheet(context),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: theme.cardTheme.color ?? theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: claimableQuests > 0
                        ? theme.colorScheme.primary
                        : theme.dividerColor.withValues(alpha: 0.45),
                    width: claimableQuests > 0 ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.antiqueGold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.task_alt_rounded, size: 16, color: AppColors.antiqueGold),
                        ),
                        if (claimableQuests > 0)
                          Positioned(
                            top: -4,
                            right: -4,
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: AppColors.vermillion,
                                shape: BoxShape.circle,
                              ),
                              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                              child: Center(
                                child: Text(
                                  '$claimableQuests',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    height: 1.0,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Quests',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.antiqueGold),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Weekly League Card with Red Live Badge Dot (no cramped LIVE pill)
          Expanded(
            child: InkWell(
              onTap: () => _showLeagueStandingsSheet(context),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: theme.cardTheme.color ?? theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: theme.dividerColor.withValues(alpha: 0.45),
                    width: 1.8,
                  ),
                ),
                child: Row(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(Icons.emoji_events_rounded, size: 17, color: theme.colorScheme.primary),
                        ),
                        // Red badge dot ONLY shown when there is an unread leaderboard update
                        if (state.hasUnreadLeaderboardUpdate)
                          Positioned(
                            top: -3,
                            right: -3,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppColors.vermillion,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: theme.cardTheme.color ?? theme.colorScheme.surface,
                                  width: 1.6,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Leaderboard',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 18, color: theme.colorScheme.primary),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDailyQuestsSheet(BuildContext context) {
    final appState = context.read<AppState>();
    if (appState.isOfflineRestricted) {
      OfflineWarningDialog.show(
        context,
        issueType: appState.isSlowInternet
            ? NetworkIssueType.slowInternet
            : NetworkIssueType.noInternet,
        latencyMs: appState.lastLatencyMs,
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: QuixoriaMotion.modalSheetStyle,
      builder: (ctx) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color ?? Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Consumer<AppState>(
              builder: (sheetCtx, state, _) {
                final theme = Theme.of(sheetCtx);
                final quests = state.dailyQuests;

                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.task_alt_rounded, color: AppColors.antiqueGold, size: 26),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Daily Chivalric Quests',
                              style: AppTypography.titleLarge.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            Text(
                              'Refreshes every midnight (12:00 AM). Claim gems for each goal fulfilled.',
                              style: AppTypography.bodySmall.copyWith(
                                color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (final q in quests) ...[
                    _buildDailyQuestCard(sheetCtx, state, q, theme),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  },
);
}

  Widget _buildDailyQuestCard(BuildContext context, AppState state, DailyQuest q, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: q.canClaim ? AppColors.antiqueGold : theme.dividerColor.withValues(alpha: 0.45),
          width: q.canClaim ? 1.5 : 1.1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.antiqueGold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(q.icon, color: AppColors.antiqueGold, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  q.title,
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: q.fraction,
                    minHeight: 7,
                    backgroundColor: theme.dividerColor.withValues(alpha: 0.25),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      q.isComplete
                          ? (state.activeThemePreset.interfaceStyle == ThemeInterfaceStyle.snowy
                              ? const Color(0xFF00A8CC)
                              : (state.activeThemePreset.id == 'theme_cute_meadow'
                                  ? const Color(0xFFE91E63)
                                  : theme.colorScheme.primary))
                          : AppColors.antiqueGold,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${q.progress} / ${q.target} • Reward: +${q.rewardGems} gems',
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (q.claimed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: (state.activeThemePreset.interfaceStyle == ThemeInterfaceStyle.snowy
                        ? const Color(0xFF00A8CC)
                        : (state.activeThemePreset.id == 'theme_cute_meadow'
                            ? const Color(0xFFE91E63)
                            : theme.colorScheme.primary))
                    .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Claimed',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: (state.activeThemePreset.interfaceStyle == ThemeInterfaceStyle.snowy
                      ? const Color(0xFF00A8CC)
                      : (state.activeThemePreset.id == 'theme_cute_meadow'
                          ? const Color(0xFFE91E63)
                          : theme.colorScheme.primary)),
                ),
              ),
            )
          else if (q.canClaim)
            Builder(
              builder: (btnCtx) => ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.antiqueGold,
                  foregroundColor: AppColors.inkDark,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  final renderBox = btnCtx.findRenderObject() as RenderBox?;
                  final origin = renderBox != null && renderBox.hasSize
                      ? renderBox.localToGlobal(renderBox.size.center(Offset.zero))
                      : null;
                  state.claimDailyQuest(q.id);
                  RewardCelebrationOverlay.claimDailyQuest(
                    context,
                    origin: origin,
                    gems: q.rewardGems,
                  );
                },
                child: Text(
                  'Claim +${q.rewardGems}',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showLeagueStandingsSheet(BuildContext context) {
    final appState = context.read<AppState>();
    if (appState.isOfflineRestricted) {
      OfflineWarningDialog.show(
        context,
        issueType: appState.isSlowInternet
            ? NetworkIssueType.slowInternet
            : NetworkIssueType.noInternet,
        latencyMs: appState.lastLatencyMs,
      );
      return;
    }
    HapticService.instance.light();
    SoundService.instance.play(Sfx.tap);
    LiveLeaderboardSheet.show(context);
  }

  void _showBookSwitchSheet(BuildContext context, AppState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: QuixoriaMotion.modalSheetStyle,
      builder: (ctx) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: theme.cardTheme.color ?? theme.colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: DraggableScrollableSheet(
              initialChildSize: 0.82,
              maxChildSize: 0.95,
              minChildSize: 0.5,
              expand: false,
              builder: (_, scrollCtrl) {
                return ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: theme.dividerColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.menu_book_rounded, color: AppColors.antiqueGold, size: 24),
                        const SizedBox(width: 10),
                        Text(
                          'Switch Literary Expedition',
                          style: AppTypography.titleLarge.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose which classic masterpiece to explore along the chivalric quest map.',
                      style: AppTypography.bodySmall.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    for (final lit in state.literatureList) ...[
                      InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          SoundService.instance.play(Sfx.tap);
                          state.setActiveLiterature(lit.id);
                          Navigator.pop(ctx);
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: lit.id == state.activeLiteratureId
                                ? AppColors.antiqueGold.withValues(alpha: isDark ? 0.18 : 0.12)
                                : theme.cardTheme.color ?? theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: lit.id == state.activeLiteratureId
                                  ? AppColors.antiqueGold
                                  : theme.dividerColor.withValues(alpha: 0.35),
                              width: lit.id == state.activeLiteratureId ? 1.8 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.antiqueGold.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.antiqueGold.withValues(alpha: 0.4)),
                                ),
                                child: const Icon(Icons.auto_stories_rounded, size: 20, color: AppColors.antiqueGold),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      lit.title,
                                      style: AppTypography.titleSmall.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: lit.id == state.activeLiteratureId
                                            ? AppColors.antiqueGold
                                            : theme.colorScheme.onSurface,
                                      ),
                                    ),
                                    Text(
                                      lit.author,
                                      style: AppTypography.bodySmall.copyWith(
                                        fontSize: 11,
                                        color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (lit.id == state.activeLiteratureId)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.antiqueGold,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'ACTIVE',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.black : Colors.white,
                                    ),
                                  ),
                                )
                              else
                                const Icon(Icons.chevron_right_rounded, color: AppColors.antiqueGold, size: 22),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  void _handleLevelTap(
    BuildContext context,
    AppState state,
    Literature work,
    QuestLevel level,
  ) {
    DuoLevelPreviewSheet.show(
      context,
      literature: work,
      level: level,
      onStart: () => _launchLevel(context, state, work, level),
    );
  }

  void _launchLevel(
    BuildContext context,
    AppState state,
    Literature work,
    QuestLevel level,
  ) {
    if (level.isLocked) return;

    if (level.type == LevelType.read) {
      // Direct opening to reader (ONLY part open in offline reading-only mode!)
      Navigator.push(
        context,
        QuixoriaPageRoute(
          builder: (ctx) => ReaderScreen(
            literature: work,
            chapterIndex: level.chapterIndex,
            levelId: level.id,
          ),
        ),
      );
      return;
    }

    // In offline / slow-restricted mode, ALL answering, quiz, boss & interactive nodes are locked!
    if (state.isOfflineRestricted) {
      OfflineWarningDialog.show(
        context,
        issueType: state.isSlowInternet
            ? NetworkIssueType.slowInternet
            : NetworkIssueType.noInternet,
        latencyMs: state.lastLatencyMs,
      );
      return;
    }

    // Special interactive Quest Map encounters
    switch (level.type) {
      case LevelType.treasureChest:
        MilestoneChestDialog.show(context, literature: work, level: level);
        return;
      case LevelType.lightningDuel:
        Navigator.push(
          context,
          QuixoriaPageRoute(
            builder: (ctx) => LightningDuelScreen(literature: work, level: level),
          ),
        );
        return;
      case LevelType.campfireParley:
        Navigator.push(
          context,
          QuixoriaPageRoute(
            builder: (ctx) => CampfireParleyScreen(literature: work, level: level),
          ),
        );
        return;
      case LevelType.quoteShrine:
        Navigator.push(
          context,
          QuixoriaPageRoute(
            builder: (ctx) => QuoteShrineScreen(literature: work, level: level),
          ),
        );
        return;
      case LevelType.wordMatchBlitz:
        Navigator.push(
          context,
          QuixoriaPageRoute(
            builder: (ctx) => WordMatchBlitzScreen(literature: work, level: level),
          ),
        );
        return;
      case LevelType.zoneGatekeeper:
        Navigator.push(
          context,
          QuixoriaPageRoute(
            builder: (ctx) => ZoneGatekeeperScreen(literature: work, level: level),
          ),
        );
        return;
      default:
        break;
    }

    {
      // If offline, quizzes cannot be started - present full bulleted warning:
      if (!state.isOnline) {
        OfflineWarningDialog.show(context);
        return;
      }

      // For Quiz levels (Recall, Practice, Final):
      // The guide character dialog asks whether the user wants to Start Quiz or Reread Chapter!
      final isPractice = level.type == LevelType.practice;

      GuideDialog.show(
        context: context,
        title: isPractice ? 'Enter Safe Practice?' : 'Dost Thou Dare the Quiz?',
        message: isPractice
            ? 'In this practice grove, no energy hearts shall be lost from mistakes. Test thy knowledge freely!'
            : 'A sharp mind conquers all quests! Ensure thou hast absorbed the passage before facing the examination.',
        primaryButtonText: "I'm Ready for the Quiz",
        secondaryButtonText: 'Reread the Chapter',
        mood: isPractice ? QuixoteMood.inquiring : QuixoteMood.caution,
        onPrimaryPressed: () {
          // Check energy for non-practice quizzes (Caballero pass members have infinite energy!)
          if (!isPractice && !state.profile.isPremium && state.profile.energy < level.energyCost) {
            final canAfford = state.profile.gems >= 50;
            GuideDialog.show(
              context: context,
              title: 'A Weary Knight!',
              message:
                  'Thou hast no energy hearts remaining (${state.profile.energy}/${state.profile.maxEnergy})! Even Rocinante rests.\n\n${canAfford ? "Replenish thy vigor now for 50 gems, or enter Practice mode (0 energy)." : "Thou needest 50 gems to replenish thy vigor, or enter Practice mode (0 energy) to continue thy studies without hearts."}',
              primaryButtonText: canAfford ? 'Refill (50 💎)' : 'Practice Mode',
              secondaryButtonText: 'Dismiss',
              mood: QuixoteMood.caution,
              onPrimaryPressed: () {
                if (canAfford) {
                  state.refillEnergyWithGems(50);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Vigor restored! All energy hearts are replenished.'),
                      backgroundColor: AppColors.antiqueGold,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Enter any Practice level on the map to study with zero energy cost!'),
                      backgroundColor: AppColors.practiceBlue,
                    ),
                  );
                }
              },
            );
            return;
          }

          // Deduct energy if applicable (not deducted for premium members)
          if (!isPractice && !state.profile.isPremium) {
            state.spendEnergy(level.energyCost);
          }

          // Intelligent Duolingo-style session engine (difficulty-tailored, book-specific, zero paid APIs)
          final questions = LearningSessionEngine.instance.assembleSession(
            work: work,
            level: level,
            difficulty: state.profile.difficulty,
            // Spaced repetition is scoped to THIS book only: words missed in other
            // books never appear here, since they don't share the same context.
            missedWords: state.vocabDeck
                .where((c) => c.literatureId == work.id && c.box < 2)
                .map((c) => c.word)
                .toList(),
          );

          // Tactile loading transition: Don Quixote prepares the trial
          QuixoriaLoadingDialog.show(
            context,
            title: 'Summoning the Trial...',
            message: 'Don Quixote gathers questions from "${work.title}"...',
            minDisplayTime: const Duration(milliseconds: 650),
            task: Future.delayed(const Duration(milliseconds: 650)),
          ).then((_) {
            if (context.mounted) {
              Navigator.push(
                context,
                QuixoriaPageRoute(
                  builder: (ctx) => QuizScreen(
                    literatureId: work.id,
                    level: level,
                    questions: questions,
                  ),
                ),
              );
            }
          });
        },
        onSecondaryPressed: () {
          // Open Reader to review
          Navigator.push(
            context,
            QuixoriaPageRoute(
              builder: (ctx) => ReaderScreen(
                literature: work,
                chapterIndex: level.chapterIndex,
                levelId: level.id,
              ),
            ),
          );
        },
      );
    }
  }
}
