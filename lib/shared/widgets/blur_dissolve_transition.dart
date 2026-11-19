import 'dart:ui';
import 'package:flutter/material.dart';

/// Shared fluid motion timings and curves used across Quixoria so every route,
/// tab, sheet, dialog, and quiz phase feels cohesive, responsive, and silky.
abstract final class QuixoriaMotion {
  static const Duration routeIn = Duration(milliseconds: 260);
  static const Duration routeOut = Duration(milliseconds: 210);
  static const Duration tabSwitch = Duration(milliseconds: 210);
  static const Duration phaseSwitch = Duration(milliseconds: 280);
  static const Duration micro = Duration(milliseconds: 200);

  static const Curve enterCurve = Curves.easeOutQuart;
  static const Curve exitCurve = Curves.easeInCubic;
  static const Curve springCurve = Curves.easeOutBack;

  static final AnimationStyle modalSheetStyle = AnimationStyle(
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 240),
    curve: enterCurve,
    reverseCurve: exitCurve,
  );
}

/// Zero-jank, 60/120fps lazy-mounted persistent tab deck for bottom-navigation tabs.
///
/// Why this eliminates frame drops on Android:
/// 1. Lazily mounts each tab only on its first visit, then preserves its State,
///    ScrollControllers, and cached [RepaintBoundary] layer across tab switches
///    (zero widget tree re-inflation on repeat visits).
/// 2. Immediately freezes background [AnimationController]s on inactive and
///    exiting tabs via [TickerMode] and skips layout/paint via [Offstage].
/// 3. Animates strictly on hardware GPU compositor layers ([FadeTransition] +
///    [SlideTransition]) — zero full-screen [ImageFilter.blur] shaders and zero
///    per-frame [Opacity] saveLayer allocations.
class FluidTabDeck extends StatefulWidget {
  final int currentIndex;
  final int itemCount;
  final IndexedWidgetBuilder tabBuilder;
  final Duration duration;
  final double slideOffset;

  const FluidTabDeck({
    super.key,
    required this.currentIndex,
    required this.itemCount,
    required this.tabBuilder,
    this.duration = QuixoriaMotion.tabSwitch,
    this.slideOffset = 0.030,
  });

  @override
  State<FluidTabDeck> createState() => _FluidTabDeckState();
}

class _FluidTabDeckState extends State<FluidTabDeck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late CurvedAnimation _enterCurve;
  late CurvedAnimation _exitCurve;

  final Set<int> _mountedTabs = <int>{};
  int? _exitingIndex;
  int _slideDirection = 1;

  @override
  void initState() {
    super.initState();
    _mountedTabs.add(widget.currentIndex);
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
    _enterCurve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _exitCurve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutQuad,
    );
    _controller.addStatusListener(_handleStatus);
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _exitingIndex != null && mounted) {
      setState(() {
        _exitingIndex = null;
      });
    }
  }

  @override
  void didUpdateWidget(covariant FluidTabDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.currentIndex != oldWidget.currentIndex) {
      _mountedTabs.add(widget.currentIndex);
      _exitingIndex = oldWidget.currentIndex;
      _slideDirection = widget.currentIndex >= oldWidget.currentIndex ? 1 : -1;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _controller.value = 1.0;
        _exitingIndex = null;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatus);
    _enterCurve.dispose();
    _exitCurve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeIdx = widget.currentIndex;
    final exitingIdx = _exitingIndex;
    final isTransitioning = exitingIdx != null && exitingIdx != activeIdx;

    // Order mounted tabs so inactive tabs sit underneath, the exiting tab
    // stays behind the incoming tab, and the active tab always glides on top.
    final orderedTabs = <int>[
      for (int i = 0; i < widget.itemCount; i++)
        if (_mountedTabs.contains(i) && i != activeIdx && i != exitingIdx) i,
      if (isTransitioning && _mountedTabs.contains(exitingIdx)) exitingIdx,
      if (_mountedTabs.contains(activeIdx)) activeIdx,
    ];

    final incomingSlide = Tween<Offset>(
      begin: Offset(_slideDirection * widget.slideOffset, 0.0),
      end: Offset.zero,
    ).animate(_enterCurve);

    final outgoingOpacity = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(_exitCurve);

    final outgoingSlide = Tween<Offset>(
      begin: Offset.zero,
      end: Offset(-_slideDirection * widget.slideOffset * 0.45, 0.0),
    ).animate(_exitCurve);

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final index in orderedTabs)
            KeyedSubtree(
              key: ValueKey<int>(index),
              child: _buildTabLayer(
                context: context,
                index: index,
                isActive: index == activeIdx,
                isExiting: isTransitioning && index == exitingIdx,
                isTransitioning: isTransitioning,
                incomingSlide: incomingSlide,
                outgoingOpacity: outgoingOpacity,
                outgoingSlide: outgoingSlide,
              ),
            ),
        ],
      ),
    );
  }

  static const Animation<Offset> _kZeroOffset =
      AlwaysStoppedAnimation<Offset>(Offset.zero);

  Widget _buildTabLayer({
    required BuildContext context,
    required int index,
    required bool isActive,
    required bool isExiting,
    required bool isTransitioning,
    required Animation<Offset> incomingSlide,
    required Animation<double> outgoingOpacity,
    required Animation<Offset> outgoingSlide,
  }) {
    final isVisible = isActive || isExiting;
    final Animation<double> opacityAnim = isActive
        ? (isTransitioning ? _enterCurve : kAlwaysCompleteAnimation)
        : (isExiting ? outgoingOpacity : kAlwaysDismissedAnimation);
    final Animation<Offset> slideAnim = isActive
        ? (isTransitioning ? incomingSlide : _kZeroOffset)
        : (isExiting ? outgoingSlide : _kZeroOffset);

    // Keep an identical widget spine in every state (idle, entering, exiting,
    // offstage) so Flutter NEVER unmounts or re-inflates the tab's State!
    return Offstage(
      offstage: !isVisible,
      child: TickerMode(
        enabled: isActive,
        child: IgnorePointer(
          ignoring: !isActive,
          child: FadeTransition(
            opacity: opacityAnim,
            child: SlideTransition(
              position: slideAnim,
              child: RepaintBoundary(
                child: widget.tabBuilder(context, index),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// GPU-friendly fluid directional slide + cross-fade + micro-scale switcher for
/// in-screen tab changes, quiz phases, Discord-style DM panels, and filter views.
class FluidSlideFadeSwitcher extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final Duration reverseDuration;
  final int slideDirection; // -1 = from left, 0 = vertical gentle rise, 1 = from right
  final double slideOffset;
  final double scaleBegin;
  final AlignmentGeometry layoutAlignment;

  const FluidSlideFadeSwitcher({
    super.key,
    required this.child,
    this.duration = QuixoriaMotion.tabSwitch,
    this.reverseDuration = const Duration(milliseconds: 180),
    this.slideDirection = 1,
    this.slideOffset = 0.036,
    this.scaleBegin = 0.988,
    this.layoutAlignment = Alignment.topCenter,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      reverseDuration: reverseDuration,
      switchInCurve: QuixoriaMotion.enterCurve,
      switchOutCurve: QuixoriaMotion.exitCurve,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: layoutAlignment,
          children: [
            ...previousChildren,
            ?currentChild,
          ],
        );
      },
      transitionBuilder: (Widget child, Animation<double> animation) {
        final isEntering = animation.status != AnimationStatus.reverse;
        final dx = slideDirection == 0
            ? 0.0
            : (isEntering ? slideDirection * slideOffset : -slideDirection * slideOffset * 0.50);
        final dy = slideDirection == 0
            ? (isEntering ? slideOffset * 0.50 : -slideOffset * 0.30)
            : 0.0;

        final slideAnim = Tween<Offset>(
          begin: Offset(dx, dy),
          end: Offset.zero,
        ).animate(animation);

        final scaleAnim = Tween<double>(
          begin: isEntering ? scaleBegin : 0.994,
          end: 1.0,
        ).animate(animation);

        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: slideAnim,
            child: ScaleTransition(
              scale: scaleAnim,
              child: RepaintBoundary(child: child),
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// A fluid transition widget for top-level app phase transitions (Splash -> Auth
/// -> Onboarding -> Main App) that softly dissolves and glides into focus.
class BlurDissolveSwitcher extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final double maxBlur;
  final Curve curve;
  final int slideDirection; // -1 = left, 0 = centered focus, 1 = right
  final double slideOffset;

  const BlurDissolveSwitcher({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 260),
    this.maxBlur = 4.0,
    this.curve = QuixoriaMotion.enterCurve,
    this.slideDirection = 0,
    this.slideOffset = 0.028,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      reverseDuration: const Duration(milliseconds: 200),
      switchInCurve: curve,
      switchOutCurve: QuixoriaMotion.exitCurve,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.center,
          children: [
            ...previousChildren,
            ?currentChild,
          ],
        );
      },
      transitionBuilder: (Widget child, Animation<double> animation) {
        final cachedChild = RepaintBoundary(child: child);
        return FadeTransition(
          opacity: animation,
          child: AnimatedBuilder(
            animation: animation,
            child: cachedChild,
            builder: (context, builtChild) {
              final t = animation.value.clamp(0.0, 1.0);
              final isReversing = animation.status == AnimationStatus.reverse;
              final currentBlur = ((1.0 - t) * maxBlur).clamp(0.0, maxBlur);
              final scale = lerpDouble(isReversing ? 0.988 : 0.980, 1.0, t)!;
              final dxFraction = slideDirection == 0
                  ? 0.0
                  : (1.0 - t) *
                      (isReversing
                          ? -slideDirection * slideOffset * 0.55
                          : slideDirection * slideOffset);

              Widget content = builtChild!;
              if (currentBlur > 0.25) {
                content = ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: currentBlur,
                    sigmaY: currentBlur,
                  ),
                  child: content,
                );
              }

              if (dxFraction.abs() > 0.0005) {
                content = FractionalTranslation(
                  translation: Offset(dxFraction, 0.0),
                  child: content,
                );
              }

              if ((1.0 - scale).abs() > 0.001) {
                content = Transform.scale(
                  scale: scale,
                  child: content,
                );
              }

              return content;
            },
          ),
        );
      },
      child: child,
    );
  }
}

/// Hardware-composited fluid page route transition:
/// incoming screen glides and subtly scales into focus while the outgoing
/// screen gently recedes with parallax — running purely on GPU compositor
/// layers ([FadeTransition] + [SlideTransition] + [ScaleTransition]) with zero
/// expensive full-screen Gaussian blur shaders so every push/pop stays 60/120fps.
class BlurDissolvePageTransition extends StatelessWidget {
  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;
  final double maxBlur;

  const BlurDissolvePageTransition({
    super.key,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
    this.maxBlur = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final enterSlide = Tween<Offset>(
      begin: const Offset(0.042, 0.0),
      end: Offset.zero,
    ).animate(animation);

    final enterScale = Tween<double>(
      begin: 0.982,
      end: 1.0,
    ).animate(animation);

    final exitSlide = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.024, 0.0),
    ).animate(secondaryAnimation);

    final exitScale = Tween<double>(
      begin: 1.0,
      end: 0.982,
    ).animate(secondaryAnimation);

    final exitOpacity = Tween<double>(
      begin: 1.0,
      end: 0.45,
    ).animate(secondaryAnimation);

    return SlideTransition(
      position: exitSlide,
      child: ScaleTransition(
        scale: exitScale,
        child: FadeTransition(
          opacity: exitOpacity,
          child: FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: enterSlide,
              child: ScaleTransition(
                scale: enterScale,
                child: RepaintBoundary(child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A PageTransitionsBuilder that produces a fluid GPU-composited glide transition for MaterialApp.
class BlurDissolvePageTransitionsBuilder extends PageTransitionsBuilder {
  final double maxBlur;

  const BlurDissolvePageTransitionsBuilder({this.maxBlur = 0.0});

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return BlurDissolvePageTransition(
      animation: CurvedAnimation(
        parent: animation,
        curve: QuixoriaMotion.enterCurve,
        reverseCurve: QuixoriaMotion.exitCurve,
      ),
      secondaryAnimation: CurvedAnimation(
        parent: secondaryAnimation,
        curve: QuixoriaMotion.enterCurve,
        reverseCurve: QuixoriaMotion.exitCurve,
      ),
      maxBlur: maxBlur,
      child: child,
    );
  }
}

/// Custom Route for explicit fluid GPU-composited route pushing.
class BlurDissolvePageRoute<T> extends PageRouteBuilder<T> {
  final WidgetBuilder builder;
  final Duration duration;

  BlurDissolvePageRoute({
    required this.builder,
    this.duration = QuixoriaMotion.routeIn,
    super.settings,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => builder(context),
          transitionDuration: duration,
          reverseTransitionDuration: QuixoriaMotion.routeOut,
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return BlurDissolvePageTransition(
              animation: CurvedAnimation(
                parent: animation,
                curve: QuixoriaMotion.enterCurve,
                reverseCurve: QuixoriaMotion.exitCurve,
              ),
              secondaryAnimation: CurvedAnimation(
                parent: secondaryAnimation,
                curve: QuixoriaMotion.enterCurve,
                reverseCurve: QuixoriaMotion.exitCurve,
              ),
              child: child,
            );
          },
        );
}
