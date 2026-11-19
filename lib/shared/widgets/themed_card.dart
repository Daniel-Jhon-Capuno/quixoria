import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/state/app_state.dart';
import '../../models/app_theme_preset.dart';

/// A dynamic thematic container that completely transforms its geometry,
/// borders, rivets, and shadow styles based on the active [ThemeInterfaceStyle].
class ThemedCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final VoidCallback? onTap;
  final Color? customBackgroundColor;
  final bool showBattlementHeader;
  final String? battlementTitle;

  const ThemedCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.width,
    this.height,
    this.onTap,
    this.customBackgroundColor,
    this.showBattlementHeader = false,
    this.battlementTitle,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final style = state.activeThemePreset.interfaceStyle;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget content = child;

    // Optional Castellated Medieval Banner Header
    if (showBattlementHeader && battlementTitle != null) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildBattlementBanner(context, state.activeThemePreset, isDark),
          Padding(
            padding: padding ?? const EdgeInsets.all(16),
            child: child,
          ),
        ],
      );
    } else if (padding != null) {
      content = Padding(padding: padding!, child: child);
    }

    BoxDecoration decoration;
    double cornerRadius = 24;

    final cardBaseBg = customBackgroundColor ?? (theme.cardTheme.color ?? theme.colorScheme.surface);
    final softEdge = theme.dividerColor.withValues(alpha: isDark ? 0.22 : 0.30);

    // Clean, airy Duolingo-style cards free of heavy yellow/gold outline boxes
    switch (style) {
      case ThemeInterfaceStyle.cozy:
        cornerRadius = 26;
        break;
      case ThemeInterfaceStyle.snowy:
      case ThemeInterfaceStyle.forest:
      case ThemeInterfaceStyle.celestial:
      case ThemeInterfaceStyle.sakura:
      case ThemeInterfaceStyle.atlantis:
      case ThemeInterfaceStyle.classic:
      case ThemeInterfaceStyle.medieval:
      case ThemeInterfaceStyle.plague:
        cornerRadius = 24;
        break;
    }

    decoration = BoxDecoration(
      color: cardBaseBg,
      borderRadius: BorderRadius.circular(cornerRadius),
      border: Border.all(
        color: softEdge,
        width: 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );

    final cardTextColor = customBackgroundColor == null
        ? theme.colorScheme.onSurface
        : AppThemePreset.contrastOn(cardBaseBg);

    content = DefaultTextStyle.merge(
      style: TextStyle(color: cardTextColor),
      child: content,
    );

    Widget cardWidget = Container(
      width: width,
      height: height,
      margin: margin,
      decoration: decoration,
      child: Stack(
        children: [
          content,

          // Medieval Citadel: subtle non-blocking corner iron rivets
          if (style == ThemeInterfaceStyle.medieval) ...[
            _buildIronRivet(top: 5, left: 5),
            _buildIronRivet(top: 5, right: 5),
            _buildIronRivet(bottom: 5, left: 5),
            _buildIronRivet(bottom: 5, right: 5),
          ],

          // Plague Grimoire: subtle theme-matched corner glyph (non-blocking)
          if (style == ThemeInterfaceStyle.plague) ...[
            _buildAlchemicalGlyph(
              top: 5,
              right: 5,
              color: state.activeThemePreset
                  .effectiveAccent(isDarkMode: isDark)
                  .withValues(alpha: 0.65),
            ),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(cornerRadius),
        child: cardWidget,
      );
    }

    return cardWidget;
  }

  Widget _buildIronRivet({double? top, double? bottom, double? left, double? right}) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: IgnorePointer(
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Color(0xFFE8D4A2), Color(0xFF6B5838), Color(0xFF2E2415)],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 1.5,
                offset: const Offset(0.5, 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAlchemicalGlyph({double? top, double? right, required Color color}) {
    return Positioned(
      top: top,
      right: right,
      child: IgnorePointer(
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Icon(
            Icons.change_history_rounded,
            size: 10,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _buildBattlementBanner(BuildContext context, AppThemePreset preset, bool isDark) {
    final bannerColor = preset.effectivePrimary(isDarkMode: isDark);
    final bannerFg = AppThemePreset.contrastOn(bannerColor);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: bannerColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Row(
        children: [
          Icon(preset.icon, size: 16, color: bannerFg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              battlementTitle!.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                color: bannerFg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
