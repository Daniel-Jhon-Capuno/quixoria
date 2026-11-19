import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/difficulty_quiz_engine.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/network_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../models/app_theme_preset.dart';
import '../../models/literature.dart';
import '../../shared/widgets/animated_reward_chest.dart';
import '../../shared/widgets/blur_dissolve_transition.dart';
import '../../shared/widgets/duo_button.dart';
import '../../shared/widgets/quixoria_dialog.dart';
import '../../shared/widgets/guide_dialog.dart';
import '../../shared/widgets/loading_dialog.dart';
import '../../shared/widgets/literature_cover.dart';
import '../../shared/widgets/living_biome_painter.dart';
import '../../shared/widgets/quixote_avatar.dart';
import '../../shared/widgets/quixoria_wifi_indicator.dart';
import '../../shared/widgets/reward_celebration.dart';
import 'cosmetics_shop_tab.dart';

class ShopScreen extends StatefulWidget {
  final Function(int tabIndex)? onNavigateTab;
  final int initialTabIndex;

  const ShopScreen({
    super.key,
    this.onNavigateTab,
    this.initialTabIndex = 0,
  });

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';
  String? _selectedFilter;
  bool _showEarnGemsTips = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
    );
  }

  @override
  void didUpdateWidget(covariant ShopScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTabIndex != oldWidget.initialTabIndex) {
      final target = widget.initialTabIndex.clamp(0, 3);
      if (_tabController.index != target) {
        _tabController.animateTo(target);
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _retryConnection(BuildContext context, AppState state) async {
    final quality = await NetworkMonitorService.instance
        .checkConnectionQuality(strict: true);
    if (!context.mounted) return;
    state.updateNetworkStatus(
      quality,
      latencyMs: NetworkMonitorService.instance.lastLatencyMs,
    );
    if (quality != NetworkQuality.strong) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            quality == NetworkQuality.slow
                ? 'Connection is still slow — please wait for a stronger Wi-Fi or data signal.'
                : 'Still offline — please enable Wi-Fi or mobile data and try again.',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);

    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 16,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Literary Bazaar',
            style: AppTypography.displaySmall.copyWith(
              color: theme.colorScheme.primary,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        actions: [
          if (state.profile.goldenKeys > 0)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Center(
                child: Container(
                  key: const Key('shop_keys_balance_pill'),
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.goldenKey.withValues(alpha: 0.65),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.key_rounded, size: 15, color: AppColors.goldenKey),
                      const SizedBox(width: 4),
                      Text(
                        '${state.profile.goldenKeys}',
                        style: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.w900,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Tooltip(
                message: 'Your Gems Balance — Tap to get more Gems',
                child: InkWell(
                  key: const Key('shop_gems_balance_pill'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    SoundService.instance.play(Sfx.tap);
                    if (_tabController.index != 3) {
                      _tabController.animateTo(3);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.gemCyan.withValues(alpha: isDark ? 0.7 : 0.65),
                        width: 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gemCyan.withValues(alpha: 0.22),
                          offset: const Offset(0, 2.2),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.diamond_rounded, size: 16, color: AppColors.gemCyan),
                        const SizedBox(width: 4),
                        Text(
                          '${state.profile.gems}',
                          style: AppTypography.labelLarge.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: AppColors.gemCyan.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.add_rounded, size: 12, color: AppColors.gemCyan),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.dividerColor.withValues(alpha: 0.6)),
            ),
            child: TabBar(
              controller: _tabController,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              labelPadding: const EdgeInsets.symmetric(horizontal: 2),
              indicator: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(14),
              ),
              labelColor: theme.colorScheme.onPrimary,
              unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.75),
              labelStyle: AppTypography.labelMedium.copyWith(fontWeight: FontWeight.bold),
              tabs: const [
                Tab(child: FittedBox(fit: BoxFit.scaleDown, child: Text('Literature', maxLines: 1, softWrap: false))),
                Tab(child: FittedBox(fit: BoxFit.scaleDown, child: Text('Themes', maxLines: 1, softWrap: false))),
                Tab(child: FittedBox(fit: BoxFit.scaleDown, child: Text('Cosmetics', maxLines: 1, softWrap: false))),
                Tab(child: FittedBox(fit: BoxFit.scaleDown, child: Text('Gems & Pass', maxLines: 1, softWrap: false))),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          if (!state.isOnline)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              color: const Color(0xFFD35400),
              child: Row(
                children: [
                  const Icon(Icons.wifi_off_rounded, size: 14, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Bazaar offline view: Reconnect to exchange gems or download grimoires.',
                      style: AppTypography.labelSmall.copyWith(color: Colors.white, fontSize: 10),
                    ),
                  ),
                  InkWell(
                    onTap: () => _retryConnection(context, state),
                    child: const Text(
                      'Retry',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (state.isSlowInternet)
            Container(
              key: const Key('shop_slow_signal_banner'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              color: const Color(0xFFB45309),
              child: Row(
                children: [
                  const QuixoriaWifiIndicator(
                    size: 20,
                    mode: QuixoriaWifiMode.weak,
                    showMedallion: false,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Slow internet signal detected — transactions require a stronger connection so gems save safely.',
                      style: AppTypography.labelSmall.copyWith(color: Colors.white, fontSize: 10),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => _retryConnection(context, state),
                    child: const Text(
                      'Retry',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              physics: const BouncingScrollPhysics(),
              children: [
                // 1. Literature Catalog
                _buildLiteratureCatalog(context, state),

                // 2. Thematic Presets & Grimoires
                _buildThemePacks(context, state),

                // 3. Avatar Frames & Scholar Titles Cosmetics Boutique
                const CosmeticsShopTab(),

                // 4. Gems & Caballero Pass
                _buildGemsAndPremium(context, state),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- LITERATURE CATALOG ---
  Widget _buildLiteratureCatalog(BuildContext context, AppState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    List<Literature> list = state.shopLiterature;

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      list = list.where((lit) {
        return lit.title.toLowerCase().contains(q) ||
            lit.author.toLowerCase().contains(q) ||
            lit.genres.any((g) => g.toLowerCase().contains(q)) ||
            lit.type.label.toLowerCase().contains(q);
      }).toList();
    }

    if (_selectedFilter != null) {
      list = list.where((lit) {
        return lit.genres.contains(_selectedFilter) ||
            lit.type.label.toLowerCase() == _selectedFilter!.toLowerCase();
      }).toList();
    }

    final chipColor = theme.colorScheme.primary;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search & Filter controls
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                hintText: 'Search by title, author, genre...',
                hintStyle: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                prefixIcon: Icon(Icons.search_rounded, color: theme.colorScheme.primary),
                filled: true,
                fillColor: theme.colorScheme.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: theme.dividerColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: theme.dividerColor),
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),

          // Genre / Type filter pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                _buildFilterChip('All', _selectedFilter == null, () {
                  setState(() => _selectedFilter = null);
                }, chipColor, isDark),
                _buildFilterChip('Adventure', _selectedFilter == 'Adventure', () {
                  setState(() => _selectedFilter = 'Adventure');
                }, chipColor, isDark),
                _buildFilterChip('Mystery', _selectedFilter == 'Mystery', () {
                  setState(() => _selectedFilter = 'Mystery');
                }, chipColor, isDark),
                _buildFilterChip('Fantasy', _selectedFilter == 'Fantasy', () {
                  setState(() => _selectedFilter = 'Fantasy');
                }, chipColor, isDark),
                _buildFilterChip('Classics', _selectedFilter == 'Classics', () {
                  setState(() => _selectedFilter = 'Classics');
                }, chipColor, isDark),
                _buildFilterChip('Poetry', _selectedFilter == 'Poetry', () {
                  setState(() => _selectedFilter = 'Poetry');
                }, chipColor, isDark),
                _buildFilterChip('Novel', _selectedFilter == 'Novel', () {
                  setState(() => _selectedFilter = 'Novel');
                }, chipColor, isDark),
                _buildFilterChip('Sonnet', _selectedFilter == 'Sonnet', () {
                  setState(() => _selectedFilter = 'Sonnet');
                }, chipColor, isDark),
              ],
            ),
          ),

          // Story Clusters & Featured Work (Fluid cross-fade between browse & filter/search)
          FluidSlideFadeSwitcher(
            duration: QuixoriaMotion.micro,
            slideDirection: 0,
            child: Builder(
              key: ValueKey<String>('shop_lit_${_selectedFilter ?? 'all'}_${_searchQuery.trim().isNotEmpty}'),
              builder: (context) {
              final unowned = list.where((l) => !l.isOwned).toList();
              final owned = list.where((l) => l.isOwned).toList();

              if (_searchQuery.isEmpty && _selectedFilter == null) {
                final masterworks = unowned.where((l) => l.gemCost >= 1000).toList();
                final adventures = unowned
                    .where((l) => l.genres.contains('Adventure') || l.genres.contains('Mystery'))
                    .toList();
                final poems = unowned
                    .where((l) => l.type == LiteratureType.poem || l.type == LiteratureType.sonnet)
                    .toList();
                final shownIds = <String>{
                  ...masterworks.map((l) => l.id),
                  ...adventures.map((l) => l.id),
                  ...poems.map((l) => l.id),
                };
                final moreUnowned = unowned.where((l) => !shownIds.contains(l.id)).toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Featured Collector's Masterwork Spotlight Card (ONLY unowned books!)
                    if (unowned.isNotEmpty)
                      _buildFeaturedBookSpotlight(
                        context,
                        state,
                        unowned.first,
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.auto_awesome_rounded, color: AppColors.antiqueGold, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'You own every book in the catalog! Browse your collection below.',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    _buildStoryCluster(
                      title: 'Masterwork Quest',
                      subtitle: 'Unlockable with Golden Keys or Gems',
                      works: masterworks,
                      context: context,
                      state: state,
                    ),
                    _buildStoryCluster(
                      title: 'Bold Adventures & Mysteries',
                      subtitle: 'Thrilling escapades and hidden enigmas',
                      works: adventures,
                      context: context,
                      state: state,
                    ),
                    _buildStoryCluster(
                      title: 'Poems and Sonnets',
                      subtitle: 'Lyrical reflections to soothe the wandering soul',
                      works: poems,
                      context: context,
                      state: state,
                    ),
                    if (moreUnowned.isNotEmpty)
                      _buildStoryCluster(
                        title: 'More Available Classics',
                        subtitle: 'Timeless tales waiting to be unlocked',
                        works: moreUnowned,
                        context: context,
                        state: state,
                      ),

                    // Already Owned Books ALWAYS placed in the last section
                    if (owned.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Divider(
                          height: 1,
                          color: theme.dividerColor.withValues(alpha: 0.35),
                        ),
                      ),
                      _buildStoryCluster(
                        key: const Key('shop_owned_books_section'),
                        title: 'Already Owned (${owned.length})',
                        subtitle: 'In your library — tap any edition to open or inspect',
                        works: owned,
                        context: context,
                        state: state,
                      ),
                    ],
                  ],
                );
              }

              // Search / Filter Results: Available first, Already Owned last
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (unowned.isEmpty && owned.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
                      child: Center(
                        child: Text(
                          'No books match your search.',
                          style: AppTypography.bodyMedium.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  if (unowned.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                      child: Text(
                        'Available Results (${unowned.length})',
                        style: AppTypography.titleMedium.copyWith(
                          color: isDark ? AppColors.antiqueGold : theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: unowned.length,
                      separatorBuilder: (ctx, i) => const SizedBox(height: 12),
                      itemBuilder: (ctx, index) => _buildCatalogItemRow(context, state, unowned[index]),
                    ),
                  ],
                  if (owned.isNotEmpty) ...[
                    if (unowned.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                        child: Divider(
                          height: 1,
                          color: theme.dividerColor.withValues(alpha: 0.35),
                        ),
                      ),
                    Padding(
                      key: const Key('shop_owned_books_section'),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                      child: Text(
                        'Already Owned (${owned.length})',
                        style: AppTypography.titleMedium.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: owned.length,
                      separatorBuilder: (ctx, i) => const SizedBox(height: 12),
                      itemBuilder: (ctx, index) => _buildCatalogItemRow(context, state, owned[index]),
                    ),
                  ],
                ],
              );
            },
            ),
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onSelected, Color activeColor, bool isDark) {
    final theme = Theme.of(context);
    final selectedFg = theme.colorScheme.onPrimary;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        selectedColor: activeColor,
        backgroundColor: theme.colorScheme.surface,
        side: BorderSide(
          color: isSelected ? activeColor : theme.dividerColor,
        ),
        checkmarkColor: selectedFg,
        labelStyle: TextStyle(
          color: isSelected ? selectedFg : theme.colorScheme.onSurface,
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
        ),
        onSelected: (val) => onSelected(),
      ),
    );
  }

  Widget _buildStoryCluster({
    Key? key,
    required String title,
    required String subtitle,
    required List<Literature> works,
    required BuildContext context,
    required AppState state,
  }) {
    if (works.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.titleLarge.copyWith(
                  color: isDark ? AppColors.antiqueGold : theme.colorScheme.primary,
                ),
              ),
              Text(subtitle, style: AppTypography.bodySmall),
            ],
          ),
        ),
        SizedBox(
          height: 306,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            scrollDirection: Axis.horizontal,
            itemCount: works.length,
            separatorBuilder: (ctx, i) => const SizedBox(width: 14),
            itemBuilder: (ctx, index) {
              final lit = works[index];
              return _buildClusterCard(context, state, lit);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedBookSpotlight(BuildContext context, AppState state, Literature lit) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = state.activeThemePreset.effectivePrimary(isDarkMode: isDark);

    return GestureDetector(
      onTap: () => _showPurchaseSheet(context, state, lit),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? [theme.colorScheme.surface, accent.withValues(alpha: 0.22)]
                : [theme.colorScheme.surface, accent.withValues(alpha: 0.10)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.8),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: isDark ? 0.24 : 0.12),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: LiteratureCover(literature: lit, width: 100, height: 142),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.antiqueGold.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: AppColors.antiqueGold.withValues(alpha: 0.6)),
                    ),
                    child: const Text(
                      'FEATURED EDITION',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                        color: AppColors.antiqueGold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lit.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.w900,
                      fontSize: 16.5,
                      height: 1.2,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${lit.author} • ${lit.chapters.length} Chapters',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      fontSize: 11.5,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DuoButton(
                    text: lit.isOwned ? 'Open in Library' : 'Inspect • ${lit.gemCost} Gems',
                    icon: lit.isOwned ? Icons.menu_book_rounded : Icons.diamond_rounded,
                    variant: lit.isOwned ? DuoButtonVariant.primary : DuoButtonVariant.gold,
                    height: 40,
                    onPressed: () => _showPurchaseSheet(context, state, lit),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClusterCard(BuildContext context, AppState state, Literature lit) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = state.activeThemePreset.effectivePrimary(isDarkMode: isDark);

    return InkWell(
      onTap: () => _showPurchaseSheet(context, state, lit),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 168,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: lit.isOwned
                ? AppColors.successGreen.withValues(alpha: 0.45)
                : accent.withValues(alpha: isDark ? 0.32 : 0.22),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: LiteratureCover(
                  literature: lit,
                  width: 126,
                  height: 162,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              lit.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.titleSmall.copyWith(
                fontWeight: FontWeight.w900,
                fontSize: 13.5,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              lit.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                fontSize: 11,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
              ),
            ),
            const Spacer(),
            if (lit.isOwned)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.successGreen.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.successGreen.withValues(alpha: 0.45)),
                ),
                child: Center(
                  child: Text(
                    'OWNED',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.successGreen,
                      fontWeight: FontWeight.w900,
                      fontSize: 10,
                    ),
                  ),
                ),
              )
            else
              Builder(
                builder: (_) {
                  final canAfford = state.profile.gems >= lit.gemCost;
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                    decoration: BoxDecoration(
                      color: canAfford
                          ? AppColors.antiqueGold
                          : theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                      border: canAfford
                          ? null
                          : Border.all(color: theme.dividerColor),
                      boxShadow: canAfford
                          ? [
                              BoxShadow(
                                color: Color.alphaBlend(
                                  Colors.black.withValues(alpha: 0.28),
                                  AppColors.antiqueGold,
                                ),
                                offset: const Offset(0, 3),
                                blurRadius: 0,
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          canAfford ? Icons.diamond_rounded : Icons.lock_outline_rounded,
                          size: 13,
                          color: canAfford ? const Color(0xFF1F1600) : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              canAfford ? 'Buy ${lit.gemCost}' : '${lit.gemCost} Gems',
                              maxLines: 1,
                              style: AppTypography.labelSmall.copyWith(
                                color: canAfford
                                    ? const Color(0xFF1F1600)
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w900,
                                fontSize: 11.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCatalogItemRow(BuildContext context, AppState state, Literature lit) {
    final theme = Theme.of(context);
    final canAfford = state.profile.gems >= lit.gemCost;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        children: [
          LiteratureCover(literature: lit, width: 65, height: 95),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lit.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  lit.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 4,
                  children: lit.genres.map((g) {
                    return Text(
                      '#$g ',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 10,
                        color: AppColors.antiqueGold,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (lit.isOwned)
            SizedBox(
              width: 88,
              child: DuoButton(
                text: 'Read',
                variant: DuoButtonVariant.primary,
                height: 38,
                onPressed: () {
                  state.setActiveLiterature(lit.id);
                  widget.onNavigateTab?.call(0);
                },
              ),
            )
          else
            SizedBox(
              width: 104,
              child: DuoButton(
                text: '${lit.gemCost} 💎',
                variant: canAfford ? DuoButtonVariant.gold : DuoButtonVariant.outline,
                height: 38,
                onPressed: () => _showPurchaseSheet(context, state, lit),
              ),
            ),
        ],
      ),
    );
  }

  // --- PURCHASE BOTTOM SHEET ---
  Future<void> _showPurchaseSheet(BuildContext context, AppState state, Literature lit) async {
    final theme = Theme.of(context);

    if (lit.isOwned) {
      showModalBottomSheet(
        context: context,
        backgroundColor: theme.colorScheme.surface,
        builder: (ctx) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_outline_rounded, color: state.activeThemePreset.successColor, size: 48),
                const SizedBox(height: 12),
                Text('Already in Thy Library', style: AppTypography.titleLarge.copyWith(color: theme.colorScheme.onSurface)),
                const SizedBox(height: 8),
                Text(
                  'Thou already ownest this classic work. Set it as thy active quest now?',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                DuoButton(
                  text: 'Embark on this Quest',
                  icon: Icons.explore_rounded,
                  variant: DuoButtonVariant.primary,
                  height: 48,
                  onPressed: () {
                    state.setActiveLiterature(lit.id);
                    Navigator.pop(ctx);
                    widget.onNavigateTab?.call(0);
                  },
                ),
              ],
            ),
          );
        },
      );
      return;
    }

    if (!await ensureOnlineForTransaction(
      context,
      state,
      actionLabel: 'Unlocking "${lit.title}"',
    )) {
      return;
    }
    if (!context.mounted) return;

    final currentGems = state.profile.gems;
    final canAffordGems = currentGems >= lit.gemCost;
    final diff = lit.gemCost - currentGems;
    final hasGoldenKey = state.profile.goldenKeys > 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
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
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LiteratureCover(literature: lit, width: 80, height: 120),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lit.title,
                          style: AppTypography.titleLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          lit.author,
                          style: AppTypography.bodySmall.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          lit.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Divider(color: theme.dividerColor),
              const SizedBox(height: 12),

              // Economy summary
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Price in Gems:', style: AppTypography.bodyMedium.copyWith(color: theme.colorScheme.onSurface)),
                  Row(
                    children: [
                      const Icon(Icons.diamond_rounded, size: 18, color: AppColors.gemCyan),
                      const SizedBox(width: 4),
                      Text(
                        '${lit.gemCost}',
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.gemCyan,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Thy Gem Balance:', style: AppTypography.bodyMedium.copyWith(color: theme.colorScheme.onSurface)),
                  Row(
                    children: [
                      const Icon(Icons.diamond_rounded, size: 16, color: AppColors.gemCyan),
                      const SizedBox(width: 4),
                      Text(
                        '$currentGems',
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w900,
                          color: canAffordGems ? theme.colorScheme.onSurface : AppColors.energyRed,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (canAffordGems) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'After Purchase:',
                      style: AppTypography.bodySmall.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    Text(
                      '${currentGems - lit.gemCost} Gems',
                      style: AppTypography.labelMedium.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),

              if (!canAffordGems)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.energyRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.energyRed.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: AppColors.energyRed, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Thou needest $diff more gems! Complete daily expeditions, recall quizzes, or grab a Gem Chest.',
                          style: AppTypography.bodySmall.copyWith(color: AppColors.energyRed),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 18),

              if (!canAffordGems) ...[
                DuoButton(
                  text: 'Get More Gems',
                  icon: Icons.diamond_rounded,
                  variant: DuoButtonVariant.blue,
                  height: 46,
                  onPressed: () {
                    Navigator.pop(ctx);
                    _tabController.animateTo(3);
                  },
                ),
                const SizedBox(height: 10),
              ],

              // Unlock with Gems 3D button
              DuoButton(
                text: 'Unlock for ${lit.gemCost} Gems',
                icon: Icons.lock_open_rounded,
                variant: canAffordGems ? DuoButtonVariant.gold : DuoButtonVariant.outline,
                height: 50,
                onPressed: canAffordGems
                    ? () async {
                        final confirmed = await showPurchaseConfirmDialog(
                          context: ctx,
                          itemName: lit.title,
                          priceLabel: '${lit.gemCost} Gems',
                          icon: Icons.menu_book_rounded,
                          description: 'Add "${lit.title}" by ${lit.author} permanently to your library.',
                          accentColor: AppColors.antiqueGold,
                        );
                        if (!confirmed || !ctx.mounted) return;
                        state.purchaseLiteratureWithGems(lit.id);
                        SoundService.instance.play(Sfx.purchase);
                        Navigator.pop(ctx);
                        if (context.mounted) {
                          RewardCelebrationOverlay.showCelebration(
                            context,
                            celebrationType: CelebrationType.gems,
                          );
                          await showPurchaseCelebrationDialog(
                            context: context,
                            title: 'Masterwork Acquired!',
                            subtitle: '"${lit.title}" has been added to your Personal Library. Tap Start Reading anytime!',
                            icon: Icons.auto_stories_rounded,
                            accentColor: AppColors.antiqueGold,
                            buttonText: 'Start Reading',
                          );
                          if (context.mounted) {
                            state.setActiveLiterature(lit.id);
                            widget.onNavigateTab?.call(0);
                          }
                        }
                      }
                    : null,
              ),

              // Unlock with Golden Key 3D button (if available)
              if (hasGoldenKey) ...[
                const SizedBox(height: 10),
                DuoButton(
                  text: 'Unlock with 1 Golden Key',
                  icon: Icons.key_rounded,
                  variant: DuoButtonVariant.primary,
                  height: 48,
                  onPressed: () async {
                    final confirmed = await showPurchaseConfirmDialog(
                      context: ctx,
                      itemName: lit.title,
                      priceLabel: '1 Golden Key',
                      icon: Icons.key_rounded,
                      description: 'Use 1 Golden Key to unlock "${lit.title}" without spending any Gems.',
                      accentColor: AppColors.goldenKey,
                    );
                    if (!confirmed || !ctx.mounted) return;
                    state.unlockLiteratureWithGoldenKey(lit.id);
                    SoundService.instance.play(Sfx.purchase);
                    Navigator.pop(ctx);
                    if (context.mounted) {
                      RewardCelebrationOverlay.showCelebration(
                        context,
                        celebrationType: CelebrationType.gems,
                      );
                      await showPurchaseCelebrationDialog(
                        context: context,
                        title: 'Golden Key Unleashed!',
                        subtitle: 'The legendary seal is broken! "${lit.title}" is now yours to read.',
                        icon: Icons.key_rounded,
                        accentColor: AppColors.goldenKey,
                        buttonText: 'Enter the Quest',
                      );
                      if (context.mounted) {
                        state.setActiveLiterature(lit.id);
                        widget.onNavigateTab?.call(0);
                      }
                    }
                  },
                ),
              ],
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  // --- THEME PACKS & GRIMOIRES TAB ---
  Widget _buildThemePacks(BuildContext context, AppState state) {
    final presets = state.themePresets;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Theme Header Banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2C1E3A), Color(0xFF191322)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF9D65C9), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF9D65C9).withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFD4A5FF), width: 1),
                        ),
                        child: Text(
                          'REALM AESTHETICS & PRESETS',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: const Color(0xFFF3E8FF),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.gemCyan),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.diamond_rounded, size: 14, color: AppColors.gemCyan),
                          const SizedBox(width: 4),
                          Text(
                            '${state.profile.gems} Gems',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.gemCyan,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Historical & Seasonal Grimoires',
                  style: AppTypography.displaySmall.copyWith(
                    color: const Color(0xFFFAF6EE),
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Spend your hard-earned reading gems to unlock full visual presets. Transform typography, surfaces, borders, and buttons across every quest and quiz.',
                  style: AppTypography.bodySmall.copyWith(
                    color: const Color(0xFFDCD6CD),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Presets split: Available (unowned) first, Already Owned at the bottom
          Builder(
            builder: (context) {
              final unownedPresets = [
                ...presets.where((p) => !p.isOwned && p.isLivingBiome),
                ...presets.where((p) => !p.isOwned && !p.isLivingBiome),
              ];
              final ownedPresets = [
                ...presets.where((p) => p.isOwned && p.id == state.activeThemePresetId),
                ...presets.where((p) => p.isOwned && p.id != state.activeThemePresetId),
              ];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (unownedPresets.isNotEmpty) ...[
                    Text(
                      'Available Presets (${unownedPresets.length})',
                      style: AppTypography.titleLarge.copyWith(
                        color: isDark ? AppColors.antiqueGold : Theme.of(context).colorScheme.primary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: unownedPresets.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, index) => _buildThemePresetCard(
                        context,
                        state,
                        unownedPresets[index],
                        isDark,
                      ),
                    ),
                  ] else ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.auto_awesome_rounded, color: AppColors.antiqueGold, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Every Realm Grimoire is unlocked! Equip any theme below.',
                              style: AppTypography.bodySmall.copyWith(
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Already Owned Themes ALWAYS placed in the last section
                  if (ownedPresets.isNotEmpty) ...[
                    if (unownedPresets.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Divider(
                        height: 1,
                        color: Theme.of(context).dividerColor.withValues(alpha: 0.35),
                      ),
                      const SizedBox(height: 20),
                    ] else
                      const SizedBox(height: 20),
                    Container(
                      key: const Key('shop_owned_themes_section'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Already Owned (${ownedPresets.length})',
                            style: AppTypography.titleLarge.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your unlocked and active realm themes',
                            style: AppTypography.bodySmall.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: ownedPresets.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 16),
                            itemBuilder: (context, index) => _buildThemePresetCard(
                              context,
                              state,
                              ownedPresets[index],
                              isDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildThemePresetCard(
    BuildContext context,
    AppState state,
    AppThemePreset preset,
    bool isDark,
  ) {
    final isActive = preset.id == state.activeThemePresetId;
    final canAfford = state.profile.gems >= preset.gemPrice;
    final liveAccent = preset.effectivePrimary(isDarkMode: isDark);

    final theme = Theme.of(context);
    final activeBadgeFg = liveAccent.computeLuminance() > 0.36
        ? const Color(0xFF14161A)
        : Colors.white;

    return Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: isActive
                            ? AppColors.antiqueGold
                            : (preset.isLivingBiome
                                ? liveAccent.withValues(alpha: 0.65)
                                : theme.dividerColor),
                        width: (isActive || preset.isLivingBiome) ? 2.0 : 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (preset.isLivingBiome ? liveAccent : Colors.black)
                              .withValues(alpha: isDark ? 0.28 : 0.10),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Live Animated Biome Diorama Banner for Living World Biomes (4,000 gems)
                        if (preset.isLivingBiome)
                          Stack(
                            children: [
                              LivingBiomePreviewBanner(
                                biomeId: preset.biomeId!,
                                isDark: isDark,
                                height: 174,
                              ),
                              Positioned(
                                top: 10,
                                left: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFFFD15C), Color(0xFFD4A338)],
                                    ),
                                    borderRadius: BorderRadius.circular(99),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.25),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.auto_awesome_rounded, size: 12, color: Color(0xFF1F1600)),
                                      SizedBox(width: 4),
                                      Text(
                                        'LIVING MAP BIOME',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.6,
                                          color: Color(0xFF1F1600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 10,
                                right: 12,
                                child: Material(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(99),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(99),
                                    onTap: () => _showLiveMapPreviewModal(context, state, preset),
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.map_rounded, size: 13, color: Color(0xFFFFE066)),
                                          SizedBox(width: 5),
                                          Text(
                                            'Preview on Map',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        else
                          // Rich Live Mini-UI Showcase Banner for Realm Grimoires
                          _buildThemeMiniUiBanner(context, state, preset, isDark),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (preset.mapFeatures.isNotEmpty) ...[
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: preset.mapFeatures.map((feat) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: liveAccent.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: liveAccent.withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Text(
                                        feat,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: liveAccent,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 12),
                              ],
                    // Top Row: Icon, Title, Era, and Status Badge
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: isDark
                                ? (preset.darkBackground ?? const Color(0xFF14171C))
                                : preset.background,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark
                                  ? (preset.darkBorder ?? liveAccent.withValues(alpha: 0.5))
                                  : preset.border,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Center(
                            child: Icon(
                              preset.icon,
                              size: 26,
                              color: liveAccent,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                preset.name,
                                style: AppTypography.titleMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                  fontSize: 17,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  preset.eraTag,
                                  style: AppTypography.labelSmall.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Status Badge
                        if (isActive) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: liveAccent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle_rounded, size: 13, color: activeBadgeFg),
                                const SizedBox(width: 4),
                                Text(
                                  'ACTIVE',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: activeBadgeFg,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else if (preset.isOwned) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.antiqueGold.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.antiqueGold),
                            ),
                            child: Text(
                              'OWNED',
                              style: AppTypography.labelSmall.copyWith(
                                color: isDark ? AppColors.antiqueGold : theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: AppColors.gemCyan.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.gemCyan),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.diamond_rounded, size: 13, color: AppColors.gemCyan),
                                const SizedBox(width: 4),
                                Text(
                                  '${preset.gemPrice}',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: isDark ? AppColors.gemCyan : theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Description
                    Text(
                      preset.description,
                      style: AppTypography.bodySmall.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.38,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Palette Swatches (Adapts to Light / Dark Mode!)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Row(
                        children: [
                          Text(
                            isDark ? 'Dark Palette:' : 'Palette:',
                            style: AppTypography.labelSmall.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildSwatchDot(liveAccent, 'Primary'),
                          const SizedBox(width: 6),
                          _buildSwatchDot(
                            isDark ? (preset.darkSecondary ?? preset.secondary) : preset.secondary,
                            'Secondary',
                          ),
                          const SizedBox(width: 6),
                          _buildSwatchDot(
                            isDark ? (preset.darkBackground ?? const Color(0xFF121417)) : preset.background,
                            'Background',
                          ),
                          const SizedBox(width: 6),
                          _buildSwatchDot(
                            isDark ? (preset.darkSurface ?? const Color(0xFF1C1F24)) : preset.surface,
                            'Surface',
                          ),
                          const SizedBox(width: 6),
                          _buildSwatchDot(
                            isDark ? (preset.darkAccent ?? preset.accent) : preset.accent,
                            'Accent',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Action Controls
                    if (isActive) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: liveAccent.withValues(alpha: isDark ? 0.16 : 0.10),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: liveAccent.withValues(alpha: 0.4)),
                        ),
                        child: Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.shield_outlined, size: 16, color: liveAccent),
                              const SizedBox(width: 6),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'Currently Active Preset',
                                    maxLines: 1,
                                    style: AppTypography.titleSmall.copyWith(
                                      color: liveAccent,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ] else if (preset.isOwned && preset.isDownloaded) ...[
                      DuoButton(
                        text: 'Equip ${preset.name}',
                        icon: Icons.palette_rounded,
                        variant: DuoButtonVariant.primary,
                        height: 48,
                        onPressed: () async {
                          await QuixoriaLoadingDialog.show(
                            context,
                            title: 'Manifesting ${preset.name}',
                            message: 'Adapting interface architecture, stonework accents, and literary grimoire...',
                            task: Future.delayed(const Duration(milliseconds: 900), () => state.applyThemePreset(preset.id)),
                          );
                          if (context.mounted) {
                            RewardCelebrationOverlay.showCelebration(
                              context,
                              celebrationType: CelebrationType.gems,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Equipped ${preset.name}! The realm has adapted to this era.'),
                                backgroundColor: preset.primary,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                      ),
                    ] else if (preset.isOwned && !preset.isDownloaded) ...[
                      if (preset.downloadProgress > 0 && preset.downloadProgress < 1.0) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Downloading Realm Assets...',
                                  style: AppTypography.labelSmall.copyWith(color: liveAccent),
                                ),
                                Text(
                                  '${(preset.downloadProgress * 100).toInt()}%',
                                  style: AppTypography.labelSmall.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: liveAccent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: preset.downloadProgress,
                                backgroundColor: theme.dividerColor,
                                valueColor: AlwaysStoppedAnimation<Color>(liveAccent),
                                minHeight: 8,
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        DuoButton(
                          text: 'Download Theme Pack (Free)',
                          icon: Icons.download_rounded,
                          variant: DuoButtonVariant.gold,
                          height: 48,
                          onPressed: () async {
                            if (!state.isOnline) {
                              GuideDialog.show(
                                context: context,
                                title: 'Online Connection Required',
                                message: 'Downloading realm theme assets requires an active connection. Reconnect to download ${preset.name}!',
                                primaryButtonText: 'Connect Now',
                                mood: QuixoteMood.caution,
                                onPrimaryPressed: () => _retryConnection(context, state),
                              );
                              return;
                            }
                            await QuixoriaLoadingDialog.show(
                              context,
                              title: 'Downloading ${preset.name}',
                              message: 'Acquiring manuscript typography, historical emblems, and interface styling...',
                              task: state.downloadThemePreset(preset.id),
                              minDisplayTime: const Duration(milliseconds: 1400),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('${preset.name} downloaded! Tap Equip to activate.'),
                                  backgroundColor: preset.primary,
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ] else ...[
                      // Not owned - purchase
                      if (canAfford) ...[
                        DuoButton(
                          text: 'Unlock for ${preset.gemPrice} Gems',
                          icon: Icons.diamond_rounded,
                          variant: DuoButtonVariant.gold,
                          height: 48,
                          onPressed: () async {
                            if (!await ensureOnlineForTransaction(
                              context,
                              state,
                              actionLabel: 'Unlocking "${preset.name}"',
                            )) {
                              return;
                            }
                            if (!context.mounted) return;
                            final confirmed = await showPurchaseConfirmDialog(
                              context: context,
                              itemName: '${preset.name} Theme',
                              priceLabel: '${preset.gemPrice} Gems',
                              icon: preset.icon,
                              description: 'Unlock and download "${preset.name}" to transform Quixoria’s palette, borders, and typography.',
                              accentColor: preset.primary,
                            );
                            if (!confirmed || !context.mounted) return;
                            final success = state.buyThemePreset(preset.id);
                            if (success) {
                              SoundService.instance.play(Sfx.purchase);
                              RewardCelebrationOverlay.showCelebration(
                                context,
                                celebrationType: CelebrationType.gems,
                              );
                              await QuixoriaLoadingDialog.show(
                                context,
                                title: 'Downloading ${preset.name}',
                                message: 'Acquiring manuscript typography, historical emblems, and interface styling...',
                                task: state.downloadThemePreset(preset.id),
                                minDisplayTime: const Duration(milliseconds: 1200),
                              );
                              if (context.mounted) {
                                await showPurchaseCelebrationDialog(
                                  context: context,
                                  title: '${preset.name} Unlocked!',
                                  subtitle: 'Your new theme pack is downloaded and ready to equip.',
                                  icon: preset.icon,
                                  accentColor: preset.primary,
                                  buttonText: 'Wonderful!',
                                );
                              }
                            }
                          },
                        ),
                      ] else ...[
                        DuoButton(
                          text: 'Need ${preset.gemPrice - state.profile.gems} More Gems',
                          icon: Icons.lock_outline_rounded,
                          variant: DuoButtonVariant.outline,
                          height: 48,
                          onPressed: null,
                        ),
                        const SizedBox(height: 6),
                        Center(
                          child: Text(
                            'Earn gems by completing reading chapters & recall quizzes!',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySmall.copyWith(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
  }

  Widget _buildSwatchDot(Color color, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black.withOpacity(0.2), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
      ),
    );
  }

  // --- GEMS & PREMIUM TAB ---
  Widget _buildGemsAndPremium(BuildContext context, AppState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final freezes = state.profile.streakFreezes;
    final isPremium = state.profile.isPremium;
    final freezesMaxed = freezes >= 3;

    final preset = state.activeThemePreset;
    final isPink = preset.id == 'theme_cute_meadow';
    final isSnowy = preset.interfaceStyle == ThemeInterfaceStyle.snowy;
    final isMedieval = preset.interfaceStyle == ThemeInterfaceStyle.medieval;
    final isPlague = preset.interfaceStyle == ThemeInterfaceStyle.plague;
    final isCozy = preset.interfaceStyle == ThemeInterfaceStyle.cozy;

    final freezeAccent = isPink
        ? const Color(0xFFC24168)
        : (isMedieval
            ? const Color(0xFF991B2D)
            : (isPlague
                ? const Color(0xFFC77DFF)
                : (isCozy
                    ? const Color(0xFFE28442)
                    : (isSnowy ? const Color(0xFF00A8CC) : AppColors.practiceBlue))));

    final hasOwnedItems = isPremium || freezesMaxed;
    final hasAvailableUtilities = !freezesMaxed || !isPremium;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 42),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. DAILY READING CHEST (Always First)
          Column(
            key: const Key('shop_section_daily_chest'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildShopTierHeader(
                context,
                title: 'Daily Reward',
                subtitle: 'Open every day for escalating free gem bonuses',
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              _buildDailyReadingChestCard(context, state),
            ],
          ),

          // 2. CABALLERO PASS (Second when NOT yet owned; moves to Already Owned at bottom once owned!)
          if (!isPremium) ...[
            const SizedBox(height: 24),
            Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.28)),
            const SizedBox(height: 20),
            Column(
              key: const Key('shop_section_caballero_pass'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildShopTierHeader(
                  context,
                  title: 'Caballero Pass',
                  subtitle: 'Infinite energy, exclusive bindings & 2× daily quest gems',
                  isDark: isDark,
                ),
                const SizedBox(height: 10),
                _buildCaballeroPassCard(context, state),
              ],
            ),
          ],

          // 3. GEM TREASURY PACKS (Third)
          const SizedBox(height: 24),
          Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.28)),
          const SizedBox(height: 20),
          Column(
            key: const Key('shop_section_gem_packs'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildShopTierHeader(
                context,
                title: 'Gem Treasury Packs',
                subtitle: 'Top up reading gems for books, themes & outfits',
                isDark: isDark,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: (!state.isOnline || state.isSlowInternet
                            ? AppColors.streakOrange
                            : AppColors.gemCyan)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: (!state.isOnline || state.isSlowInternet
                              ? AppColors.streakOrange
                              : AppColors.gemCyan)
                          .withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!state.isOnline) ...[
                        const Icon(
                          Icons.wifi_off_rounded,
                          size: 11,
                          color: AppColors.streakOrange,
                        ),
                        const SizedBox(width: 4),
                      ] else if (state.isSlowInternet) ...[
                        const QuixoriaWifiIndicator(
                          size: 14,
                          mode: QuixoriaWifiMode.weak,
                          showMedallion: false,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        !state.isOnline
                            ? 'OFFLINE'
                            : (state.isSlowInternet ? 'SLOW SIGNAL' : 'INSTANT CREDIT'),
                        style: AppTypography.labelSmall.copyWith(
                          color: (!state.isOnline || state.isSlowInternet)
                              ? AppColors.streakOrange
                              : (isDark ? const Color(0xFF5CE1FF) : const Color(0xFF0077A3)),
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _buildGemBundleCard(
                context,
                state: state,
                buttonKey: const Key('shop_gem_pack_500'),
                title: 'Handful of Gems',
                subtitle: 'Quick top-up for freezes & refills',
                gemAmount: 500,
                priceLabel: '\$1.99',
                accentColor: AppColors.gemCyan,
                icon: Icons.diamond_rounded,
              ),
              const SizedBox(height: 10),
              _buildGemBundleCard(
                context,
                state: state,
                buttonKey: const Key('shop_gem_pack_1500'),
                title: "Squire's Chest",
                subtitle: 'Unlock books, themes & wardrobe gear',
                gemAmount: 1500,
                priceLabel: '\$3.99',
                badge: 'MOST POPULAR',
                accentColor: AppColors.antiqueGold,
                icon: Icons.inventory_2_rounded,
              ),
              const SizedBox(height: 10),
              _buildGemBundleCard(
                context,
                state: state,
                buttonKey: const Key('shop_gem_pack_5000'),
                title: "Knight's Vault",
                subtitle: 'Grand treasure hoard for devoted scholars',
                gemAmount: 5000,
                priceLabel: '\$8.99',
                badge: 'BEST VALUE',
                accentColor: const Color(0xFF9B5DE5),
                icon: Icons.workspace_premium_rounded,
              ),
            ],
          ),

          // 4. UTILITIES & POWER-UPS (Fourth — cleanly separated from Gem Packs)
          const SizedBox(height: 24),
          Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.28)),
          const SizedBox(height: 20),
          Column(
            key: const Key('shop_section_utilities'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildShopTierHeader(
                context,
                title: 'Utilities & Power-Ups',
                subtitle: 'Protect your streak & restore energy hearts',
                isDark: isDark,
              ),
              const SizedBox(height: 10),
              // Compact single-row resource status pills (replaces cluttered balance card)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _buildCompactStatChip(
                    context,
                    icon: Icons.favorite_rounded,
                    color: AppColors.energyRed,
                    label: isPremium
                        ? 'Infinite Energy'
                        : '${state.profile.energy}/${state.profile.maxEnergy} Energy',
                  ),
                  _buildCompactStatChip(
                    context,
                    icon: Icons.ac_unit_rounded,
                    color: freezeAccent,
                    label: '$freezes/3 Freezes',
                  ),
                  _buildCompactStatChip(
                    context,
                    icon: Icons.key_rounded,
                    color: AppColors.goldenKey,
                    label: '${state.profile.goldenKeys} Keys',
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (hasAvailableUtilities) ...[
                if (!freezesMaxed) ...[
                  _buildStreakFreezeCard(
                    context,
                    state: state,
                    freezeAccent: freezeAccent,
                  ),
                  if (!isPremium) const SizedBox(height: 10),
                ],
                if (!isPremium)
                  _buildEnergyRefillCard(
                    context,
                    state: state,
                  ),
              ] else ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'All utilities are maxed or active — see Already Owned below.',
                    style: AppTypography.bodySmall.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              // Collapsible Ways to Earn Free Gems (collapsed by default to stay uncluttered)
              const SizedBox(height: 14),
              InkWell(
                key: const Key('shop_earn_gems_toggle'),
                onTap: () {
                  HapticService.instance.light();
                  setState(() => _showEarnGemsTips = !_showEarnGemsTips);
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        size: 18,
                        color: isDark ? AppColors.antiqueGold : theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Ways to Earn Free Gems',
                          style: AppTypography.titleSmall.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Icon(
                        _showEarnGemsTips
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: _showEarnGemsTips
                    ? Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          children: [
                            _buildEarnGemsRow(
                              context,
                              icon: Icons.card_giftcard_rounded,
                              color: const Color(0xFFFFB703),
                              title: 'Daily Reading Chest',
                              subtitle: 'Open every day for escalating bonuses up to +1,000 Gems on Day 7',
                              reward: '+50–1,000 💎',
                            ),
                            const SizedBox(height: 8),
                            _buildEarnGemsRow(
                              context,
                              icon: Icons.auto_stories_rounded,
                              color: theme.colorScheme.primary,
                              title: 'Read Chapters & Quizzes',
                              subtitle: 'Complete story chapters, recall quizzes, and streak milestones',
                              reward: '+15–60 💎',
                            ),
                            const SizedBox(height: 8),
                            _buildEarnGemsRow(
                              context,
                              icon: Icons.shield_rounded,
                              color: AppColors.vermillion,
                              title: 'Boss Battles & Special Encounters',
                              subtitle: 'Conquer Boss Chapters, Lightning Duels, and Treasure Chests',
                              reward: '+40–150 💎',
                            ),
                            const SizedBox(height: 8),
                            _buildEarnGemsRow(
                              context,
                              icon: Icons.explore_rounded,
                              color: AppColors.gemCyan,
                              title: 'Hidden Landmarks & Achievements',
                              subtitle: 'Discover scenic map landmarks and claim scholar medals',
                              reward: '+5–200 💎',
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),

          // 5. ALREADY OWNED (ALWAYS LAST SECTION at the very bottom!)
          if (hasOwnedItems) ...[
            const SizedBox(height: 24),
            Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.28)),
            const SizedBox(height: 20),
            Column(
              key: const Key('shop_section_owned_gems_tab'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildShopTierHeader(
                  context,
                  title: 'Already Owned',
                  subtitle: 'Your active memberships & maxed utilities',
                  isDark: isDark,
                  muted: true,
                ),
                const SizedBox(height: 12),
                if (isPremium) ...[
                  Container(
                    key: const Key('shop_owned_caballero_pass'),
                    child: _buildCaballeroPassCard(context, state),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    key: const Key('shop_owned_infinite_energy'),
                    child: _buildEnergyRefillCard(context, state: state),
                  ),
                  if (freezesMaxed) const SizedBox(height: 10),
                ],
                if (freezesMaxed)
                  Container(
                    key: const Key('shop_owned_streak_freeze'),
                    child: _buildStreakFreezeCard(
                      context,
                      state: state,
                      freezeAccent: freezeAccent,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShopTierHeader(
    BuildContext context, {
    required String title,
    String? subtitle,
    required bool isDark,
    bool muted = false,
    Widget? trailing,
  }) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTypography.titleLarge.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: muted
                      ? theme.colorScheme.onSurfaceVariant
                      : (isDark ? AppColors.antiqueGold : theme.colorScheme.primary),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing,
        ],
      ],
    );
  }

  Widget _buildCompactStatChip(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String label,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCaballeroPassCard(BuildContext context, AppState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const passGemCost = 2500;
    final canAffordPass = state.profile.gems >= passGemCost;
    final shortfall = passGemCost - state.profile.gems;
    final isPremium = state.profile.isPremium;
    final onPrimary =
        ThemeData.estimateBrightnessForColor(theme.colorScheme.primary) == Brightness.light
            ? const Color(0xFF141414)
            : AppColors.parchmentCream;
    final cardFg = isDark ? AppColors.parchmentCream : onPrimary;
    final cardMutedFg = cardFg.withValues(alpha: 0.82);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF23252C), const Color(0xFF15171C)]
              : [
                  theme.colorScheme.primary,
                  Color.alphaBlend(
                    Colors.black.withValues(alpha: 0.16),
                    theme.colorScheme.primary,
                  ),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.antiqueGold.withValues(alpha: 0.55),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: AppColors.antiqueGold,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isPremium ? 'ACTIVE MEMBERSHIP' : 'GUILD PASS',
                  style: AppTypography.labelSmall.copyWith(
                    color: const Color(0xFF1F1600),
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                  ),
                ),
              ),
              const Spacer(),
              const Icon(Icons.workspace_premium_rounded, color: AppColors.antiqueGold, size: 24),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            isPremium ? 'Thou Art a Full Caballero!' : 'The Caballero Pass',
            style: AppTypography.displaySmall.copyWith(
              color: cardFg,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final perk in const [
                '∞ Infinite Energy',
                '2× Daily Gems',
                'Exclusive Bindings',
              ])
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: cardFg.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    perk,
                    style: AppTypography.labelSmall.copyWith(
                      color: cardFg,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (isPremium) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: cardFg.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_rounded, size: 16, color: cardFg),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Caballero Pass Active',
                        maxLines: 1,
                        style: AppTypography.titleSmall.copyWith(
                          color: cardFg,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: DuoButton(
                    key: const Key('shop_pass_monthly_btn'),
                    text: '\$4.99 / mo',
                    variant: DuoButtonVariant.gold,
                    height: 44,
                    onPressed: () => _handleSimulatedPurchase(
                      context: context,
                      state: state,
                      itemTitle: 'Caballero Pass (Monthly)',
                      priceLabel: '\$4.99/mo',
                      icon: Icons.workspace_premium_rounded,
                      accentColor: AppColors.antiqueGold,
                      isCaballeroPass: true,
                      passPlanName: 'Caballero Monthly Pass',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DuoButton(
                    key: const Key('shop_pass_yearly_btn'),
                    text: '\$39.99 / yr',
                    variant: DuoButtonVariant.primary,
                    height: 44,
                    onPressed: () => _handleSimulatedPurchase(
                      context: context,
                      state: state,
                      itemTitle: 'Caballero Pass (Yearly • Save 33%)',
                      priceLabel: '\$39.99/yr',
                      icon: Icons.workspace_premium_rounded,
                      accentColor: AppColors.antiqueGold,
                      isCaballeroPass: true,
                      passPlanName: 'Caballero Yearly Pass',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            DuoButton(
              key: const Key('shop_unlock_caballero_pass_btn'),
              text: canAffordPass
                  ? 'Or Unlock with $passGemCost 💎'
                  : 'Or Earn $shortfall More Gems ($passGemCost 💎)',
              icon: canAffordPass ? Icons.diamond_rounded : Icons.lock_outline_rounded,
              variant: DuoButtonVariant.outline,
              height: 42,
              onPressed: canAffordPass
                  ? () async {
                      if (!await ensureOnlineForTransaction(
                        context,
                        state,
                        actionLabel: 'Unlocking The Caballero Pass',
                      )) {
                        return;
                      }
                      if (!context.mounted) return;
                      final confirmed = await showPurchaseConfirmDialog(
                        context: context,
                        itemName: 'The Caballero Pass',
                        priceLabel: '$passGemCost Gems',
                        icon: Icons.workspace_premium_rounded,
                        description:
                            'Permanently unlock infinite energy hearts and 2x daily quest gems.',
                        accentColor: AppColors.antiqueGold,
                      );
                      if (!confirmed || !context.mounted) return;
                      if (state.spendGems(passGemCost)) {
                        state.activatePremiumSubscription('Caballero Guild Pass');
                        HapticService.instance.heavy();
                        SoundService.instance.play(Sfx.purchase);
                        RewardCelebrationOverlay.showCelebration(
                          context,
                          celebrationType: CelebrationType.gems,
                        );
                        await showPurchaseCelebrationDialog(
                          context: context,
                          title: 'Congratulations, Caballero!',
                          subtitle:
                              'Huzzah! Your Caballero Guild Pass is now active. Enjoy infinite energy hearts & 2x daily gems! Remaining balance: ${state.profile.gems} Gems.',
                          icon: Icons.workspace_premium_rounded,
                          accentColor: AppColors.antiqueGold,
                          buttonText: 'Enter as Caballero',
                          showMascot: true,
                        );
                      }
                    }
                  : null,
            ),
            if (!canAffordPass)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Earn gems free from daily chests, chapters & quizzes.',
                  style: AppTypography.bodySmall.copyWith(
                    color: cardMutedFg,
                    fontSize: 11,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildStreakFreezeCard(
    BuildContext context, {
    required AppState state,
    required Color freezeAccent,
  }) {
    final theme = Theme.of(context);
    final freezes = state.profile.streakFreezes;
    final canBuyFreeze = freezes < 3 && state.profile.gems >= 100;

    return Container(
      key: const Key('shop_utility_streak_freeze'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.35),
          width: 1.1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: freezeAccent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.ac_unit_rounded,
              color: freezeAccent,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Streak Freeze ($freezes/3)',
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Automatically guards your reading streak for 1 missed day.',
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 11.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 102,
            child: DuoButton(
              text: freezes >= 3 ? 'Full (3/3)' : '100 💎',
              variant: freezes >= 3
                  ? DuoButtonVariant.outline
                  : (canBuyFreeze ? DuoButtonVariant.gold : DuoButtonVariant.outline),
              height: 40,
              onPressed: canBuyFreeze
                  ? () async {
                      if (!await ensureOnlineForTransaction(
                        context,
                        state,
                        actionLabel: 'Purchasing Streak Freeze',
                      )) {
                        return;
                      }
                      if (!context.mounted) return;
                      final confirmed = await showPurchaseConfirmDialog(
                        context: context,
                        itemName: 'Streak Freeze',
                        priceLabel: '100 Gems',
                        icon: Icons.ac_unit_rounded,
                        description:
                            'Protects your daily reading streak automatically if you miss a day.',
                        accentColor: freezeAccent,
                      );
                      if (!confirmed || !context.mounted) return;
                      final ok = state.buyStreakFreeze();
                      if (ok && context.mounted) {
                        SoundService.instance.play(Sfx.purchase);
                        RewardCelebrationOverlay.showCelebration(
                          context,
                          celebrationType: CelebrationType.gems,
                        );
                        await showPurchaseCelebrationDialog(
                          context: context,
                          title: 'Streak Freeze Equipped!',
                          subtitle:
                              'You now hold ${state.profile.streakFreezes}/3 Streak Freezes to guard your flame.',
                          icon: Icons.ac_unit_rounded,
                          accentColor: freezeAccent,
                        );
                      }
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnergyRefillCard(
    BuildContext context, {
    required AppState state,
  }) {
    final theme = Theme.of(context);
    final isPremium = state.profile.isPremium;
    final needsEnergy = !isPremium && state.profile.energy < state.profile.maxEnergy;
    final canBuyEnergy = needsEnergy && state.profile.gems >= 50;

    return Container(
      key: const Key('shop_utility_energy_refill'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.35),
          width: 1.1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.energyRed.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isPremium ? Icons.all_inclusive_rounded : Icons.favorite_rounded,
              color: AppColors.energyRed,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPremium
                      ? 'Infinite Energy Active'
                      : 'Energy Refill (${state.profile.energy}/${state.profile.maxEnergy})',
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isPremium
                      ? 'Caballero Pass keeps your hearts permanently full.'
                      : 'Restore all ${state.profile.maxEnergy} hearts now, or get Infinite Energy with Caballero Pass.',
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 11.5,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 102,
            child: DuoButton(
              text: isPremium ? 'ACTIVE' : (needsEnergy ? '50 💎' : 'Full'),
              variant: canBuyEnergy ? DuoButtonVariant.gold : DuoButtonVariant.outline,
              height: 40,
              onPressed: canBuyEnergy
                  ? () async {
                      if (!await ensureOnlineForTransaction(
                        context,
                        state,
                        actionLabel: 'Purchasing Energy Refill',
                      )) {
                        return;
                      }
                      if (!context.mounted) return;
                      final confirmed = await showPurchaseConfirmDialog(
                        context: context,
                        itemName: 'Full Energy Refill',
                        priceLabel: '50 Gems',
                        icon: Icons.favorite_rounded,
                        description: 'Restore all ${state.profile.maxEnergy} hearts right away.',
                        accentColor: AppColors.energyRed,
                      );
                      if (!confirmed || !context.mounted) return;
                      if (state.spendGems(50)) {
                        state.restoreEnergy(state.profile.maxEnergy);
                        SoundService.instance.play(Sfx.purchase);
                        RewardCelebrationOverlay.showCelebration(
                          context,
                          celebrationType: CelebrationType.gems,
                        );
                        await showPurchaseCelebrationDialog(
                          context: context,
                          title: 'Energy Restored!',
                          subtitle:
                              'Your hearts are back at ${state.profile.maxEnergy}/${state.profile.maxEnergy}. Remaining balance: ${state.profile.gems} Gems.',
                          icon: Icons.favorite_rounded,
                          accentColor: AppColors.energyRed,
                        );
                      }
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGemBundleCard(
    BuildContext context, {
    required AppState state,
    required Key buttonKey,
    required String title,
    required String subtitle,
    required int gemAmount,
    required String priceLabel,
    required Color accentColor,
    required IconData icon,
    String? badge,
  }) {
    final theme = Theme.of(context);
    final badgeBg = accentColor;
    final badgeFg = AppThemePreset.contrastOn(badgeBg);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: badge != null
              ? accentColor.withValues(alpha: 0.6)
              : theme.dividerColor.withValues(alpha: 0.35),
          width: badge != null ? 1.5 : 1.1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accentColor, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleSmall.copyWith(
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          badge,
                          style: AppTypography.labelSmall.copyWith(
                            color: badgeFg,
                            fontWeight: FontWeight.w900,
                            fontSize: 9,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '+$gemAmount Gems • $subtitle',
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 11.5,
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 94,
            child: DuoButton(
              key: buttonKey,
              text: priceLabel,
              variant: badge != null ? DuoButtonVariant.gold : DuoButtonVariant.primary,
              height: 40,
              onPressed: () => _handleSimulatedPurchase(
                context: context,
                state: state,
                itemTitle: title,
                priceLabel: priceLabel,
                icon: icon,
                accentColor: accentColor,
                gemAmount: gemAmount,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSimulatedPurchase({
    required BuildContext context,
    required AppState state,
    required String itemTitle,
    required String priceLabel,
    required IconData icon,
    required Color accentColor,
    int gemAmount = 0,
    bool isCaballeroPass = false,
    String? passPlanName,
  }) async {
    // Hard Offline Block before opening confirmation or checkout
    if (!await ensureOnlineForTransaction(
      context,
      state,
      actionLabel: 'Purchasing "$itemTitle"',
    )) {
      return;
    }
    if (!context.mounted) return;

    final beforeGems = state.profile.gems;
    final afterGems = beforeGems + gemAmount;

    // Step 1: Pop-Up Purchase Confirmation Dialog
    final confirmed = await showPurchaseConfirmDialog(
      context: context,
      itemName: gemAmount > 0 ? '$itemTitle (+$gemAmount Gems)' : itemTitle,
      priceLabel: priceLabel,
      icon: icon,
      description: gemAmount > 0
          ? 'Adds +$gemAmount Gems to your treasury ($beforeGems → $afterGems Gems).'
          : 'Unlocks infinite energy hearts, exclusive bindings, and 2x daily quest gems.',
      accentColor: accentColor,
    );
    if (!confirmed || !context.mounted) return;

    // Step 2: Simulated Payment Checkout Sheet (choose payment method & confirm)
    final paymentMethod = await _showSimulatedCheckoutSheet(
      context: context,
      state: state,
      itemTitle: itemTitle,
      priceLabel: priceLabel,
      icon: icon,
      accentColor: accentColor,
      gemAmount: gemAmount,
      beforeGems: beforeGems,
    );
    if (paymentMethod == null || !context.mounted) return;
    if (paymentMethod == '__SLOW_INTERNET__') {
      await showSlowInternetPaymentFailedDialog(
        context: context,
        state: state,
        itemName: itemTitle,
      );
      return;
    }

    // Step 3: Apply Reward, Flush Cloud Backup, Trigger Confetti + Congratulations Pop-Up
    if (gemAmount > 0) {
      state.addGems(gemAmount);
    }
    if (isCaballeroPass) {
      state.activatePremiumSubscription(passPlanName ?? itemTitle);
    }
    // Immediately flush updated gems/pass to Supabase cloud backup
    state.flushCloudSync();

    HapticService.instance.heavy();
    SoundService.instance.play(Sfx.purchase);
    RewardCelebrationOverlay.showCelebration(
      context,
      celebrationType: CelebrationType.gems,
    );

    if (!context.mounted) return;
    await showPurchaseCelebrationDialog(
      context: context,
      title: isCaballeroPass ? 'Congratulations, Caballero!' : 'Congratulations!',
      subtitle: isCaballeroPass
          ? 'Huzzah! Your $itemTitle purchase via $paymentMethod is complete. Infinite energy hearts, exclusive bindings, and 2x daily quest gems are now active — may thy literary adventures shine bright!'
          : 'Huzzah! Your $itemTitle (+$gemAmount Gems) transaction via $paymentMethod succeeded! Your treasury now holds ${state.profile.gems} Gems — onward to grand literary quests!',
      icon: icon,
      accentColor: accentColor,
      buttonText: isCaballeroPass ? 'Enter as Caballero' : 'Awesome! Claim Gems',
      showMascot: true,
    );
  }

  Future<String?> _showSimulatedCheckoutSheet({
    required BuildContext context,
    required AppState state,
    required String itemTitle,
    required String priceLabel,
    required IconData icon,
    required Color accentColor,
    required int gemAmount,
    required int beforeGems,
  }) {
    const methods = <({String id, String name, String detail, IconData icon, Color color})>[
      (
        id: 'gcash',
        name: 'GCash',
        detail: 'Mobile Wallet •••• 8821',
        icon: Icons.account_balance_wallet_rounded,
        color: Color(0xFF007DFE),
      ),
      (
        id: 'maya',
        name: 'Maya',
        detail: 'Digital Wallet •••• 4410',
        icon: Icons.payments_rounded,
        color: Color(0xFF00B14F),
      ),
      (
        id: 'visa',
        name: 'Visa Card',
        detail: 'Royal Treasury •••• 1605',
        icon: Icons.credit_card_rounded,
        color: Color(0xFFD97706),
      ),
      (
        id: 'gplay',
        name: 'Google Play',
        detail: 'Play Store Balance',
        icon: Icons.shop_rounded,
        color: Color(0xFF0F9D58),
      ),
    ];

    String selectedId = methods.first.id;
    bool isProcessing = false;
    bool isSlowChecking = false;
    String? offlineError;

    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final theme = Theme.of(ctx);
            final isDark = theme.brightness == Brightness.dark;
            final selectedMethod = methods.firstWhere((m) => m.id == selectedId);

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.86,
              ),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(
                  top: BorderSide(color: accentColor.withValues(alpha: 0.7), width: 2),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: theme.dividerColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.verified_user_rounded, color: accentColor, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Complete Transaction',
                                  style: AppTypography.titleLarge.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                Text(
                                  'Simulated Bazaar Checkout • Instant Delivery',
                                  style: AppTypography.bodySmall.copyWith(
                                    fontSize: 11,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: isProcessing ? null : () => Navigator.of(ctx).pop(),
                            icon: Icon(Icons.close_rounded, color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Order Summary Card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.cardTheme.color ?? theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: accentColor.withValues(alpha: 0.45), width: 1.3),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: accentColor.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(icon, color: accentColor, size: 24),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        itemTitle,
                                        style: AppTypography.titleSmall.copyWith(
                                          fontWeight: FontWeight.w900,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      Text(
                                        gemAmount > 0
                                            ? '+$gemAmount Reading Gems'
                                            : 'Infinite Energy • 2x Daily Gems',
                                        style: AppTypography.bodySmall.copyWith(
                                          fontSize: 11.5,
                                          color: theme.colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  priceLabel,
                                  style: AppTypography.titleMedium.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: isDark ? AppColors.antiqueGold : theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            if (gemAmount > 0) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.gemCyan.withValues(alpha: isDark ? 0.14 : 0.10),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.diamond_rounded, size: 15, color: AppColors.gemCyan),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Balance Preview: $beforeGems  →  ${beforeGems + gemAmount} Gems',
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.labelMedium.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Payment Method Selector
                      Text(
                        'Select Payment Method',
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...methods.map((m) {
                        final isSelected = selectedId == m.id;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: isProcessing
                                ? null
                                : () {
                                    HapticService.instance.light();
                                    SoundService.instance.play(Sfx.tap);
                                    setSheetState(() => selectedId = m.id);
                                  },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? m.color.withValues(alpha: isDark ? 0.18 : 0.10)
                                    : (theme.cardTheme.color ?? theme.colorScheme.surface),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected ? m.color : theme.dividerColor,
                                  width: isSelected ? 1.8 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: m.color.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(m.icon, color: m.color, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          m.name,
                                          style: AppTypography.titleSmall.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        Text(
                                          m.detail,
                                          style: AppTypography.bodySmall.copyWith(
                                            fontSize: 11,
                                            color: theme.colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    isSelected
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    color: isSelected ? m.color : theme.colorScheme.onSurfaceVariant,
                                    size: 22,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 12),

                      if (offlineError != null) ...[
                        Container(
                          key: const Key('shop_checkout_offline_error'),
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColors.vermillion.withValues(alpha: isDark ? 0.2 : 0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.vermillion.withValues(alpha: 0.7),
                              width: 1.3,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.wifi_off_rounded,
                                color: AppColors.vermillion,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  offlineError!,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.5,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Pay Now CTA
                      if (isProcessing)
                        Container(
                          width: double.infinity,
                          height: 54,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: (isSlowChecking ? AppColors.streakOrange : accentColor)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSlowChecking ? AppColors.streakOrange : accentColor,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              QuixoriaWifiIndicator(
                                size: 32,
                                mode: isSlowChecking
                                    ? QuixoriaWifiMode.weak
                                    : QuixoriaWifiMode.connecting,
                                showMedallion: true,
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  isSlowChecking
                                      ? 'Slow internet detected — checking signal...'
                                      : 'Confirming ${selectedMethod.name} payment...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.titleSmall.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        DuoButton(
                          key: const Key('shop_simulated_pay_now_btn'),
                          text: 'Pay $priceLabel via ${selectedMethod.name}',
                          icon: Icons.lock_rounded,
                          variant: DuoButtonVariant.gold,
                          height: 50,
                          onPressed: () async {
                            HapticService.instance.medium();
                            SoundService.instance.play(Sfx.tap);
                            setSheetState(() {
                              isProcessing = true;
                              isSlowChecking = false;
                              offlineError = null;
                            });
                            // Live strict signal quality check right before completing transaction
                            final q1 = state.isOnline
                                ? await NetworkMonitorService.instance
                                    .checkConnectionQuality(strict: true)
                                : NetworkQuality.offline;
                            if (!ctx.mounted) return;
                            state.updateNetworkStatus(
                              q1,
                              latencyMs: NetworkMonitorService.instance.lastLatencyMs,
                            );
                            if (q1 == NetworkQuality.offline) {
                              HapticService.instance.error();
                              SoundService.instance.play(Sfx.wrong);
                              setSheetState(() {
                                isProcessing = false;
                                isSlowChecking = false;
                                offlineError =
                                    'No internet connection. Transactions cannot be processed while offline — please reconnect and try again.';
                              });
                              return;
                            }
                            if (q1 == NetworkQuality.slow) {
                              setSheetState(() => isSlowChecking = true);
                              await Future.delayed(const Duration(milliseconds: 550));
                              final retryQ = await NetworkMonitorService.instance
                                  .checkConnectionQuality(strict: true);
                              if (!ctx.mounted) return;
                              state.updateNetworkStatus(
                                retryQ,
                                latencyMs: NetworkMonitorService.instance.lastLatencyMs,
                              );
                              if (retryQ == NetworkQuality.slow) {
                                Navigator.of(ctx).pop('__SLOW_INTERNET__');
                                return;
                              }
                              if (retryQ == NetworkQuality.offline) {
                                HapticService.instance.error();
                                SoundService.instance.play(Sfx.wrong);
                                setSheetState(() {
                                  isProcessing = false;
                                  isSlowChecking = false;
                                  offlineError =
                                      'Connection lost during checkout. Transaction cancelled — please reconnect and try again.';
                                });
                                return;
                              }
                            }
                            await Future.delayed(const Duration(milliseconds: 550));
                            // Re-verify once more right before finalizing
                            final finalQ = state.isOnline
                                ? await NetworkMonitorService.instance
                                    .checkConnectionQuality(strict: true)
                                : NetworkQuality.offline;
                            if (!ctx.mounted) return;
                            state.updateNetworkStatus(
                              finalQ,
                              latencyMs: NetworkMonitorService.instance.lastLatencyMs,
                            );
                            if (finalQ == NetworkQuality.offline) {
                              HapticService.instance.error();
                              SoundService.instance.play(Sfx.wrong);
                              setSheetState(() {
                                isProcessing = false;
                                isSlowChecking = false;
                                offlineError =
                                    'Connection lost during checkout. Transaction cancelled — please reconnect and try again.';
                              });
                              return;
                            }
                            if (finalQ == NetworkQuality.slow) {
                              Navigator.of(ctx).pop('__SLOW_INTERNET__');
                              return;
                            }
                            Navigator.of(ctx).pop(selectedMethod.name);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEarnGemsRow(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String reward,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.titleSmall.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.bodySmall.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.gemCyan.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.gemCyan.withValues(alpha: 0.45)),
            ),
            child: Text(
              reward,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.gemCyan,
                fontWeight: FontWeight.w900,
                fontSize: 10.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// #9 Daily Reading Treasure Chest Card (7-day escalating gem rewards + Day 7 Freeze)
  Widget _buildDailyReadingChestCard(BuildContext context, AppState state) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final canClaim = state.canClaimDailyChest;
    final day = state.nextDailyChestDay;
    final gems = state.nextDailyChestGems;
    final hasFreeze = state.nextDailyChestHasFreeze;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: canClaim
              ? (isDark
                  ? [const Color(0xFF2B2314), const Color(0xFF1D170C)]
                  : [const Color(0xFFFFF8E6), const Color(0xFFFFEDC2)])
              : (isDark
                  ? [theme.colorScheme.surface, theme.colorScheme.surface]
                  : [theme.colorScheme.surface, theme.colorScheme.surface]),
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: canClaim
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          DuoCartoonyChestWidget(
            size: 58,
            rarity: hasFreeze ? ChestRarity.legendary : ChestRarity.common,
            isOpened: !canClaim,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  canClaim
                      ? 'Daily Reading Chest • Day $day/7'
                      : 'Daily Chest Opened ✓',
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  canClaim
                      ? (hasFreeze
                          ? 'Jackpot! Open for +$gems Gems + 1 Streak Freeze!'
                          : 'Free daily reward: +$gems Gems toward themes & books!')
                      : 'Come back tomorrow for Day $day (+$gems Gems)!',
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 13,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.74),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (canClaim)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFB703),
                foregroundColor: const Color(0xFF1F1600),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () async {
                final reward = state.claimDailyReadingChest();
                if (reward == null || !context.mounted) return;
                HapticService.instance.heavy();
                SoundService.instance.play(Sfx.reward);
                RewardCelebrationOverlay.showCelebration(
                  context,
                  celebrationType: CelebrationType.gems,
                );
                await showChestRewardPopup(
                  context: context,
                  title: 'Day ${reward.day} Chest Opened!',
                  subtitle: reward.gotFreeze
                      ? 'Jackpot unlocked! Your treasury just grew brighter!'
                      : 'Keep coming back daily for the Day 7 Jackpot (+1,000 Gems)!',
                  rarity: reward.gotFreeze ? ChestRarity.legendary : ChestRarity.common,
                  rewards: [
                    DuoChestRewardItem(
                      kind: DuoRewardKind.gems,
                      amountText: '+${reward.gems}',
                      label: 'Gems',
                    ),
                    if (reward.gotFreeze)
                      const DuoChestRewardItem(
                        kind: DuoRewardKind.freeze,
                        amountText: '+1',
                        label: 'Freeze',
                      ),
                  ],
                  buttonText: 'Collect Treasure!',
                );
              },
              child: const Text(
                'Open',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }

  /// Rich Live Mini-UI Showcase Banner for standard Realm Themes so they look visual & alive
  Widget _buildThemeMiniUiBanner(
    BuildContext context,
    AppState state,
    AppThemePreset preset,
    bool isDark,
  ) {
    final bg = isDark ? (preset.darkBackground ?? const Color(0xFF14171A)) : preset.background;
    final surf = isDark ? (preset.darkSurface ?? const Color(0xFF1E2228)) : preset.surface;
    final prim = preset.effectivePrimary(isDarkMode: isDark);
    final borderCol = isDark ? (preset.darkBorder ?? prim.withValues(alpha: 0.35)) : preset.border;
    final txtCol = isDark ? const Color(0xFFF5F3F8) : preset.textPrimary;

    return Container(
      height: 112,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: bg,
        border: Border(bottom: BorderSide(color: borderCol, width: 1.2)),
      ),
      child: Stack(
        children: [
          Row(
            children: [
              // Mini illustrated preview card showing the real theme surfaces
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: surf,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderCol, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: prim.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: prim.withValues(alpha: 0.5)),
                        ),
                        child: Icon(preset.icon, color: prim, size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              preset.eraTag.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                                color: prim,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              preset.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w900,
                                color: txtCol,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                _miniDot(preset.primary),
                                const SizedBox(width: 5),
                                _miniDot(preset.accent),
                                const SizedBox(width: 5),
                                _miniDot(preset.background),
                                const SizedBox(width: 5),
                                _miniDot(preset.darkBackground ?? const Color(0xFF14171A)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Quick Preview on Map pill
              Material(
                color: prim.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _showLiveMapPreviewModal(context, state, preset),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: prim.withValues(alpha: 0.45)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.map_rounded, size: 18, color: prim),
                        const SizedBox(height: 3),
                        Text(
                          'Preview',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: prim,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniDot(Color c) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: c,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.black.withValues(alpha: 0.2), width: 1),
      ),
    );
  }

  /// #1 Full-Screen Interactive "Preview on Map" Modal for any Living Biome or Theme
  void _showLiveMapPreviewModal(
    BuildContext context,
    AppState state,
    AppThemePreset preset,
  ) {
    bool previewDark = state.isDarkMode;
    showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final bg = previewDark
                ? (preset.darkBackground ?? const Color(0xFF121417))
                : preset.background;
            final accent = preset.effectivePrimary(isDarkMode: previewDark);
            final txtCol = previewDark ? Colors.white : preset.textPrimary;
            final canAfford = state.profile.gems >= preset.gemPrice;

            return Dialog(
              insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
              backgroundColor: Colors.transparent,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Container(
                  height: MediaQuery.of(ctx).size.height * 0.78,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: accent, width: 2.0),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Live Animated Biome Scenery at Full Height!
                      if (preset.isLivingBiome)
                        LivingBiomePreviewBanner(
                          biomeId: preset.biomeId!,
                          isDark: previewDark,
                          height: double.infinity,
                        ),

                      // Sample Winding Quest Path Nodes down the center
                      Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _previewNode(Icons.check_rounded, accent, previewDark, completed: true),
                            _previewConnector(accent),
                            _previewNode(Icons.auto_stories_rounded, accent, previewDark, active: true),
                            _previewConnector(accent),
                            _previewNode(Icons.lock_rounded, accent, previewDark),
                          ],
                        ),
                      ),

                      // Top Bar: Title + Day/Night Preview Toggle + Close
                      Positioned(
                        top: 14,
                        left: 14,
                        right: 14,
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: (previewDark ? Colors.black : Colors.white).withValues(alpha: 0.78),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: accent.withValues(alpha: 0.5)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'LIVE MAP PREVIEW',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.8,
                                        color: accent,
                                      ),
                                    ),
                                    Text(
                                      preset.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: txtCol,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Day / Night toggle right inside Preview!
                            Material(
                              color: (previewDark ? Colors.black : Colors.white).withValues(alpha: 0.82),
                              shape: const CircleBorder(),
                              child: IconButton(
                                tooltip: previewDark ? 'Preview Light Mode' : 'Preview Dark Mode',
                                icon: Icon(
                                  previewDark ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                                  color: previewDark ? const Color(0xFFFDE68A) : const Color(0xFFF59E0B),
                                ),
                                onPressed: () => setModalState(() => previewDark = !previewDark),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Material(
                              color: (previewDark ? Colors.black : Colors.white).withValues(alpha: 0.82),
                              shape: const CircleBorder(),
                              child: IconButton(
                                icon: Icon(Icons.close_rounded, color: txtCol),
                                onPressed: () => Navigator.of(ctx).pop(),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Bottom CTA Dock: Equip or Unlock directly from Preview!
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 16,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: (previewDark ? const Color(0xFF14171A) : Colors.white)
                                .withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: accent.withValues(alpha: 0.5)),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (preset.mapFeatures.isNotEmpty) ...[
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.center,
                                  children: preset.mapFeatures
                                      .map(
                                        (f) => Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: accent.withValues(alpha: 0.14),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            f,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: accent,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                                const SizedBox(height: 10),
                              ],
                              DuoButton(
                                text: preset.isOwned
                                    ? (state.activeThemePresetId == preset.id
                                        ? 'Currently Active ✓'
                                        : 'Equip This Theme')
                                    : (canAfford
                                        ? 'Unlock for ${preset.gemPrice} Gems'
                                        : 'Need ${preset.gemPrice - state.profile.gems} More Gems'),
                                icon: preset.isOwned
                                    ? Icons.check_circle_rounded
                                    : (canAfford ? Icons.diamond_rounded : Icons.lock_outline_rounded),
                                variant: preset.isOwned
                                    ? DuoButtonVariant.primary
                                    : (canAfford ? DuoButtonVariant.gold : DuoButtonVariant.outline),
                                height: 46,
                                onPressed: (preset.isOwned && state.activeThemePresetId == preset.id) ||
                                        (!preset.isOwned && !canAfford)
                                    ? null
                                    : () {
                                        if (preset.isOwned) {
                                          state.applyThemePreset(preset.id);
                                          Navigator.of(ctx).pop();
                                        } else {
                                          final ok = state.buyThemePreset(preset.id);
                                          if (ok) {
                                            state.downloadThemePreset(preset.id);
                                            state.applyThemePreset(preset.id);
                                            Navigator.of(ctx).pop();
                                          }
                                        }
                                      },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _previewNode(IconData icon, Color accent, bool isDark, {bool completed = false, bool active = false}) {
    return Container(
      width: active ? 62 : 52,
      height: active ? 62 : 52,
      decoration: BoxDecoration(
        color: active || completed ? accent : (isDark ? const Color(0xFF232830) : Colors.white),
        shape: BoxShape.circle,
        border: Border.all(
          color: active ? const Color(0xFFFFE066) : accent,
          width: active ? 3.5 : 2.0,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: active ? 0.55 : 0.25),
            blurRadius: active ? 16 : 6,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        icon,
        color: active || completed ? Colors.white : accent.withValues(alpha: 0.65),
        size: active ? 28 : 22,
      ),
    );
  }

  Widget _previewConnector(Color accent) {
    return Container(
      width: 4,
      height: 28,
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}
