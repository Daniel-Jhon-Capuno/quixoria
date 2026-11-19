import 'dart:math' as math;
import 'package:flutter/foundation.dart';

/// Official Duolingo-grade 2D Don Quixote animation clips (30 FPS timing spec).
enum Quixote2DPose {
  idle,        // 3.0s / 90f
  walking,     // 1.1s / 33f
  jump,        // 1.4s / 42f
  celebration, // 1.6s / 48f
  reading,     // 3.0s / 90f
  thinking,    // 2.4s / 72f
  checklist,   // 2.0s / 60f
}

/// All 7 layerable Duolingo-style expressions.
enum Quixote2DExpression {
  neutral,
  happy,
  excited,
  thinking,
  sad,
  surprised,
  determined,
}

/// Interactive hit-test zones on the 560x580 Don Quixote rig.
enum Quixote2DTapZone {
  hat,
  mustache,
  book,
  spear,
  cape,
  face,
}

class Quixote2DClipMeta {
  final Quixote2DPose pose;
  final String label;
  final double duration;
  final int frames;
  final Quixote2DExpression defaultExpression;
  final String speech;

  const Quixote2DClipMeta({
    required this.pose,
    required this.label,
    required this.duration,
    required this.frames,
    required this.defaultExpression,
    required this.speech,
  });
}

const int kQuixote2DFps = 30;

const Map<Quixote2DPose, Quixote2DClipMeta> kQuixote2DClips = {
  Quixote2DPose.idle: Quixote2DClipMeta(
    pose: Quixote2DPose.idle,
    label: 'Idle',
    duration: 3.0,
    frames: 90,
    defaultExpression: Quixote2DExpression.neutral,
    speech: 'Ready for a new chapter! Tap me to play!',
  ),
  Quixote2DPose.walking: Quixote2DClipMeta(
    pose: Quixote2DPose.walking,
    label: 'Walking',
    duration: 1.1,
    frames: 33,
    defaultExpression: Quixote2DExpression.happy,
    speech: 'Onward to our next literary adventure!',
  ),
  Quixote2DPose.jump: Quixote2DClipMeta(
    pose: Quixote2DPose.jump,
    label: 'Jump',
    duration: 1.4,
    frames: 42,
    defaultExpression: Quixote2DExpression.happy,
    speech: 'Huzzah! Well done, noble scholar!',
  ),
  Quixote2DPose.celebration: Quixote2DClipMeta(
    pose: Quixote2DPose.celebration,
    label: 'Celebration',
    duration: 1.6,
    frames: 48,
    defaultExpression: Quixote2DExpression.excited,
    speech: 'Magnificent triumph! You conquered it!',
  ),
  Quixote2DPose.reading: Quixote2DClipMeta(
    pose: Quixote2DPose.reading,
    label: 'Reading',
    duration: 3.0,
    frames: 90,
    defaultExpression: Quixote2DExpression.neutral,
    speech: 'Hmm... a truly captivating chapter...',
  ),
  Quixote2DPose.thinking: Quixote2DClipMeta(
    pose: Quixote2DPose.thinking,
    label: 'Thinking / Hint',
    duration: 2.4,
    frames: 72,
    defaultExpression: Quixote2DExpression.thinking,
    speech: 'Need a hint? Ponder the passage carefully...',
  ),
  Quixote2DPose.checklist: Quixote2DClipMeta(
    pose: Quixote2DPose.checklist,
    label: 'Checklist',
    duration: 2.0,
    frames: 60,
    defaultExpression: Quixote2DExpression.happy,
    speech: 'All quest tasks complete!',
  ),
};

double _lerp(double a, double b, double t) => a + (b - a) * t;

double _clamp(double v, double min, double max) =>
    v < min ? min : (v > max ? max : v);

double _smoothstep(double t) {
  final c = _clamp(t, 0.0, 1.0);
  return c * c * (3.0 - 2.0 * c);
}

/// Complete 33-channel articulated rig pose matching `animationEngine2D.js` 1-to-1.
class Quixote2DPoseValues {
  double rootX;
  double rootY;
  double squashY;
  double hipsY;
  double hipsRot;
  double torsoRot;
  double torsoY;
  double neckRot;
  double headY;
  double hatOffsetY;
  double hatRot;

  // Legs (-X = right leg, +X = left leg)
  double rLegY;
  double rLegRot;
  double rKneeRot;
  double lLegY;
  double lLegRot;
  double lKneeRot;

  // Right Arm (-X, holds spear)
  double rArmRot;
  double rForearmRot;
  double spearRot;
  double spearVisible;

  // Left Arm (+X, holds Windmill Book / Clipboard)
  double lArmRot;
  double lForearmRot;
  double bookRot;
  double bookX;
  double bookY;
  double bookVisible;
  double openBookVisible;
  double pageFlip;
  double clipboardVisible;

  // Cape & Boot Dust
  double capeBillow;
  double capeFlutter;
  double capeFreq;
  double capeSwayX;
  double dustAlpha;
  double dustSpread;

  Quixote2DPoseValues({
    this.rootX = 0.0,
    this.rootY = 0.0,
    this.squashY = 1.0,
    this.hipsY = -112.0,
    this.hipsRot = 0.0,
    this.torsoRot = 0.0,
    this.torsoY = -14.0,
    this.neckRot = 0.0,
    this.headY = -68.0,
    this.hatOffsetY = 0.0,
    this.hatRot = -8.0,
    this.rLegY = 14.0,
    this.rLegRot = 0.0,
    this.rKneeRot = 0.0,
    this.lLegY = 14.0,
    this.lLegRot = 0.0,
    this.lKneeRot = 0.0,
    this.rArmRot = 22.0,
    this.rForearmRot = -26.0,
    this.spearRot = 4.0,
    this.spearVisible = 1.0,
    this.lArmRot = -12.0,
    this.lForearmRot = 28.0,
    this.bookRot = -16.0,
    this.bookX = -12.0,
    this.bookY = 22.0,
    this.bookVisible = 1.0,
    this.openBookVisible = 0.0,
    this.pageFlip = 0.0,
    this.clipboardVisible = 0.0,
    this.capeBillow = 0.08,
    this.capeFlutter = 6.0,
    this.capeFreq = 3.0,
    this.capeSwayX = 0.0,
    this.dustAlpha = 0.0,
    this.dustSpread = 0.0,
  });

  Quixote2DPoseValues copy() => Quixote2DPoseValues(
        rootX: rootX,
        rootY: rootY,
        squashY: squashY,
        hipsY: hipsY,
        hipsRot: hipsRot,
        torsoRot: torsoRot,
        torsoY: torsoY,
        neckRot: neckRot,
        headY: headY,
        hatOffsetY: hatOffsetY,
        hatRot: hatRot,
        rLegY: rLegY,
        rLegRot: rLegRot,
        rKneeRot: rKneeRot,
        lLegY: lLegY,
        lLegRot: lLegRot,
        lKneeRot: lKneeRot,
        rArmRot: rArmRot,
        rForearmRot: rForearmRot,
        spearRot: spearRot,
        spearVisible: spearVisible,
        lArmRot: lArmRot,
        lForearmRot: lForearmRot,
        bookRot: bookRot,
        bookX: bookX,
        bookY: bookY,
        bookVisible: bookVisible,
        openBookVisible: openBookVisible,
        pageFlip: pageFlip,
        clipboardVisible: clipboardVisible,
        capeBillow: capeBillow,
        capeFlutter: capeFlutter,
        capeFreq: capeFreq,
        capeSwayX: capeSwayX,
        dustAlpha: dustAlpha,
        dustSpread: dustSpread,
      );

  static Quixote2DPoseValues lerpPose(
    Quixote2DPoseValues a,
    Quixote2DPoseValues b,
    double t,
  ) {
    return Quixote2DPoseValues(
      rootX: _lerp(a.rootX, b.rootX, t),
      rootY: _lerp(a.rootY, b.rootY, t),
      squashY: _lerp(a.squashY, b.squashY, t),
      hipsY: _lerp(a.hipsY, b.hipsY, t),
      hipsRot: _lerp(a.hipsRot, b.hipsRot, t),
      torsoRot: _lerp(a.torsoRot, b.torsoRot, t),
      torsoY: _lerp(a.torsoY, b.torsoY, t),
      neckRot: _lerp(a.neckRot, b.neckRot, t),
      headY: _lerp(a.headY, b.headY, t),
      hatOffsetY: _lerp(a.hatOffsetY, b.hatOffsetY, t),
      hatRot: _lerp(a.hatRot, b.hatRot, t),
      rLegY: _lerp(a.rLegY, b.rLegY, t),
      rLegRot: _lerp(a.rLegRot, b.rLegRot, t),
      rKneeRot: _lerp(a.rKneeRot, b.rKneeRot, t),
      lLegY: _lerp(a.lLegY, b.lLegY, t),
      lLegRot: _lerp(a.lLegRot, b.lLegRot, t),
      lKneeRot: _lerp(a.lKneeRot, b.lKneeRot, t),
      rArmRot: _lerp(a.rArmRot, b.rArmRot, t),
      rForearmRot: _lerp(a.rForearmRot, b.rForearmRot, t),
      spearRot: _lerp(a.spearRot, b.spearRot, t),
      spearVisible: _lerp(a.spearVisible, b.spearVisible, t),
      lArmRot: _lerp(a.lArmRot, b.lArmRot, t),
      lForearmRot: _lerp(a.lForearmRot, b.lForearmRot, t),
      bookRot: _lerp(a.bookRot, b.bookRot, t),
      bookX: _lerp(a.bookX, b.bookX, t),
      bookY: _lerp(a.bookY, b.bookY, t),
      bookVisible: _lerp(a.bookVisible, b.bookVisible, t),
      openBookVisible: _lerp(a.openBookVisible, b.openBookVisible, t),
      pageFlip: _lerp(a.pageFlip, b.pageFlip, t),
      clipboardVisible: _lerp(a.clipboardVisible, b.clipboardVisible, t),
      capeBillow: _lerp(a.capeBillow, b.capeBillow, t),
      capeFlutter: _lerp(a.capeFlutter, b.capeFlutter, t),
      capeFreq: _lerp(a.capeFreq, b.capeFreq, t),
      capeSwayX: _lerp(a.capeSwayX, b.capeSwayX, t),
      dustAlpha: _lerp(a.dustAlpha, b.dustAlpha, t),
      dustSpread: _lerp(a.dustSpread, b.dustSpread, t),
    );
  }
}

/// Exact 1-to-1 port of `evaluateClipPose(clipId, t)` from `animationEngine2D.js`.
Quixote2DPoseValues evaluateQuixote2DClipPose(Quixote2DPose clipId, double t) {
  final p = Quixote2DPoseValues();
  final tau = t * math.pi * 2.0;

  switch (clipId) {
    case Quixote2DPose.idle:
      final breath = math.sin(tau);
      final sway = math.sin(tau * 0.5);
      p.squashY = 1.0 + breath * 0.022;
      p.torsoY = -14.0 - breath * 3.5;
      p.torsoRot = sway * 2.4;
      p.neckRot = -sway * 2.8;
      p.hatRot = -8.0 - sway * 2.2;
      p.hatOffsetY = -breath * 1.8;
      p.rArmRot = 18.0 + breath * 3.0;
      p.lArmRot = -12.0 - breath * 2.5;
      p.capeBillow = 0.08 + breath * 0.04;
      p.capeFlutter = 6.0;
      p.capeSwayX = -sway * 0.28;
      break;

    case Quixote2DPose.walking:
      final stride = math.sin(tau);
      final stepBounce = math.sin(tau).abs();
      final cosT = math.cos(tau);

      p.rootY = -stepBounce * 18.0;
      p.squashY = 0.94 + stepBounce * 0.11;
      p.hipsRot = stride * 5.5;
      p.torsoRot = 4.0 + stride * -5.0;
      p.neckRot = -3.0 + stride * 3.5;
      p.hatOffsetY = math.sin(tau * 2.0 - 0.8) * 4.5;
      p.hatRot = -8.0 - stride * 5.0;

      p.rLegRot = stride * 26.0;
      p.rLegY = 14.0 - math.max(0.0, -cosT) * 14.0;
      p.rKneeRot = math.max(0.0, -cosT) * 24.0;

      p.lLegRot = -stride * 26.0;
      p.lLegY = 14.0 - math.max(0.0, cosT) * 14.0;
      p.lKneeRot = math.max(0.0, cosT) * -24.0;

      p.rArmRot = 18.0 - stride * 24.0;
      p.rForearmRot = -26.0 - math.max(0.0, stride) * 12.0;
      p.spearRot = 10.0 + stride * 12.0;

      p.lArmRot = -12.0 + stride * 16.0;
      p.lForearmRot = 30.0 - stepBounce * 8.0;

      p.capeBillow = 0.55 + stepBounce * 0.22;
      p.capeFlutter = 14.0;
      p.capeFreq = 6.2;
      p.capeSwayX = -0.35 - stride * 0.35;

      final strike = math.pow(1.0 - stepBounce, 4).toDouble();
      p.dustAlpha = strike * 0.65;
      p.dustSpread = (1.0 - strike) * 14.0;
      break;

    case Quixote2DPose.jump:
      p.spearVisible = 0.0;
      p.bookVisible = 0.0;

      if (t < 0.18) {
        final k = _smoothstep(t / 0.18);
        p.squashY = 1.0 - k * 0.2;
        p.torsoRot = k * 5.0;
        p.rArmRot = 18.0 + k * 28.0;
        p.lArmRot = -12.0 - k * 28.0;
        p.hatOffsetY = k * 5.0;
        p.capeBillow = 0.16;
      } else if (t < 0.66) {
        final airT = (t - 0.18) / 0.48;
        final arc = math.sin(airT * math.pi);
        final velStretch = math.cos(airT * math.pi).abs();

        p.rootY = -arc * 108.0;
        p.squashY = 1.0 + velStretch * 0.15 - (1.0 - velStretch) * 0.03;
        p.torsoRot = -arc * 6.0;
        p.neckRot = -arc * 5.0;
        p.hatOffsetY = -arc * 10.0;
        p.hatRot = -12.0 - arc * 8.0;

        p.rLegRot = 24.0 * arc;
        p.rLegY = 14.0 - arc * 14.0;
        p.lLegRot = -28.0 * arc;
        p.lLegY = 14.0 - arc * 10.0;

        p.lArmRot = -12.0 - arc * 142.0;
        p.lForearmRot = 28.0 - arc * 42.0;

        p.rArmRot = 18.0 + arc * 74.0;
        p.rForearmRot = -26.0 - arc * 28.0;

        p.capeBillow = 0.82 * arc + 0.18;
        p.capeFlutter = 16.0;
        p.capeFreq = 8.0;

        if (airT < 0.28) {
          final dk = airT / 0.28;
          p.dustAlpha = (1.0 - dk) * 0.85;
          p.dustSpread = dk * 28.0;
        }
      } else if (t < 0.82) {
        final lk = (t - 0.66) / 0.16;
        final squashCurve = math.sin(lk * math.pi);
        p.squashY = 1.0 - squashCurve * 0.22;
        p.hatOffsetY = squashCurve * 9.0;
        p.rArmRot = 18.0 + squashCurve * 24.0;
        p.lArmRot = -12.0 - squashCurve * 24.0;
        p.capeBillow = 0.35 * squashCurve + 0.1;
        p.dustAlpha = (1.0 - lk) * 0.9;
        p.dustSpread = lk * 32.0;
      } else {
        final rk = (t - 0.82) / 0.18;
        final bounce = math.sin(rk * math.pi) * 0.07;
        p.squashY = 1.0 + bounce;
        p.capeBillow = 0.1;
      }
      break;

    case Quixote2DPose.celebration:
      final hopPhase = (t * 2.0) % 1.0;
      final hopArc = math.sin(hopPhase * math.pi);
      final rock = math.sin(tau);

      p.spearVisible = 0.0;
      p.rootY = -math.pow(hopArc, 0.82).toDouble() * 68.0;
      p.squashY = 0.91 + hopArc * 0.18;
      p.torsoRot = rock * 7.5;
      p.neckRot = -rock * 6.0;
      p.hatOffsetY = -hopArc * 9.0;
      p.hatRot = -9.0 - rock * 8.0;

      p.lArmRot = -130.0 - hopArc * 10.0;
      p.lForearmRot = 12.0 + rock * 8.0;
      p.bookRot = 114.0;
      p.bookX = 12.0;
      p.bookY = 48.0;

      p.rArmRot = 126.0 + hopArc * 16.0;
      p.rForearmRot = 18.0 - hopArc * 10.0;

      p.rLegRot = 18.0 * hopArc + rock * 14.0;
      p.rLegY = 14.0 - hopArc * 12.0;
      p.lLegRot = -18.0 * hopArc + rock * 14.0;
      p.lLegY = 14.0 - hopArc * 10.0;

      p.capeBillow = 0.65 + hopArc * 0.32;
      p.capeFlutter = 18.0;
      p.capeFreq = 8.4;
      p.capeSwayX = -rock * 0.45;
      break;

    case Quixote2DPose.reading:
      final sway = math.sin(tau);
      final nod = math.sin(tau * 2.0);

      p.spearVisible = 0.0;
      p.bookVisible = 0.0;
      p.openBookVisible = 1.0;

      p.hipsY = -66.0;
      p.squashY = 1.0 + math.sin(tau) * 0.016;
      p.torsoRot = sway * 3.0;
      p.neckRot = sway * 3.5;
      p.headY = -64.0 + nod * 3.0;
      p.hatRot = -6.0 - sway * 2.5;

      p.rLegY = 8.0;
      p.rLegRot = 52.0;
      p.rKneeRot = -34.0;
      p.lLegY = 8.0;
      p.lLegRot = -52.0;
      p.lKneeRot = 34.0;

      p.rArmRot = -12.0;
      p.rForearmRot = -46.0;
      p.lArmRot = 12.0;
      p.lForearmRot = 46.0;

      if (t > 0.5 && t < 0.85) {
        p.pageFlip = _smoothstep((t - 0.5) / 0.35);
      } else {
        p.pageFlip = 0.0;
      }

      p.capeBillow = 0.32;
      p.capeFlutter = 3.5;
      p.capeFreq = 2.2;
      break;

    case Quixote2DPose.thinking:
      final ponder = math.sin(tau);
      final fingerTap = math.sin(tau * 3.0);

      p.spearVisible = 0.0;
      p.torsoY = -14.0 - ponder * 2.0;
      p.torsoRot = -4.5 + ponder * 2.0;
      p.neckRot = 9.0 + ponder * 3.0;
      p.hatRot = -13.0 + ponder * 2.0;

      p.rArmRot = 18.0;
      p.rForearmRot = -128.0 + fingerTap * 4.0;

      p.lArmRot = -12.0;
      p.lForearmRot = 32.0;

      p.capeBillow = 0.1;
      p.capeFlutter = 5.0;
      break;

    case Quixote2DPose.checklist:
      final bob = math.sin(tau);
      p.spearVisible = 0.0;
      p.bookVisible = 0.0;
      p.clipboardVisible = 1.0;

      p.squashY = 1.0 + bob * 0.025;
      p.torsoY = -14.0 - bob * 4.0;
      p.neckRot = -3.0 + math.sin(tau * 2.0) * 3.5;

      p.lArmRot = -24.0 + bob * 4.0;
      p.lForearmRot = 44.0;
      p.bookRot = -18.0;
      p.bookX = -8.0;
      p.bookY = 18.0;

      p.rArmRot = 44.0 + bob * 10.0;
      p.rForearmRot = -68.0;

      p.capeBillow = 0.15;
      p.capeFlutter = 7.0;
      break;
  }

  return p;
}

class QuixoteSpringState {
  double value;
  double velocity;

  QuixoteSpringState(this.value) : velocity = 0.0;

  void step(double target, double stiffness, double damping, double dt) {
    velocity += (target - value) * stiffness * dt;
    velocity *= math.exp(-damping * dt);
    value += velocity * dt;
  }
}

/// Rive-style 2D State Machine with smooth crossfades, underdamped spring
/// impulses, 2.5D pointer look-at parallax, auto-blink, and zone tap triggers.
class Quixote2DStateMachine extends ChangeNotifier {
  Quixote2DPose pose;
  Quixote2DExpression expression;
  double lookX = 0.0;
  double lookY = 0.0;
  bool playing = true;
  double speed = 1.0;
  bool autoBlink = true;
  bool cursorTracking = true;
  bool showSpear = true;

  void Function(String speech)? onSpeech;
  void Function(String burstType)? onBurstFX;

  double currentTime = 0.0;
  double elapsedGlobal = 0.0;
  Quixote2DPoseValues prevPose;
  Quixote2DPoseValues blendPose;
  double crossfade = 1.0;
  static const double crossfadeDuration = 0.22;

  // Underdamped Duolingo springs
  final QuixoteSpringState squashSpring = QuixoteSpringState(1.0);
  final QuixoteSpringState hatPopSpring = QuixoteSpringState(0.0);
  final QuixoteSpringState hatTiltSpring = QuixoteSpringState(0.0);
  final QuixoteSpringState headTiltSpring = QuixoteSpringState(0.0);

  double mustacheWiggle = 0.0;
  double actionRaysTimer = 0.0;
  double capeBoost = 0.0;

  // Smoothed 2.5D look-at
  double smoothLookX = 0.0;
  double smoothLookY = 0.0;

  // Automatic blinking (frame-dt driven — zero Timer leaks!)
  double blinkTimer = 2.2;
  double blinkProgress = 0.0;
  bool isBlinking = false;

  // One-shot auto-return countdown (frame-dt driven — zero Timer leaks!)
  double? _autoReturnRemaining;
  Quixote2DPose _returnPose = Quixote2DPose.idle;
  Quixote2DExpression _returnExpression = Quixote2DExpression.neutral;

  // 4-tap rapid combo detector
  final List<double> _tapTimestamps = <double>[];
  final math.Random _rng = math.Random();
  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }

  Quixote2DStateMachine({
    Quixote2DPose initialPose = Quixote2DPose.idle,
    Quixote2DExpression initialExpression = Quixote2DExpression.neutral,
    this.onSpeech,
    this.onBurstFX,
  })  : pose = initialPose,
        expression = initialExpression,
        prevPose = evaluateQuixote2DClipPose(initialPose, 0.0),
        blendPose = evaluateQuixote2DClipPose(initialPose, 0.0);

  double get blinkAmount => isBlinking ? math.sin(blinkProgress) : 0.0;

  void setPose(
    Quixote2DPose newPose, {
    Quixote2DExpression? newExpression,
    String? speech,
    bool autoReturn = false,
    Quixote2DPose? returnToPose,
    Quixote2DExpression? returnToExpression,
    bool withSpringPop = true,
  }) {
    _autoReturnRemaining = null;
    prevPose = blendPose.copy();
    crossfade = 0.0;
    pose = newPose;
    currentTime = 0.0;

    final clip = kQuixote2DClips[newPose]!;
    expression = newExpression ?? clip.defaultExpression;

    if (withSpringPop) {
      squashSpring.velocity += 2.8;
      hatPopSpring.velocity -= 120.0;
    }

    if (speech != null) {
      onSpeech?.call(speech);
    }

    if (autoReturn) {
      _returnPose = returnToPose ?? Quixote2DPose.idle;
      _returnExpression = returnToExpression ?? Quixote2DExpression.neutral;
      _autoReturnRemaining = clip.duration + 0.18;
    }

    notifyListeners();
  }

  void setExpression(Quixote2DExpression expr, {bool withImpulse = true}) {
    expression = expr;
    if (withImpulse) {
      squashSpring.velocity += 1.9;
      if (expr == Quixote2DExpression.surprised) {
        hatPopSpring.velocity -= 240.0;
        actionRaysTimer = 1.2;
      } else if (expr == Quixote2DExpression.determined) {
        actionRaysTimer = 1.4;
        capeBoost = 0.7;
      } else if (expr == Quixote2DExpression.happy ||
          expr == Quixote2DExpression.excited) {
        mustacheWiggle = 0.7;
      }
    }
    notifyListeners();
  }

  void setFrame(int frameIndex) {
    final clip = kQuixote2DClips[pose]!;
    final clamped = ((frameIndex % clip.frames) + clip.frames) % clip.frames;
    currentTime = (clamped / clip.frames) * clip.duration;
    crossfade = 1.0;
    blendPose = evaluateQuixote2DClipPose(pose, currentTime / clip.duration);
    notifyListeners();
  }

  void setPointerLook(double nx, double ny) {
    lookX = _clamp(nx, -1.0, 1.0);
    lookY = _clamp(ny, -1.0, 1.0);
  }

  void triggerTap(Quixote2DTapZone zone) {
    final now = elapsedGlobal;
    _tapTimestamps.add(now);
    _tapTimestamps.removeWhere((ts) => (now - ts) > 1.6);

    final basePose = _autoReturnRemaining != null ? _returnPose : pose;
    final baseExpr = _autoReturnRemaining != null ? _returnExpression : expression;

    // 4x Rapid Tap Easter Egg -> Super Duolingo Streak Celebration!
    if (_tapTimestamps.length >= 4) {
      _tapTimestamps.clear();
      setPose(
        Quixote2DPose.celebration,
        newExpression: Quixote2DExpression.excited,
        speech: 'Super Streak! Unstoppable knight of letters!',
        autoReturn: true,
        returnToPose: basePose,
        returnToExpression: baseExpr,
      );
      actionRaysTimer = 1.8;
      mustacheWiggle = 1.3;
      onBurstFX?.call('celebration');
      return;
    }

    switch (zone) {
      case Quixote2DTapZone.hat:
        hatPopSpring.velocity -= 320.0;
        hatTiltSpring.velocity += (_rng.nextBool() ? 1.0 : -1.0) * 260.0;
        squashSpring.velocity -= 2.6;
        setExpression(Quixote2DExpression.surprised);
        actionRaysTimer = 0.9;
        onSpeech?.call('Watch the adventurer hat!');
        onBurstFX?.call('spark');
        break;

      case Quixote2DTapZone.mustache:
        mustacheWiggle = 1.15;
        squashSpring.velocity += 3.2;
        headTiltSpring.velocity += (_rng.nextBool() ? 1.0 : -1.0) * 140.0;
        setExpression(Quixote2DExpression.happy);
        onSpeech?.call('Haha, that tickles my mustache!');
        onBurstFX?.call('hearts');
        break;

      case Quixote2DTapZone.book:
        setPose(
          Quixote2DPose.celebration,
          newExpression: Quixote2DExpression.excited,
          speech: 'Let us read and conquer chapters together!',
          autoReturn: true,
          returnToPose: basePose,
          returnToExpression: baseExpr,
        );
        actionRaysTimer = 1.3;
        onBurstFX?.call('spark');
        break;

      case Quixote2DTapZone.spear:
        squashSpring.velocity += 2.8;
        capeBoost = 0.9;
        setExpression(Quixote2DExpression.determined);
        actionRaysTimer = 1.4;
        onSpeech?.call('En garde against the windmills!');
        onBurstFX?.call('spark');
        break;

      case Quixote2DTapZone.cape:
        capeBoost = 1.3;
        squashSpring.velocity += 2.4;
        headTiltSpring.velocity += 180.0;
        setExpression(Quixote2DExpression.excited);
        onSpeech?.call('Woosh! Heroic cape!');
        onBurstFX?.call('spark');
        break;

      case Quixote2DTapZone.face:
        const lines = [
          'Onward to adventure!',
          'Splendid tap, noble reader!',
          'Every chapter grows your wisdom!',
          'You can conquer this quest!',
        ];
        setPose(
          Quixote2DPose.jump,
          newExpression: Quixote2DExpression.happy,
          speech: lines[_rng.nextInt(lines.length)],
          autoReturn: true,
          returnToPose: basePose,
          returnToExpression: baseExpr,
        );
        actionRaysTimer = 1.0;
        onBurstFX?.call('spark');
        break;
    }
  }

  void triggerAppEvent(String eventName) {
    switch (eventName) {
      case 'correct':
        setPose(
          Quixote2DPose.celebration,
          newExpression: Quixote2DExpression.excited,
          speech: 'Correct! Magnificent scholarship!',
          autoReturn: true,
        );
        actionRaysTimer = 1.6;
        onBurstFX?.call('celebration');
        break;
      case 'wrong':
        setPose(
          Quixote2DPose.idle,
          newExpression: Quixote2DExpression.sad,
          speech: 'Almost! Never surrender, try once more.',
        );
        squashSpring.velocity -= 3.2;
        break;
      case 'hint':
        setPose(
          Quixote2DPose.thinking,
          newExpression: Quixote2DExpression.thinking,
          speech: 'Hint: Look closely at the passage context!',
        );
        break;
      case 'streak':
        setPose(
          Quixote2DPose.jump,
          newExpression: Quixote2DExpression.excited,
          speech: 'Flame ablaze! Incredible reading streak!',
          autoReturn: true,
        );
        actionRaysTimer = 1.5;
        onBurstFX?.call('celebration');
        break;
      case 'complete':
        setPose(
          Quixote2DPose.checklist,
          newExpression: Quixote2DExpression.happy,
          speech: 'Quest complete! All objectives checked!',
        );
        onBurstFX?.call('celebration');
        break;
    }
  }

  void update(double dt) {
    if (_disposed) return;
    final cdt = dt.clamp(0.0, 0.05);
    elapsedGlobal += cdt;

    if (_autoReturnRemaining != null) {
      _autoReturnRemaining = _autoReturnRemaining! - cdt;
      if (_autoReturnRemaining! <= 0) {
        _autoReturnRemaining = null;
        setPose(
          _returnPose,
          newExpression: _returnExpression,
          withSpringPop: false,
        );
      }
    }

    final clip = kQuixote2DClips[pose]!;
    if (playing) {
      currentTime = (currentTime + cdt * speed) % clip.duration;
    }

    if (crossfade < 1.0) {
      crossfade = math.min(1.0, crossfade + cdt / crossfadeDuration);
    }

    final tNorm = (currentTime / clip.duration).clamp(0.0, 1.0);
    final targetPose = evaluateQuixote2DClipPose(pose, tNorm);
    final alpha = _smoothstep(crossfade);
    blendPose = Quixote2DPoseValues.lerpPose(prevPose, targetPose, alpha);

    // Step underdamped Duolingo springs
    squashSpring.step(1.0, 230.0, 12.5, cdt);
    hatPopSpring.step(0.0, 200.0, 10.5, cdt);
    hatTiltSpring.step(0.0, 160.0, 8.5, cdt);
    headTiltSpring.step(0.0, 180.0, 9.5, cdt);

    if (mustacheWiggle > 0.0) {
      mustacheWiggle = math.max(0.0, mustacheWiggle - cdt);
    }
    if (actionRaysTimer > 0.0) {
      actionRaysTimer = math.max(0.0, actionRaysTimer - cdt);
    }
    if (capeBoost > 0.0) {
      capeBoost = math.max(0.0, capeBoost - cdt * 1.4);
    }

    // Smooth 2.5D pointer tracking
    final trackMult =
        (cursorTracking && pose != Quixote2DPose.reading) ? 1.0 : 0.0;
    final lookK = 1.0 - math.exp(-9.0 * cdt);
    smoothLookX = _lerp(smoothLookX, lookX * trackMult, lookK);
    smoothLookY = _lerp(smoothLookY, lookY * trackMult, lookK);

    // Crisp Duolingo auto-blink
    if (autoBlink) {
      blinkTimer -= cdt;
      if (blinkTimer <= 0.0 && !isBlinking) {
        isBlinking = true;
        blinkProgress = 0.0;
      }
      if (isBlinking) {
        blinkProgress += cdt * 14.0;
        if (blinkProgress >= math.pi) {
          isBlinking = false;
          blinkProgress = 0.0;
          blinkTimer = 2.4 + _rng.nextDouble() * 2.8;
        }
      }
    } else {
      isBlinking = false;
      blinkProgress = 0.0;
    }

    notifyListeners();
  }
}
