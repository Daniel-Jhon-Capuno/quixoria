import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/difficulty_quiz_engine.dart';
import 'duo_button.dart';
import 'quixoria_dialog.dart';

/// Reward token styles rendered in Duolingo-style 2D-with-3D-depth shading.
enum DuoRewardKind {
  gems,
  xp,
  heart,
  key,
  freeze,
}

/// Data item for a single bouncy 3D-shaded 2D reward token popping out of a chest.
class DuoChestRewardItem {
  final DuoRewardKind kind;
  final String amountText;
  final String label;

  const DuoChestRewardItem({
    required this.kind,
    required this.amountText,
    required this.label,
  });
}

/// Interactive cartoony 2D-with-3D-depth Duolingo-style Treasure Chest with 3
/// friendly rarities and bouncy 3D-shaded pop-out reward tokens!
class AnimatedRewardChest extends StatefulWidget {
  final QuizRewardOutcome outcome;
  final bool isOpened;
  final bool awardsGoldenKey;
  final void Function(Offset? origin) onOpenChest;

  const AnimatedRewardChest({
    super.key,
    required this.outcome,
    required this.isOpened,
    this.awardsGoldenKey = false,
    required this.onOpenChest,
  });

  @override
  State<AnimatedRewardChest> createState() => _AnimatedRewardChestState();
}

class _AnimatedRewardChestState extends State<AnimatedRewardChest>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _openController;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _openController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    );
    if (widget.isOpened) {
      _openController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedRewardChest oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpened && !oldWidget.isOpened) {
      _openController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    _openController.dispose();
    super.dispose();
  }

  Color get _primaryColor {
    switch (widget.outcome.chestRarity) {
      case ChestRarity.common:
        return const Color(0xFFE08A2E);
      case ChestRarity.rare:
        return const Color(0xFF1CB0F6);
      case ChestRarity.legendary:
        return const Color(0xFFA855F7);
    }
  }

  Color get _secondaryColor {
    switch (widget.outcome.chestRarity) {
      case ChestRarity.common:
        return const Color(0xFFB45309);
      case ChestRarity.rare:
        return const Color(0xFF0284C7);
      case ChestRarity.legendary:
        return const Color(0xFFF59E0B);
    }
  }

  String get _rarityLabel {
    switch (widget.outcome.chestRarity) {
      case ChestRarity.common:
        return 'COMMON CHEST';
      case ChestRarity.rare:
        return 'RARE CHEST';
      case ChestRarity.legendary:
        return 'LEGENDARY CHEST';
    }
  }

  String get _subtitle {
    if (widget.isOpened) {
      return 'Huzzah! Rewards added to your treasury & leaderboard!';
    }
    switch (widget.outcome.chestRarity) {
      case ChestRarity.common:
        return 'Nice work! Tap the chest to pop open your treasure!';
      case ChestRarity.rare:
        return 'Awesome accuracy! Tap to crack open your sapphire chest!';
      case ChestRarity.legendary:
        return '100% FLAWLESS! Tap to pop open the Royal Legendary Chest!';
    }
  }

  List<DuoChestRewardItem> get _rewardItems {
    return [
      DuoChestRewardItem(
        kind: DuoRewardKind.gems,
        amountText: '+${widget.outcome.gemsEarned}',
        label: 'Gems',
      ),
      DuoChestRewardItem(
        kind: DuoRewardKind.xp,
        amountText: '+${widget.outcome.leaderboardXpEarned}',
        label: 'XP',
      ),
      if (widget.outcome.bonusHearts > 0)
        DuoChestRewardItem(
          kind: DuoRewardKind.heart,
          amountText: '+${widget.outcome.bonusHearts}',
          label: widget.outcome.bonusHearts > 1 ? 'Hearts' : 'Heart',
        ),
      if (widget.awardsGoldenKey)
        const DuoChestRewardItem(
          kind: DuoRewardKind.key,
          amountText: '+1',
          label: 'Gold Key',
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = _primaryColor;
    final secondary = _secondaryColor;
    final rewards = _rewardItems;

    return Builder(
      builder: (boxCtx) => GestureDetector(
        onTap: widget.isOpened
            ? null
            : () {
                final renderBox = boxCtx.findRenderObject() as RenderBox?;
                final origin = renderBox != null && renderBox.hasSize
                    ? renderBox.localToGlobal(renderBox.size.center(Offset.zero))
                    : null;
                widget.onOpenChest(origin);
              },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            children: [
              // Rarity Pill (Clean gradient — no heavy yellow box outline)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [primary, secondary]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  _rarityLabel,
                  style: AppTypography.labelSmall.copyWith(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Cartoony 2D-with-3D-Depth Animated Treasure Chest
              AnimatedBuilder(
                animation: Listenable.merge([_idleController, _openController]),
                builder: (context, _) {
                  final idleT = _idleController.value;
                  final openT = _openController.value;
                  final curvedOpen = Curves.easeOutBack.transform(openT.clamp(0.0, 1.0));

                  return SizedBox(
                    height: 158,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Soft rotating sunburst glow when open
                        if (widget.isOpened)
                          Transform.rotate(
                            angle: idleT * math.pi * 2,
                            child: CustomPaint(
                              size: const Size(168, 168),
                              painter: _SunburstGlowPainter(
                                color: primary,
                                opacity: (0.42 * openT).clamp(0.0, 0.42),
                              ),
                            ),
                          ),
                        // Cartoony 3D-shaded 2D Treasure Chest
                        DuoCartoonyChestWidget(
                          size: 144,
                          rarity: widget.outcome.chestRarity,
                          isOpened: widget.isOpened,
                          externalIdlePhase: idleT,
                          externalOpenProgress: widget.isOpened
                              ? curvedOpen.clamp(0.0, 1.15)
                              : 0.0,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),

              Text(
                _subtitle,
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.82),
                ),
              ),
              const SizedBox(height: 16),

              if (!widget.isOpened)
                DuoButton(
                  text: 'TAP TO OPEN $_rarityLabel',
                  icon: Icons.key_rounded,
                  variant: DuoButtonVariant.gold,
                  height: 50,
                  onPressed: () {
                    final renderBox = boxCtx.findRenderObject() as RenderBox?;
                    final origin = renderBox != null && renderBox.hasSize
                        ? renderBox.localToGlobal(renderBox.size.center(Offset.zero))
                        : null;
                    widget.onOpenChest(origin);
                  },
                )
              else
                AnimatedBuilder(
                  animation: _openController,
                  builder: (context, _) {
                    return Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (int i = 0; i < rewards.length; i++)
                          _AnimatedPopRewardCard(
                            item: rewards[i],
                            progress: ((_openController.value - (i * 0.12)) / 0.65)
                                .clamp(0.0, 1.0),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Standalone animated Duolingo-style cartoony 2D-with-3D-depth Treasure Chest.
/// Can be embedded anywhere (Daily Reading Chest card, Milestone Chest, Quiz Reward).
class DuoCartoonyChestWidget extends StatefulWidget {
  final double size;
  final ChestRarity rarity;
  final bool isOpened;
  final double? externalIdlePhase;
  final double? externalOpenProgress;

  const DuoCartoonyChestWidget({
    super.key,
    this.size = 120,
    this.rarity = ChestRarity.common,
    this.isOpened = false,
    this.externalIdlePhase,
    this.externalOpenProgress,
  });

  @override
  State<DuoCartoonyChestWidget> createState() => _DuoCartoonyChestWidgetState();
}

class _DuoCartoonyChestWidgetState extends State<DuoCartoonyChestWidget>
    with SingleTickerProviderStateMixin {
  AnimationController? _ownController;

  @override
  void initState() {
    super.initState();
    if (widget.externalIdlePhase == null) {
      _ownController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1700),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget paintChest(double idlePhase, double openProg) {
      final isWiggling = !widget.isOpened && idlePhase < 0.36;
      final hop = isWiggling
          ? -math.sin((idlePhase / 0.36) * math.pi) * (widget.size * 0.055)
          : 0.0;
      final tilt = isWiggling
          ? math.sin(idlePhase * math.pi * 11) * 0.065
          : 0.0;
      final squashX = isWiggling
          ? 1.0 + math.sin((idlePhase / 0.36) * math.pi) * 0.04
          : (widget.isOpened ? 1.0 + math.sin(idlePhase * math.pi * 2) * 0.015 : 1.0);
      final squashY = isWiggling
          ? 1.0 - math.sin((idlePhase / 0.36) * math.pi) * 0.035
          : 1.0;

      return SizedBox(
        width: widget.size,
        height: widget.size * 0.92,
        child: Transform.translate(
          offset: Offset(0, hop),
          child: Transform.rotate(
            angle: tilt,
            child: Transform.scale(
              scaleX: squashX,
              scaleY: squashY,
              child: CustomPaint(
                size: Size(widget.size, widget.size * 0.92),
                painter: _DuoCartoony3DChestPainter(
                  rarity: widget.rarity,
                  openProgress: openProg,
                  shimmerPhase: idlePhase,
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (widget.externalIdlePhase != null) {
      return paintChest(
        widget.externalIdlePhase!,
        widget.externalOpenProgress ?? (widget.isOpened ? 1.0 : 0.0),
      );
    }

    return AnimatedBuilder(
      animation: _ownController!,
      builder: (context, _) => paintChest(
        _ownController!.value,
        widget.isOpened ? 1.0 : 0.0,
      ),
    );
  }
}

/// Reusable celebratory modal popup for Daily Reading Chest & Treasure openings,
/// showcasing the open cartoony 2D-3D chest + bouncing 3D-shaded reward tokens!
Future<void> showChestRewardPopup({
  required BuildContext context,
  required String title,
  required String subtitle,
  required List<DuoChestRewardItem> rewards,
  ChestRarity rarity = ChestRarity.legendary,
  String buttonText = 'Collect Treasure!',
}) {
  return showQuixoriaDialog<void>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final isDark = theme.brightness == Brightness.dark;
      return Center(
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.86,
            ),
            child: SingleChildScrollView(
              child: Container(
                key: const Key('duo_chest_reward_popup'),
                width: MediaQuery.of(ctx).size.width.clamp(300.0, 400.0) - 32,
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.22),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DuoCartoonyChestWidget(
                      size: 132,
                      rarity: rarity,
                      isOpened: true,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: AppTypography.displaySmall.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final r in rewards)
                          _AnimatedPopRewardCard(item: r, progress: 1.0),
                      ],
                    ),
                    const SizedBox(height: 22),
                    DuoButton(
                      text: buttonText,
                      icon: Icons.auto_awesome_rounded,
                      variant: DuoButtonVariant.gold,
                      height: 50,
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

class _AnimatedPopRewardCard extends StatelessWidget {
  final DuoChestRewardItem item;
  final double progress;

  const _AnimatedPopRewardCard({
    required this.item,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final curved = Curves.easeOutBack.transform(progress.clamp(0.0, 1.0));
    final accent = _accentFor(item.kind);
    final lip = Color.alphaBlend(Colors.black.withValues(alpha: 0.24), accent);

    return Opacity(
      opacity: progress.clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(0, (1.0 - curved) * 24),
        child: Transform.scale(
          scale: 0.55 + 0.45 * curved,
          child: Container(
            constraints: const BoxConstraints(minWidth: 96),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            decoration: BoxDecoration(
              color: isDark
                  ? Color.alphaBlend(accent.withValues(alpha: 0.16), theme.colorScheme.surface)
                  : Color.alphaBlend(accent.withValues(alpha: 0.10), Colors.white),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: accent.withValues(alpha: 0.48),
                width: 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: lip.withValues(alpha: isDark ? 0.45 : 0.32),
                  offset: const Offset(0, 3.5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Duo3DRewardToken(kind: item.kind, size: 42),
                const SizedBox(height: 6),
                Text(
                  item.amountText,
                  style: AppTypography.titleLarge.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : accent,
                    height: 1.05,
                  ),
                ),
                Text(
                  item.label,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Color _accentFor(DuoRewardKind kind) {
    switch (kind) {
      case DuoRewardKind.gems:
        return AppColors.gemCyan;
      case DuoRewardKind.xp:
        return const Color(0xFFF59E0B);
      case DuoRewardKind.heart:
        return AppColors.energyRed;
      case DuoRewardKind.key:
        return const Color(0xFFEAB308);
      case DuoRewardKind.freeze:
        return const Color(0xFF38BDF8);
    }
  }
}

/// Custom-painted 2D cartoony 3D-shaded reward token (Faceted Cyan Gem, Beveled
/// Gold XP Star Coin, Plump Ruby Heart, Jeweled Golden Key, Frost Ice Crystal).
class Duo3DRewardToken extends StatelessWidget {
  final DuoRewardKind kind;
  final double size;

  const Duo3DRewardToken({
    super.key,
    required this.kind,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size.square(size),
        painter: _Duo3DRewardTokenPainter(kind: kind),
      ),
    );
  }
}

class _Duo3DRewardTokenPainter extends CustomPainter {
  final DuoRewardKind kind;

  const _Duo3DRewardTokenPainter({required this.kind});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final cy = h * 0.5;

    // Soft floating drop shadow underneath every 3D token
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.91), width: w * 0.56, height: h * 0.14),
      Paint()..color = Colors.black.withValues(alpha: 0.16),
    );

    switch (kind) {
      case DuoRewardKind.gems:
        _paintFacetedGem(canvas, w, h, cx);
        break;
      case DuoRewardKind.xp:
        _paint3DStarCoin(canvas, w, h, cx, cy);
        break;
      case DuoRewardKind.heart:
        _paint3DHeart(canvas, w, h, cx);
        break;
      case DuoRewardKind.key:
        _paint3DGoldKey(canvas, w, h, cx, cy);
        break;
      case DuoRewardKind.freeze:
        _paint3DFrostCrystal(canvas, w, h, cx, cy);
        break;
    }
  }

  void _paintFacetedGem(Canvas canvas, double w, double h, double cx) {
    // 3D cartoony Duolingo cyan diamond (top table + beveled sides + deep underside)
    final topY = h * 0.12;
    final shoulderY = h * 0.36;
    final tipY = h * 0.85;
    final leftX = w * 0.10;
    final rightX = w * 0.90;
    final topLeftX = w * 0.27;
    final topRightX = w * 0.73;

    // Deep lower right shadow facet
    canvas.drawPath(
      Path()
        ..moveTo(cx, shoulderY)
        ..lineTo(rightX, shoulderY)
        ..lineTo(cx, tipY)
        ..close(),
      Paint()..color = const Color(0xFF0077B6),
    );
    // Lower left bright body facet
    canvas.drawPath(
      Path()
        ..moveTo(leftX, shoulderY)
        ..lineTo(cx, shoulderY)
        ..lineTo(cx, tipY)
        ..close(),
      Paint()..color = const Color(0xFF00B4D8),
    );
    // Lower center bevel facet
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.33, shoulderY)
        ..lineTo(w * 0.67, shoulderY)
        ..lineTo(cx, tipY)
        ..close(),
      Paint()..color = const Color(0xFF1EC8F5),
    );
    // Crown left facet
    canvas.drawPath(
      Path()
        ..moveTo(leftX, shoulderY)
        ..lineTo(topLeftX, topY)
        ..lineTo(w * 0.36, shoulderY)
        ..close(),
      Paint()..color = const Color(0xFF90E0EF),
    );
    // Crown right facet
    canvas.drawPath(
      Path()
        ..moveTo(rightX, shoulderY)
        ..lineTo(topRightX, topY)
        ..lineTo(w * 0.64, shoulderY)
        ..close(),
      Paint()..color = const Color(0xFF48CAE4),
    );
    // Bright top table crown
    canvas.drawPath(
      Path()
        ..moveTo(topLeftX, topY)
        ..lineTo(topRightX, topY)
        ..lineTo(w * 0.64, shoulderY)
        ..lineTo(w * 0.36, shoulderY)
        ..close(),
      Paint()..color = const Color(0xFFCAF0F8),
    );
    // Crisp specular gleam dot
    canvas.drawCircle(
      Offset(w * 0.39, h * 0.23),
      w * 0.055,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  void _paint3DStarCoin(Canvas canvas, double w, double h, double cx, double cy) {
    final r = w * 0.39;
    // Extruded gold edge thickness
    canvas.drawCircle(
      Offset(cx, cy + h * 0.06),
      r,
      Paint()..color = const Color(0xFFB45309),
    );
    // Outer bright bevel ring
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF3B0), Color(0xFFFFC800), Color(0xFFD97706)],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );
    // Inner recessed face
    canvas.drawCircle(
      Offset(cx, cy),
      r * 0.76,
      Paint()..color = const Color(0xFFF59E0B),
    );
    // Plump 5-point 3D embossed star
    final star = _starPath(Offset(cx, cy + 0.5), r * 0.56, r * 0.28);
    canvas.drawPath(
      star.shift(const Offset(0, 1.8)),
      Paint()..color = const Color(0xFFB45309),
    );
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFF7CC));
  }

  void _paint3DHeart(Canvas canvas, double w, double h, double cx) {
    Path heartPath(double dy) {
      return Path()
        ..moveTo(cx, h * 0.80 + dy)
        ..cubicTo(w * 0.08, h * 0.56 + dy, w * 0.10, h * 0.18 + dy, cx, h * 0.30 + dy)
        ..cubicTo(w * 0.90, h * 0.18 + dy, w * 0.92, h * 0.56 + dy, cx, h * 0.80 + dy)
        ..close();
    }

    // 3D depth lip
    canvas.drawPath(heartPath(h * 0.06), Paint()..color = const Color(0xFF991B1B));
    // Volumetric ruby body
    canvas.drawPath(
      heartPath(0),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF7A85), Color(0xFFEF4444), Color(0xFFB91C1C)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    // Plump cartoon specular oval
    canvas.save();
    canvas.translate(w * 0.32, h * 0.33);
    canvas.rotate(-0.45);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.16, height: h * 0.09),
      Paint()..color = Colors.white.withValues(alpha: 0.65),
    );
    canvas.restore();
  }

  void _paint3DGoldKey(Canvas canvas, double w, double h, double cx, double cy) {
    final headCenter = Offset(w * 0.34, cy - h * 0.02);
    final headR = w * 0.22;
    final darkGold = Paint()..color = const Color(0xFFB45309);
    final brightGold = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFF3B0), Color(0xFFFFC800), Color(0xFFD97706)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    // 3D depth shaft & head
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.44, cy - h * 0.03, w * 0.44, h * 0.14),
        const Radius.circular(6),
      ),
      darkGold,
    );
    canvas.drawCircle(Offset(headCenter.dx, headCenter.dy + 3), headR, darkGold);

    // Front shaft + teeth
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.44, cy - h * 0.08, w * 0.44, h * 0.13),
        const Radius.circular(6),
      ),
      brightGold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.66, cy + h * 0.03, w * 0.08, h * 0.14),
        const Radius.circular(3),
      ),
      brightGold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.78, cy + h * 0.03, w * 0.08, h * 0.17),
        const Radius.circular(3),
      ),
      brightGold,
    );
    // Front key head + ruby gem center
    canvas.drawCircle(headCenter, headR, brightGold);
    canvas.drawCircle(headCenter, headR * 0.45, Paint()..color = const Color(0xFFEF4444));
    canvas.drawCircle(
      Offset(headCenter.dx - 2, headCenter.dy - 2),
      headR * 0.16,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );
  }

  void _paint3DFrostCrystal(Canvas canvas, double w, double h, double cx, double cy) {
    final hex = Path();
    final r = w * 0.38;
    for (int i = 0; i < 6; i++) {
      final a = -math.pi / 2 + i * math.pi / 3;
      final pt = Offset(cx + math.cos(a) * r, cy + math.sin(a) * r);
      if (i == 0) {
        hex.moveTo(pt.dx, pt.dy);
      } else {
        hex.lineTo(pt.dx, pt.dy);
      }
    }
    hex.close();

    canvas.drawPath(hex.shift(const Offset(0, 3)), Paint()..color = const Color(0xFF0369A1));
    canvas.drawPath(
      hex,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE0F2FE), Color(0xFF38BDF8), Color(0xFF0284C7)],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );
    // Inner frost cross
    final frostPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, cy - r * 0.55), Offset(cx, cy + r * 0.55), frostPaint);
    canvas.drawLine(Offset(cx - r * 0.48, cy - r * 0.28), Offset(cx + r * 0.48, cy + r * 0.28), frostPaint);
    canvas.drawLine(Offset(cx + r * 0.48, cy - r * 0.28), Offset(cx - r * 0.48, cy + r * 0.28), frostPaint);
  }

  Path _starPath(Offset c, double outerR, double innerR) {
    final p = Path();
    for (int i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? outerR : innerR;
      final pt = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    return p;
  }

  @override
  bool shouldRepaint(covariant _Duo3DRewardTokenPainter oldDelegate) =>
      oldDelegate.kind != kind;
}

/// Duolingo-inspired cartoony 2D-with-3D-depth Treasure Chest painter:
/// lineless volumetric cel-shading, curved barrel lid, chunky beveled golden
/// corner bands, cute keyhole shield, and glowing golden treasure interior.
class _DuoCartoony3DChestPainter extends CustomPainter {
  final ChestRarity rarity;
  final double openProgress;
  final double shimmerPhase;

  const _DuoCartoony3DChestPainter({
    required this.rarity,
    required this.openProgress,
    required this.shimmerPhase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final open = openProgress.clamp(0.0, 1.0);

    // Friendly cartoony volumetric color palettes (lineless Duolingo cel-shading!)
    late final Color woodFront;
    late final Color woodLight;
    late final Color woodShadow;
    late final Color goldMain;
    late final Color goldHighlight;
    late final Color goldShadow;
    late final Color gemAccent;

    switch (rarity) {
      case ChestRarity.common:
        woodFront = const Color(0xFFB86B32);
        woodLight = const Color(0xFFD98A48);
        woodShadow = const Color(0xFF7D4118);
        goldMain = const Color(0xFFFFC800);
        goldHighlight = const Color(0xFFFFF2A6);
        goldShadow = const Color(0xFFD48806);
        gemAccent = const Color(0xFF1CB0F6);
        break;
      case ChestRarity.rare:
        woodFront = const Color(0xFF1E78C8);
        woodLight = const Color(0xFF4CA8F5);
        woodShadow = const Color(0xFF134B85);
        goldMain = const Color(0xFFFFCF33);
        goldHighlight = const Color(0xFFFFF5BA);
        goldShadow = const Color(0xFFC98A12);
        gemAccent = const Color(0xFF67E8F9);
        break;
      case ChestRarity.legendary:
        woodFront = const Color(0xFF8B2FC9);
        woodLight = const Color(0xFFB967F2);
        woodShadow = const Color(0xFF561882);
        goldMain = const Color(0xFFFFD43B);
        goldHighlight = const Color(0xFFFFF7C2);
        goldShadow = const Color(0xFFD97706);
        gemAccent = const Color(0xFFFF5C8A);
        break;
    }

    // 1. Soft elliptical ground contact shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.90),
        width: w * (0.78 - 0.04 * open),
        height: h * 0.14,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.18),
    );

    // 2. Radiant golden treasure light beam bursting out when chest opens
    if (open > 0.05) {
      final beamPath = Path()
        ..moveTo(w * 0.22, h * 0.50)
        ..lineTo(w * 0.04, h * (0.12 - 0.08 * open))
        ..lineTo(w * 0.96, h * (0.12 - 0.08 * open))
        ..lineTo(w * 0.78, h * 0.50)
        ..close();
      canvas.drawPath(
        beamPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              const Color(0xFFFFE066).withValues(alpha: 0.80 * open),
              const Color(0xFFFFF6B8).withValues(alpha: 0.35 * open),
              const Color(0xFFFFF6B8).withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, 0, w, h * 0.55)),
      );
    }

    // 3. Open Lid Tilted Back (drawn behind the glowing treasure pile!)
    final lidLift = open * h * 0.22;
    final lidRect = Rect.fromLTWH(
      w * 0.12,
      h * 0.21 - lidLift,
      w * 0.76,
      h * (0.31 - open * 0.06),
    );

    if (open > 0.05) {
      // Dark underside rim of the raised lid (gives authentic 3D depth)
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(lidRect.left + w * 0.02, lidRect.bottom - h * 0.07, lidRect.width - w * 0.04, h * 0.11),
          bottomLeft: Radius.circular(w * 0.08),
          bottomRight: Radius.circular(w * 0.08),
        ),
        Paint()..color = woodShadow,
      );
    }

    // 4. Lower Chest Body (3/4 rounded cartoony wooden barrel base)
    final bodyRect = Rect.fromLTWH(w * 0.15, h * 0.48, w * 0.70, h * 0.38);
    final bodyRRect = RRect.fromRectAndCorners(
      bodyRect,
      topLeft: Radius.circular(w * 0.04),
      topRight: Radius.circular(w * 0.04),
      bottomLeft: Radius.circular(w * 0.11),
      bottomRight: Radius.circular(w * 0.11),
    );

    // 3D base extrusion lip underneath chest body
    canvas.drawRRect(
      bodyRRect.shift(Offset(0, h * 0.035)),
      Paint()..color = woodShadow,
    );

    // Volumetric wood front gradient
    canvas.drawRRect(
      bodyRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [woodLight, woodFront, woodShadow],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(bodyRect),
    );

    // Subtle recessed plank divider grooves on front body
    final plankPaint = Paint()
      ..color = woodShadow.withValues(alpha: 0.42)
      ..strokeWidth = math.max(1.4, w * 0.015)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(bodyRect.left + w * 0.04, bodyRect.top + bodyRect.height * 0.42),
      Offset(bodyRect.right - w * 0.04, bodyRect.top + bodyRect.height * 0.42),
      plankPaint,
    );
    canvas.drawLine(
      Offset(bodyRect.left + w * 0.04, bodyRect.top + bodyRect.height * 0.72),
      Offset(bodyRect.right - w * 0.04, bodyRect.top + bodyRect.height * 0.72),
      plankPaint,
    );

    // 5. Golden Interior Treasure Pile (visible when open!)
    if (open > 0.04) {
      final cavityRect = Rect.fromLTWH(
        bodyRect.left + w * 0.04,
        bodyRect.top - h * 0.03,
        bodyRect.width - w * 0.08,
        h * 0.12,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(cavityRect, Radius.circular(w * 0.04)),
        Paint()..color = const Color(0xFF422006),
      );
      // Glowing gold coins & cyan gems peeking out of the open chest!
      final coinOffsets = [
        Offset(cx - w * 0.18, bodyRect.top + h * 0.01),
        Offset(cx - w * 0.07, bodyRect.top - h * 0.02),
        Offset(cx + w * 0.06, bodyRect.top - h * 0.025),
        Offset(cx + w * 0.17, bodyRect.top + h * 0.01),
      ];
      for (int i = 0; i < coinOffsets.length; i++) {
        canvas.drawCircle(
          coinOffsets[i],
          w * (i == 1 || i == 2 ? 0.075 : 0.062) * open,
          Paint()..color = i == 2 ? gemAccent : goldMain,
        );
        canvas.drawCircle(
          Offset(coinOffsets[i].dx - w * 0.018, coinOffsets[i].dy - h * 0.015),
          w * 0.022 * open,
          Paint()..color = Colors.white.withValues(alpha: 0.75),
        );
      }
    }

    // 6. Chunky Golden Vertical Straps & Bottom Trim on Body
    final strapW = w * 0.095;
    for (final sx in [bodyRect.left + w * 0.06, bodyRect.right - w * 0.06 - strapW]) {
      final sRect = Rect.fromLTWH(sx, bodyRect.top, strapW, bodyRect.height + h * 0.025);
      canvas.drawRRect(
        RRect.fromRectAndRadius(sRect, Radius.circular(w * 0.025)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [goldHighlight, goldMain, goldShadow],
          ).createShader(sRect),
      );
      // Cute brass rivet dots
      for (final ry in [bodyRect.top + bodyRect.height * 0.25, bodyRect.top + bodyRect.height * 0.75]) {
        canvas.drawCircle(
          Offset(sx + strapW * 0.5, ry),
          w * 0.018,
          Paint()..color = goldShadow,
        );
      }
    }

    // Golden Horizontal Base Rim
    final baseRim = Rect.fromLTWH(
      bodyRect.left - w * 0.015,
      bodyRect.bottom - h * 0.055,
      bodyRect.width + w * 0.03,
      h * 0.075,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(baseRim, Radius.circular(w * 0.04)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [goldHighlight, goldMain, goldShadow],
        ).createShader(baseRim),
    );

    // 7. Curved Arched Barrel Lid (3D-shaded cartoony dome!)
    final lidRRect = RRect.fromRectAndCorners(
      lidRect,
      topLeft: Radius.circular(w * 0.19),
      topRight: Radius.circular(w * 0.19),
      bottomLeft: Radius.circular(w * 0.045),
      bottomRight: Radius.circular(w * 0.045),
    );

    // Under-lid cast shadow onto body when closed
    if (open < 0.7) {
      canvas.drawRRect(
        lidRRect.shift(Offset(0, h * 0.045)),
        Paint()..color = woodShadow.withValues(alpha: 0.45 * (1.0 - open)),
      );
    }

    // Lid volumetric gradient
    canvas.drawRRect(
      lidRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [woodLight, woodFront, woodShadow],
          stops: const [0.0, 0.62, 1.0],
        ).createShader(lidRect),
    );

    // Glossy sunlit top highlight crescent across the arched barrel lid
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          lidRect.left + w * 0.08,
          lidRect.top + h * 0.035,
          lidRect.width - w * 0.16,
          h * 0.055,
        ),
        Radius.circular(w * 0.05),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );

    // Matching Golden Lid Straps
    for (final sx in [lidRect.left + w * 0.09, lidRect.right - w * 0.09 - strapW]) {
      final lsRect = Rect.fromLTWH(sx, lidRect.top, strapW, lidRect.height);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          lsRect,
          topLeft: Radius.circular(w * 0.04),
          topRight: Radius.circular(w * 0.04),
          bottomLeft: Radius.circular(w * 0.02),
          bottomRight: Radius.circular(w * 0.02),
        ),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [goldHighlight, goldMain, goldShadow],
          ).createShader(lsRect),
      );
    }

    // Golden Horizontal Lid Trim Band
    final lidLip = Rect.fromLTWH(
      lidRect.left - w * 0.01,
      lidRect.bottom - h * 0.065,
      lidRect.width + w * 0.02,
      h * 0.075,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lidLip, Radius.circular(w * 0.04)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [goldHighlight, goldMain, goldShadow],
        ).createShader(lidLip),
    );

    // 8. Cute Chunky 3D Golden Keyhole Shield Clasp (center-front)
    final claspW = w * 0.21;
    final claspH = h * 0.21;
    final claspRect = Rect.fromCenter(
      center: Offset(cx, bodyRect.top + h * 0.03 - lidLift * 0.22),
      width: claspW,
      height: claspH,
    );
    final claspRRect = RRect.fromRectAndCorners(
      claspRect,
      topLeft: Radius.circular(w * 0.05),
      topRight: Radius.circular(w * 0.05),
      bottomLeft: Radius.circular(w * 0.10),
      bottomRight: Radius.circular(w * 0.10),
    );

    // Clasp 3D drop lip
    canvas.drawRRect(
      claspRRect.shift(Offset(0, h * 0.025)),
      Paint()..color = goldShadow,
    );
    // Clasp beveled golden body
    canvas.drawRRect(
      claspRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [goldHighlight, goldMain, goldShadow],
        ).createShader(claspRect),
    );
    // Cute rounded keyhole OR glowing jewel inside clasp
    final lockCenter = Offset(claspRect.center.dx, claspRect.center.dy - h * 0.012);
    if (open > 0.4) {
      canvas.drawCircle(lockCenter, w * 0.042, Paint()..color = gemAccent);
      canvas.drawCircle(
        Offset(lockCenter.dx - w * 0.012, lockCenter.dy - h * 0.01),
        w * 0.015,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    } else {
      final keyDark = Paint()..color = const Color(0xFF4A2506);
      canvas.drawCircle(lockCenter, w * 0.028, keyDark);
      canvas.drawPath(
        Path()
          ..moveTo(lockCenter.dx - w * 0.015, lockCenter.dy + h * 0.01)
          ..lineTo(lockCenter.dx + w * 0.015, lockCenter.dy + h * 0.01)
          ..lineTo(lockCenter.dx + w * 0.024, lockCenter.dy + h * 0.062)
          ..lineTo(lockCenter.dx - w * 0.024, lockCenter.dy + h * 0.062)
          ..close(),
        keyDark,
      );
    }

    // 9. Twinkling 4-point cartoon sparkles dancing around the chest
    final sparkPulse = 0.55 + 0.45 * math.sin(shimmerPhase * math.pi * 2);
    _drawSparkle(
      canvas,
      Offset(w * 0.87, h * 0.22),
      w * 0.065 * sparkPulse,
      goldHighlight,
    );
    _drawSparkle(
      canvas,
      Offset(w * 0.13, h * 0.30),
      w * 0.052 * (1.2 - sparkPulse * 0.5),
      open > 0.3 ? gemAccent : goldMain,
    );
    if (open > 0.25) {
      _drawSparkle(
        canvas,
        Offset(cx, h * 0.08),
        w * 0.075 * open,
        const Color(0xFFFFF8D6),
      );
    }
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
    if (r <= 0.5) return;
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
  bool shouldRepaint(covariant _DuoCartoony3DChestPainter oldDelegate) {
    return oldDelegate.rarity != rarity ||
        oldDelegate.openProgress != openProgress ||
        oldDelegate.shimmerPhase != shimmerPhase;
  }
}

class _SunburstGlowPainter extends CustomPainter {
  final Color color;
  final double opacity;

  const _SunburstGlowPainter({required this.color, required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.01) return;
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = size.width * 0.5;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFE57F).withValues(alpha: opacity),
          color.withValues(alpha: opacity * 0.4),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    const rays = 10;
    for (int i = 0; i < rays; i++) {
      final a1 = (i * 2 * math.pi) / rays;
      final a2 = a1 + (math.pi / rays) * 0.72;
      final p = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + math.cos(a1) * radius, center.dy + math.sin(a1) * radius)
        ..lineTo(center.dx + math.cos(a2) * radius, center.dy + math.sin(a2) * radius)
        ..close();
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SunburstGlowPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.opacity != opacity;
}
