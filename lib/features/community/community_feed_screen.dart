import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/community_service.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../models/cosmetic_item.dart';
import '../../shared/widgets/blur_dissolve_transition.dart';
import '../../shared/widgets/duo_button.dart';
import '../../shared/widgets/follow_action_helper.dart';
import '../../shared/widgets/framed_mascot_avatar.dart';
import '../../shared/widgets/profile_banner_painter.dart';
import '../../shared/widgets/quixote_2d_engine.dart';
import '../../shared/widgets/quixote_empty_state.dart';
import '../../shared/widgets/quixoria_dialog.dart';
import '../../shared/widgets/scholar_hierarchy_card.dart';

/// Live Community Feed & Wide-User Chat Tab:
/// - 2 switchable feeds: "All Users" and "Following"
/// - Follow / unfollow any user by username or email
/// - Relative timestamps beside author names + 1-hour / day separator headers
/// - `@mention` autocomplete (shows 3 followed users on `@`, filters all on typing)
/// - Highlighted `@mentions` in posts & comments + live mention notifications
/// - Theme-correlated tint & "You" badge for your own posts
/// - Author's equipped profile icon & frame + tap to open Duolingo-style Flex Profile Sheet
class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  static const List<String> _reactionEmojis = ['❤️', '🔥', '👏', '📚'];

  final TextEditingController _composerController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _dmComposerController = TextEditingController();
  final ScrollController _dmScrollController = ScrollController();
  int _selectedFeedTab = 0; // 0 = All Users (Global/Following Feed filter), 1 = Following (Private Messages)
  bool _followingFeedOnly = false; // Filter inside All Users: false = Global Feed, true = Following Feed
  String? _activeDmPeerHandle; // Non-null when viewing a 1-on-1 private convo
  final Set<String> _expandedDmTimestampIds = <String>{}; // Tapped DM bubbles revealing exact sent time
  bool _attachActiveBook = false;
  bool _showSearchBar = false;
  String _searchQuery = '';
  String? _activeMentionQuery; // Non-null when typing @... in composer

  void _unfocusKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  String _myHandle(AppState state) {
    final auth = AuthService.instance;
    if (auth.communityHandle.isNotEmpty) {
      return CommunityService.normalizeHandle(auth.communityHandle);
    }
    if (state.profile.email.trim().isNotEmpty) {
      return CommunityService.normalizeHandle(state.profile.email);
    }
    return CommunityService.normalizeHandle(state.profile.name);
  }

  Set<String> _myOwnIdentifiers(AppState state) {
    final auth = AuthService.instance;
    final candidates = <String>[
      _myHandle(state),
      auth.usernameHandle,
      auth.userEmail,
      auth.accountKey,
      state.profile.email,
      state.profile.name,
    ];
    final ids = <String>{};
    for (final raw in candidates) {
      final norm = CommunityService.normalizeHandle(raw);
      if (norm.isNotEmpty) ids.add(norm);
    }
    return ids;
  }

  @override
  void initState() {
    super.initState();
    _composerController.addListener(_onComposerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AppState>();
      CommunityService.instance.onMentionReceived = (senderName, excerpt) {
        NotificationService().showMentionAlert(
          senderName: senderName,
          messageExcerpt: excerpt,
        );
        if (!mounted) return;
        HapticService.instance.medium();
        SoundService.instance.play(Sfx.tap);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Theme.of(context).colorScheme.primary,
            content: Row(
              children: [
                const Icon(Icons.alternate_email_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$senderName mentioned you: "$excerpt"',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        );
      };
      CommunityService.instance.init(_myHandle(state));
    });
  }

  @override
  void dispose() {
    // Keep shared CommunityService Realtime & Presence alive for background
    // follower/buddy alerts across offline/online rebuilds (managed in app.dart).
    CommunityService.instance.onMentionReceived = null;
    _composerController.removeListener(_onComposerChanged);
    _composerController.dispose();
    _searchController.dispose();
    _dmComposerController.dispose();
    _dmScrollController.dispose();
    super.dispose();
  }

  void _onComposerChanged() {
    final text = _composerController.text;
    final sel = _composerController.selection;
    final cursor = sel.isValid && sel.baseOffset >= 0 ? sel.baseOffset : text.length;
    final beforeCursor = text.substring(0, cursor.clamp(0, text.length));
    final match = RegExp(r'(?:^|\s)@([A-Za-z0-9._-]*)$').firstMatch(beforeCursor);
    final nextQuery = match?.group(1)?.toLowerCase();
    if (nextQuery != _activeMentionQuery) {
      setState(() => _activeMentionQuery = nextQuery);
    }
  }

  void _insertMention(String handle) {
    final text = _composerController.text;
    final sel = _composerController.selection;
    final cursor = sel.isValid && sel.baseOffset >= 0 ? sel.baseOffset : text.length;
    final before = text.substring(0, cursor.clamp(0, text.length));
    final after = text.substring(cursor.clamp(0, text.length));
    final replaced = before.replaceFirst(RegExp(r'@([A-Za-z0-9._-]*)$'), '@$handle ');
    _composerController.value = TextEditingValue(
      text: '$replaced$after',
      selection: TextSelection.collapsed(offset: replaced.length),
    );
    HapticService.instance.light();
    setState(() => _activeMentionQuery = null);
  }

  List<String> _filteredMentionCandidates(CommunityService community) {
    if (_activeMentionQuery == null) return const [];
    final q = _activeMentionQuery!;
    final followed = community.following.toList()..sort();
    if (q.isEmpty) {
      return followed.take(3).toList();
    }
    return followed.where((h) => h.toLowerCase().contains(q)).take(6).toList();
  }

  Future<void> _sendPost(AppState state) async {
    final community = CommunityService.instance;
    final rawText = _composerController.text;
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Write something first.'),
          backgroundColor: AppColors.streakOrange,
        ),
      );
      return;
    }
    if (community.isOnCooldown) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Slow down! Wait ${community.cooldownRemaining}s before sending again.',
          ),
          backgroundColor: AppColors.streakOrange,
        ),
      );
      return;
    }

    final mentions = CommunityService.extractMentions(trimmed);
    final unlockedAch = state.achievements.where((a) => a.isUnlocked).length;

    // Clear input immediately so the message appears optimistically with "Sending..."
    _composerController.clear();
    setState(() => _activeMentionQuery = null);
    SoundService.instance.play(Sfx.tap);
    HapticService.instance.light();

    final err = await community.sendPost(
      authorHandle: _myHandle(state),
      authorName: state.profile.name,
      authorTitle: state.equippedTitle.title,
      content: trimmed,
      bookTag: _attachActiveBook ? state.activeLiterature.title : null,
      authorAvatarIconId: state.profile.equippedAvatarIconId,
      authorFrameId: state.profile.equippedFrameId,
      authorBannerId: state.profile.equippedBannerId,
      authorStreak: state.profile.streakDays,
      authorXp: ScholarHierarchy.computeScholarXp(state),
      authorAchievements: unlockedAch,
      authorBooks: state.profile.booksCompleted,
      isOnline: state.isOnline,
    );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.streakOrange),
      );
    } else if (mentions.isNotEmpty && state.isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.primary,
          duration: const Duration(seconds: 2),
          content: Text(
            'Notified ${mentions.map((m) => '@$m').join(', ')} live!',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 45) return 'Now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  String _formatClockTime(DateTime dt) {
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $amPm';
  }

  String _formatTimeSeparator(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final postDay = DateTime(dt.year, dt.month, dt.day);
    final dayDiff = today.difference(postDay).inDays;
    final timeStr = _formatClockTime(dt);

    if (dayDiff == 0) return 'Today • $timeStr';
    if (dayDiff == 1) return 'Yesterday • $timeStr';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month - 1]} ${dt.day} • $timeStr';
  }

  String _formatExactSentTime(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(dt.year, dt.month, dt.day);
    final dayDiff = today.difference(msgDay).inDays;
    final timeStr = _formatClockTime(dt);

    if (dayDiff == 0) return 'Sent $timeStr';
    if (dayDiff == 1) return 'Sent Yesterday, $timeStr';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return 'Sent ${months[dt.month - 1]} ${dt.day}, $timeStr';
  }

  String _formatRosterLastSent(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 45) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';

    final today = DateTime(now.year, now.month, now.day);
    final msgDay = DateTime(dt.year, dt.month, dt.day);
    final dayDiff = today.difference(msgDay).inDays;
    if (dayDiff == 0) return 'Today • ${_formatClockTime(dt)}';
    if (dayDiff == 1) return 'Yesterday';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month - 1]} ${dt.day}';
  }

  bool _needsTimeSeparator(List<CommunityPost> posts, int index) {
    if (index == 0) return true;
    final curr = posts[index].createdAt;
    final prev = posts[index - 1].createdAt;
    final diffMinutes = prev.difference(curr).inMinutes.abs();
    final differentDay = curr.year != prev.year || curr.month != prev.month || curr.day != prev.day;
    return differentDay || diffMinutes >= 60;
  }

  bool _needsDmTimeSeparator(List<DirectMessage> messages, int index) {
    if (index == 0) return true;
    final curr = messages[index].createdAt;
    final prev = messages[index - 1].createdAt;
    final diffMinutes = curr.difference(prev).inMinutes.abs();
    final differentDay = curr.year != prev.year || curr.month != prev.month || curr.day != prev.day;
    return differentDay || diffMinutes >= 60;
  }

  Future<void> _openFollowByHandleDialog(AppState state) async {
    _unfocusKeyboard();
    final myHandle = _myHandle(state);
    final myOwnIds = _myOwnIdentifiers(state);
    final result = await showQuixoriaDialog<({String input, String? err})>(
      context: context,
      builder: (_) => _FollowScholarDialog(
        myHandle: myHandle,
        myOwnIdentifiers: myOwnIds,
      ),
    );
    if (!mounted || result == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.err ??
              (CommunityService.instance.isFollowing(result.input)
                  ? 'Now following ${result.input}!'
                  : 'Unfollowed ${result.input}.'),
        ),
        backgroundColor: result.err != null ? AppColors.streakOrange : AppColors.successGreen,
      ),
    );
  }

  void _openCommentsSheet(AppState state, CommunityPost post) {
    _unfocusKeyboard();
    final myHandle = _myHandle(state);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: QuixoriaMotion.modalSheetStyle,
      builder: (_) => _CommunityCommentsSheet(
        post: post,
        myHandle: myHandle,
        myName: state.profile.name,
        timeAgoFormatter: _timeAgo,
      ),
    );
  }

  void _openScholarFlexSheet(
    AppState state,
    CommunityPost post,
    String myHandle, {
    bool showContactEmail = false,
  }) {
    _unfocusKeyboard();
    HapticService.instance.light();
    final isMine = post.authorHandle == myHandle;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: QuixoriaMotion.modalSheetStyle,
      builder: (_) => _ScholarProfileFlexSheet(
        post: post,
        myHandle: myHandle,
        isMine: isMine,
        liveState: isMine ? state : null,
        showContactEmail: showContactEmail,
      ),
    );
  }

  void _openDmPeerProfileSheet(
    AppState state,
    CommunityService community,
    String peerHandle,
    String myHandle,
  ) {
    final existing = community.latestPostByHandle(peerHandle);
    final profilePost = existing ??
        CommunityPost(
          id: 'dm_profile_$peerHandle',
          authorHandle: peerHandle,
          authorName: community.displayNameForHandle(peerHandle),
          authorTitle: 'Scholar',
          content: '',
          createdAt: DateTime.now(),
        );
    _openScholarFlexSheet(
      state,
      profilePost,
      myHandle,
      showContactEmail: true,
    );
  }

  Future<void> _showMessageActionSheet({
    required BuildContext context,
    required bool isFailed,
    required VoidCallback onUnsend,
    VoidCallback? onRetry,
  }) async {
    _unfocusKeyboard();
    HapticService.instance.medium();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1D2027) : const Color(0xFFFAF8F4);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1C19);

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: QuixoriaMotion.modalSheetStyle,
      builder: (sheetCtx) {
        return Material(
          color: sheetBg,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            side: BorderSide(
              color: theme.dividerColor.withValues(alpha: 0.4),
              width: 1.6,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.dividerColor.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isFailed && onRetry != null)
                    ListTile(
                      key: const Key('message_retry_action'),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(
                        Icons.refresh_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        'Retry Sending',
                        style: AppTypography.titleSmall.copyWith(
                          color: textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        onRetry();
                      },
                    ),
                  ListTile(
                    key: const Key('message_unsend_action'),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: const Icon(
                      Icons.undo_rounded,
                      color: AppColors.energyRed,
                    ),
                    title: Text(
                      'Unsend',
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColors.energyRed,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    subtitle: Text(
                      'Remove this message from the conversation',
                      style: AppTypography.labelSmall.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      onUnsend();
                    },
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final cardBg = theme.cardTheme.color ?? theme.colorScheme.surface;
    final border = theme.dividerColor.withValues(alpha: isDark ? 0.35 : 0.45);
    final textPrimary = isDark ? const Color(0xFFFDFBF7) : const Color(0xFF1A1C19);
    final textMuted = isDark ? const Color(0xFFC5CEC8) : const Color(0xFF5A625C);
    final onPrimary =
        ThemeData.estimateBrightnessForColor(primary) == Brightness.light
            ? const Color(0xFF141414)
            : Colors.white;
    final myHandle = _myHandle(state);

    return AnimatedBuilder(
      animation: CommunityService.instance,
      builder: (context, _) {
        final community = CommunityService.instance;
        final cooldown = community.cooldownRemaining;
        final mentionCandidates = _filteredMentionCandidates(community);

        final basePosts = !_followingFeedOnly
            ? community.posts
            : community.posts
                .where(
                  (p) =>
                      p.authorHandle == myHandle ||
                      community.isFollowing(p.authorHandle),
                )
                .toList();

        final q = _searchQuery.trim().toLowerCase();
        final visiblePosts = q.isEmpty
            ? basePosts
            : basePosts.where((p) {
                final cleanQ = q.startsWith('@') || q.startsWith('#') ? q.substring(1) : q;
                return p.content.toLowerCase().contains(cleanQ) ||
                    p.authorName.toLowerCase().contains(cleanQ) ||
                    p.authorHandle.toLowerCase().contains(cleanQ) ||
                    (p.bookTag?.toLowerCase().contains(cleanQ) ?? false);
              }).toList();

        final activePeer = (_activeDmPeerHandle != null &&
                community.isMutual(_activeDmPeerHandle!))
            ? _activeDmPeerHandle
            : null;
        final inPrivateDm = _selectedFeedTab == 1 && activePeer != null;
        final totalUnreadDms = community.totalUnreadDirectMessages(myHandle);

        return PopScope(
          canPop: !inPrivateDm,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && inPrivateDm) {
              _unfocusKeyboard();
              HapticService.instance.light();
              setState(() => _activeDmPeerHandle = null);
            }
          },
          child: Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: theme.scaffoldBackgroundColor,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(
              'Community',
              style: AppTypography.displaySmall.copyWith(
                color: textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
            actions: [
              IconButton(
                key: const Key('community_search_toggle'),
                tooltip: inPrivateDm
                    ? 'Search messages in this chat'
                    : (_selectedFeedTab == 1
                        ? 'Search mutual friends'
                        : 'Search posts, @user, or #book'),
                icon: Icon(
                  _showSearchBar ? Icons.search_off_rounded : Icons.search_rounded,
                  color: primary,
                ),
                onPressed: () {
                  HapticService.instance.light();
                  setState(() {
                    _showSearchBar = !_showSearchBar;
                    if (!_showSearchBar) {
                      _unfocusKeyboard();
                      _searchController.clear();
                      _searchQuery = '';
                    }
                  });
                },
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ElevatedButton.icon(
                  key: const Key('community_follow_button'),
                  onPressed: () => _openFollowByHandleDialog(state),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                  label: const Text('Follow'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: onPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Smart Search Bar (fluid height/fade expand & collapse)
                AnimatedSize(
                  duration: QuixoriaMotion.micro,
                  curve: QuixoriaMotion.enterCurve,
                  alignment: Alignment.topCenter,
                  child: _showSearchBar
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                          child: TextField(
                            key: const Key('community_search_input'),
                            controller: _searchController,
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: InputDecoration(
                              hintText: inPrivateDm
                                  ? 'Search messages in this chat…'
                                  : (_selectedFeedTab == 1
                                      ? 'Search mutual friends…'
                                      : 'Search posts, @user, or #book…'),
                              prefixIcon: Icon(Icons.search_rounded, size: 19, color: primary),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded, size: 18),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),

                // 2 Switchable Tabs: All Users (Feed) vs Following (Private Messages)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: border, width: 2.0),
                    ),
                    child: Row(
                      children: [
                        _feedTabButton(
                          key: const Key('community_tab_all_users'),
                          label: 'All Users',
                          index: 0,
                          primary: primary,
                          textMuted: textMuted,
                          isDark: isDark,
                        ),
                        _feedTabButton(
                          key: const Key('community_tab_following'),
                          label: 'Following (${community.following.length})',
                          index: 1,
                          primary: primary,
                          textMuted: textMuted,
                          isDark: isDark,
                          showUnreadDot: totalUnreadDms > 0,
                        ),
                      ],
                    ),
                  ),
                ),

                // Inside All Users: Compact Global Feed / Following Feed filter
                if (_selectedFeedTab == 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(
                      children: [
                        Icon(
                          _followingFeedOnly
                              ? Icons.people_alt_rounded
                              : Icons.public_rounded,
                          size: 15,
                          color: textMuted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _followingFeedOnly
                                ? 'Showing posts from scholars you follow'
                                : 'Showing posts from all scholars',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              color: textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PopupMenuButton<bool>(
                          key: const Key('feed_filter_menu_btn'),
                          tooltip: 'Filter feed',
                          initialValue: _followingFeedOnly,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: border, width: 1.4),
                          ),
                          color: cardBg,
                          onSelected: (followingOnly) {
                            _unfocusKeyboard();
                            HapticService.instance.light();
                            setState(() => _followingFeedOnly = followingOnly);
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem<bool>(
                              key: const Key('feed_filter_global'),
                              value: false,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.public_rounded,
                                    size: 18,
                                    color: !_followingFeedOnly ? primary : textMuted,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Global Feed',
                                      style: AppTypography.labelMedium.copyWith(
                                        color: !_followingFeedOnly ? primary : textPrimary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (!_followingFeedOnly)
                                    Icon(Icons.check_rounded, size: 18, color: primary),
                                ],
                              ),
                            ),
                            PopupMenuItem<bool>(
                              key: const Key('feed_filter_following'),
                              value: true,
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.people_alt_rounded,
                                    size: 18,
                                    color: _followingFeedOnly ? primary : textMuted,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Following Feed',
                                      style: AppTypography.labelMedium.copyWith(
                                        color: _followingFeedOnly ? primary : textPrimary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  if (_followingFeedOnly)
                                    Icon(Icons.check_rounded, size: 18, color: primary),
                                ],
                              ),
                            ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: primary.withValues(alpha: 0.5),
                                width: 1.4,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.filter_list_rounded, size: 15, color: primary),
                                const SizedBox(width: 5),
                                Text(
                                  _followingFeedOnly ? 'Following Feed' : 'Global Feed',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: primary,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Following Tab focuses directly on Private Messages (fluid slide between roster & 1-on-1 chat!)
                if (_selectedFeedTab == 1)
                  Expanded(
                    child: FluidSlideFadeSwitcher(
                      duration: QuixoriaMotion.tabSwitch,
                      slideDirection: activePeer != null ? 1 : -1,
                      layoutAlignment: Alignment.center,
                      child: activePeer == null
                          ? KeyedSubtree(
                              key: const ValueKey('dm_roster_view'),
                              child: _buildMutualDmRoster(
                                state: state,
                                community: community,
                                myHandle: myHandle,
                                cardBg: cardBg,
                                border: border,
                                primary: primary,
                                onPrimary: onPrimary,
                                textPrimary: textPrimary,
                                textMuted: textMuted,
                                isDark: isDark,
                              ),
                            )
                          : KeyedSubtree(
                              key: ValueKey('dm_chat_$activePeer'),
                              child: _buildPrivateDmConversation(
                                state: state,
                                community: community,
                                myHandle: myHandle,
                                peerHandle: activePeer,
                                cardBg: cardBg,
                                border: border,
                                primary: primary,
                                onPrimary: onPrimary,
                                textPrimary: textPrimary,
                                textMuted: textMuted,
                                isDark: isDark,
                              ),
                            ),
                    ),
                  )
                else ...[
                // Live Feed List with 1-Hour / Day Time Separators
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => community.refreshFromCloud(myHandle),
                    child: visiblePosts.isEmpty
                        ? ListView(
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            children: [
                              QuixoteEmptyState(
                                title: !_followingFeedOnly
                                    ? 'Be the first to post!'
                                    : 'No posts from followed scholars yet',
                                subtitle: !_followingFeedOnly
                                    ? 'Share a quote or mention a friend with @ below.'
                                    : 'Tap Follow above to add scholars by username.',
                                pose: !_followingFeedOnly
                                    ? Quixote2DPose.idle
                                    : Quixote2DPose.thinking,
                                expression: !_followingFeedOnly
                                    ? Quixote2DExpression.happy
                                    : Quixote2DExpression.thinking,
                                mascotSize: 120,
                              ),
                            ],
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            itemCount: visiblePosts.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (_, idx) {
                              final post = visiblePosts[idx];
                              final showSep = _needsTimeSeparator(visiblePosts, idx);
                              final card = _buildPostCard(
                                post: post,
                                state: state,
                                myHandle: myHandle,
                                cardBg: cardBg,
                                border: border,
                                primary: primary,
                                textPrimary: textPrimary,
                                textMuted: textMuted,
                                isDark: isDark,
                              );
                              if (!showSep) return card;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: EdgeInsets.only(top: idx == 0 ? 2 : 6, bottom: 10),
                                    child: Row(
                                      children: [
                                        Expanded(child: Divider(color: border.withValues(alpha: 0.65))),
                                        Container(
                                          margin: const EdgeInsets.symmetric(horizontal: 10),
                                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: cardBg,
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(color: border.withValues(alpha: 0.7)),
                                          ),
                                          child: Text(
                                            _formatTimeSeparator(post.createdAt),
                                            style: AppTypography.labelSmall.copyWith(
                                              color: textMuted,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 10.5,
                                            ),
                                          ),
                                        ),
                                        Expanded(child: Divider(color: border.withValues(alpha: 0.65))),
                                      ],
                                    ),
                                  ),
                                  card,
                                ],
                              );
                            },
                          ),
                  ),
                ),

                // @Mention Autocomplete Strip (shows 3 followed users on @, filters more as you type)
                if (_activeMentionQuery != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E222B) : const Color(0xFFF3EFE6),
                      border: Border(top: BorderSide(color: primary.withValues(alpha: 0.45), width: 1.5)),
                    ),
                    child: mentionCandidates.isEmpty
                        ? Text(
                            community.following.isEmpty
                                ? 'Follow scholars first to @mention them!'
                                : 'No followed scholar matches "@$_activeMentionQuery"',
                            style: AppTypography.labelSmall.copyWith(color: textMuted),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _activeMentionQuery!.isEmpty
                                    ? 'Mention a followed scholar (type to filter more):'
                                    : 'Matching followed scholars:',
                                style: AppTypography.labelSmall.copyWith(
                                  color: primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: mentionCandidates.map((handle) {
                                  return GestureDetector(
                                    onTap: () => _insertMention(handle),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: primary.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: primary.withValues(alpha: 0.55)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.alternate_email_rounded, size: 13, color: primary),
                                          const SizedBox(width: 4),
                                          Text(
                                            handle,
                                            style: AppTypography.labelSmall.copyWith(
                                              color: textPrimary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                  ),

                // Bottom Live Message Composer with 5-Second Anti-Spam Cooldown
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    border: Border(top: BorderSide(color: border, width: 1.8)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: GestureDetector(
                              onTap: () => setState(() => _attachActiveBook = !_attachActiveBook),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _attachActiveBook
                                      ? primary.withValues(alpha: 0.16)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _attachActiveBook ? primary : border,
                                    width: 1.4,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.menu_book_rounded,
                                      size: 13,
                                      color: _attachActiveBook ? primary : textMuted,
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        _attachActiveBook
                                            ? state.activeLiterature.title
                                            : 'Tag current book',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.labelSmall.copyWith(
                                          color: _attachActiveBook ? primary : textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (cooldown > 0) ...[
                            const SizedBox(width: 8),
                            Text(
                              'Anti-spam: ${cooldown}s',
                              style: AppTypography.labelSmall.copyWith(
                                color: AppColors.streakOrange,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              key: const Key('community_post_input'),
                              controller: _composerController,
                              maxLines: 2,
                              minLines: 1,
                              decoration: const InputDecoration(
                                hintText: 'Post live or type @ to mention…',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            key: const Key('community_send_button'),
                            onPressed: cooldown > 0 ? null : () => _sendPost(state),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: onPrimary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              cooldown > 0 ? '${cooldown}s' : 'Post',
                              style: AppTypography.labelLarge.copyWith(
                                color: onPrimary,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                ],
              ],
            ),
          ),
        ),
        );
      },
    );
  }

  Future<void> _sendPrivateMessage(AppState state, String peerHandle) async {
    final community = CommunityService.instance;
    final trimmed = _dmComposerController.text.trim();
    if (trimmed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Write a message first.'),
          backgroundColor: AppColors.streakOrange,
        ),
      );
      return;
    }
    if (trimmed.length > 500) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message is too long (max 500 characters).'),
          backgroundColor: AppColors.streakOrange,
        ),
      );
      return;
    }

    // Clear input immediately so the message drops in at the bottom showing "Sending..."
    _dmComposerController.clear();
    SoundService.instance.play(Sfx.tap);
    HapticService.instance.light();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_dmScrollController.hasClients && _dmScrollController.offset > 0) {
        _dmScrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });

    final err = await community.sendDirectMessage(
      senderHandle: _myHandle(state),
      senderName: state.profile.name,
      recipientHandle: peerHandle,
      content: trimmed,
      isOnline: state.isOnline,
    );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.streakOrange),
      );
    }
  }

  /// Private Messages list of Mutual Followers (users I follow AND who follow me back).
  /// Tapping any person's row opens ONLY our private 1-on-1 conversation scrolled to the newest message.
  Widget _buildMutualDmRoster({
    required AppState state,
    required CommunityService community,
    required String myHandle,
    required Color cardBg,
    required Color border,
    required Color primary,
    required Color onPrimary,
    required Color textPrimary,
    required Color textMuted,
    required bool isDark,
  }) {
    final mutuals = community.mutualHandles.where((h) => h != myHandle).toList()
      ..sort((a, b) {
        final la = community.lastDirectMessageWith(myHandle, a)?.createdAt;
        final lb = community.lastDirectMessageWith(myHandle, b)?.createdAt;
        if (la != null && lb != null) return lb.compareTo(la);
        if (la != null) return -1;
        if (lb != null) return 1;
        return a.compareTo(b);
      });

    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? mutuals
        : mutuals.where((h) {
            final name = community.displayNameForHandle(h).toLowerCase();
            return h.toLowerCase().contains(q) || name.contains(q);
          }).toList();

    if (filtered.isEmpty) {
      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        children: [
          QuixoteEmptyState(
            title: mutuals.isEmpty
                ? 'No mutual followers yet'
                : 'No matching mutual friends',
            subtitle: mutuals.isEmpty
                ? 'Follow a fellow reader and have them follow you back to unlock private 1-on-1 chats!'
                : 'Try searching a different scholar name.',
            pose: Quixote2DPose.thinking,
            expression: Quixote2DExpression.happy,
            mascotSize: 120,
          ),
          if (mutuals.isEmpty) ...[
            const SizedBox(height: 14),
            DuoButton(
              text: 'Follow a Scholar',
              icon: Icons.person_add_alt_1_rounded,
              variant: DuoButtonVariant.primary,
              height: 48,
              onPressed: () => _openFollowByHandleDialog(state),
            ),
          ],
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: () => community.refreshFromCloud(myHandle),
      child: ListView.separated(
        key: const Key('dm_mutual_friends_list'),
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final peerHandle = filtered[index];
          final displayName = community.displayNameForHandle(peerHandle);
          final lastMsg = community.lastDirectMessageWith(myHandle, peerHandle);
          final unread = community.unreadDirectMessagesFrom(myHandle, peerHandle);
          final peerPost = community.latestPostByHandle(peerHandle);
          final peerFrame = CosmeticCatalog.frameById(
            peerPost?.authorFrameId ?? 'frame_parchment',
          );
          final peerIconId = peerPost?.authorAvatarIconId ?? 'don_quixote';

          String previewText;
          if (lastMsg == null) {
            previewText = 'Tap to start chatting';
          } else if (lastMsg.senderHandle == myHandle &&
              lastMsg.deliveryStatus == MessageDeliveryStatus.failed) {
            previewText = 'Not sent: ${lastMsg.content}';
          } else if (lastMsg.senderHandle == myHandle &&
              lastMsg.deliveryStatus == MessageDeliveryStatus.sending) {
            previewText = 'Sending: ${lastMsg.content}';
          } else if (lastMsg.senderHandle == myHandle) {
            previewText = 'You: ${lastMsg.content}';
          } else {
            previewText = lastMsg.content;
          }

          return InkWell(
            key: Key('dm_peer_tile_$peerHandle'),
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              _unfocusKeyboard();
              HapticService.instance.light();
              SoundService.instance.play(Sfx.tap);
              community.markDirectConversationRead(peerHandle);
              setState(() {
                _activeDmPeerHandle = peerHandle;
                if (_searchQuery.isNotEmpty) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: unread > 0
                      ? primary.withValues(alpha: 0.75)
                      : border.withValues(alpha: 0.8),
                  width: unread > 0 ? 1.8 : 1.2,
                ),
              ),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      FramedMascotAvatar(
                        frame: peerFrame,
                        size: 48,
                        showMascot: true,
                        avatarIconId: peerIconId,
                      ),
                      // Live online indicator (Supabase Realtime Presence) at top-right so it
                      // NEVER overlaps the bottom-right frame medal emblem or inner avatar icon.
                      if (community.isUserOnline(peerHandle))
                        Positioned(
                          key: Key('dm_peer_online_dot_$peerHandle'),
                          right: -2,
                          top: -2,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: AppColors.successGreen,
                              shape: BoxShape.circle,
                              border: Border.all(color: cardBg, width: 2.2),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.titleSmall.copyWith(
                                  color: textPrimary,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Mutual',
                                style: AppTypography.labelSmall.copyWith(
                                  color: primary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          previewText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: lastMsg != null &&
                                    lastMsg.senderHandle == myHandle &&
                                    lastMsg.deliveryStatus ==
                                        MessageDeliveryStatus.failed
                                ? AppColors.energyRed
                                : (unread > 0 ? textPrimary : textMuted),
                            fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (lastMsg != null)
                        Text(
                          _formatRosterLastSent(lastMsg.createdAt),
                          style: AppTypography.labelSmall.copyWith(
                            color: unread > 0 ? AppColors.energyRed : textMuted,
                            fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w600,
                            fontSize: 10.5,
                          ),
                        ),
                      const SizedBox(height: 5),
                      if (unread > 0)
                        Container(
                          key: Key('dm_unread_dot_$peerHandle'),
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.energyRed,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        )
                      else
                        Icon(
                          Icons.chevron_right_rounded,
                          color: textMuted,
                          size: 20,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Private 1-on-1 Conversation Thread:
  /// - Opens anchored at the BOTTOM (most recent message) via `reverse: true`
  /// - New sent messages appear at the bottom below the last chat with "Sending..."
  ///   or red `X` + "Not sent" when offline/failed
  /// - Time-frame dividers (`Today • ...`, `Yesterday • ...`, `Dec 2 • ...`)
  /// - Tap any bubble to reveal/hide exact sent time; long-press own bubbles to Unsend/Retry
  /// - Tapping the peer's avatar/username in the header opens their profile with email shown
  Widget _buildPrivateDmConversation({
    required AppState state,
    required CommunityService community,
    required String myHandle,
    required String peerHandle,
    required Color cardBg,
    required Color border,
    required Color primary,
    required Color onPrimary,
    required Color textPrimary,
    required Color textMuted,
    required bool isDark,
  }) {
    final peerName = community.displayNameForHandle(peerHandle);
    final allMessages = community.directMessagesWith(myHandle, peerHandle);
    final dmSearch = _searchQuery.trim().toLowerCase();
    final messages = dmSearch.isEmpty
        ? allMessages
        : allMessages
            .where((m) => m.content.toLowerCase().contains(dmSearch))
            .toList();
    final peerPost = community.latestPostByHandle(peerHandle);
    final peerFrame = CosmeticCatalog.frameById(
      peerPost?.authorFrameId ?? 'frame_parchment',
    );
    final peerIconId = peerPost?.authorAvatarIconId ?? 'don_quixote';

    // Ensure checking this conversation always clears any incoming unread red dot
    if (community.unreadDirectMessagesFrom(myHandle, peerHandle) > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _activeDmPeerHandle == peerHandle) {
          community.markDirectConversationRead(peerHandle);
        }
      });
    }

    // Build chronological timeline entries (date/time-frame separators + messages)
    final entries = <({DateTime? separatorDate, DirectMessage? message})>[];
    for (int i = 0; i < messages.length; i++) {
      if (_needsDmTimeSeparator(messages, i)) {
        entries.add((separatorDate: messages[i].createdAt, message: null));
      }
      entries.add((separatorDate: null, message: messages[i]));
    }

    return Column(
      key: Key('dm_conversation_view_$peerHandle'),
      children: [
        // DM Conversation Header (username only; tap avatar/name for profile + email)
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border.withValues(alpha: 0.7), width: 1.2),
          ),
          child: Row(
            children: [
              IconButton(
                key: const Key('dm_back_to_list_btn'),
                tooltip: 'Back to Mutual Friends',
                onPressed: () {
                  _unfocusKeyboard();
                  HapticService.instance.light();
                  setState(() {
                    _activeDmPeerHandle = null;
                    if (_searchQuery.isNotEmpty) {
                      _searchController.clear();
                      _searchQuery = '';
                    }
                  });
                },
                icon: Icon(Icons.arrow_back_rounded, color: primary),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: InkWell(
                  key: const Key('dm_header_profile_tap'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _openDmPeerProfileSheet(
                    state,
                    community,
                    peerHandle,
                    myHandle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                    child: Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            FramedMascotAvatar(
                              frame: peerFrame,
                              size: 38,
                              showMascot: true,
                              avatarIconId: peerIconId,
                            ),
                            if (community.isUserOnline(peerHandle))
                              Positioned(
                                key: Key('dm_header_online_dot_$peerHandle'),
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: AppColors.successGreen,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: cardBg, width: 1.8),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            peerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: textPrimary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),

        // Bottom-anchored 1-on-1 Messages List (always opens at the newest chat!)
        Expanded(
          child: messages.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: QuixoteEmptyState(
                      title: dmSearch.isNotEmpty
                          ? 'No matching messages'
                          : 'Say hello to $peerName!',
                      subtitle: dmSearch.isNotEmpty
                          ? 'No messages in this chat match "${_searchQuery.trim()}".'
                          : 'Send your first message to $peerName below.',
                      pose: dmSearch.isNotEmpty
                          ? Quixote2DPose.thinking
                          : Quixote2DPose.idle,
                      expression: dmSearch.isNotEmpty
                          ? Quixote2DExpression.thinking
                          : Quixote2DExpression.happy,
                      mascotSize: 105,
                    ),
                  ),
                )
              : ListView.builder(
                  key: Key('dm_messages_list_$peerHandle'),
                  controller: _dmScrollController,
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  itemCount: entries.length,
                  itemBuilder: (context, revIdx) {
                    final entry = entries[entries.length - 1 - revIdx];
                    if (entry.separatorDate != null) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Divider(color: border.withValues(alpha: 0.65)),
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: border.withValues(alpha: 0.7),
                                ),
                              ),
                              child: Text(
                                _formatTimeSeparator(entry.separatorDate!),
                                style: AppTypography.labelSmall.copyWith(
                                  color: textMuted,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10.5,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(color: border.withValues(alpha: 0.65)),
                            ),
                          ],
                        ),
                      );
                    }

                    final msg = entry.message!;
                    final isMine = msg.senderHandle == myHandle;
                    final isSending =
                        msg.deliveryStatus == MessageDeliveryStatus.sending;
                    final isFailed =
                        msg.deliveryStatus == MessageDeliveryStatus.failed;
                    final showExactTime =
                        _expandedDmTimestampIds.contains(msg.id);

                    return Align(
                      alignment:
                          isMine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: isMine
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              key: Key('dm_bubble_${msg.id}'),
                              onTap: () {
                                HapticService.instance.light();
                                setState(() {
                                  if (showExactTime) {
                                    _expandedDmTimestampIds.remove(msg.id);
                                  } else {
                                    _expandedDmTimestampIds.add(msg.id);
                                  }
                                });
                              },
                              onLongPress: isMine
                                  ? () => _showMessageActionSheet(
                                        context: context,
                                        isFailed: isFailed,
                                        onRetry: () => community.retryDirectMessage(
                                          msg.id,
                                          isOnline: state.isOnline,
                                        ),
                                        onUnsend: () => community.unsendDirectMessage(
                                          messageId: msg.id,
                                          senderHandle: myHandle,
                                        ),
                                      )
                                  : null,
                              child: Opacity(
                                opacity: isSending ? 0.78 : 1.0,
                                child: Container(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.of(context).size.width * 0.76,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMine
                                        ? (isFailed
                                            ? primary.withValues(alpha: 0.72)
                                            : primary)
                                        : cardBg,
                                    borderRadius: BorderRadius.only(
                                      topLeft: const Radius.circular(18),
                                      topRight: const Radius.circular(18),
                                      bottomLeft: Radius.circular(isMine ? 18 : 6),
                                      bottomRight: Radius.circular(isMine ? 6 : 18),
                                    ),
                                    border: isFailed
                                        ? Border.all(
                                            color: AppColors.energyRed,
                                            width: 1.6,
                                          )
                                        : (isMine
                                            ? null
                                            : Border.all(
                                                color: border.withValues(alpha: 0.7),
                                                width: 1.2,
                                              )),
                                  ),
                                  child: Text(
                                    msg.content,
                                    style: AppTypography.bodyMedium.copyWith(
                                      fontSize: 15,
                                      color: isMine ? onPrimary : textPrimary,
                                      height: 1.38,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Delivery Status Indicator: Sending... or Red X Not sent
                            if (isMine && isSending)
                              Padding(
                                padding: const EdgeInsets.only(top: 3, right: 4),
                                child: Row(
                                  key: Key('dm_status_sending_${msg.id}'),
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 10,
                                      height: 10,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.6,
                                        color: textMuted,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Sending...',
                                      style: AppTypography.labelSmall.copyWith(
                                        fontSize: 10.5,
                                        color: textMuted,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (isMine && isFailed)
                              GestureDetector(
                                onTap: () => community.retryDirectMessage(
                                  msg.id,
                                  isOnline: state.isOnline,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 3, right: 4),
                                  child: Row(
                                    key: Key('dm_status_failed_${msg.id}'),
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.cancel_rounded,
                                        size: 13,
                                        color: AppColors.energyRed,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Not sent • Tap to retry',
                                        style: AppTypography.labelSmall.copyWith(
                                          fontSize: 10.5,
                                          color: AppColors.energyRed,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            // Tap-to-reveal exact sent timestamp
                            AnimatedSize(
                              duration: const Duration(milliseconds: 160),
                              curve: Curves.easeOutCubic,
                              child: showExactTime
                                  ? Padding(
                                      padding: const EdgeInsets.only(
                                        top: 3,
                                        left: 4,
                                        right: 4,
                                      ),
                                      child: Text(
                                        _formatExactSentTime(msg.createdAt),
                                        key: Key('dm_tap_timestamp_${msg.id}'),
                                        style: AppTypography.labelSmall.copyWith(
                                          fontSize: 10.5,
                                          color: textMuted,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Private DM Message Composer
        Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(
            color: cardBg,
            border: Border(top: BorderSide(color: border, width: 1.4)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  key: const Key('dm_message_input'),
                  controller: _dmComposerController,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendPrivateMessage(state, peerHandle),
                  decoration: InputDecoration(
                    hintText: 'Message $peerName…',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                key: const Key('dm_send_btn'),
                onPressed: () => _sendPrivateMessage(state, peerHandle),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: onPrimary,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Icon(Icons.send_rounded, size: 20),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _feedTabButton({
    Key? key,
    required String label,
    required int index,
    required Color primary,
    required Color textMuted,
    required bool isDark,
    bool showUnreadDot = false,
  }) {
    final active = _selectedFeedTab == index;
    return Expanded(
      child: GestureDetector(
        key: key,
        onTap: () {
          _unfocusKeyboard();
          HapticService.instance.light();
          setState(() {
            _selectedFeedTab = index;
            if (index == 0) {
              _activeDmPeerHandle = null;
            }
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? primary : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelMedium.copyWith(
                    color: active
                        ? (isDark ? const Color(0xFF141414) : Colors.white)
                        : textMuted,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (showUnreadDot) ...[
                const SizedBox(width: 6),
                Container(
                  key: const Key('following_tab_unread_dot'),
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: AppColors.energyRed,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active
                          ? (isDark ? const Color(0xFF141414) : Colors.white)
                          : (isDark ? const Color(0xFF1E2128) : Colors.white),
                      width: 1.4,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPostCard({
    required CommunityPost post,
    required AppState state,
    required String myHandle,
    required Color cardBg,
    required Color border,
    required Color primary,
    required Color textPrimary,
    required Color textMuted,
    required bool isDark,
  }) {
    final community = CommunityService.instance;
    final isMine = post.authorHandle == myHandle;
    final isDeleted = post.authorTitle == 'deleted';
    final followingAuthor = community.isFollowing(post.authorHandle);

    if (isDeleted) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: cardBg.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border.withValues(alpha: 0.6), width: 1.5),
        ),
        child: Row(
          children: [
            Icon(Icons.delete_outline_rounded, size: 17, color: textMuted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                post.content,
                style: AppTypography.bodySmall.copyWith(
                  color: textMuted,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            Text(
              _timeAgo(post.createdAt),
              style: AppTypography.labelSmall.copyWith(color: textMuted),
            ),
          ],
        ),
      );
    }

    // Resolve author's equipped frame & profile icon (use live state for your own posts!)
    final AvatarFrame authorFrame = isMine
        ? state.equippedFrame
        : CosmeticCatalog.frameById(post.authorFrameId);
    final String authorIconId = isMine
        ? state.profile.equippedAvatarIconId
        : post.authorAvatarIconId;

    // Theme-correlated visual tint for your own posts vs neutral for other users
    final Color effectiveBg = isMine
        ? Color.alphaBlend(primary.withValues(alpha: isDark ? 0.16 : 0.09), cardBg)
        : cardBg;
    final bool isSending = post.deliveryStatus == MessageDeliveryStatus.sending;
    final bool isFailed = post.deliveryStatus == MessageDeliveryStatus.failed;
    final Color effectiveBorder = isFailed
        ? AppColors.energyRed
        : (isMine ? primary.withValues(alpha: 0.68) : border);

    return GestureDetector(
      key: Key('post_card_${post.id}'),
      onLongPress: isMine
          ? () => _showMessageActionSheet(
                context: context,
                isFailed: isFailed,
                onRetry: () => community.retryPost(
                  post.id,
                  isOnline: state.isOnline,
                ),
                onUnsend: () => community.deletePost(
                  postId: post.id,
                  authorHandle: myHandle,
                ),
              )
          : null,
      child: Opacity(
        opacity: isSending ? 0.8 : 1.0,
        child: Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: effectiveBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: effectiveBorder, width: isMine ? 2.2 : 2.0),
        boxShadow: [
          BoxShadow(
            color: (isMine ? primary : border).withValues(alpha: isMine ? 0.28 : 0.45),
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Tappable Author Avatar showing their equipped Profile Icon & Frame
              GestureDetector(
                onTap: () => _openScholarFlexSheet(state, post, myHandle),
                child: FramedMascotAvatar(
                  frame: authorFrame,
                  size: 42,
                  showMascot: true,
                  avatarIconId: authorIconId,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => _openScholarFlexSheet(state, post, myHandle),
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          post.authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleSmall.copyWith(
                            color: textPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (isMine) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'You',
                            style: TextStyle(
                              color: isDark ? const Color(0xFF141414) : Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 6),
                      Text(
                        '• ${_timeAgo(post.createdAt)}',
                        style: AppTypography.labelSmall.copyWith(
                          color: isMine ? primary : textMuted,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (isMine)
                IconButton(
                  tooltip: 'Delete post',
                  icon: Icon(Icons.delete_outline_rounded, size: 18, color: textMuted),
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    HapticService.instance.light();
                    final confirmed = await showQuixoriaDialog<bool>(
                      context: context,
                      builder: (dlgCtx) {
                        final dlgTheme = Theme.of(dlgCtx);
                        final dlgDark = dlgTheme.brightness == Brightness.dark;
                        return AlertDialog(
                          backgroundColor: dlgDark ? const Color(0xFF1E2128) : const Color(0xFFFAF8F4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                            side: BorderSide(color: AppColors.energyRed.withValues(alpha: 0.45), width: 2.0),
                          ),
                          title: Text(
                            'Delete Message?',
                            style: AppTypography.titleLarge.copyWith(fontWeight: FontWeight.w900),
                          ),
                          content: Text(
                            'Are you sure you want to delete this message from the feed?',
                            style: AppTypography.bodySmall,
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(dlgCtx).pop(false),
                              child: const Text('Back'),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.energyRed,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => Navigator.of(dlgCtx).pop(true),
                              child: const Text('Confirm'),
                            ),
                          ],
                        );
                      },
                    );
                    if (confirmed == true) {
                      await community.deletePost(postId: post.id, authorHandle: myHandle);
                    }
                  },
                )
              else
                TextButton(
                  onPressed: () {
                    FollowActionHelper.toggleFollowWithConfirm(
                      context,
                      myHandle: myHandle,
                      targetHandle: post.authorHandle,
                      displayName: post.authorName,
                    );
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: followingAuthor
                        ? border.withValues(alpha: 0.25)
                        : primary.withValues(alpha: 0.16),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    minimumSize: Size.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    followingAuthor ? 'Following' : 'Follow',
                    style: AppTypography.labelSmall.copyWith(
                      color: followingAuthor ? textMuted : primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          // Rich Post Text with Highlighted @Mentions
          _MentionRichText(
            text: post.content,
            myHandle: myHandle,
            baseStyle: AppTypography.bodyMedium.copyWith(color: textPrimary),
            accentColor: primary,
          ),
          if (post.bookTag != null && post.bookTag!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.antiqueGold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '📖 ${post.bookTag}',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.antiqueGold,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          // Reactions + Comments Row
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final emoji in _reactionEmojis)
                GestureDetector(
                  onTap: () {
                    HapticService.instance.light();
                    community.toggleReaction(
                      postId: post.id,
                      userHandle: myHandle,
                      emoji: emoji,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: post.hasReacted(emoji, myHandle)
                          ? primary.withValues(alpha: 0.18)
                          : border.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: post.hasReacted(emoji, myHandle)
                            ? primary
                            : Colors.transparent,
                        width: 1.4,
                      ),
                    ),
                    child: Text(
                      '$emoji ${post.reactionCount(emoji) > 0 ? post.reactionCount(emoji) : ''}'.trim(),
                      style: AppTypography.labelSmall.copyWith(
                        color: textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => _openCommentsSheet(state, post),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: border.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chat_bubble_outline_rounded, size: 14, color: textMuted),
                      const SizedBox(width: 5),
                      Text(
                        '${post.comments.length}',
                        style: AppTypography.labelSmall.copyWith(
                          color: textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (isMine && isSending) ...[
            const SizedBox(height: 8),
            Row(
              key: Key('post_status_sending_${post.id}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 11,
                  height: 11,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: textMuted,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Sending...',
                  style: AppTypography.labelSmall.copyWith(
                    color: textMuted,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ] else if (isMine && isFailed) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => community.retryPost(post.id, isOnline: state.isOnline),
              child: Row(
                key: Key('post_status_failed_${post.id}'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cancel_rounded,
                    size: 14,
                    color: AppColors.energyRed,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Not sent • Tap to retry',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.energyRed,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
      ),
    );
  }
}

/// Renders text with `@mentions` highlighted cleanly; mentions of the current
/// user get a warm gold highlight pill so they pop right off the feed.
class _MentionRichText extends StatelessWidget {
  final String text;
  final String myHandle;
  final TextStyle baseStyle;
  final Color accentColor;

  const _MentionRichText({
    required this.text,
    required this.myHandle,
    required this.baseStyle,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final regex = RegExp(r'@[A-Za-z0-9._-]+');
    final spans = <InlineSpan>[];
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }
      final rawMention = match.group(0)!;
      final isMe = CommunityService.normalizeHandle(rawMention) == myHandle;
      final badgeColor = isMe ? AppColors.antiqueGold : accentColor;
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: isMe ? 0.24 : 0.16),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: badgeColor.withValues(alpha: 0.55),
                width: 1.1,
              ),
            ),
            child: Text(
              rawMention,
              style: baseStyle.copyWith(
                color: badgeColor,
                fontWeight: FontWeight.w900,
                fontSize: (baseStyle.fontSize ?? 14) - 0.5,
              ),
            ),
          ),
        ),
      );
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }

    return Text.rich(TextSpan(style: baseStyle, children: spans));
  }
}

/// Duolingo-style Scholar Flex Profile Sheet opened when tapping any user's
/// avatar or name in the Community Feed. Showcases their banner, framed icon,
/// scholar tier, Follow/Following toggle, streak, XP, achievements & badges!
class _ScholarProfileFlexSheet extends StatelessWidget {
  final CommunityPost post;
  final String myHandle;
  final bool isMine;
  final AppState? liveState;
  final bool showContactEmail;

  const _ScholarProfileFlexSheet({
    required this.post,
    required this.myHandle,
    required this.isMine,
    this.liveState,
    this.showContactEmail = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF17191E) : const Color(0xFFFAF8F4);
    final cardBg = isDark ? const Color(0xFF21242B) : Colors.white;
    final border = theme.dividerColor.withValues(alpha: isDark ? 0.35 : 0.45);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1C19);
    final textMuted = isDark ? Colors.white70 : const Color(0xFF5A625C);
    final primary = theme.colorScheme.primary;

    final String bannerId = liveState?.profile.equippedBannerId ?? post.authorBannerId;
    final AvatarFrame frame = liveState != null
        ? liveState!.equippedFrame
        : CosmeticCatalog.frameById(post.authorFrameId);
    final String iconId = liveState?.profile.equippedAvatarIconId ?? post.authorAvatarIconId;
    final int streak = liveState?.profile.streakDays ?? post.authorStreak;
    final int xp = liveState != null ? ScholarHierarchy.computeScholarXp(liveState!) : post.authorXp;
    final int achievements = liveState != null
        ? liveState!.achievements.where((a) => a.isUnlocked).length
        : post.authorAchievements;
    final int books = liveState?.profile.booksCompleted ?? post.authorBooks;
    final tier = ScholarHierarchy.currentTierForXp(xp);

    return AnimatedBuilder(
      animation: CommunityService.instance,
      builder: (ctx, _) {
        final isFollowing = CommunityService.instance.isFollowing(post.authorHandle);
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.84,
          ),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: tier.color.withValues(alpha: 0.55), width: 2.2),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Scenic Banner + Avatar Header
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      ProfileBannerBackground(bannerId: bannerId, height: 118),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: IconButton(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black.withValues(alpha: 0.4),
                          ),
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded, color: Colors.white),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 64),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: sheetBg,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: tier.color.withValues(alpha: 0.42),
                                blurRadius: 18,
                              ),
                            ],
                          ),
                          child: FramedMascotAvatar(
                            frame: frame,
                            size: 86,
                            showMascot: true,
                            avatarIconId: iconId,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                    child: Column(
                      children: [
                        Text(
                          post.authorName,
                          textAlign: TextAlign.center,
                          style: AppTypography.displaySmall.copyWith(
                            color: textPrimary,
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                          ),
                        ),
                        if (showContactEmail && post.authorHandle.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                post.authorHandle.contains('@')
                                    ? Icons.mail_outline_rounded
                                    : Icons.alternate_email_rounded,
                                size: 14,
                                color: textMuted,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  post.authorHandle,
                                  key: const Key('dm_profile_email_text'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: textMuted,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        // Title + Tier Rank Flex Badges
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                              decoration: BoxDecoration(
                                color: tier.color.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: tier.color, width: 1.4),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(tier.icon, size: 14, color: tier.color),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Tier ${tier.roman} • ${tier.title}',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: tier.color,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                post.authorTitle,
                                style: AppTypography.labelSmall.copyWith(
                                  color: primary,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!isMine) ...[
                          const SizedBox(height: 16),
                          DuoButton(
                            text: isFollowing ? 'Following' : 'Follow Scholar',
                            icon: isFollowing
                                ? Icons.check_circle_rounded
                                : Icons.person_add_alt_1_rounded,
                            variant: isFollowing
                                ? DuoButtonVariant.outline
                                : DuoButtonVariant.primary,
                            height: 46,
                            onPressed: () {
                              FollowActionHelper.toggleFollowWithConfirm(
                                context,
                                myHandle: myHandle,
                                targetHandle: post.authorHandle,
                                displayName: post.authorName,
                              );
                            },
                          ),
                        ],
                        const SizedBox(height: 18),
                        // Flex Stats Grid (Streak, XP, Achievements, Books)
                        Row(
                          children: [
                            Expanded(
                              child: _flexStatTile(
                                icon: Icons.local_fire_department_rounded,
                                color: AppColors.streakOrange,
                                value: '$streak',
                                label: 'Day Streak',
                                cardBg: cardBg,
                                border: border,
                                textPrimary: textPrimary,
                                textMuted: textMuted,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _flexStatTile(
                                icon: Icons.bolt_rounded,
                                color: AppColors.antiqueGold,
                                value: '$xp',
                                label: 'Scholar XP',
                                cardBg: cardBg,
                                border: border,
                                textPrimary: textPrimary,
                                textMuted: textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _flexStatTile(
                                icon: Icons.emoji_events_rounded,
                                color: const Color(0xFF9B59B6),
                                value: '$achievements',
                                label: 'Achievements',
                                cardBg: cardBg,
                                border: border,
                                textPrimary: textPrimary,
                                textMuted: textMuted,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _flexStatTile(
                                icon: Icons.auto_stories_rounded,
                                color: AppColors.gemCyan,
                                value: '$books',
                                label: 'Books Read',
                                cardBg: cardBg,
                                border: border,
                                textPrimary: textPrimary,
                                textMuted: textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Showcase Badges Strip
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'HONOR BADGES',
                            style: AppTypography.labelSmall.copyWith(
                              color: textMuted,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _badgeChip(
                              icon: tier.icon,
                              label: tier.title,
                              color: tier.color,
                            ),
                            if (streak >= 3)
                              _badgeChip(
                                icon: Icons.local_fire_department_rounded,
                                label: '${streak}d Flame Keeper',
                                color: AppColors.streakOrange,
                              ),
                            if (achievements > 0)
                              _badgeChip(
                                icon: Icons.military_tech_rounded,
                                label: '$achievements Medals',
                                color: AppColors.antiqueGold,
                              ),
                            if (books > 0)
                              _badgeChip(
                                icon: Icons.menu_book_rounded,
                                label: '$books Classics',
                                color: AppColors.successGreen,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _flexStatTile({
    required IconData icon,
    required Color color,
    required String value,
    required String label,
    required Color cardBg,
    required Color border,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.42), width: 1.6),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(color: textMuted, fontSize: 10.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badgeChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Owns and safely disposes its own TextEditingController inside State.dispose()
/// so closing the Follow dialog never triggers a disposed-controller exception.
/// - Excludes the user's own account and any already-followed scholars
/// - Displays ONLY each scholar's profile icon, username, and Follow button (no email)
/// - Keeps the Follow submit button visually disabled until valid input is typed
class _FollowScholarDialog extends StatefulWidget {
  final String myHandle;
  final Set<String> myOwnIdentifiers;

  const _FollowScholarDialog({
    required this.myHandle,
    required this.myOwnIdentifiers,
  });

  @override
  State<_FollowScholarDialog> createState() => _FollowScholarDialogState();
}

class _FollowScholarDialogState extends State<_FollowScholarDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  bool get _isOwnAccountInput {
    final norm = CommunityService.normalizeHandle(_controller.text);
    return norm.isNotEmpty && widget.myOwnIdentifiers.contains(norm);
  }

  bool get _isAlreadyFollowingInput {
    final norm = CommunityService.normalizeHandle(_controller.text);
    return norm.isNotEmpty && CommunityService.instance.isFollowing(norm);
  }

  bool get _isInputValid {
    final raw = _controller.text.trim();
    if (raw.isEmpty) return false;
    final norm = CommunityService.normalizeHandle(raw);
    if (norm.length < 2) return false;
    if (RegExp(r'\s').hasMatch(norm)) return false;
    if (widget.myOwnIdentifiers.contains(norm)) return false;
    if (CommunityService.instance.isFollowing(norm)) return false;
    if (norm.contains('@')) {
      return RegExp(r'^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$').hasMatch(norm);
    }
    return RegExp(r'^[a-z0-9._-]{2,}$').hasMatch(norm);
  }

  Future<void> _submitFollow() async {
    if (!_isInputValid) return;
    final input = _controller.text.trim();
    final err = await CommunityService.instance.toggleFollow(
      myHandle: widget.myHandle,
      targetInput: input,
    );
    if (!mounted) return;
    Navigator.of(context).pop((input: input, err: err));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final onPrimary =
        ThemeData.estimateBrightnessForColor(primary) == Brightness.light
            ? const Color(0xFF141414)
            : Colors.white;

    return AnimatedBuilder(
      animation: CommunityService.instance,
      builder: (context, _) {
        final community = CommunityService.instance;

        // Build unique suggested scholars: exclude deleted posts, own account,
        // and any scholar the user already follows!
        final seen = <String, CommunityPost>{};
        for (final p in community.posts) {
          if (p.authorTitle == 'deleted') continue;
          final handle = CommunityService.normalizeHandle(p.authorHandle);
          final nameKey = CommunityService.normalizeHandle(p.authorName);
          if (handle.isEmpty) continue;
          if (widget.myOwnIdentifiers.contains(handle) ||
              widget.myOwnIdentifiers.contains(nameKey)) {
            continue;
          }
          if (community.isFollowing(handle)) continue;
          seen.putIfAbsent(handle, () => p);
          if (seen.length >= 4) break;
        }
        final suggestedScholars = seen.values.toList();
        final canFollow = _isInputValid;

        String? validationHint;
        if (_controller.text.trim().isNotEmpty) {
          if (_isOwnAccountInput) {
            validationHint = 'You cannot follow your own account.';
          } else if (_isAlreadyFollowingInput) {
            validationHint = 'You already follow this scholar.';
          } else if (!canFollow) {
            validationHint = 'Enter a valid username (at least 2 characters, no spaces).';
          }
        }

        return AlertDialog(
          backgroundColor:
              isDark ? const Color(0xFF1E2128) : const Color(0xFFFAF8F4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            'Follow Scholar',
            style: AppTypography.titleLarge.copyWith(fontWeight: FontWeight.w900),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Enter a scholar username:',
                  style: AppTypography.bodySmall,
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('follow_scholar_input'),
                  controller: _controller,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) {
                    if (canFollow) _submitFollow();
                  },
                  decoration: const InputDecoration(
                    hintText: 'Enter username…',
                    prefixIcon: Icon(Icons.person_add_alt_1_rounded),
                  ),
                ),
                if (validationHint != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    validationHint,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.streakOrange,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
                if (suggestedScholars.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Suggested Scholars',
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final scholar in suggestedScholars)
                    Padding(
                      key: Key('follow_suggested_row_${scholar.authorHandle}'),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          FramedMascotAvatar(
                            frame: CosmeticCatalog.frameById(scholar.authorFrameId),
                            size: 36,
                            showMascot: true,
                            avatarIconId: scholar.authorAvatarIconId,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              scholar.authorName.contains('@')
                                  ? scholar.authorName.split('@').first
                                  : scholar.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySmall.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          TextButton(
                            key: Key('follow_suggested_btn_${scholar.authorHandle}'),
                            style: TextButton.styleFrom(
                              backgroundColor: primary.withValues(alpha: 0.14),
                              foregroundColor: primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () async {
                              await FollowActionHelper.toggleFollowWithConfirm(
                                context,
                                myHandle: widget.myHandle,
                                targetHandle: scholar.authorHandle,
                                displayName: scholar.authorName,
                              );
                            },
                            child: const Text(
                              'Follow',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            ElevatedButton(
              key: const Key('follow_dialog_submit_btn'),
              onPressed: canFollow ? _submitFollow : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: onPrimary,
                disabledBackgroundColor:
                    theme.dividerColor.withValues(alpha: isDark ? 0.25 : 0.35),
                disabledForegroundColor:
                    theme.colorScheme.onSurface.withValues(alpha: 0.38),
                elevation: canFollow ? 2 : 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Follow',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Dedicated StatefulWidget for the Comments Bottom Sheet so its
/// TextEditingController is disposed only when the widget is unmounted
/// (after the modal exit animation finishes), preventing any crash or overflow.
class _CommunityCommentsSheet extends StatefulWidget {
  final CommunityPost post;
  final String myHandle;
  final String myName;
  final String Function(DateTime) timeAgoFormatter;

  const _CommunityCommentsSheet({
    required this.post,
    required this.myHandle,
    required this.myName,
    required this.timeAgoFormatter,
  });

  @override
  State<_CommunityCommentsSheet> createState() => _CommunityCommentsSheetState();
}

class _CommunityCommentsSheetState extends State<_CommunityCommentsSheet> {
  final TextEditingController _commentCtrl = TextEditingController();

  Future<void> _showCommentActionSheet({
    required BuildContext ctx,
    required String postId,
    required CommunityComment comment,
    required bool isOnline,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticService.instance.medium();
    final theme = Theme.of(ctx);
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1D2027) : const Color(0xFFFAF8F4);
    final textPrimary = isDark ? Colors.white : const Color(0xFF1A1C19);
    final isFailed = comment.deliveryStatus == MessageDeliveryStatus.failed;

    await showModalBottomSheet<void>(
      context: ctx,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: QuixoriaMotion.modalSheetStyle,
      builder: (sheetCtx) {
        return Material(
          color: sheetBg,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            side: BorderSide(
              color: theme.dividerColor.withValues(alpha: 0.4),
              width: 1.6,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.dividerColor.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (isFailed)
                    ListTile(
                      key: const Key('comment_retry_action'),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(
                        Icons.refresh_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      title: Text(
                        'Retry Sending',
                        style: AppTypography.titleSmall.copyWith(
                          color: textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      onTap: () {
                        Navigator.of(sheetCtx).pop();
                        CommunityService.instance.retryComment(
                          postId: postId,
                          commentId: comment.id,
                          isOnline: isOnline,
                        );
                      },
                    ),
                  ListTile(
                    key: const Key('comment_unsend_action'),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    leading: const Icon(
                      Icons.undo_rounded,
                      color: AppColors.energyRed,
                    ),
                    title: Text(
                      'Unsend Comment',
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColors.energyRed,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(sheetCtx).pop();
                      CommunityService.instance.deleteComment(
                        postId: postId,
                        commentId: comment.id,
                        authorHandle: widget.myHandle,
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: CommunityService.instance,
      builder: (ctx, _) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        final community = CommunityService.instance;
        final latestPost = community.posts.firstWhere(
          (p) => p.id == widget.post.id,
          orElse: () => widget.post,
        );
        final cooldown = community.cooldownRemaining;

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.72,
            ),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF171A20) : const Color(0xFFFAF8F4),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(
                color: theme.dividerColor.withValues(alpha: 0.4),
                width: 2.0,
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: theme.dividerColor.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Comments (${latestPost.comments.length})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleMedium.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.35)),
                  Expanded(
                    child: latestPost.comments.isEmpty
                        ? Center(
                            child: Text(
                              'No comments yet. Start the conversation!',
                              style: AppTypography.bodySmall,
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: latestPost.comments.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final c = latestPost.comments[i];
                              final isMyComment =
                                  CommunityService.normalizeHandle(c.authorHandle) ==
                                      CommunityService.normalizeHandle(widget.myHandle);
                              final isSending =
                                  c.deliveryStatus == MessageDeliveryStatus.sending;
                              final isFailed =
                                  c.deliveryStatus == MessageDeliveryStatus.failed;
                              final isOnline = ctx.read<AppState>().isOnline;

                              return GestureDetector(
                                key: Key('comment_card_${c.id}'),
                                onLongPress: isMyComment
                                    ? () => _showCommentActionSheet(
                                          ctx: ctx,
                                          postId: latestPost.id,
                                          comment: c,
                                          isOnline: isOnline,
                                        )
                                    : null,
                                child: Opacity(
                                  opacity: isSending ? 0.78 : 1.0,
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.06)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isFailed
                                            ? AppColors.energyRed
                                            : theme.dividerColor.withValues(alpha: 0.35),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                c.authorName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.labelLarge.copyWith(
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                '• ${widget.timeAgoFormatter(c.createdAt)}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTypography.labelSmall.copyWith(
                                                  color: theme.colorScheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        _MentionRichText(
                                          text: c.content,
                                          myHandle: widget.myHandle,
                                          baseStyle: AppTypography.bodySmall,
                                          accentColor: theme.colorScheme.primary,
                                        ),
                                        if (isMyComment && isSending) ...[
                                          const SizedBox(height: 6),
                                          Row(
                                            key: Key('comment_status_sending_${c.id}'),
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              SizedBox(
                                                width: 10,
                                                height: 10,
                                                child: CircularProgressIndicator(
                                                  strokeWidth: 1.6,
                                                  color: theme.colorScheme.onSurfaceVariant,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                'Sending...',
                                                style: AppTypography.labelSmall.copyWith(
                                                  fontSize: 10.5,
                                                  color: theme.colorScheme.onSurfaceVariant,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ] else if (isMyComment && isFailed) ...[
                                          const SizedBox(height: 6),
                                          GestureDetector(
                                            onTap: () => community.retryComment(
                                              postId: latestPost.id,
                                              commentId: c.id,
                                              isOnline: isOnline,
                                            ),
                                            child: Row(
                                              key: Key('comment_status_failed_${c.id}'),
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.cancel_rounded,
                                                  size: 13,
                                                  color: AppColors.energyRed,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Not sent • Tap to retry',
                                                  style: AppTypography.labelSmall.copyWith(
                                                    fontSize: 10.5,
                                                    color: AppColors.energyRed,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  // Comment input with 5s anti-spam cooldown
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('community_comment_input'),
                            controller: _commentCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Write a comment…',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          key: const Key('community_comment_reply_btn'),
                          onPressed: cooldown > 0
                              ? null
                              : () async {
                                  final text = _commentCtrl.text.trim();
                                  if (text.isEmpty) return;
                                  final isOnline = ctx.read<AppState>().isOnline;
                                  _commentCtrl.clear();
                                  HapticService.instance.light();
                                  await community.addComment(
                                    postId: latestPost.id,
                                    authorHandle: widget.myHandle,
                                    authorName: widget.myName,
                                    content: text,
                                    isOnline: isOnline,
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          child: Text(cooldown > 0 ? '${cooldown}s' : 'Reply'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
