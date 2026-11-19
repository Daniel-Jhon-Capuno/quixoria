import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/community_service.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../models/app_notification.dart';
import '../../models/app_theme_preset.dart';
import 'blur_dissolve_transition.dart';
import 'duo_button.dart';
import 'follow_action_helper.dart';
import 'quixote_2d_engine.dart';
import 'quixote_empty_state.dart';

class NotificationCenterSheet extends StatelessWidget {
  final AppState state;

  const NotificationCenterSheet({super.key, required this.state});

  static void show(BuildContext context, AppState state) {
    SoundService.instance.play(Sfx.dialog);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: QuixoriaMotion.modalSheetStyle,
      builder: (ctx) => NotificationCenterSheet(state: state),
    );
  }

  Color _darken(Color c, double amount) =>
      Color.alphaBlend(Colors.black.withValues(alpha: amount), c);

  Color _readableAccent(Color accent, bool isDark) {
    if (!isDark) return accent;
    // Lift very dark theme primaries so text & borders stay luminous in dark mode
    return accent.computeLuminance() < 0.18
        ? Color.lerp(accent, Colors.white, 0.36)!
        : accent;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final primary = theme.colorScheme.primary;
        final readablePrimary = _readableAccent(primary, isDark);
        final onPrimary = AppThemePreset.contrastOn(primary);
        final notifications = state.notifications;
        final unreadCount = notifications.where((n) => !n.isRead).length;

        final sheetBg = isDark
            ? Color.alphaBlend(
                primary.withValues(alpha: 0.05),
                theme.scaffoldBackgroundColor,
              )
            : theme.scaffoldBackgroundColor;

        return Container(
          key: const Key('notification_center_sheet'),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(
                color: readablePrimary.withValues(alpha: isDark ? 0.55 : 0.42),
                width: 2.4,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.16),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.80,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 46,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: isDark ? 0.28 : 0.20,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Duolingo-styled Theme-Connected Header Row
                Row(
                  children: [
                    // 3D Theme-Connected Bell Medallion
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: primary,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: isDark ? 0.22 : 0.35),
                          width: 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _darken(primary, 0.38),
                            offset: const Offset(0, 3),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Icon(
                        unreadCount > 0
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_rounded,
                        color: onPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Notifications',
                            style: AppTypography.titleLarge.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: theme.colorScheme.onSurface,
                              height: 1.15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (unreadCount > 0)
                            Text(
                              '$unreadCount unread',
                              style: AppTypography.labelSmall.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: readablePrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (unreadCount > 0) ...[
                      _DuoHeaderPill(
                        key: const Key('notif_mark_read_btn'),
                        label: 'Mark read',
                        fillColor: primary,
                        textColor: onPrimary,
                        borderColor: primary,
                        shadowColor: _darken(primary, 0.38),
                        onTap: () {
                          HapticService.instance.light();
                          SoundService.instance.play(Sfx.tap);
                          state.markAllNotificationsRead();
                        },
                      ),
                      const SizedBox(width: 6),
                    ],
                    if (notifications.isNotEmpty)
                      _DuoHeaderPill(
                        key: const Key('notif_clear_btn'),
                        label: 'Clear',
                        fillColor: isDark
                            ? theme.colorScheme.surfaceContainerHighest
                            : theme.colorScheme.surface,
                        textColor: theme.colorScheme.onSurface.withValues(
                          alpha: isDark ? 0.90 : 0.78,
                        ),
                        borderColor: theme.dividerColor.withValues(
                          alpha: isDark ? 0.85 : 0.9,
                        ),
                        shadowColor: isDark
                            ? Colors.black.withValues(alpha: 0.48)
                            : theme.dividerColor.withValues(alpha: 0.65),
                        onTap: () {
                          HapticService.instance.light();
                          SoundService.instance.play(Sfx.tap);
                          state.clearNotifications();
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // Notifications List or Animated Don Quixote Empty State
                Expanded(
                  child: FluidSlideFadeSwitcher(
                    duration: QuixoriaMotion.tabSwitch,
                    slideDirection: 1,
                    child: notifications.isEmpty
                        ? const Center(
                            key: ValueKey('empty_notifications'),
                            child: QuixoteEmptyState(
                              title: 'No notifications',
                              subtitle:
                                  'All quiet across La Mancha! Alerts from Reading Buddies and quests will appear here.',
                              pose: Quixote2DPose.idle,
                              expression: Quixote2DExpression.happy,
                              mascotSize: 120,
                            ),
                          )
                        : ListView.separated(
                            key: const ValueKey('notifications_list'),
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.only(bottom: 8),
                            itemCount: notifications.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (ctx, i) {
                              final notif = notifications[i];
                              return _buildNotificationCard(
                                ctx,
                                notif: notif,
                                theme: theme,
                                isDark: isDark,
                                primary: primary,
                                readablePrimary: readablePrimary,
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNotificationCard(
    BuildContext context, {
    required AppNotification notif,
    required ThemeData theme,
    required bool isDark,
    required Color primary,
    required Color readablePrimary,
  }) {
    final badgeAccent = _accentForType(context, notif.type);
    final readableBadge = _readableAccent(badgeAccent, isDark);
    final isUnread = !notif.isRead;

    // High-contrast theme-connected Duolingo card surfaces:
    // Dark mode uses rich elevated theme surfaces with subtle theme tint;
    // Light mode uses crisp white/parchment cards with gentle tint.
    final baseSurface = isDark
        ? (theme.cardTheme.color ?? theme.colorScheme.surface)
        : (theme.cardTheme.color ?? theme.colorScheme.surface);
    final elevatedSurface = isDark
        ? Color.alphaBlend(
            primary.withValues(alpha: 0.16),
            theme.colorScheme.surfaceContainerHighest,
          )
        : Color.alphaBlend(
            primary.withValues(alpha: 0.08),
            baseSurface,
          );
    final cardFill = isUnread ? elevatedSurface : baseSurface;

    final borderColor = isUnread
        ? readablePrimary.withValues(alpha: isDark ? 0.78 : 0.58)
        : theme.dividerColor.withValues(alpha: isDark ? 0.72 : 0.85);
    final bottomLipColor = isUnread
        ? (isDark ? _darken(primary, 0.42) : primary.withValues(alpha: 0.36))
        : (isDark
            ? Colors.black.withValues(alpha: 0.52)
            : theme.dividerColor.withValues(alpha: 0.65));

    final titleColor = theme.colorScheme.onSurface;
    final bodyColor = theme.colorScheme.onSurface.withValues(
      alpha: isDark ? 0.90 : 0.80,
    );
    final timeBg = theme.colorScheme.onSurface.withValues(
      alpha: isDark ? 0.11 : 0.07,
    );
    final timeColor = theme.colorScheme.onSurface.withValues(
      alpha: isDark ? 0.82 : 0.68,
    );

    return GestureDetector(
      onTap: isUnread
          ? () {
              HapticService.instance.light();
              state.markNotificationRead(notif.id);
            }
          : null,
      child: AnimatedContainer(
        duration: QuixoriaMotion.micro,
        curve: QuixoriaMotion.enterCurve,
        padding: const EdgeInsets.fromLTRB(13, 13, 13, 14),
        decoration: BoxDecoration(
          color: cardFill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: borderColor,
            width: isUnread ? 2.1 : 1.6,
          ),
          boxShadow: [
            BoxShadow(
              color: bottomLipColor,
              offset: const Offset(0, 3.8),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Tactile Duolingo 3D Icon Medallion
            _buildDuolingoIconBadge(
              icon: _iconForType(notif.type),
              badgeColor: badgeAccent,
              isUnread: isUnread,
              isDark: isDark,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isUnread)
                        Padding(
                          padding: const EdgeInsets.only(top: 5, right: 6),
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: readablePrimary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          notif.title,
                          style: AppTypography.titleSmall.copyWith(
                            fontWeight: isUnread ? FontWeight.w900 : FontWeight.w800,
                            fontSize: 13.8,
                            height: 1.25,
                            color: titleColor,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: timeBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          notif.timeAgo,
                          style: AppTypography.labelSmall.copyWith(
                            color: timeColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (notif.relatedWorkTitle != null) ...[
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: readableBadge.withValues(alpha: isDark ? 0.22 : 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: readableBadge.withValues(alpha: isDark ? 0.45 : 0.30),
                        ),
                      ),
                      child: Text(
                        notif.relatedWorkTitle!,
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: readableBadge,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    notif.message,
                    style: AppTypography.bodySmall.copyWith(
                      color: bodyColor,
                      fontSize: 12.8,
                      height: 1.38,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (notif.type == NotificationType.legendaryChestReward &&
                      notif.isClaimable) ...[
                    const SizedBox(height: 12),
                    if (!notif.isClaimed && !state.profile.hasClaimedTop1Chest)
                      DuoButton(
                        text: 'Open Legendary Chest & Claim',
                        icon: Icons.card_giftcard_rounded,
                        variant: DuoButtonVariant.gold,
                        height: 44,
                        isFullWidth: true,
                        onPressed: () {
                          final claimed = state.claimTop1LegendaryChest();
                          if (claimed && context.mounted) {
                            _showLegendaryChestDialog(context);
                          }
                        },
                      )
                    else
                      _buildSuccessStatusPill(
                        icon: Icons.check_circle_rounded,
                        label: 'Legendary Chest Claimed!',
                        accent: state.activeThemePreset.successColor,
                        isDark: isDark,
                      ),
                  ],
                  if (notif.type == NotificationType.newFollower &&
                      notif.actorHandle != null &&
                      notif.actorHandle!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ListenableBuilder(
                      listenable: CommunityService.instance,
                      builder: (context, _) {
                        final community = CommunityService.instance;
                        final handle = notif.actorHandle!;
                        final isNowFollowing = community.isFollowing(handle);
                        final myHandle = AuthService.instance.communityHandle.isNotEmpty
                            ? AuthService.instance.communityHandle
                            : state.profile.email;

                        if (isNowFollowing) {
                          return Row(
                            children: [
                              _buildSuccessStatusPill(
                                icon: Icons.handshake_rounded,
                                label: 'Reading Buddies ✓',
                                accent: state.activeThemePreset.successColor,
                                isDark: isDark,
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () => state.removeNotification(notif.id),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                  minimumSize: const Size(0, 30),
                                ),
                                child: Text(
                                  'Dismiss',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }

                        return Row(
                          children: [
                            Expanded(
                              child: DuoButton(
                                text: 'Follow Back',
                                icon: Icons.person_add_alt_1_rounded,
                                variant: DuoButtonVariant.primary,
                                height: 42,
                                isFullWidth: true,
                                onPressed: () async {
                                  await FollowActionHelper.toggleFollowWithConfirm(
                                    context,
                                    myHandle: myHandle,
                                    targetHandle: handle,
                                    displayName: community.displayNameForHandle(handle),
                                  );
                                  state.markNotificationRead(notif.id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'You and ${community.displayNameForHandle(handle)} are now mutual Reading Buddies!',
                                        ),
                                        backgroundColor: state.activeThemePreset.successColor,
                                      ),
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 90,
                              child: DuoButton(
                                text: 'Remove',
                                variant: DuoButtonVariant.outline,
                                height: 42,
                                isFullWidth: true,
                                onPressed: () => state.removeNotification(notif.id),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessStatusPill({
    required IconData icon,
    required String label,
    required Color accent,
    required bool isDark,
  }) {
    final readable = _readableAccent(accent, isDark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: readable.withValues(alpha: isDark ? 0.22 : 0.14),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: readable.withValues(alpha: isDark ? 0.55 : 0.42),
          width: 1.4,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: readable),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: readable,
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.lowEnergy:
        return Icons.battery_alert_rounded;
      case NotificationType.energyRestored:
        return Icons.battery_charging_full_rounded;
      case NotificationType.streakExpiring:
        return Icons.local_fire_department_rounded;
      case NotificationType.streakLost:
        return Icons.nightlight_round;
      case NotificationType.streakRekindled:
        return Icons.whatshot_rounded;
      case NotificationType.readingGoalAchieved:
        return Icons.timer_rounded;
      case NotificationType.expeditionReady:
        return Icons.explore_rounded;
      case NotificationType.goldenKeyAwarded:
        return Icons.vpn_key_rounded;
      case NotificationType.marginaliaReflection:
        return Icons.edit_note_rounded;
      case NotificationType.literatureRecommendation:
        return Icons.auto_stories_rounded;
      case NotificationType.themeEquipped:
        return Icons.palette_rounded;
      case NotificationType.offlineWarning:
        return Icons.wifi_off_rounded;
      case NotificationType.leaderboardRankUp:
        return Icons.emoji_events_rounded;
      case NotificationType.legendaryChestReward:
        return Icons.card_giftcard_rounded;
      case NotificationType.newFollower:
        return Icons.person_add_alt_1_rounded;
    }
  }

  Color _accentForType(BuildContext context, NotificationType type) {
    final theme = Theme.of(context);
    switch (type) {
      case NotificationType.lowEnergy:
        return AppColors.energyRed;
      case NotificationType.energyRestored:
        return state.activeThemePreset.successColor;
      case NotificationType.streakExpiring:
      case NotificationType.streakRekindled:
      case NotificationType.offlineWarning:
        return AppColors.streakOrange;
      case NotificationType.streakLost:
        return const Color(0xFF9B5DE5);
      case NotificationType.readingGoalAchieved:
      case NotificationType.goldenKeyAwarded:
      case NotificationType.leaderboardRankUp:
        return AppColors.antiqueGold;
      case NotificationType.legendaryChestReward:
        return const Color(0xFFFFB703);
      case NotificationType.themeEquipped:
      case NotificationType.expeditionReady:
      case NotificationType.literatureRecommendation:
      case NotificationType.newFollower:
        return theme.colorScheme.primary;
      case NotificationType.marginaliaReflection:
        return theme.colorScheme.secondary;
    }
  }

  Widget _buildDuolingoIconBadge({
    required IconData icon,
    required Color badgeColor,
    required bool isUnread,
    required bool isDark,
  }) {
    final fill = isUnread
        ? badgeColor
        : badgeColor.withValues(alpha: isDark ? 0.24 : 0.16);
    final fg = isUnread
        ? AppThemePreset.contrastOn(badgeColor)
        : _readableAccent(badgeColor, isDark);
    final lip = isUnread
        ? _darken(badgeColor, 0.36)
        : (isDark
            ? Colors.black.withValues(alpha: 0.35)
            : badgeColor.withValues(alpha: 0.28));

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUnread
              ? Colors.white.withValues(alpha: isDark ? 0.22 : 0.38)
              : badgeColor.withValues(alpha: isDark ? 0.45 : 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: lip,
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Icon(icon, color: fg, size: 21),
    );
  }

  void _showLegendaryChestDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1F1C14) : const Color(0xFFFFFBF0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: const BorderSide(color: Color(0xFFFFB703), width: 2.0),
          ),
          contentPadding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFE066), Color(0xFFFFB703), Color(0xFFD4A338)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFB703).withValues(alpha: 0.55),
                      blurRadius: 22,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  size: 40,
                  color: Color(0xFF1F1600),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Legendary Chest Opened!',
                textAlign: TextAlign.center,
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFFD4A338),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'All hail our Top 1% Leaderboard Champion! Your legendary rewards have been added to your account:',
                textAlign: TextAlign.center,
                style: AppTypography.bodySmall.copyWith(
                  fontSize: 12.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: 16),
              _rewardRow(ctx, Icons.favorite_rounded, AppColors.energyRed, '+5 Hearts (Energy)'),
              const SizedBox(height: 8),
              _rewardRow(ctx, Icons.diamond_rounded, AppColors.gemCyan, '+5,000 Gems'),
              const SizedBox(height: 8),
              _rewardRow(ctx, Icons.workspace_premium_rounded, const Color(0xFFFFB703),
                  'Title: Sovereign of the Realm'),
              const SizedBox(height: 8),
              _rewardRow(ctx, Icons.verified_rounded, AppColors.antiqueGold,
                  'Profile Badge: Top 1% Champion'),
              const SizedBox(height: 18),
              DuoButton(
                text: 'Awesome!',
                variant: DuoButtonVariant.gold,
                height: 46,
                isFullWidth: true,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _rewardRow(BuildContext context, IconData icon, Color color, String label) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chunky Duolingo-style 3D pill button for Notification header actions.
class _DuoHeaderPill extends StatelessWidget {
  final String label;
  final Color fillColor;
  final Color textColor;
  final Color borderColor;
  final Color shadowColor;
  final VoidCallback onTap;

  const _DuoHeaderPill({
    super.key,
    required this.label,
    required this.fillColor,
    required this.textColor,
    required this.borderColor,
    required this.shadowColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              offset: const Offset(0, 2.6),
              blurRadius: 0,
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w900,
            color: textColor,
          ),
        ),
      ),
    );
  }
}
