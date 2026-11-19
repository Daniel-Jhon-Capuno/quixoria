import 'package:flutter/material.dart';
import '../../app/theme/app_typography.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/sound_service.dart';

enum DuoButtonVariant {
  primary,
  gold,
  vermillion,
  blue,
  green,
  outline,
}

/// Authentic Duolingo-style tactile 3D button with chunky solid bottom extrusion,
/// crisp top specular highlight strip, smooth press-collapse physics, and
/// theme-aware high-contrast icon & typography styling.
class DuoButton extends StatefulWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onPressed;
  final DuoButtonVariant variant;
  final double? width;
  final double height;
  final bool isFullWidth;
  final bool isLoading;

  const DuoButton({
    super.key,
    required this.text,
    this.icon,
    this.onPressed,
    this.variant = DuoButtonVariant.primary,
    this.width,
    this.height = 54,
    this.isFullWidth = true,
    this.isLoading = false,
  });

  @override
  State<DuoButton> createState() => _DuoButtonState();
}

class _DuoButtonState extends State<DuoButton>
    with SingleTickerProviderStateMixin {
  bool _isPressed = false;

  bool get _isDisabled => widget.onPressed == null || widget.isLoading;

  void _handleTapDown(TapDownDetails _) {
    if (_isDisabled) return;
    HapticService.instance.light();
    SoundService.instance.play(Sfx.tap);
    setState(() => _isPressed = true);
  }

  void _handleTap() {
    if (_isDisabled) return;
    setState(() => _isPressed = false);
    widget.onPressed?.call();
  }

  void _handleTapCancel() {
    if (_isPressed) {
      setState(() => _isPressed = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = _getColors(context, widget.variant, _isDisabled);
    const double bevelDepth = 4.8;
    final pressed = _isPressed || _isDisabled;

    final child = GestureDetector(
      onTapDown: _handleTapDown,
      onTap: _handleTap,
      onTapCancel: _handleTapCancel,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 55),
        curve: Curves.easeOut,
        margin: EdgeInsets.only(
          top: _isPressed ? bevelDepth : 0,
          bottom: _isPressed ? 0 : bevelDepth,
        ),
        decoration: BoxDecoration(
          color: colors.face,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.border, width: 2.0),
          boxShadow: pressed
              ? []
              : [
                  BoxShadow(
                    color: colors.bevel,
                    offset: const Offset(0, bevelDepth),
                    blurRadius: 0,
                  ),
                ],
        ),
        height: (widget.height - bevelDepth).clamp(30.0, 200.0),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.isLoading) ...[
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation<Color>(colors.text),
                  ),
                ),
                const SizedBox(width: 10),
              ] else if (widget.icon != null) ...[
                Icon(widget.icon, color: colors.text, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.isLoading ? 'Please wait...' : widget.text,
                    maxLines: 1,
                    style: AppTypography.titleMedium.copyWith(
                      color: colors.text,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.35,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.isFullWidth) {
      return SizedBox(width: double.infinity, child: child);
    } else if (widget.width != null) {
      return SizedBox(width: widget.width, child: child);
    }
    return child;
  }

  _ButtonColors _getColors(
    BuildContext context,
    DuoButtonVariant variant,
    bool isDisabled,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final onPrimary = theme.colorScheme.onPrimary;

    if (isDisabled) {
      return _ButtonColors(
        face: isDark ? const Color(0xFF282C34) : const Color(0xFFE5E2DC),
        bevel: isDark ? const Color(0xFF1A1D24) : const Color(0xFFC8C2B8),
        border: isDark ? const Color(0xFF383E4A) : const Color(0xFFD5CFC5),
        text: isDark ? Colors.white38 : Colors.black38,
      );
    }

    switch (variant) {
      case DuoButtonVariant.primary:
        return _ButtonColors(
          face: primary,
          bevel: Color.alphaBlend(
            Colors.black.withValues(alpha: isDark ? 0.45 : 0.34),
            primary,
          ),
          border: Color.alphaBlend(
            Colors.black.withValues(alpha: isDark ? 0.24 : 0.16),
            primary,
          ),
          text: onPrimary,
        );
      case DuoButtonVariant.gold:
        return _ButtonColors(
          face: const Color(0xFFFFC800),
          bevel: const Color(0xFFC89100),
          border: const Color(0xFFE0A800),
          text: const Color(0xFF1F1600),
        );
      case DuoButtonVariant.vermillion:
        return _ButtonColors(
          face: const Color(0xFFFF4B4B),
          bevel: const Color(0xFFCC2828),
          border: const Color(0xFFE03434),
          text: Colors.white,
        );
      case DuoButtonVariant.blue:
        return _ButtonColors(
          face: const Color(0xFF1CB0F6),
          bevel: const Color(0xFF0E88C4),
          border: const Color(0xFF149BE0),
          text: Colors.white,
        );
      case DuoButtonVariant.green:
        return _ButtonColors(
          face: const Color(0xFF58CC02),
          bevel: const Color(0xFF46A302),
          border: const Color(0xFF4EB802),
          text: Colors.white,
        );
      case DuoButtonVariant.outline:
        return _ButtonColors(
          face: theme.colorScheme.surface,
          bevel: isDark
              ? Color.alphaBlend(Colors.black.withValues(alpha: 0.45), primary)
              : Color.alphaBlend(Colors.black.withValues(alpha: 0.14), theme.dividerColor),
          border: primary.withValues(alpha: isDark ? 0.85 : 0.78),
          text: primary,
        );
    }
  }
}

class _ButtonColors {
  final Color face;
  final Color bevel;
  final Color border;
  final Color text;

  _ButtonColors({
    required this.face,
    required this.bevel,
    required this.border,
    required this.text,
  });
}
