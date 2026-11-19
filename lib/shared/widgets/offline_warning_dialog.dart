import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/network_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import 'duo_button.dart';
import 'quixote_2d_engine.dart';
import 'quixote_avatar.dart';
import 'quixoria_wifi_indicator.dart';

/// Distinguishes between a complete loss of connectivity vs a very slow / unstable signal.
enum NetworkIssueType {
  noInternet,
  slowInternet,
}

/// Modal prompt shown from the main screen or locked flows when the user has
/// either **No Internet Connection** or a **Very Slow Internet Connection**.
///
/// Clearly explains what is locked if they press "Proceed Offline" (Shop, other
/// tabs, and all answering/quizzes are locked; only Quest reading remains open),
/// and lets them tap Retry to test for a proper strong signal using our smooth
/// 2D Quixoria Wi-Fi animation.
class OfflineWarningDialog extends StatefulWidget {
  final NetworkIssueType issueType;
  final int? latencyMs;
  final VoidCallback? onDismiss;
  final VoidCallback? onGoOnline;

  const OfflineWarningDialog({
    super.key,
    this.issueType = NetworkIssueType.noInternet,
    this.latencyMs,
    this.onDismiss,
    this.onGoOnline,
  });

  static bool _isShowing = false;
  static bool get isShowing => _isShowing;

  static Future<T?> show<T>(
    BuildContext context, {
    NetworkIssueType issueType = NetworkIssueType.noInternet,
    int? latencyMs,
  }) async {
    if (_isShowing) return null;
    _isShowing = true;
    try {
      SoundService.instance.play(Sfx.dialog);
      return await showDialog<T>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: 0.62),
        builder: (ctx) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: OfflineWarningDialog(
              issueType: issueType,
              latencyMs: latencyMs,
              onDismiss: () {
                Provider.of<AppState>(ctx, listen: false).enterProceedOfflineMode();
                if (Navigator.of(ctx).canPop()) {
                  Navigator.of(ctx).pop();
                }
              },
              onGoOnline: () {
                Provider.of<AppState>(ctx, listen: false).clearOfflineRestriction();
                if (Navigator.of(ctx).canPop()) {
                  Navigator.of(ctx).pop();
                }
              },
            ),
          ),
        ),
      );
    } finally {
      _isShowing = false;
    }
  }

  @override
  State<OfflineWarningDialog> createState() => _OfflineWarningDialogState();
}

class _OfflineWarningDialogState extends State<OfflineWarningDialog> {
  StreamSubscription<NetworkStatusSnapshot>? _statusSub;
  bool _isCheckingNetwork = false;
  bool _connectionRestored = false;
  bool _hasDismissed = false;
  String? _retryMessage;
  late NetworkIssueType _currentIssue;
  int? _currentLatencyMs;

  @override
  void initState() {
    super.initState();
    _currentIssue = widget.issueType;
    _currentLatencyMs = widget.latencyMs;

    _statusSub = NetworkMonitorService.instance.onStatusChanged.listen((snap) {
      if (!mounted) return;
      if (snap.isStrong) {
        _handleAutoDismissOnConnected(snap.latencyMs);
      } else if (snap.isOffline && _currentIssue != NetworkIssueType.noInternet) {
        setState(() {
          _currentIssue = NetworkIssueType.noInternet;
          _currentLatencyMs = null;
        });
      } else if (snap.isSlow) {
        setState(() {
          _currentLatencyMs = snap.latencyMs;
        });
      }
    });
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    super.dispose();
  }

  void _handleAutoDismissOnConnected([int? latencyMs]) {
    if (_hasDismissed) return;
    _hasDismissed = true;
    setState(() {
      _connectionRestored = true;
      _retryMessage = null;
    });
    HapticService.instance.medium();
    SoundService.instance.play(Sfx.reward);
    Future.delayed(const Duration(milliseconds: 520), () {
      if (!mounted) return;
      final appState = Provider.of<AppState>(context, listen: false);
      appState.updateNetworkStatus(NetworkQuality.strong, latencyMs: latencyMs);
      appState.clearOfflineRestriction();
      if (widget.onGoOnline != null) {
        widget.onGoOnline!();
      } else if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    });
  }

  Future<void> _manualRetry() async {
    HapticService.instance.light();
    SoundService.instance.play(Sfx.tap);
    setState(() {
      _isCheckingNetwork = true;
      _retryMessage = null;
    });

    final quality = await NetworkMonitorService.instance
        .checkConnectionQuality(strict: true);
    if (!mounted) return;

    final latency = NetworkMonitorService.instance.lastLatencyMs;
    final appState = Provider.of<AppState>(context, listen: false);
    appState.updateNetworkStatus(quality, latencyMs: latency);

    setState(() {
      _isCheckingNetwork = false;
      _currentLatencyMs = latency;
    });

    if (quality == NetworkQuality.strong) {
      _handleAutoDismissOnConnected(latency);
    } else if (quality == NetworkQuality.slow) {
      HapticService.instance.error();
      SoundService.instance.play(Sfx.wrong);
      setState(() {
        _currentIssue = NetworkIssueType.slowInternet;
        _retryMessage = latency != null
            ? 'Signal is still very slow (${(latency / 1000).toStringAsFixed(1)}s). Move to stronger Wi-Fi or proceed offline.'
            : 'Signal is still weak or unstable. Wait for stronger Wi-Fi or proceed offline.';
      });
    } else {
      HapticService.instance.error();
      SoundService.instance.play(Sfx.wrong);
      setState(() {
        _currentIssue = NetworkIssueType.noInternet;
        _retryMessage =
            'Still offline. Please check your Wi-Fi or mobile data settings and retry.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = theme.cardTheme.color ??
        (isDark ? const Color(0xFF1E2620) : const Color(0xFFFDFBF7));
    final screenHeight = MediaQuery.of(context).size.height;
    final isSlow = _currentIssue == NetworkIssueType.slowInternet;

    final wifiMode = _connectionRestored
        ? QuixoriaWifiMode.restored
        : (_isCheckingNetwork
            ? QuixoriaWifiMode.connecting
            : (isSlow ? QuixoriaWifiMode.weak : QuixoriaWifiMode.offline));

    final accentColor = _connectionRestored
        ? AppColors.successGreen
        : (isSlow ? AppColors.streakOrange : AppColors.vermillion);

    return Container(
      constraints: BoxConstraints(
        maxWidth: 440,
        maxHeight: screenHeight * 0.86,
      ),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: _connectionRestored
              ? AppColors.successGreen
              : AppColors.antiqueGold.withValues(alpha: 0.65),
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Real-time Connection Restored Banner
          if (_connectionRestored)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              decoration: const BoxDecoration(
                color: AppColors.successGreen,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.wifi_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Strong Signal Restored! Resuming Adventure...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Header with Sad Don Quixote + 2D Quixoria Wi-Fi Signal Beacon
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    QuixoteAvatar(
                      size: 68,
                      mood: _connectionRestored
                          ? QuixoteMood.triumphant
                          : QuixoteMood.sad,
                      poseOverride: _connectionRestored
                          ? Quixote2DPose.jump
                          : Quixote2DPose.idle,
                      interactive: true,
                      showShadow: false,
                    ),
                    Positioned(
                      right: -8,
                      bottom: -4,
                      child: QuixoriaWifiIndicator(
                        size: 36,
                        mode: wifiMode,
                        showMedallion: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.55),
                            width: 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSlow
                                  ? Icons.network_check_rounded
                                  : Icons.wifi_off_rounded,
                              color: accentColor,
                              size: 13,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                isSlow ? 'SLOW INTERNET' : 'OFFLINE MODE',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelSmall.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.6,
                                  fontSize: 9.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isSlow
                            ? 'Very Slow Internet Connection'
                            : 'No Realm Wi-Fi Detected',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                          fontSize: 15.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
            child: Text(
              isSlow
                  ? 'Your Wi-Fi or mobile data is very slow or unstable${_currentLatencyMs != null ? ' (${(_currentLatencyMs! / 1000).toStringAsFixed(1)}s response)' : ''}. Choose Retry to check for a stronger signal, or proceed in Reading-Only Offline Mode.'
                  : 'No internet connection was detected. Choose Retry to check for Wi-Fi or mobile data, or proceed in Reading-Only Offline Mode (Shop, tabs, and answering stay locked).',
              style: AppTypography.bodySmall.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
                height: 1.4,
              ),
            ),
          ),

          if (_isCheckingNetwork)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.antiqueGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.antiqueGold.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    const QuixoriaWifiIndicator(
                      size: 30,
                      mode: QuixoriaWifiMode.connecting,
                      showMedallion: true,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Scanning for a strong Wi-Fi or mobile data signal...',
                        style: AppTypography.bodySmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_retryMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: accentColor.withValues(alpha: 0.45)),
                ),
                child: Text(
                  _retryMessage!,
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ),
            ),

          Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.3)),

          // Scrollable list of locked vs open features
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isSlow
                        ? 'PROTECTED ON SLOW INTERNET:'
                        : 'LOCKED UNTIL ONLINE AGAIN:',
                    style: AppTypography.labelSmall.copyWith(
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.bold,
                      color: AppColors.vermillion,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildBulletItem(
                    icon: Icons.storefront_rounded,
                    iconColor: AppColors.goldenKey,
                    title: 'Shop, Library, Feed & Profile Locked',
                    desc: isSlow
                        ? 'Transactions and social tabs are paused on very slow data so your gems and passes are never lost.'
                        : 'Bazaar transactions, Library, Feed, and Profile remain locked with Sad Don Quixote until online.',
                    theme: theme,
                  ),
                  _buildBulletItem(
                    icon: Icons.quiz_outlined,
                    iconColor: AppColors.energyRed,
                    title: 'Quizzes Locked (Reading Only)',
                    desc:
                        'All answering portions, recall quizzes, boss duels, and challenges are locked until a strong signal returns.',
                    theme: theme,
                  ),
                  _buildBulletItem(
                    icon: Icons.diamond_outlined,
                    iconColor: AppColors.gemCyan,
                    title: 'No Gem Bounties or Level Coins',
                    desc:
                        'Completing reading chapters offline will not award gems until reconnected to the realm.',
                    theme: theme,
                  ),
                  _buildBulletItem(
                    icon: Icons.local_fire_department_outlined,
                    iconColor: AppColors.streakOrange,
                    title: 'Daily Streak Progression Paused',
                    desc:
                        'Thy campfire streak counter and cloud leaderboard sync will resume once signal returns.',
                    theme: theme,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.successGreen.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.successGreen.withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_stories_rounded,
                              color: AppColors.successGreen,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'OPEN IF YOU PROCEED:',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.successGreen,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.6,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '• Quest Chapter Reading stays open so you can continue reading unlocked story chapters.\n'
                          '• Reading Notebook (Notes, Word Bank & Quote Cards) stays accessible offline and auto-syncs once online!\n'
                          '• Background monitoring keeps checking and will notify you the moment a strong signal returns!',
                          style: AppTypography.bodySmall.copyWith(
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.82),
                            height: 1.45,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Divider(height: 1, color: theme.dividerColor.withValues(alpha: 0.3)),

          // Bottom Action Buttons: Proceed Offline & Retry Signal
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('offline_dialog_proceed_btn'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                      side: BorderSide(color: theme.dividerColor.withValues(alpha: 0.6)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    onPressed: _isCheckingNetwork
                        ? null
                        : (widget.onDismiss ??
                            () {
                              Provider.of<AppState>(context, listen: false)
                                  .enterProceedOfflineMode();
                              Navigator.of(context).pop();
                            }),
                    child: const Text(
                      'Proceed Offline',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DuoButton(
                    key: const Key('offline_dialog_retry_btn'),
                    text: _isCheckingNetwork
                        ? 'Checking...'
                        : (isSlow ? 'Retry Signal' : 'Retry Wi-Fi'),
                    icon: _isCheckingNetwork
                        ? Icons.wifi_find_rounded
                        : Icons.refresh_rounded,
                    onPressed: _isCheckingNetwork ? null : _manualRetry,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBulletItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String desc,
    required ThemeData theme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: AppTypography.bodySmall.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Prompt displayed automatically whenever the user started or proceeded offline
/// and background monitoring detects that a strong Wi-Fi / mobile data signal
/// has returned — inviting the player to restart Quixoria to resume full play.
class ConnectionRestoredDialog extends StatelessWidget {
  final VoidCallback onRestart;
  final VoidCallback? onLater;

  const ConnectionRestoredDialog({
    super.key,
    required this.onRestart,
    this.onLater,
  });

  static bool _isShowing = false;
  static bool get isShowing => _isShowing;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onRestart,
  }) async {
    if (_isShowing) return;
    _isShowing = true;
    try {
      HapticService.instance.heavy();
      SoundService.instance.play(Sfx.reward);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: 0.62),
        builder: (ctx) => BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConnectionRestoredDialog(
              onRestart: () {
                if (Navigator.of(ctx).canPop()) {
                  Navigator.of(ctx).pop();
                }
                onRestart();
              },
              onLater: () {
                Provider.of<AppState>(ctx, listen: false)
                    .markConnectionRestoredPrompted();
                if (Navigator.of(ctx).canPop()) {
                  Navigator.of(ctx).pop();
                }
              },
            ),
          ),
        ),
      );
    } finally {
      _isShowing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = theme.cardTheme.color ??
        (isDark ? const Color(0xFF19241D) : const Color(0xFFFDFBF7));

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 400,
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.successGreen, width: 2.0),
          boxShadow: [
            BoxShadow(
              color: AppColors.successGreen.withValues(alpha: 0.25),
              offset: const Offset(0, 4),
              blurRadius: 0,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.36),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: const [
                QuixoteAvatar(
                  size: 112,
                  mood: QuixoteMood.triumphant,
                  poseOverride: Quixote2DPose.celebration,
                  interactive: true,
                  showShadow: false,
                ),
                Positioned(
                  right: -10,
                  top: -4,
                  child: QuixoriaWifiIndicator(
                    size: 46,
                    mode: QuixoriaWifiMode.restored,
                    showMedallion: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.successGreen.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.successGreen.withValues(alpha: 0.55),
                ),
              ),
              child: Text(
                'STRONG SIGNAL DETECTED',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.successGreen,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                  fontSize: 10,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Your Connection Is Back!',
              textAlign: TextAlign.center,
              style: AppTypography.displaySmall.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your Wi-Fi or mobile signal has returned to full strength. Please restart the game to sync your realm and enjoy or continue all your quests, quizzes, and Bazaar features!',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.42,
              ),
            ),
            const SizedBox(height: 20),
            DuoButton(
              key: const Key('connection_restored_restart_btn'),
              text: 'Restart Quixoria',
              icon: Icons.restart_alt_rounded,
              variant: DuoButtonVariant.gold,
              height: 48,
              onPressed: onRestart,
            ),
            if (onLater != null) ...[
              const SizedBox(height: 8),
              TextButton(
                key: const Key('connection_restored_later_btn'),
                onPressed: onLater,
                child: Text(
                  'Continue Without Restarting',
                  style: AppTypography.labelMedium.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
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
}
