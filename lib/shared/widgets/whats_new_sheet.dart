import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/state/app_state.dart';
import 'blur_dissolve_transition.dart';
import 'duo_button.dart';
import 'quixote_2d_engine.dart';
import 'quixote_avatar.dart';

class _WhatsNewFeature {
  final IconData icon;
  final Color color;
  final String title;
  final String description;

  const _WhatsNewFeature({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });
}

/// Sleek "What's New" update sheet shown automatically once after an app update,
/// and also accessible anytime from Settings.
class WhatsNewSheet extends StatelessWidget {
  const WhatsNewSheet({super.key});

  static const List<_WhatsNewFeature> _features = [
    _WhatsNewFeature(
      icon: Icons.mark_chat_read_rounded,
      color: Color(0xFF1CB0F6),
      title: 'Upgraded Messaging, Feed Filter & Follow Scholar',
      description:
          'Instant input clearing with Sending / offline Not Sent indicators, long-press Unsend, bottom-anchored chats with tap-to-view timestamps, Global/Following feed filter inside All Users, cleaner username-only cards, auto-clearing unread red dots, non-overlapping online indicators, and smarter Follow Scholar filtering.',
    ),
    _WhatsNewFeature(
      icon: Icons.edit_note_rounded,
      color: Color(0xFF27AE60),
      title: 'Offline Reading Notebook & Auto Cloud Sync',
      description:
          'Your Notes, Word Bank, and Quote Cards now stay unlocked even without internet, save locally right away, and sync automatically once you reconnect.',
    ),
    _WhatsNewFeature(
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFFF8F00),
      title: 'Alive 2D Campfire Parley & Book-Authentic Emotions',
      description:
          'Every Campfire Parley companion now comes alive with expressive cel-shaded Duolingo 2D faces, natural blinking, firelight glow, character-authentic emotion ranges tailored to their book, pointed speech bubbles, and chunky 3D pressable buttons.',
    ),
    _WhatsNewFeature(
      icon: Icons.zoom_in_rounded,
      color: Color(0xFF9333EA),
      title: 'Up-Close Studio in Don Quixote\'s Wardrobe',
      description:
          'Tap "Up Close" inside Don Quixote\'s Wardrobe to expand the showcase stage full-size and inspect all 7 facial reactions, 7 animation clips, tap zones, and 2.5D head tilt up close.',
    ),
    _WhatsNewFeature(
      icon: Icons.notifications_active_rounded,
      color: Color(0xFF1CB0F6),
      title: 'High-Contrast Duolingo Notifications & Smooth Motion',
      description:
          'Redesigned the Notifications center and floating banners for crystal-clear readability across every Dark Mode theme, paired with silky fluid transitions throughout Quixoria.',
    ),
    _WhatsNewFeature(
      icon: Icons.quiz_rounded,
      color: Color(0xFF58CC02),
      title: 'Clean Duolingo-Style Quizzes & Challenges',
      description:
          'Big expressive Don Quixote asking inside a speech bubble, chunky 3D pressable buttons (with smart 2×2 grids for short answers), hot-streak cheer intermissions, and end-of-lesson mistake review rounds across every quiz & challenge.',
    ),
    _WhatsNewFeature(
      icon: Icons.storefront_rounded,
      color: AppColors.gemCyan,
      title: 'Reorganized Shop & Owned-at-Bottom Sections',
      description:
          'Gems & Pass now flows cleanly from Daily Chest → Caballero Pass → Gem Treasury Packs → separated Utilities & Power-Ups. Already-owned items across every Shop tab move neatly to the bottom.',
    ),
    _WhatsNewFeature(
      icon: Icons.local_fire_department_rounded,
      color: AppColors.streakOrange,
      title: 'Streamlined Quest Tab & Top-Bar Streak Board',
      description:
          'Removed redundant Continue and Current Expedition cards, added collapsible Unit Guidebook & Zone dropdowns, and moved your Streak Board into a top-drop drawer from the top-bar flame icon.',
    ),
    _WhatsNewFeature(
      icon: Icons.military_tech_rounded,
      color: AppColors.antiqueGold,
      title: '2D Achievement Medals & Minimal Profile',
      description:
          'Tap any 2D Achievement Medal in the sleek 4-column showcase to view its details, alongside clean collapsible sections for Reading Buddies, Trophies, and Stats.',
    ),
    _WhatsNewFeature(
      icon: Icons.forum_rounded,
      color: Color(0xFF1CB0F6),
      title: 'Private Direct Messages for Mutual Followers',
      description:
          'Toggle Private Messages inside Community → Following to chat 1-on-1 with mutual reading friends, complete with quick friend switching and Android back-gesture navigation.',
    ),
    _WhatsNewFeature(
      icon: Icons.card_giftcard_rounded,
      color: Color(0xFF9B5DE5),
      title: 'Cartoony 2D-3D Chests & Polish Fixes',
      description:
          'Bouncy 2D-3D reward chests with shiny reward tokens, refined dark-mode contrast on Snowy & Pink themes, compact-screen layout fixes, and hardened offline gem safety.',
    ),
  ];

  static Future<void> show(BuildContext context, {bool markSeenOnClose = true}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle: QuixoriaMotion.modalSheetStyle,
      builder: (_) => const WhatsNewSheet(),
    );
    if (markSeenOnClose && context.mounted) {
      context.read<AppState>().markWhatsNewSeen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.84,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: theme.dividerColor.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),

            // Hero Header Banner
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.primary.withValues(alpha: 0.8),
                      AppColors.antiqueGold.withValues(alpha: 0.9),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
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
                              color: Colors.black.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.antiqueGold.withValues(alpha: 0.7),
                              ),
                            ),
                            child: const Text(
                              'WHAT\'S NEW • v${AppState.currentAppVersion}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.antiqueGold,
                                fontWeight: FontWeight.w900,
                                fontSize: 10.5,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'The Realm Has Evolved!',
                                style: AppTypography.displaySmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 22,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Here is everything freshly forged in your latest Quixoria update.',
                                style: AppTypography.bodySmall.copyWith(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const QuixoteAvatar(
                          size: 74,
                          mood: QuixoteMood.triumphant,
                          poseOverride: Quixote2DPose.celebration,
                          interactive: true,
                          showShadow: false,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Feature Highlights List
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                itemCount: _features.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final item = _features[idx];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color ?? theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : theme.dividerColor.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: item.color.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(item.icon, color: item.color, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: AppTypography.titleSmall.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.description,
                                style: AppTypography.bodySmall.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                                  height: 1.35,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: DuoButton(
                text: 'Enter the Realm',
                icon: Icons.explore_rounded,
                variant: DuoButtonVariant.primary,
                onPressed: () {
                  HapticService.instance.medium();
                  context.read<AppState>().markWhatsNewSeen();
                  Navigator.of(context).pop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
