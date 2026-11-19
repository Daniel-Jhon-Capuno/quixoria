import 'package:flutter/material.dart';
import '../widgets/blur_dissolve_transition.dart';

/// A fluid glide + blur-dissolve page transition:
/// The outgoing screen gently recedes and softens while the incoming screen
/// glides smoothly into crisp focus at 60/120fps.
class QuixoriaPageRoute<T> extends PageRouteBuilder<T> {
  final Widget? child;
  final WidgetBuilder? builder;
  final double maxBlur;

  QuixoriaPageRoute({
    this.child,
    this.builder,
    this.maxBlur = 5.5,
    super.settings,
  })  : assert(child != null || builder != null, 'Either child or builder must be provided'),
        super(
          pageBuilder: (context, animation, secondaryAnimation) =>
              child ?? builder!(context),
          transitionDuration: QuixoriaMotion.routeIn,
          reverseTransitionDuration: QuixoriaMotion.routeOut,
          transitionsBuilder: (context, animation, secondaryAnimation, childWidget) {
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
              child: childWidget,
            );
          },
        );
}
