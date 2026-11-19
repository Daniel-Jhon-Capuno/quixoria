import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/network_service.dart';
import '../../core/services/sound_service.dart';
import 'duo_button.dart';
import 'quixote_2d_engine.dart';
import 'quixote_avatar.dart';

/// Visual animation mode for [QuixoriaWifiIndicator].
enum QuixoriaWifiMode {
  /// Weak / slow signal: warm gold-to-terracotta wave sweeping upward from the origin dot.
  weak,

  /// Actively scanning / verifying signal: luminous emerald-gold upward antenna scan.
  connecting,

  /// No internet connection: muted terracotta arcs with a heraldic diagonal slash & soft pulse.
  offline,

  /// Strong signal restored: radiant emerald-gold full arcs with celebratory ripple rings.
  restored,
}

/// Custom 2D vector Wi-Fi signal beacon styled to match Quixoria's La Mancha
/// terracotta, antique gold, and parchment aesthetic.
///
/// Animates smoothly from the bottom origin dot ("button point") upward through
/// 3 concentric antenna arcs with soft glowing light propagation and tiny
/// Quixoria diamond sparks.
class QuixoriaWifiIndicator extends StatefulWidget {
  final double size;
  final QuixoriaWifiMode mode;
  final bool showMedallion;

  const QuixoriaWifiIndicator({
    super.key,
    this.size = 56,
    this.mode = QuixoriaWifiMode.weak,
    this.showMedallion = true,
  });

  @override
  State<QuixoriaWifiIndicator> createState() => _QuixoriaWifiIndicatorState();
}

class _QuixoriaWifiIndicatorState extends State<QuixoriaWifiIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Duration get _cycleDuration {
    switch (widget.mode) {
      case QuixoriaWifiMode.weak:
        return const Duration(milliseconds: 1650);
      case QuixoriaWifiMode.connecting:
        return const Duration(milliseconds: 1200);
      case QuixoriaWifiMode.offline:
        return const Duration(milliseconds: 2200);
      case QuixoriaWifiMode.restored:
        return const Duration(milliseconds: 1500);
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _cycleDuration,
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant QuixoriaWifiIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode) {
      _controller.duration = _cycleDuration;
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _QuixoriaWifiPainter(
              progress: _controller.value,
              mode: widget.mode,
              showMedallion: widget.showMedallion,
              primaryColor: theme.colorScheme.primary,
              isDark: isDark,
            ),
          );
        },
      ),
    );
  }
}

class _QuixoriaWifiPainter extends CustomPainter {
  final double progress;
  final QuixoriaWifiMode mode;
  final bool showMedallion;
  final Color primaryColor;
  final bool isDark;

  const _QuixoriaWifiPainter({
    required this.progress,
    required this.mode,
    required this.showMedallion,
    required this.primaryColor,
    required this.isDark,
  });

  /// Smooth bell-curve wave intensity centered at [center] with half-width [spread].
  double _waveIntensity(double t, double center, double spread) {
    double dist = (t - center).abs();
    if (dist > 0.5) dist = 1.0 - dist;
    if (dist >= spread) return 0.0;
    final norm = 1.0 - (dist / spread);
    // Cubic ease for buttery glow rise and fall
    return norm * norm * (3.0 - 2.0 * norm);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.5, h * 0.5);
    final radius = math.min(w, h) * 0.5;

    // Theme-linked Quixoria colors
    late final Color activeGlow;
    late final Color activeCore;
    late final Color inactiveTrack;
    late final Color medallionBg;
    late final Color medallionRim;

    switch (mode) {
      case QuixoriaWifiMode.weak:
        activeGlow = AppColors.laManchaTerracotta;
        activeCore = const Color(0xFFFFC94D); // Warm La Mancha antique gold gleam
        inactiveTrack = (isDark ? const Color(0xFFF5E6D3) : AppColors.laManchaTerracotta)
            .withValues(alpha: isDark ? 0.20 : 0.22);
        medallionBg = isDark ? const Color(0xFF281D16) : const Color(0xFFFFF5E8);
        medallionRim = AppColors.antiqueGold;
        break;
      case QuixoriaWifiMode.connecting:
        activeGlow = primaryColor;
        activeCore = AppColors.antiqueGold;
        inactiveTrack = (isDark ? Colors.white : primaryColor)
            .withValues(alpha: isDark ? 0.18 : 0.20);
        medallionBg = isDark ? const Color(0xFF1A231E) : const Color(0xFFF6FBF6);
        medallionRim = AppColors.antiqueGold;
        break;
      case QuixoriaWifiMode.offline:
        activeGlow = AppColors.vermillion;
        activeCore = AppColors.laManchaTerracotta;
        inactiveTrack = (isDark ? Colors.white : const Color(0xFF4A251B))
            .withValues(alpha: isDark ? 0.16 : 0.18);
        medallionBg = isDark ? const Color(0xFF2A1918) : const Color(0xFFFFEFEA);
        medallionRim = AppColors.vermillion;
        break;
      case QuixoriaWifiMode.restored:
        activeGlow = AppColors.successGreen;
        activeCore = const Color(0xFFFFDF6B);
        inactiveTrack = AppColors.successGreen.withValues(alpha: 0.25);
        medallionBg = isDark ? const Color(0xFF16291D) : const Color(0xFFECFDF3);
        medallionRim = AppColors.successGreen;
        break;
    }

    // 1. Optional Quixoria heraldic medallion backdrop
    if (showMedallion) {
      final pulseScale = 0.94 + 0.06 * math.sin(progress * math.pi * 2);
      // Soft outer aura ring
      final auraPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            activeGlow.withValues(alpha: isDark ? 0.28 : 0.18),
            activeGlow.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.05 * pulseScale));
      canvas.drawCircle(center, radius * 1.02, auraPaint);

      // Medallion disc
      final bgPaint = Paint()..color = medallionBg;
      canvas.drawCircle(center, radius * 0.88, bgPaint);

      // Subtle inner parchment/gold rim
      final rimPaint = Paint()
        ..color = medallionRim.withValues(alpha: isDark ? 0.65 : 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.4, w * 0.036);
      canvas.drawCircle(center, radius * 0.86, rimPaint);

      // Inner dotted compass hair-ring
      final innerRim = Paint()
        ..color = AppColors.antiqueGold.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, w * 0.015);
      canvas.drawCircle(center, radius * 0.76, innerRim);
    }

    // Origin ("button point") positioned toward bottom-center of the medallion
    final origin = Offset(w * 0.5, h * (showMedallion ? 0.71 : 0.78));
    final unit = w * (showMedallion ? 0.68 : 0.90);

    // 2. Celebratory expanding chime ring when signal is restored
    if (mode == QuixoriaWifiMode.restored) {
      final rippleR = unit * (0.28 + 0.45 * progress);
      final rippleAlpha = (1.0 - progress).clamp(0.0, 1.0) * 0.42;
      final ripplePaint = Paint()
        ..color = activeGlow.withValues(alpha: rippleAlpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, unit * 0.045);
      canvas.drawCircle(Offset(w * 0.5, h * 0.52), rippleR, ripplePaint);
    }

    // Sweep angles for the 3 Wi-Fi antenna arcs (centered straight upward at -pi/2)
    const double arcSpan = math.pi * 0.56; // ~100 degrees sweeping fan
    const double startAngle = -math.pi * 0.5 - arcSpan * 0.5;

    final arcRadii = <double>[
      unit * 0.24, // Inner arc (1)
      unit * 0.41, // Middle arc (2)
      unit * 0.58, // Outer upper antenna arc (3)
    ];

    final strokeWidth = math.max(2.2, unit * 0.095);

    // Compute wave intensities sequentially from Bottom Dot -> Arc 1 -> Arc 2 -> Arc 3
    late final double dotGlow;
    late final List<double> arcGlows;

    switch (mode) {
      case QuixoriaWifiMode.weak:
      case QuixoriaWifiMode.connecting:
        // Smooth upward wave starting at the button point (0.10) climbing to upper arc (0.76)
        dotGlow = math.max(0.32, _waveIntensity(progress, 0.12, 0.26));
        arcGlows = [
          _waveIntensity(progress, 0.34, 0.28),
          _waveIntensity(progress, 0.56, 0.28),
          _waveIntensity(progress, 0.78, 0.28),
        ];
        break;
      case QuixoriaWifiMode.offline:
        final warnBreath = 0.5 + 0.5 * math.sin(progress * math.pi * 2);
        dotGlow = 0.45 + 0.35 * warnBreath;
        arcGlows = [0.22 * warnBreath, 0.10 * warnBreath, 0.05 * warnBreath];
        break;
      case QuixoriaWifiMode.restored:
        final shimmer = 0.72 + 0.28 * math.sin(progress * math.pi * 2);
        dotGlow = 1.0;
        arcGlows = [
          math.min(1.0, shimmer + 0.20),
          math.min(1.0, shimmer + 0.10),
          shimmer,
        ];
        break;
    }

    // 3. Draw the 3 concentric upward antenna arcs
    for (int i = 0; i < arcRadii.length; i++) {
      final r = arcRadii[i];
      final g = arcGlows[i].clamp(0.0, 1.0);
      final rect = Rect.fromCircle(center: origin, radius: r);

      // Base unlit track
      final trackPaint = Paint()
        ..color = inactiveTrack
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, arcSpan, false, trackPaint);

      if (g > 0.02) {
        // Outer luminous glow bloom
        final bloomPaint = Paint()
          ..color = activeGlow.withValues(alpha: g * 0.48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth * (1.75 + 0.35 * g)
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeWidth * 0.75);
        canvas.drawArc(rect, startAngle, arcSpan, false, bloomPaint);

        // Crisp 2D colored antenna arc
        final arcColor = Color.lerp(activeGlow, activeCore, g * 0.65)!;
        final litPaint = Paint()
          ..color = arcColor.withValues(alpha: 0.25 + 0.75 * g)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth * (0.95 + 0.10 * g)
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(rect, startAngle, arcSpan, false, litPaint);

        // Inner bright highlight filament (pure crisp 2D vector feel)
        if (g > 0.45 && mode != QuixoriaWifiMode.offline) {
          final filamentPaint = Paint()
            ..color = Colors.white.withValues(alpha: (g - 0.45) * 0.95)
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth * 0.28
            ..strokeCap = StrokeCap.round;
          canvas.drawArc(
            rect,
            startAngle + arcSpan * 0.18,
            arcSpan * 0.64,
            false,
            filamentPaint,
          );
        }
      }
    }

    // 4. Draw the bottom origin beacon dot ("button point")
    final dotRadius = unit * (0.078 + 0.018 * dotGlow);
    if (dotGlow > 0.1) {
      final dotHalo = Paint()
        ..shader = RadialGradient(
          colors: [
            activeCore.withValues(alpha: dotGlow * 0.75),
            activeGlow.withValues(alpha: dotGlow * 0.28),
            activeGlow.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: origin, radius: dotRadius * 2.8));
      canvas.drawCircle(origin, dotRadius * 2.8, dotHalo);
    }

    final dotPaint = Paint()
      ..color = Color.lerp(activeGlow, activeCore, dotGlow * 0.7)!;
    canvas.drawCircle(origin, dotRadius, dotPaint);

    // Tiny crisp white specular pinpoint on the bottom origin button
    canvas.drawCircle(
      Offset(origin.dx - dotRadius * 0.26, origin.dy - dotRadius * 0.26),
      dotRadius * 0.30,
      Paint()..color = Colors.white.withValues(alpha: 0.80 * dotGlow),
    );

    // 5. Quixoria 4-point heraldic sparkle accents near the upper crest when glowing
    if (mode != QuixoriaWifiMode.offline) {
      final topSparkle = arcGlows[2];
      if (topSparkle > 0.35) {
        final sparkSize = unit * 0.085 * topSparkle;
        _drawFourPointStar(
          canvas,
          Offset(origin.dx + unit * 0.36, origin.dy - unit * 0.54),
          sparkSize,
          activeCore.withValues(alpha: topSparkle * 0.9),
        );
        _drawFourPointStar(
          canvas,
          Offset(origin.dx - unit * 0.38, origin.dy - unit * 0.48),
          sparkSize * 0.72,
          activeGlow.withValues(alpha: topSparkle * 0.8),
        );
      }
    }

    // 6. Heraldic diagonal slash overlay when completely Offline
    if (mode == QuixoriaWifiMode.offline) {
      final slashStart = Offset(w * 0.27, h * 0.27);
      final slashEnd = Offset(w * 0.73, h * 0.73);
      // Backing stroke for crisp separation
      canvas.drawLine(
        slashStart,
        slashEnd,
        Paint()
          ..color = medallionBg
          ..strokeWidth = strokeWidth * 1.45
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        slashStart,
        slashEnd,
        Paint()
          ..color = AppColors.vermillion
          ..strokeWidth = strokeWidth * 0.85
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawFourPointStar(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _QuixoriaWifiPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.mode != mode ||
        oldDelegate.showMedallion != showMedallion ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.isDark != isDark;
  }
}

/// Floating non-blocking top overlay badge that appears whenever Wi-Fi/mobile
/// data slows down or becomes unstable, displaying the upward-glowing 2D
/// Quixoria Wi-Fi animation. Automatically hides once the signal recovers.
class WeakSignalFloatingIndicator extends StatelessWidget {
  final bool visible;
  final int? latencyMs;
  final VoidCallback? onTap;

  const WeakSignalFloatingIndicator({
    super.key,
    required this.visible,
    this.latencyMs,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        offset: visible ? Offset.zero : const Offset(0, -1.4),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 240),
          opacity: visible ? 1.0 : 0.0,
          child: SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 6, left: 16, right: 16),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const Key('weak_signal_floating_pill'),
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF261C15).withValues(alpha: 0.96)
                            : const Color(0xFFFFF8EE).withValues(alpha: 0.97),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: AppColors.antiqueGold.withValues(alpha: 0.85),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.laManchaTerracotta.withValues(alpha: 0.22),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const QuixoriaWifiIndicator(
                            size: 32,
                            mode: QuixoriaWifiMode.weak,
                            showMedallion: true,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Weak Signal',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.labelMedium.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: isDark
                                        ? const Color(0xFFFFD67A)
                                        : AppColors.laManchaTerracotta,
                                    fontSize: 11.5,
                                  ),
                                ),
                                Text(
                                  latencyMs != null
                                      ? 'Slow internet (${(latencyMs! / 1000).toStringAsFixed(1)}s)'
                                      : 'Slow or unstable connection...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySmall.copyWith(
                                    fontSize: 10,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen lock panel shown on locked tabs (Shop, Library, Notes, Feed,
/// Profile) whenever the player is offline or proceeded in offline reading-only
/// mode. Displays Sad Don Quixote + 2D Quixoria Wi-Fi animation + Retry action.
class OfflineFeatureLockScreen extends StatefulWidget {
  final String featureName;
  final bool isSlowSignal;
  final Future<bool> Function() onRetryConnection;
  final VoidCallback? onGoToReading;

  const OfflineFeatureLockScreen({
    super.key,
    required this.featureName,
    this.isSlowSignal = false,
    required this.onRetryConnection,
    this.onGoToReading,
  });

  @override
  State<OfflineFeatureLockScreen> createState() => _OfflineFeatureLockScreenState();
}

class _OfflineFeatureLockScreenState extends State<OfflineFeatureLockScreen> {
  bool _isChecking = false;
  String? _retryFeedback;

  Future<void> _handleRetry() async {
    if (_isChecking) return;
    HapticService.instance.light();
    SoundService.instance.play(Sfx.tap);
    setState(() {
      _isChecking = true;
      _retryFeedback = null;
    });
    final ok = await widget.onRetryConnection();
    if (!mounted) return;
    setState(() {
      _isChecking = false;
      if (!ok) {
        final q = NetworkMonitorService.instance.quality;
        _retryFeedback = q == NetworkQuality.slow
            ? 'Signal is still too slow — please wait for stronger Wi-Fi or data.'
            : 'Still no internet connection. Please check Wi-Fi or mobile data.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final wifiMode = _isChecking
        ? QuixoriaWifiMode.connecting
        : (widget.isSlowSignal ? QuixoriaWifiMode.weak : QuixoriaWifiMode.offline);

    return Scaffold(
      key: Key('offline_lock_screen_${widget.featureName.toLowerCase()}'),
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                decoration: BoxDecoration(
                  color: theme.cardTheme.color ?? theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: AppColors.antiqueGold.withValues(alpha: 0.65),
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Sad Don Quixote paired with our 2D animated Quixoria Wi-Fi badge
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        const QuixoteAvatar(
                          size: 130,
                          mood: QuixoteMood.sad,
                          poseOverride: Quixote2DPose.idle,
                          interactive: true,
                          showShadow: false,
                        ),
                        Positioned(
                          right: -10,
                          top: -4,
                          child: QuixoriaWifiIndicator(
                            size: 50,
                            mode: wifiMode,
                            showMedallion: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Status Pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: (widget.isSlowSignal
                                ? AppColors.streakOrange
                                : AppColors.vermillion)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: (widget.isSlowSignal
                                  ? AppColors.streakOrange
                                  : AppColors.vermillion)
                              .withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.isSlowSignal
                                ? Icons.network_check_rounded
                                : Icons.lock_outline_rounded,
                            size: 14,
                            color: widget.isSlowSignal
                                ? AppColors.streakOrange
                                : AppColors.vermillion,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${widget.featureName.toUpperCase()} LOCKED',
                            style: AppTypography.labelSmall.copyWith(
                              color: widget.isSlowSignal
                                  ? AppColors.streakOrange
                                  : AppColors.vermillion,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      widget.isSlowSignal
                          ? 'Slow Internet Connection'
                          : 'No Internet Connection',
                      textAlign: TextAlign.center,
                      style: AppTypography.displaySmall.copyWith(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),

                    Text(
                      widget.isSlowSignal
                          ? '${widget.featureName} is locked while your internet signal is too slow. Only Quest chapter reading is open until a strong connection returns.'
                          : '${widget.featureName} is locked without an internet connection. Only Quest chapter reading is available until you are back online.',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),

                    if (_retryFeedback != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.vermillion.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.vermillion.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Text(
                          _retryFeedback!,
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    DuoButton(
                      key: const Key('offline_lock_retry_btn'),
                      text: _isChecking ? 'Checking Signal...' : 'Retry Connection',
                      icon: _isChecking
                          ? Icons.wifi_find_rounded
                          : Icons.refresh_rounded,
                      variant: DuoButtonVariant.gold,
                      height: 48,
                      onPressed: _isChecking ? null : _handleRetry,
                    ),

                    if (widget.onGoToReading != null) ...[
                      const SizedBox(height: 10),
                      DuoButton(
                        key: const Key('offline_lock_go_quest_btn'),
                        text: 'Read Chapters in Quest',
                        icon: Icons.auto_stories_rounded,
                        variant: DuoButtonVariant.outline,
                        height: 46,
                        onPressed: widget.onGoToReading,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
