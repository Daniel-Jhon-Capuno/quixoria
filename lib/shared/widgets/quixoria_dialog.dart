import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/network_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import 'duo_button.dart';
import 'guide_dialog.dart';
import 'quixote_2d_engine.dart';
import 'quixote_avatar.dart';
import 'quixoria_wifi_indicator.dart';

/// Displays a sleek 2D Quixoria Wi-Fi slow-connection loading dialog while
/// re-checking signal stability before a shop purchase.
Future<NetworkQuality> _runSlowInternetCheckingOverlay(
  BuildContext context,
  AppState state,
) async {
  BuildContext? dialogCtx;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.58),
    builder: (ctx) {
      dialogCtx = ctx;
      final theme = Theme.of(ctx);
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            key: const Key('slow_internet_loading_dialog'),
            width: MediaQuery.of(ctx).size.width.clamp(280.0, 360.0) - 36,
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: AppColors.antiqueGold.withValues(alpha: 0.85),
                width: 2.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const QuixoriaWifiIndicator(
                  size: 64,
                  mode: QuixoriaWifiMode.weak,
                  showMedallion: true,
                ),
                const SizedBox(height: 14),
                Text(
                  'Slow Internet Detected',
                  textAlign: TextAlign.center,
                  style: AppTypography.titleLarge.copyWith(
                    fontWeight: FontWeight.w900,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Checking your signal stability so your gems and purchases are safely saved...',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: const LinearProgressIndicator(
                    minHeight: 5,
                    color: AppColors.antiqueGold,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  await Future.delayed(const Duration(milliseconds: 650));
  final latestQuality =
      await NetworkMonitorService.instance.checkConnectionQuality(strict: true);
  final latency = NetworkMonitorService.instance.lastLatencyMs;

  if (dialogCtx != null && dialogCtx!.mounted && Navigator.of(dialogCtx!).canPop()) {
    Navigator.of(dialogCtx!).pop();
  }
  state.updateNetworkStatus(latestQuality, latencyMs: latency);
  return latestQuality;
}

/// Pop-up explaining that a Shop transaction could not be completed because of
/// a slow/unstable internet signal (protecting the user's gems from failing to save).
Future<void> showSlowInternetPaymentFailedDialog({
  required BuildContext context,
  required AppState state,
  String? itemName,
}) {
  HapticService.instance.error();
  SoundService.instance.play(Sfx.wrong);
  return showQuixoriaDialog<void>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final bg = theme.colorScheme.surface;
      final textPrimary = theme.colorScheme.onSurface;
      final textMuted = theme.colorScheme.onSurfaceVariant;

      return Center(
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.85,
            ),
            child: SingleChildScrollView(
              child: Container(
                key: const Key('payment_unsuccessful_slow_dialog'),
                width: MediaQuery.of(ctx).size.width.clamp(290.0, 390.0) - 36,
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.streakOrange, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.streakOrange.withValues(alpha: 0.28),
                      offset: const Offset(0, 4),
                      blurRadius: 0,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.38),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: const [
                        QuixoteAvatar(
                          size: 104,
                          mood: QuixoteMood.sad,
                          poseOverride: Quixote2DPose.idle,
                          interactive: true,
                          showShadow: false,
                        ),
                        Positioned(
                          right: -10,
                          top: -4,
                          child: QuixoriaWifiIndicator(
                            size: 42,
                            mode: QuixoriaWifiMode.weak,
                            showMedallion: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.streakOrange.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.streakOrange.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        'SLOW INTERNET CONNECTION',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.streakOrange,
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Payment Unsuccessful',
                      textAlign: TextAlign.center,
                      style: AppTypography.displaySmall.copyWith(
                        fontSize: 22,
                        color: textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      itemName != null
                          ? 'Payment for "$itemName" was unsuccessful due to slow internet. Your gems may not be saved properly on a weak signal — please wait for stronger Wi-Fi or data and try again.'
                          : 'Payment unsuccessful due to slow internet connection. Your gems and purchases may not be saved safely right now — please wait for a stronger signal and try again.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        color: textMuted,
                        height: 1.42,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: DuoButton(
                            text: 'Close',
                            variant: DuoButtonVariant.outline,
                            height: 46,
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DuoButton(
                            text: 'Retry Signal',
                            icon: Icons.refresh_rounded,
                            variant: DuoButtonVariant.gold,
                            height: 46,
                            onPressed: () async {
                              Navigator.of(ctx).pop();
                              final q = await NetworkMonitorService.instance
                                  .checkConnectionQuality(strict: true);
                              if (!context.mounted) return;
                              state.updateNetworkStatus(
                                q,
                                latencyMs: NetworkMonitorService.instance.lastLatencyMs,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    q == NetworkQuality.strong
                                        ? 'Strong signal restored! You may now complete your purchase.'
                                        : (q == NetworkQuality.slow
                                            ? 'Connection is still slow — please try again when signal improves.'
                                            : 'You are currently offline. Please check Wi-Fi or mobile data.'),
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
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
      );
    },
  );
}

/// Verifies strong, active internet connectivity before any Shop or Wardrobe transaction.
/// - Blocks immediately when Offline (`Internet Connection Required`).
/// - Shows a 2D Quixoria Wi-Fi slow-connection loading indicator when Slow, re-verifies,
///   and pops up `Payment Unsuccessful` due to slow internet if the signal remains weak.
Future<bool> ensureOnlineForTransaction(
  BuildContext context,
  AppState state, {
  String actionLabel = 'This transaction',
}) async {
  NetworkQuality quality = state.isOnline ? state.networkQuality : NetworkQuality.offline;

  // If currently marked slow, show the 2D Wi-Fi slow-connection loading indicator first!
  if (quality == NetworkQuality.slow) {
    quality = await _runSlowInternetCheckingOverlay(context, state);
    if (!context.mounted) return false;
  } else if (quality == NetworkQuality.strong) {
    // Live strict probe to catch freshly dropped or degraded signal
    quality = await NetworkMonitorService.instance
        .checkConnectionQuality(strict: true);
    if (!context.mounted) return false;
    state.updateNetworkStatus(
      quality,
      latencyMs: NetworkMonitorService.instance.lastLatencyMs,
    );
    if (quality == NetworkQuality.slow) {
      // Show the slow-internet loading check so the user visibly knows why it failed
      quality = await _runSlowInternetCheckingOverlay(context, state);
      if (!context.mounted) return false;
    }
  }

  if (quality == NetworkQuality.offline) {
    HapticService.instance.error();
    SoundService.instance.play(Sfx.wrong);
    await GuideDialog.show<void>(
      context: context,
      title: 'Internet Connection Required',
      message:
          '$actionLabel cannot be processed while offline. Please connect to Wi-Fi or mobile data so your purchase is safely synced to your account.',
      primaryButtonText: 'Retry Connection',
      mood: QuixoteMood.sad,
      onPrimaryPressed: () async {
        final q = await NetworkMonitorService.instance
            .checkConnectionQuality(strict: true);
        if (!context.mounted) return;
        state.updateNetworkStatus(
          q,
          latencyMs: NetworkMonitorService.instance.lastLatencyMs,
        );
        if (q != NetworkQuality.strong) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                q == NetworkQuality.slow
                    ? 'Signal is still very slow — wait for stronger Wi-Fi or data.'
                    : 'Still offline — please enable Wi-Fi or mobile data and try again.',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
    );
    return false;
  }

  if (quality == NetworkQuality.slow) {
    await showSlowInternetPaymentFailedDialog(
      context: context,
      state: state,
      itemName: actionLabel,
    );
    return false;
  }

  return true;
}

/// Displays any dialog with a fluid spring-scale + gentle upward glide + fade
/// animation so dialogs enter briskly and exit cleanly without snapping.
Future<T?> showQuixoriaDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dialog',
    barrierColor: Colors.black.withValues(alpha: 0.62),
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (ctx, _, _) => builder(ctx),
    transitionBuilder: (ctx, anim, _, child) {
      final scaleCurve = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      final slideCurve = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutQuart,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: anim,
          curve: Curves.easeOut,
          reverseCurve: Curves.easeIn,
        ),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(slideCurve),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.90, end: 1.0).animate(scaleCurve),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Animated purchase confirmation prompt before buying any Shop item,
/// Gems pack, Guild Pass, Theme, Book, Frame, Banner, Title, or Avatar Icon.
Future<bool> showPurchaseConfirmDialog({
  required BuildContext context,
  required String itemName,
  required String priceLabel,
  required IconData icon,
  String? description,
  Color accentColor = AppColors.antiqueGold,
}) async {
  final result = await showQuixoriaDialog<bool>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final bg = theme.colorScheme.surface;
      final textPrimary = theme.colorScheme.onSurface;
      final textMuted = theme.colorScheme.onSurfaceVariant;

      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: MediaQuery.of(ctx).size.width.clamp(290.0, 390.0) - 36,
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: accentColor, width: 2.2),
              boxShadow: [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.3),
                  offset: const Offset(0, 4),
                  blurRadius: 0,
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.38),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: 0.16),
                    border: Border.all(color: accentColor.withValues(alpha: 0.55), width: 2.0),
                  ),
                  child: Icon(icon, color: accentColor, size: 30),
                ),
                const SizedBox(height: 14),
                Text(
                  'Confirm Purchase',
                  textAlign: TextAlign.center,
                  style: AppTypography.titleLarge.copyWith(
                    color: textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Would you like to unlock "$itemName" for $priceLabel?',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMedium.copyWith(color: textMuted),
                ),
                if (description != null && description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySmall.copyWith(color: textMuted),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: DuoButton(
                        text: 'Cancel',
                        variant: DuoButtonVariant.outline,
                        height: 46,
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DuoButton(
                        text: 'Buy Now',
                        icon: Icons.shopping_bag_rounded,
                        variant: DuoButtonVariant.gold,
                        height: 46,
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result == true;
}

/// Animated celebratory confirmation popup for Shop purchases (Gems,
/// Caballero Guild Pass, Themes, Books, Cosmetics, and Energy).
Future<void> showPurchaseCelebrationDialog({
  required BuildContext context,
  required String title,
  required String subtitle,
  required IconData icon,
  Color accentColor = AppColors.antiqueGold,
  String buttonText = 'Awesome!',
  bool showMascot = false,
}) {
  return showQuixoriaDialog<void>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final bg = theme.colorScheme.surface;
      final textPrimary = theme.colorScheme.onSurface;
      final textMuted = theme.colorScheme.onSurfaceVariant;

      return Center(
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.85,
            ),
            child: SingleChildScrollView(
              child: Container(
                width: MediaQuery.of(ctx).size.width.clamp(290.0, 390.0) - 36,
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: accentColor, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.35),
                      offset: const Offset(0, 4.5),
                      blurRadius: 0,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showMascot)
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          const QuixoteAvatar(
                            size: 112,
                            mood: QuixoteMood.triumphant,
                            poseOverride: Quixote2DPose.celebration,
                            interactive: true,
                            showShadow: false,
                          ),
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  accentColor,
                                  Color.alphaBlend(
                                    Colors.black.withValues(alpha: 0.22),
                                    accentColor,
                                  ),
                                ],
                              ),
                              border: Border.all(color: bg, width: 2.5),
                            ),
                            child: Icon(icon, color: Colors.white, size: 18),
                          ),
                        ],
                      )
                    else
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              accentColor,
                              Color.alphaBlend(Colors.black.withValues(alpha: 0.25), accentColor),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withValues(alpha: 0.42),
                              blurRadius: 18,
                            ),
                          ],
                        ),
                        child: Icon(icon, color: Colors.white, size: 36),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTypography.displaySmall.copyWith(
                        color: textPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        color: textMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    DuoButton(
                      text: buttonText,
                      variant: DuoButtonVariant.gold,
                      height: 48,
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
