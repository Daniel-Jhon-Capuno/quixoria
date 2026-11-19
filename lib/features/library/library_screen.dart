import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../models/literature.dart';
import '../../shared/widgets/blur_dissolve_transition.dart';
import '../../shared/widgets/duo_button.dart';
import '../../shared/widgets/literature_cover.dart';
import '../../shared/widgets/quixote_2d_engine.dart';
import '../../shared/widgets/quixote_empty_state.dart';
import '../../shared/widgets/themed_card.dart';
import 'book_dossier_sheet.dart';

class LibraryScreen extends StatefulWidget {
  final Function(int tabIndex)? onNavigateTab;

  const LibraryScreen({super.key, this.onNavigateTab});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _searchQuery = '';
  String _selectedGenre = 'All';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _genres = const [
    'All',
    'Novel',
    'Poem & Sonnet',
    'Adventure',
    'Mystery',
    'Gothic',
    'Philosophy',
    'Classics',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Strictly display only books owned by the user
    final ownedList = state.ownedLiterature;

    // Filter owned books based on search query and genre
    final filteredList = ownedList.where((book) {
      final matchesSearch = _searchQuery.isEmpty ||
          book.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          book.author.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          book.genres.any((g) => g.toLowerCase().contains(_searchQuery.toLowerCase()));

      if (!matchesSearch) return false;

      if (_selectedGenre == 'All') return true;
      if (_selectedGenre == 'Novel') return book.type == LiteratureType.novel;
      if (_selectedGenre == 'Poem & Sonnet') {
        return book.type == LiteratureType.poem || book.type == LiteratureType.sonnet;
      }
      return book.genres.any((g) => g.toLowerCase().contains(_selectedGenre.toLowerCase()));
    }).toList();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'Personal Library',
          style: AppTypography.displaySmall.copyWith(
            color: theme.colorScheme.primary,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Clean Top Search Bar directly under Personal Library
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search your owned books...',
                hintStyle: AppTypography.bodySmall.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              ),
              onChanged: (val) {
                setState(() => _searchQuery = val.trim());
              },
            ),
            const SizedBox(height: 12),

            // Genre Horizontal Filter Chips
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _genres.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final genre = _genres[i];
                  final isSelected = _selectedGenre == genre;
                  return ChoiceChip(
                    label: Text(
                      genre,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: theme.colorScheme.primary,
                    checkmarkColor: theme.colorScheme.onPrimary,
                    backgroundColor: theme.cardTheme.color ?? theme.colorScheme.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedGenre = genre);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Book Cards List (Fluid cross-fade & gentle rise when filtering by genre)
            FluidSlideFadeSwitcher(
              duration: QuixoriaMotion.micro,
              slideDirection: 0,
              child: KeyedSubtree(
                key: ValueKey<String>('lib_${_selectedGenre}_${filteredList.length}'),
                child: filteredList.isEmpty
                    ? _buildEmptyState(context, isDark)
                    : Column(
                        children: [
                          for (final work in filteredList) ...[
                            _buildOwnedBookCard(
                              context,
                              state,
                              work,
                              work.id == state.activeLiteratureId,
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (widget.onNavigateTab != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: DuoButton(
                                text: 'Unlock More Books',
                                icon: Icons.storefront_rounded,
                                variant: DuoButtonVariant.gold,
                                height: 52,
                                onPressed: () {
                                  SoundService.instance.play(Sfx.tap);
                                  HapticFeedback.lightImpact();
                                  widget.onNavigateTab?.call(3);
                                },
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOwnedBookCard(
    BuildContext context,
    AppState state,
    Literature work,
    bool isActive,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final totalCount = work.questLevels.length;
    final completedCount = work.questLevels.where((l) => l.isCompleted).length;
    final pct = totalCount > 0 ? ((completedCount / totalCount) * 100).toInt() : 0;
    final totalMinutes = work.chapters.fold<int>(0, (sum, c) => sum + c.estimatedMinutes);
    final bossWon = state.hasDefeatedBossForBook(work.id);

    void openDossier() {
      BookDossierSheet.show(
        context,
        work: work,
        onOpenQuestMap: () => widget.onNavigateTab?.call(0),
      );
    }

    return ThemedCard(
      padding: const EdgeInsets.all(16),
      onTap: openDossier,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cover
              LiteratureCover(
                literature: work,
                width: 85,
                height: 125,
              ),
              const SizedBox(width: 14),

              // Metadata & Stats
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isActive || bossWon)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            if (isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.antiqueGold,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'ACTIVE QUEST',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                    color: Color(0xFF1F1600),
                                  ),
                                ),
                              ),
                            if (bossWon)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: theme.colorScheme.primary.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.emoji_events_rounded, size: 11, color: AppColors.antiqueGold),
                                    const SizedBox(width: 3),
                                    Text(
                                      'TROPHY',
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    Text(
                      work.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMedium.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      work.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        fontStyle: FontStyle.italic,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Genre Chips
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: work.genres.take(2).map((g) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.45)),
                          ),
                          child: Text(
                            g,
                            style: AppTypography.labelSmall.copyWith(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),

                    // Level Count & Reading Time
                    Text(
                      '${work.chapters.length} Chapters • ~$totalMinutes min • $completedCount/$totalCount Levels',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Work Description
          Text(
            work.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              height: 1.38,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 12),

          // Progress Bar
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: totalCount > 0 ? (completedCount / totalCount).clamp(0.0, 1.0) : 0.0,
                    backgroundColor: theme.dividerColor.withValues(alpha: 0.35),
                    valueColor: const AlwaysStoppedAnimation<Color>(AppColors.antiqueGold),
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$pct% Done',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.antiqueGold : theme.colorScheme.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Dual Matte 3D Actions: Book Dossier / Chapters & Quest Map
          Row(
            children: [
              Expanded(
                child: DuoButton(
                  key: Key('library_dossier_btn_${work.id}'),
                  text: 'Chapters',
                  icon: Icons.menu_book_rounded,
                  variant: DuoButtonVariant.outline,
                  height: 46,
                  onPressed: openDossier,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DuoButton(
                  text: isActive ? 'Quest Map' : 'Switch Quest',
                  icon: isActive ? Icons.play_arrow_rounded : Icons.explore_rounded,
                  variant: isActive ? DuoButtonVariant.primary : DuoButtonVariant.gold,
                  height: 46,
                  onPressed: () {
                    SoundService.instance.play(Sfx.tap);
                    HapticFeedback.lightImpact();
                    state.setActiveLiterature(work.id);
                    widget.onNavigateTab?.call(0);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return const QuixoteEmptyState(
      title: 'No Masterworks Found',
      subtitle: 'Try adjusting thy search query or genre filter to uncover more classical texts.',
      pose: Quixote2DPose.thinking,
      expression: Quixote2DExpression.thinking,
      mascotSize: 124,
    );
  }
}
