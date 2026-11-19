import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../models/literature.dart';
import '../../models/quest_level.dart';
import '../../shared/routes/quixoria_page_route.dart';
import '../../shared/widgets/blur_dissolve_transition.dart';
import '../../shared/widgets/duo_button.dart';
import '../../shared/widgets/literature_cover.dart';
import '../reader/reader_screen.dart';

/// Interactive Book Dossier & Direct Chapter Reader sheet for owned books.
/// Shows book stats, Boss Trophy status, full interactive Table of Contents
/// with direct 1-tap Reader launch & resume badges, and all saved bookmarks,
/// highlights, and quote cards belonging to this book.
class BookDossierSheet extends StatelessWidget {
  final Literature work;
  final VoidCallback? onOpenQuestMap;

  const BookDossierSheet({
    super.key,
    required this.work,
    this.onOpenQuestMap,
  });

  static Future<void> show(
    BuildContext context, {
    required Literature work,
    VoidCallback? onOpenQuestMap,
  }) {
    HapticService.instance.light();
    SoundService.instance.play(Sfx.tap);
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: QuixoriaMotion.modalSheetStyle,
      builder: (ctx) => BookDossierSheet(
        work: work,
        onOpenQuestMap: onOpenQuestMap,
      ),
    );
  }

  static const Map<String, ({String label, Color color})> _inkPalette = {
    'gold': (label: 'Gold', color: Color(0xFFD4A338)),
    'rose': (label: 'Rose', color: Color(0xFFE11D48)),
    'sage': (label: 'Sage', color: Color(0xFF10B981)),
    'sky': (label: 'Sky', color: Color(0xFF0EA5E9)),
  };

  /// Finds the canonical reading QuestLevel for a given chapter index, if any.
  QuestLevel? _readLevelForChapter(Literature lit, int chapterIdx) {
    for (final lvl in lit.questLevels) {
      if (lvl.type == LevelType.read && lvl.chapterIndex == chapterIdx) {
        return lvl;
      }
    }
    for (final lvl in lit.questLevels) {
      if (lvl.chapterIndex == chapterIdx) {
        return lvl;
      }
    }
    return null;
  }

  String _levelIdForChapter(Literature lit, int chapterIdx) {
    return _readLevelForChapter(lit, chapterIdx)?.id ?? '${lit.id}_read_$chapterIdx';
  }

  bool _isChapterCompleted(Literature lit, int chapterIdx) {
    final readLvl = _readLevelForChapter(lit, chapterIdx);
    if (readLvl != null) return readLvl.isCompleted;
    return chapterIdx < lit.chaptersCompleted;
  }

  int _recommendedChapterIndex(Literature lit, AppState state) {
    if (lit.chapters.isEmpty) return 0;
    // Prefer a chapter with an active saved reading scroll offset
    for (int i = 0; i < lit.chapters.length; i++) {
      if (state.getReadingOffset(lit.id, i) > 20.0) {
        return i;
      }
    }
    // Otherwise first unread chapter
    for (int i = 0; i < lit.chapters.length; i++) {
      if (!_isChapterCompleted(lit, i)) {
        return i;
      }
    }
    return 0;
  }

  void _openChapterInReader(BuildContext context, AppState state, int chapterIdx) {
    if (work.chapters.isEmpty) return;
    final safeIdx = chapterIdx.clamp(0, work.chapters.length - 1);
    final levelId = _levelIdForChapter(work, safeIdx);
    SoundService.instance.play(Sfx.tap);
    HapticService.instance.light();
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      QuixoriaPageRoute(
        builder: (_) => ReaderScreen(
          literature: work,
          chapterIndex: safeIdx,
          levelId: levelId,
        ),
      ),
    );
  }

  List<_SavedPassageItem> _collectSavedPassages(Literature lit, AppState state) {
    final prefix = '${lit.id}|';
    final keys = <String>{
      ...state.profile.bookmarkedPassages.where((k) => k.startsWith(prefix)),
      ...state.profile.paragraphHighlights.keys.where((k) => k.startsWith(prefix)),
    };

    final items = <_SavedPassageItem>[];
    for (final key in keys) {
      final parts = key.split('|');
      if (parts.length < 3) continue;
      final levelId = parts[1];
      final pIdx = int.tryParse(parts[2]) ?? 0;

      // Resolve chapter index from matching questLevel or fallback index suffix
      int chIdx = 0;
      for (final lvl in lit.questLevels) {
        if (lvl.id == levelId) {
          chIdx = lvl.chapterIndex;
          break;
        }
      }
      if (lit.chapters.isEmpty) continue;
      final safeChIdx = chIdx.clamp(0, lit.chapters.length - 1);
      final chapter = lit.chapters[safeChIdx];
      final paragraphs = chapter.content
          .replaceAll('\r\n', '\n')
          .trim()
          .split(RegExp(r'\n\s*\n'))
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList();
      final excerpt = (pIdx >= 0 && pIdx < paragraphs.length)
          ? paragraphs[pIdx]
          : (chapter.quoteHighlight ?? chapter.title);

      items.add(
        _SavedPassageItem(
          chapterIndex: safeChIdx,
          chapterTitle: chapter.title,
          excerpt: excerpt,
          highlightColorKey: state.getParagraphHighlight(key),
          isBookmarked: state.isPassageBookmarked(key),
        ),
      );
    }

    items.sort((a, b) => a.chapterIndex.compareTo(b.chapterIndex));
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final liveWork = state.shopLiterature.firstWhere(
      (b) => b.id == work.id,
      orElse: () => work,
    );

    final totalLevels = liveWork.questLevels.length;
    final completedLevels = liveWork.questLevels.where((l) => l.isCompleted).length;
    final pct = totalLevels > 0 ? ((completedLevels / totalLevels) * 100).round() : 0;
    final totalMinutes = liveWork.chapters.fold<int>(0, (sum, c) => sum + c.estimatedMinutes);
    final bossConquered = state.hasDefeatedBossForBook(liveWork.id);
    final recommendedIdx = _recommendedChapterIndex(liveWork, state);
    final hasResumeOffset = liveWork.chapters.isNotEmpty &&
        state.getReadingOffset(liveWork.id, recommendedIdx) > 20.0;

    final savedPassages = _collectSavedPassages(liveWork, state);
    final bookQuotes = state.quoteCards.where((q) => q.literatureId == liveWork.id).toList();

    final sheetBg = theme.colorScheme.surface;
    final subtleCardBg = theme.colorScheme.surfaceContainerHighest.withValues(alpha: isDark ? 0.55 : 0.65);
    final onSurface = theme.colorScheme.onSurface;
    final onSurfaceMuted = theme.colorScheme.onSurfaceVariant;
    final primary = theme.colorScheme.primary;

    return DraggableScrollableSheet(
      initialChildSize: 0.84,
      minChildSize: 0.52,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: theme.dividerColor, width: 1.5),
            ),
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
            child: Column(
              children: [
                // Drag Handle + Close Row
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
                  child: Row(
                    children: [
                      const SizedBox(width: 36),
                      Expanded(
                        child: Center(
                          child: Container(
                            width: 44,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: theme.dividerColor,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close Dossier',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.close_rounded, color: onSurfaceMuted),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),

                // Scrollable Body
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    children: [
                      // 1. Header: Cover + Title + Author + Genres + Boss Badge
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LiteratureCover(
                            literature: liveWork,
                            width: 92,
                            height: 134,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (bossConquered)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.antiqueGold,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.emoji_events_rounded, size: 12, color: Color(0xFF1F1600)),
                                        SizedBox(width: 4),
                                        Text(
                                          'BOSS TROPHY WON',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.5,
                                            color: Color(0xFF1F1600),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                Text(
                                  liveWork.title,
                                  style: AppTypography.titleLarge.copyWith(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: onSurface,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'by ${liveWork.author}',
                                  style: AppTypography.bodySmall.copyWith(
                                    fontStyle: FontStyle.italic,
                                    color: onSurfaceMuted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _metaPill(
                                      theme,
                                      liveWork.type.label,
                                      primary,
                                    ),
                                    ...liveWork.genres.take(2).map(
                                          (g) => _metaPill(theme, g, onSurfaceMuted),
                                        ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Synopsis
                      Text(
                        liveWork.description,
                        style: AppTypography.bodyMedium.copyWith(
                          color: onSurface.withValues(alpha: 0.88),
                          height: 1.48,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 2. Book Stats & Mastery Bar
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          color: subtleCardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: theme.dividerColor.withValues(alpha: 0.6)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _statColumn(
                                icon: Icons.schedule_rounded,
                                color: primary,
                                value: '~$totalMinutes min',
                                label: '${liveWork.chapters.length} Chapters',
                                onSurface: onSurface,
                                onSurfaceMuted: onSurfaceMuted,
                              ),
                            ),
                            Container(width: 1, height: 34, color: theme.dividerColor.withValues(alpha: 0.5)),
                            Expanded(
                              child: _statColumn(
                                icon: Icons.auto_graph_rounded,
                                color: AppColors.antiqueGold,
                                value: '$pct%',
                                label: '$completedLevels/$totalLevels Levels',
                                onSurface: onSurface,
                                onSurfaceMuted: onSurfaceMuted,
                              ),
                            ),
                            Container(width: 1, height: 34, color: theme.dividerColor.withValues(alpha: 0.5)),
                            Expanded(
                              child: _statColumn(
                                icon: bossConquered ? Icons.emoji_events_rounded : Icons.diamond_rounded,
                                color: bossConquered ? AppColors.antiqueGold : AppColors.gemCyan,
                                value: bossConquered ? 'Mastered' : '${liveWork.gemsEarned}',
                                label: bossConquered ? 'Boss Trophy' : 'Gems Earned',
                                onSurface: onSurface,
                                onSurfaceMuted: onSurfaceMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 3. Dual Primary Actions: Direct Reader + Quest Map
                      Row(
                        children: [
                          if (liveWork.chapters.isNotEmpty) ...[
                            Expanded(
                              flex: 6,
                              child: DuoButton(
                                key: const Key('dossier_read_chapter_btn'),
                                text: hasResumeOffset
                                    ? 'Resume Ch. ${recommendedIdx + 1}'
                                    : 'Read Ch. ${recommendedIdx + 1}',
                                icon: Icons.auto_stories_rounded,
                                variant: DuoButtonVariant.gold,
                                height: 48,
                                onPressed: () => _openChapterInReader(context, state, recommendedIdx),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            flex: 5,
                            child: DuoButton(
                              key: const Key('dossier_quest_map_btn'),
                              text: 'Quest Map',
                              icon: Icons.explore_rounded,
                              variant: DuoButtonVariant.primary,
                              height: 48,
                              onPressed: () {
                                SoundService.instance.play(Sfx.tap);
                                HapticService.instance.light();
                                state.setActiveLiterature(liveWork.id);
                                Navigator.of(context).pop();
                                onOpenQuestMap?.call();
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // 4. Interactive Table of Contents
                      Row(
                        children: [
                          Icon(Icons.format_list_bulleted_rounded, size: 19, color: primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Table of Contents',
                              style: AppTypography.titleMedium.copyWith(
                                fontWeight: FontWeight.w900,
                                color: onSurface,
                              ),
                            ),
                          ),
                          Text(
                            'Tap any chapter to read',
                            style: AppTypography.labelSmall.copyWith(
                              color: onSurfaceMuted,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      if (liveWork.chapters.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: subtleCardBg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'Chapters for this edition will appear here.',
                            style: AppTypography.bodySmall.copyWith(color: onSurfaceMuted),
                          ),
                        )
                      else
                        for (int i = 0; i < liveWork.chapters.length; i++) ...[
                          _buildChapterTile(
                            context: context,
                            state: state,
                            work: liveWork,
                            chapter: liveWork.chapters[i],
                            index: i,
                            isRecommended: i == recommendedIdx,
                            isCompleted: _isChapterCompleted(liveWork, i),
                            hasResumeOffset: state.getReadingOffset(liveWork.id, i) > 20.0,
                          ),
                          if (i < liveWork.chapters.length - 1) const SizedBox(height: 9),
                        ],

                      const SizedBox(height: 22),

                      // 5. Saved Bookmarks, Highlights & Quotes for This Book
                      Row(
                        children: [
                          const Icon(Icons.bookmarks_rounded, size: 19, color: AppColors.antiqueGold),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Bookmarks & Highlights',
                              style: AppTypography.titleMedium.copyWith(
                                fontWeight: FontWeight.w900,
                                color: onSurface,
                              ),
                            ),
                          ),
                          if (savedPassages.isNotEmpty || bookQuotes.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.antiqueGold.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '${savedPassages.length + bookQuotes.length}',
                                style: AppTypography.labelSmall.copyWith(
                                  color: isDark ? AppColors.antiqueGold : onSurface,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      if (savedPassages.isEmpty && bookQuotes.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: subtleCardBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.45)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.auto_fix_high_rounded, size: 20, color: onSurfaceMuted),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Tap any paragraph while reading to highlight in 4 ink colors or bookmark favorite passages — they will appear right here for quick return.',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: onSurfaceMuted,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        for (final item in savedPassages) ...[
                          _buildSavedPassageTile(context, state, theme, item),
                          const SizedBox(height: 8),
                        ],
                        for (final quote in bookQuotes) ...[
                          Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: subtleCardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: const Border(
                                left: BorderSide(color: AppColors.antiqueGold, width: 3.5),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.format_quote_rounded, size: 16, color: AppColors.antiqueGold),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        quote.chapterTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.labelSmall.copyWith(
                                          color: onSurfaceMuted,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '"${quote.quoteText}"',
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.quote.copyWith(
                                    fontSize: 13.5,
                                    color: onSurface,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildChapterTile({
    required BuildContext context,
    required AppState state,
    required Literature work,
    required Chapter chapter,
    required int index,
    required bool isRecommended,
    required bool isCompleted,
    required bool hasResumeOffset,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;
    final onSurface = theme.colorScheme.onSurface;
    final onSurfaceMuted = theme.colorScheme.onSurfaceVariant;

    return Material(
      color: isRecommended
          ? primary.withValues(alpha: isDark ? 0.14 : 0.08)
          : theme.colorScheme.surfaceContainerHighest.withValues(alpha: isDark ? 0.45 : 0.55),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: Key('dossier_chapter_$index'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openChapterInReader(context, state, index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isRecommended
                  ? primary.withValues(alpha: 0.65)
                  : theme.dividerColor.withValues(alpha: 0.5),
              width: isRecommended ? 1.8 : 1.1,
            ),
          ),
          child: Row(
            children: [
              // Chapter Number / Check Circle
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.antiqueGold
                      : (isRecommended ? primary : theme.colorScheme.surface),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCompleted
                        ? AppColors.antiqueGold
                        : (isRecommended ? primary : theme.dividerColor),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: isCompleted
                      ? const Icon(Icons.check_rounded, size: 18, color: Color(0xFF1F1600))
                      : Text(
                          '${chapter.chapterNumber}',
                          style: AppTypography.labelMedium.copyWith(
                            fontWeight: FontWeight.w900,
                            color: isRecommended ? onPrimary : onSurface,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),

              // Title & Reading Metadata
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            chapter.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              fontWeight: FontWeight.w800,
                              color: onSurface,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        if (hasResumeOffset) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.antiqueGold,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'RESUME',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.4,
                                color: Color(0xFF1F1600),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.schedule_rounded, size: 12, color: onSurfaceMuted),
                            const SizedBox(width: 4),
                            Text(
                              '~${chapter.estimatedMinutes} min read',
                              style: AppTypography.bodySmall.copyWith(
                                fontSize: 11,
                                color: onSurfaceMuted,
                              ),
                            ),
                          ],
                        ),
                        if (isCompleted)
                          Text(
                            '• Completed',
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 10.5,
                              color: isDark ? AppColors.antiqueGold : primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.menu_book_rounded,
                size: 18,
                color: isRecommended ? primary : onSurfaceMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSavedPassageTile(
    BuildContext context,
    AppState state,
    ThemeData theme,
    _SavedPassageItem item,
  ) {
    final isDark = theme.brightness == Brightness.dark;
    final ink = item.highlightColorKey != null ? _inkPalette[item.highlightColorKey!] : null;
    final stripeColor = ink?.color ?? AppColors.antiqueGold;
    final onSurface = theme.colorScheme.onSurface;
    final onSurfaceMuted = theme.colorScheme.onSurfaceVariant;

    return Material(
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: isDark ? 0.45 : 0.55),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openChapterInReader(context, state, item.chapterIndex),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border(
              left: BorderSide(color: stripeColor, width: 4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (item.isBookmarked) ...[
                    Icon(Icons.bookmark_rounded, size: 14, color: stripeColor),
                    const SizedBox(width: 4),
                  ],
                  if (ink != null) ...[
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(color: ink.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Expanded(
                    child: Text(
                      'Ch. ${item.chapterIndex + 1} • ${item.chapterTitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSmall.copyWith(
                        color: onSurfaceMuted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios_rounded, size: 12, color: onSurfaceMuted),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                item.excerpt,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: onSurface,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaPill(ThemeData theme, String text, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Text(
        text,
        style: AppTypography.labelSmall.copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: accent,
        ),
      ),
    );
  }

  Widget _statColumn({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
    required Color onSurface,
    required Color onSurfaceMuted,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: AppTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w900,
              color: onSurface,
            ),
          ),
        ),
        const SizedBox(height: 1),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 10,
              color: onSurfaceMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _SavedPassageItem {
  final int chapterIndex;
  final String chapterTitle;
  final String excerpt;
  final String? highlightColorKey;
  final bool isBookmarked;

  const _SavedPassageItem({
    required this.chapterIndex,
    required this.chapterTitle,
    required this.excerpt,
    this.highlightColorKey,
    this.isBookmarked = false,
  });
}
