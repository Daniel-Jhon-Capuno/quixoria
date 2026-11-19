import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/state/app_state.dart';
import '../../data/special_nodes_data.dart';
import '../../models/mascot_wardrobe.dart';
import 'quixote_2d_character.dart';
import 'quixote_2d_engine.dart';

/// Alive, Duolingo-styled 2D cel-shaded vector character portrait for Campfire Parley.
///
/// Features:
/// - Smooth idle breathing bob, gentle head sway, and automatic natural eye blinking
/// - Springy squash-and-stretch reaction pop whenever [emotion] updates or tapped
/// - Big glossy Duolingo eyes with colored irises, dual white catchlights, and
///   emotion-driven eyelids, floating expressive eyebrows, rosy cheeks & animated mouths
/// - Bespoke multi-layered 2D vector styling for all 8 [CharacterArchetype]s
/// - Renders the user's live [DonQuixote2DCharacter] (with equipped wardrobe!) when
///   parleying with Don Quixote himself
class Parley2DCharacter extends StatefulWidget {
  final String characterName;
  final CharacterArchetype archetype;
  final Color cloakColor;
  final Color accentColor;
  final ParleyEmotion emotion;
  final double size;
  final VoidCallback? onTap;
  final bool pauseTickerInTests;

  const Parley2DCharacter({
    super.key,
    required this.characterName,
    required this.archetype,
    required this.cloakColor,
    required this.accentColor,
    required this.emotion,
    this.size = 166,
    this.onTap,
    this.pauseTickerInTests = true,
  });

  bool get isDonQuixote => characterName.toLowerCase().contains('quixote');

  @override
  State<Parley2DCharacter> createState() => _Parley2DCharacterState();
}

class _Parley2DCharacterState extends State<Parley2DCharacter>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _popController;

  bool get _isWidgetTest =>
      widget.pauseTickerInTests &&
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    if (!_isWidgetTest) {
      _idleController.repeat();
    } else {
      _idleController.value = 0.25;
    }

    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didUpdateWidget(covariant Parley2DCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.emotion != widget.emotion) {
      _triggerBounce();
    }
  }

  void _triggerBounce() {
    if (_isWidgetTest) return;
    _popController.forward(from: 0.0);
  }

  @override
  void dispose() {
    _idleController.dispose();
    _popController.dispose();
    super.dispose();
  }

  Quixote2DExpression _quixoteExpressionFor(ParleyEmotion e) {
    switch (e) {
      case ParleyEmotion.enthusiastic:
        return Quixote2DExpression.excited;
      case ParleyEmotion.joyful:
      case ParleyEmotion.warm:
      case ParleyEmotion.amused:
        return Quixote2DExpression.happy;
      case ParleyEmotion.thoughtful:
        return Quixote2DExpression.thinking;
      case ParleyEmotion.curious:
        return Quixote2DExpression.surprised;
      case ParleyEmotion.resolved:
        return Quixote2DExpression.determined;
      case ParleyEmotion.solemn:
      case ParleyEmotion.melancholy:
        return Quixote2DExpression.sad;
    }
  }

  Quixote2DPose _quixotePoseFor(ParleyEmotion e) {
    switch (e) {
      case ParleyEmotion.enthusiastic:
        return Quixote2DPose.celebration;
      case ParleyEmotion.joyful:
        return Quixote2DPose.jump;
      case ParleyEmotion.thoughtful:
      case ParleyEmotion.curious:
        return Quixote2DPose.thinking;
      case ParleyEmotion.warm:
      case ParleyEmotion.amused:
      case ParleyEmotion.resolved:
      case ParleyEmotion.solemn:
      case ParleyEmotion.melancholy:
        return Quixote2DPose.idle;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isDonQuixote) {
      QuixoteWardrobe wardrobe = QuixoteWardrobe.classic;
      try {
        wardrobe = context.watch<AppState>().equippedMascotWardrobe;
      } catch (_) {
        wardrobe = QuixoteWardrobe.classic;
      }
      return GestureDetector(
        key: const Key('parley_character_portrait'),
        onTap: () {
          _triggerBounce();
          widget.onTap?.call();
        },
        child: AnimatedBuilder(
          animation: _popController,
          builder: (_, child) {
            final bounce = _popController.isAnimating
                ? 1.0 + math.sin(_popController.value * math.pi) * 0.08
                : 1.0;
            return Transform.scale(scale: bounce, child: child);
          },
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Center(
              child: DonQuixote2DCharacter(
                size: widget.size * 0.96,
                pose: _quixotePoseFor(widget.emotion),
                expression: _quixoteExpressionFor(widget.emotion),
                wardrobe: wardrobe,
                interactive: false,
                pauseTickerInTests: widget.pauseTickerInTests,
                showShadow: true,
              ),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      key: const Key('parley_character_portrait'),
      onTap: () {
        _triggerBounce();
        widget.onTap?.call();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_idleController, _popController]),
        builder: (_, _) {
          final t = _idleController.value;
          final popT = _popController.value;
          // Squash-and-stretch spring pulse on emotion change or tap
          final popWave = _popController.isAnimating
              ? math.sin(popT * math.pi * 1.5) * (1.0 - popT)
              : 0.0;
          return SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _DuolingoParleyCharacterPainter(
                characterName: widget.characterName,
                archetype: widget.archetype,
                cloakColor: widget.cloakColor,
                accentColor: widget.accentColor,
                emotion: widget.emotion,
                t: t,
                popWave: popWave,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DuolingoParleyCharacterPainter extends CustomPainter {
  final String characterName;
  final CharacterArchetype archetype;
  final Color cloakColor;
  final Color accentColor;
  final ParleyEmotion emotion;
  final double t;
  final double popWave;

  _DuolingoParleyCharacterPainter({
    required this.characterName,
    required this.archetype,
    required this.cloakColor,
    required this.accentColor,
    required this.emotion,
    required this.t,
    required this.popWave,
  });

  static const double _kSize = 260.0;
  static const double _deg = math.pi / 180.0;

  Paint _fill(Color c, [double alpha = 1.0]) => Paint()
    ..color = alpha < 1.0 ? c.withValues(alpha: alpha.clamp(0.0, 1.0)) : c
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  Paint _stroke(
    Color c,
    double width, {
    StrokeCap cap = StrokeCap.round,
    StrokeJoin join = StrokeJoin.round,
    double alpha = 1.0,
  }) =>
      Paint()
        ..color = alpha < 1.0 ? c.withValues(alpha: alpha.clamp(0.0, 1.0)) : c
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = cap
        ..strokeJoin = join
        ..isAntiAlias = true;

  Color _darken(Color c, double amt) =>
      Color.alphaBlend(Colors.black.withValues(alpha: amt), c);

  Color _lighten(Color c, double amt) =>
      Color.alphaBlend(Colors.white.withValues(alpha: amt), c);

  bool get _isYouthfulMariner => characterName.toLowerCase().contains('jim');
  bool get _isFemaleGothic => characterName.toLowerCase().contains('nelly');

  // Character-tailored palettes matching Don Quixote's rich cel-shaded warmth
  Color get _skinBase {
    switch (archetype) {
      case CharacterArchetype.gothicLord:
        return const Color(0xFFF3E4DA);
      case CharacterArchetype.gardenGirl:
      case CharacterArchetype.regencyLady:
        return const Color(0xFFFFD6BA);
      case CharacterArchetype.mariner:
        return _isYouthfulMariner ? const Color(0xFFFFCEAA) : const Color(0xFFF3BD97);
      case CharacterArchetype.woodland:
        return const Color(0xFFC58A58); // Soft velvety river-rat fur!
      case CharacterArchetype.detective:
        return const Color(0xFFFCD2B3);
      case CharacterArchetype.knight:
      case CharacterArchetype.sage:
        return const Color(0xFFFFD0AE);
    }
  }

  Color get _skinShadow {
    if (archetype == CharacterArchetype.woodland) return const Color(0xFF9C663B);
    if (archetype == CharacterArchetype.gothicLord) return const Color(0xFFD9C2BA);
    return _darken(_skinBase, 0.14);
  }

  Color get _skinHighlight {
    if (archetype == CharacterArchetype.woodland) return const Color(0xFFE0AC7C);
    return _lighten(_skinBase, 0.36);
  }

  Color get _hairBase {
    switch (archetype) {
      case CharacterArchetype.gardenGirl:
        return const Color(0xFF6B3E26);
      case CharacterArchetype.woodland:
        return const Color(0xFF7B4A26);
      case CharacterArchetype.detective:
        return const Color(0xFF282633);
      case CharacterArchetype.mariner:
        return _isYouthfulMariner ? const Color(0xFF6E4323) : const Color(0xFF3E3A3C);
      case CharacterArchetype.regencyLady:
        return const Color(0xFF5D3422);
      case CharacterArchetype.gothicLord:
        return const Color(0xFF1F1A2C);
      case CharacterArchetype.knight:
        return const Color(0xFF3D281E);
      case CharacterArchetype.sage:
        return const Color(0xFFCFD4DF);
    }
  }

  Color get _irisColor {
    switch (archetype) {
      case CharacterArchetype.gardenGirl:
        return const Color(0xFF2E7D5A);
      case CharacterArchetype.woodland:
        return const Color(0xFF4A2C1B);
      case CharacterArchetype.detective:
        return const Color(0xFF3A506B);
      case CharacterArchetype.mariner:
        return const Color(0xFF2B6CB0);
      case CharacterArchetype.regencyLady:
        return const Color(0xFF5A3B28);
      case CharacterArchetype.gothicLord:
        return const Color(0xFF4C3566);
      case CharacterArchetype.knight:
        return const Color(0xFF432818);
      case CharacterArchetype.sage:
        return const Color(0xFF3E4C5E);
    }
  }

  /// Natural smooth blink curve every cycle (~3.6s), open 93% of the time.
  double get _blinkAmount {
    if (emotion == ParleyEmotion.joyful) return 0.0;
    if (t > 0.88 && t < 0.96) {
      final p = (t - 0.88) / 0.08;
      return math.sin(p * math.pi).clamp(0.0, 1.0);
    }
    return 0.0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / _kSize, size.height / _kSize);
    final ox = (size.width - _kSize * scale) * 0.5;
    final oy = (size.height - _kSize * scale) * 0.5;

    canvas.save();
    canvas.translate(ox, oy);
    canvas.scale(scale, scale);

    final angle = t * 2 * math.pi;
    final breatheY = math.sin(angle) * 3.0;
    final swayDeg = math.sin(angle * 0.5) * 2.2;
    final fireFlicker = 0.72 + 0.28 * math.sin(angle * 2.0 + 0.6);

    // Emotion-based subtle posture shift
    final double postureY = switch (emotion) {
      ParleyEmotion.enthusiastic => -4.5 + math.sin(angle * 2.0).abs() * -3.5,
      ParleyEmotion.joyful => -2.5,
      ParleyEmotion.melancholy => 4.5,
      ParleyEmotion.solemn => 2.0,
      ParleyEmotion.resolved => -2.0,
      _ => 0.0,
    };
    final double headTiltDeg = switch (emotion) {
      ParleyEmotion.curious => 5.5,
      ParleyEmotion.amused => -4.0,
      ParleyEmotion.thoughtful => 3.5,
      ParleyEmotion.melancholy => -5.5,
      ParleyEmotion.warm => 2.5,
      ParleyEmotion.enthusiastic => math.sin(angle * 2.0) * 3.5,
      _ => 0.0,
    };

    // Squash & stretch root around center-bottom bust anchor
    final sqY = (1.0 + popWave * 0.11).clamp(0.88, 1.14);
    final sqX = 1.0 / math.sqrt(sqY);

    canvas.save();
    canvas.translate(130.0, 232.0);
    canvas.scale(sqX, sqY);
    canvas.translate(-130.0, -232.0);

    // 1. SHOULDERS, CLOAK & OUTFIT COLLAR
    canvas.save();
    canvas.translate(0.0, breatheY * 0.6 + postureY * 0.4);
    _drawOutfitShoulders(canvas, fireFlicker);
    canvas.restore();

    // 2. HEAD RIG (Breathes, tilts with emotion, cel-shaded just like Don Quixote!)
    canvas.save();
    canvas.translate(130.0, 134.0 + breatheY + postureY);
    canvas.rotate((swayDeg + headTiltDeg) * _deg);

    // 2A. Back hair / rear hat brim / rear cape collar behind head
    _drawBackHairAndBackHat(canvas);

    // 2B. Ears
    _drawEars(canvas);

    // 2C. Neck
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-17, 46, 34, 34), const Radius.circular(14)),
      _fill(_skinShadow),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-15, 44, 24, 28), const Radius.circular(12)),
      _fill(_skinBase),
    );

    // 2D. Chibi-Duolingo Squircle Head Base
    final headRRect = RRect.fromRectAndCorners(
      const Rect.fromLTWH(-64, -64, 128, 122),
      topLeft: const Radius.elliptical(56, 54),
      topRight: const Radius.elliptical(56, 54),
      bottomLeft: const Radius.elliptical(54, 52),
      bottomRight: const Radius.elliptical(54, 52),
    );
    canvas.drawRRect(headRRect, _fill(_skinBase));

    // Cel-shading clipped inside head (matches Don Quixote's 3-tone shading!)
    canvas.save();
    canvas.clipRRect(headRRect);

    // Right-side shadow crescent
    final shade = Path()
      ..moveTo(32, -70)
      ..cubicTo(74, -36, 76, 62, -38, 66)
      ..cubicTo(14, 54, 46, 22, 42, -70)
      ..close();
    canvas.drawPath(shade, _fill(_skinShadow, 0.56));

    // Warm flickering campfire rim-light kissing the lower-left jaw!
    final rimColor = archetype == CharacterArchetype.gothicLord
        ? const Color(0xFFC77DFF)
        : const Color(0xFFFFA94D);
    final rim = Path()
      ..moveTo(-66, -12)
      ..cubicTo(-64, 36, -34, 62, 12, 62)
      ..cubicTo(-26, 54, -48, 30, -52, -12)
      ..close();
    canvas.drawPath(rim, _fill(rimColor, 0.24 * fireFlicker));

    // Top forehead light sheen
    canvas.save();
    canvas.translate(-22, -34);
    canvas.rotate(-16 * _deg);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 38, height: 18),
      _fill(_skinHighlight, 0.52),
    );
    canvas.restore();

    // Woodland cream muzzle patch for Water Rat!
    if (archetype == CharacterArchetype.woodland) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 26), width: 74, height: 52),
        _fill(const Color(0xFFFFEBD2)),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 34), width: 64, height: 34),
        _fill(const Color(0xFFF3D5B3), 0.55),
      );
    }

    canvas.restore(); // End head clip

    // 2E. Rosy Cheeks (emotion-responsive)
    _drawCheeks(canvas);

    // 2F. Facial Hair (if applicable for Mariner / Knight / Sage)
    _drawBeardBase(canvas);

    // 2G. Oversized Glossy Duolingo Eyes
    _drawDuolingoEyes(canvas);

    // 2H. Nose & Woodland Whiskers
    _drawNose(canvas);

    // 2I. Expressive Animated Mouth
    _drawMouth(canvas);

    // 2J. Floating Chunky Eyebrows
    _drawEyebrows(canvas);

    // 2K. Front Hair Bangs, Hats & Accessories
    _drawFrontHairAndHat(canvas, angle);

    canvas.restore(); // End Head Rig

    // 3. EXPRESSIVE 2D EMOTION FX OVERLAY (Sparkles, Hearts, Glints, Mist)
    _drawEmotionFX(canvas, angle);

    canvas.restore(); // End squash & stretch root
    canvas.restore(); // End viewport scale
  }

  void _drawOutfitShoulders(Canvas canvas, double fireFlicker) {
    final darkCloak = _darken(cloakColor, 0.26);
    final lightCloak = _lighten(cloakColor, 0.14);

    // Main rounded shoulders / cape bust
    final bust = Path()
      ..moveTo(46, 260)
      ..cubicTo(48, 206, 72, 184, 130, 184)
      ..cubicTo(188, 184, 212, 206, 214, 260)
      ..close();
    canvas.drawPath(bust, _fill(cloakColor));

    // Right-side shadow fold on cloak
    final cloakShade = Path()
      ..moveTo(148, 186)
      ..cubicTo(192, 190, 211, 212, 214, 260)
      ..lineTo(156, 260)
      ..cubicTo(162, 224, 160, 202, 148, 186)
      ..close();
    canvas.drawPath(cloakShade, _fill(darkCloak, 0.55));

    // Firelit left shoulder rim highlight
    final shoulderRim = Path()
      ..moveTo(52, 256)
      ..cubicTo(54, 212, 74, 192, 108, 188)
      ..cubicTo(82, 198, 66, 218, 64, 256)
      ..close();
    canvas.drawPath(shoulderRim, _fill(lightCloak, 0.45 * fireFlicker));

    // Archetype-specific collars, scarves, cravats & clasps!
    switch (archetype) {
      case CharacterArchetype.woodland:
        // Cozy striped riverbank scarf
        final scarf = RRect.fromRectAndRadius(
          const Rect.fromLTWH(82, 182, 96, 24),
          const Radius.circular(12),
        );
        canvas.drawRRect(scarf, _fill(const Color(0xFFD9534F)));
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(96, 182, 14, 24), const Radius.circular(4)),
          _fill(const Color(0xFFFFD166)),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(138, 182, 14, 24), const Radius.circular(4)),
          _fill(const Color(0xFFFFD166)),
        );
        // Hanging scarf tail
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(142, 196, 22, 48), const Radius.circular(9)),
          _fill(const Color(0xFFC0392B)),
        );
        canvas.drawRect(const Rect.fromLTWH(142, 214, 22, 8), _fill(const Color(0xFFFFD166)));
        // Brass waistcoat buttons
        canvas.drawCircle(const Offset(122, 226), 4.5, _fill(accentColor));
        canvas.drawCircle(const Offset(122, 244), 4.5, _fill(accentColor));
        break;

      case CharacterArchetype.detective:
        // Sharp upturned Victorian coat lapels + silk cravat
        final leftLapel = Path()
          ..moveTo(92, 186)
          ..lineTo(76, 208)
          ..lineTo(124, 232)
          ..lineTo(114, 186)
          ..close();
        final rightLapel = Path()
          ..moveTo(168, 186)
          ..lineTo(184, 208)
          ..lineTo(136, 232)
          ..lineTo(146, 186)
          ..close();
        canvas.drawPath(leftLapel, _fill(lightCloak));
        canvas.drawPath(rightLapel, _fill(darkCloak));
        // Crisp ivory shirt V + burgundy cravat
        final shirtV = Path()
          ..moveTo(114, 186)
          ..lineTo(130, 230)
          ..lineTo(146, 186)
          ..close();
        canvas.drawPath(shirtV, _fill(const Color(0xFFFDF8EE)));
        canvas.drawCircle(const Offset(130, 202), 8, _fill(const Color(0xFF9B2335)));
        canvas.drawCircle(const Offset(130, 202), 3, _fill(accentColor));
        // Gleaming brass magnifying glass tucked on left
        canvas.save();
        canvas.translate(82, 232);
        canvas.rotate(-28 * _deg);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-3, 12, 6, 20), const Radius.circular(3)),
          _fill(const Color(0xFF6B3E26)),
        );
        canvas.drawCircle(Offset.zero, 13, _fill(const Color(0xFFB3E5FC), 0.55));
        canvas.drawCircle(Offset.zero, 13, _stroke(accentColor, 3.8));
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: 8.5),
          -2.4,
          1.1,
          false,
          _stroke(Colors.white, 2.2, alpha: 0.85),
        );
        canvas.restore();
        break;

      case CharacterArchetype.gardenGirl:
        // Botanical Peter Pan ivory collar + golden rose brooch
        final leftCollar = Path()
          ..moveTo(130, 198)
          ..quadraticBezierTo(106, 212, 92, 194)
          ..quadraticBezierTo(104, 182, 124, 186)
          ..close();
        final rightCollar = Path()
          ..moveTo(130, 198)
          ..quadraticBezierTo(154, 212, 168, 194)
          ..quadraticBezierTo(156, 182, 136, 186)
          ..close();
        canvas.drawPath(leftCollar, _fill(const Color(0xFFFFFAF0)));
        canvas.drawPath(rightCollar, _fill(const Color(0xFFF5ECE0)));
        canvas.drawCircle(const Offset(130, 202), 8, _fill(accentColor));
        canvas.drawCircle(const Offset(130, 202), 4.5, _fill(const Color(0xFFE05776)));
        break;

      case CharacterArchetype.regencyLady:
        // Soft ivory lace shawl ruff & gold locket
        final shawl = Path()
          ..moveTo(86, 190)
          ..quadraticBezierTo(130, 224, 174, 190)
          ..quadraticBezierTo(160, 232, 130, 234)
          ..quadraticBezierTo(100, 232, 86, 190)
          ..close();
        canvas.drawPath(shawl, _fill(const Color(0xFFFFF8EE), 0.92));
        // Gold chain + oval locket
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(130, 188), width: 42, height: 34),
          0.35,
          2.44,
          false,
          _stroke(accentColor, 2.0),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(130, 208), width: 12, height: 15),
          _fill(accentColor),
        );
        canvas.drawCircle(const Offset(128, 205), 2.2, _fill(Colors.white, 0.8));
        break;

      case CharacterArchetype.gothicLord:
        // Tall sculpted Gothic high collar + silver diamond brooch
        final leftWing = Path()
          ..moveTo(96, 192)
          ..lineTo(66, 146)
          ..lineTo(86, 140)
          ..lineTo(116, 192)
          ..close();
        final rightWing = Path()
          ..moveTo(164, 192)
          ..lineTo(194, 146)
          ..lineTo(174, 140)
          ..lineTo(144, 192)
          ..close();
        canvas.drawPath(leftWing, _fill(darkCloak));
        canvas.drawPath(rightWing, _fill(darkCloak));
        canvas.drawPath(leftWing, _stroke(accentColor, 2.2, alpha: 0.7));
        canvas.drawPath(rightWing, _stroke(accentColor, 2.2, alpha: 0.7));
        // Cravat + glowing amethyst/silver brooch
        final cravat = Path()
          ..moveTo(114, 188)
          ..lineTo(146, 188)
          ..lineTo(138, 232)
          ..lineTo(122, 232)
          ..close();
        canvas.drawPath(cravat, _fill(const Color(0xFFE8DFF2)));
        final gem = Path()
          ..moveTo(130, 196)
          ..lineTo(139, 206)
          ..lineTo(130, 216)
          ..lineTo(121, 206)
          ..close();
        canvas.drawPath(gem, _fill(accentColor));
        canvas.drawPath(gem, _stroke(Colors.white, 1.8, alpha: 0.85));
        break;

      case CharacterArchetype.mariner:
        // Ribbed cream fisherman turtleneck + double-breasted gold buttons
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(102, 178, 56, 26), const Radius.circular(11)),
          _fill(const Color(0xFFF3E9D2)),
        );
        for (final lx in const [114.0, 124.0, 136.0, 146.0]) {
          canvas.drawLine(
            Offset(lx, 181),
            Offset(lx, 201),
            _stroke(const Color(0xFFD7C8AA), 2.0),
          );
        }
        canvas.drawCircle(const Offset(104, 224), 5.5, _fill(accentColor));
        canvas.drawCircle(const Offset(156, 224), 5.5, _fill(accentColor));
        canvas.drawCircle(const Offset(104, 244), 5.5, _fill(accentColor));
        canvas.drawCircle(const Offset(156, 244), 5.5, _fill(accentColor));
        break;

      case CharacterArchetype.knight:
        // Gleaming steel shoulder pauldrons & golden cape clasp
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(76, 204), width: 42, height: 30),
          _fill(const Color(0xFF9FB0C4)),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(184, 204), width: 42, height: 30),
          _fill(const Color(0xFF8193A8)),
        );
        canvas.drawCircle(const Offset(130, 200), 10, _fill(accentColor));
        canvas.drawCircle(const Offset(130, 200), 5, _fill(const Color(0xFFFFF4C2)));
        break;

      case CharacterArchetype.sage:
        // Draped ivory scholar stole + gold laurel clasp
        final stole = Path()
          ..moveTo(94, 186)
          ..quadraticBezierTo(130, 218, 166, 186)
          ..lineTo(156, 222)
          ..quadraticBezierTo(130, 236, 104, 222)
          ..close();
        canvas.drawPath(stole, _fill(const Color(0xFFF6EFE0), 0.92));
        canvas.drawCircle(const Offset(130, 206), 8.5, _fill(accentColor));
        canvas.drawCircle(const Offset(130, 206), 4.5, _fill(cloakColor));
        break;
    }
  }

  void _drawBackHairAndBackHat(Canvas canvas) {
    final darkHair = _darken(_hairBase, 0.25);

    switch (archetype) {
      case CharacterArchetype.gardenGirl:
        // Full rounded bob volume behind ears & neck
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, 6), width: 150, height: 132),
          _fill(darkHair),
        );
        canvas.drawCircle(const Offset(-56, 36), 24, _fill(_hairBase));
        canvas.drawCircle(const Offset(56, 36), 24, _fill(_hairBase));
        break;

      case CharacterArchetype.regencyLady:
        // High sculpted Regency chignon bun + soft back curls
        canvas.drawCircle(const Offset(0, -76), 28, _fill(darkHair));
        canvas.drawCircle(const Offset(-6, -79), 22, _fill(_hairBase));
        canvas.drawCircle(const Offset(-56, 22), 18, _fill(darkHair));
        canvas.drawCircle(const Offset(56, 22), 18, _fill(darkHair));
        break;

      case CharacterArchetype.gothicLord:
        if (_isFemaleGothic) {
          canvas.drawOval(
            Rect.fromCenter(center: const Offset(0, 8), width: 146, height: 128),
            _fill(darkHair),
          );
        } else {
          // Dramatic swept back collar-length gothic locks
          canvas.drawCircle(const Offset(-54, 12), 24, _fill(darkHair));
          canvas.drawCircle(const Offset(54, 12), 24, _fill(darkHair));
          canvas.drawCircle(const Offset(-48, 34), 18, _fill(_hairBase));
          canvas.drawCircle(const Offset(48, 34), 18, _fill(_hairBase));
        }
        break;

      case CharacterArchetype.sage:
        // Swept silver side puffs
        canvas.drawCircle(const Offset(-58, -4), 20, _fill(const Color(0xFFBDC3D1)));
        canvas.drawCircle(const Offset(58, -4), 20, _fill(const Color(0xFFBDC3D1)));
        canvas.drawCircle(const Offset(-54, 16), 17, _fill(_hairBase));
        canvas.drawCircle(const Offset(54, 16), 17, _fill(_hairBase));
        break;

      case CharacterArchetype.knight:
        // Sweeping back cavalier hat brim
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, -48), width: 178, height: 42),
          _fill(_darken(cloakColor, 0.35)),
        );
        break;

      case CharacterArchetype.mariner:
        // Wide back brim of captain's tricorne
        final backHat = Path()
          ..moveTo(-88, -40)
          ..quadraticBezierTo(0, -96, 88, -40)
          ..quadraticBezierTo(0, -24, -88, -40)
          ..close();
        canvas.drawPath(backHat, _fill(_darken(cloakColor, 0.35)));
        break;

      case CharacterArchetype.detective:
      case CharacterArchetype.woodland:
        break;
    }
  }

  void _drawEars(Canvas canvas) {
    if (archetype == CharacterArchetype.woodland) {
      // Adorable round fuzzy Water Rat ears sitting high on head!
      for (final side in const [-1.0, 1.0]) {
        canvas.drawCircle(Offset(side * 48, -48), 22, _fill(_hairBase));
        canvas.drawCircle(Offset(side * 48, -48), 16, _fill(_skinBase));
        canvas.drawCircle(Offset(side * 48, -46), 10, _fill(const Color(0xFFFFB5A7)));
      }
      return;
    }

    for (final side in const [-1.0, 1.0]) {
      canvas.drawCircle(Offset(side * 64, 6), 14, _fill(_skinBase));
      canvas.drawCircle(Offset(side * 64, 7), 8, _fill(_skinShadow, 0.72));
    }
  }

  void _drawCheeks(Canvas canvas) {
    final double blushAlpha = switch (emotion) {
      ParleyEmotion.joyful || ParleyEmotion.enthusiastic => 0.46,
      ParleyEmotion.warm => 0.40,
      ParleyEmotion.curious || ParleyEmotion.amused => 0.28,
      ParleyEmotion.thoughtful || ParleyEmotion.resolved => 0.16,
      ParleyEmotion.solemn || ParleyEmotion.melancholy => 0.0,
    };
    if (blushAlpha <= 0.0) return;

    final blushColor = archetype == CharacterArchetype.gothicLord
        ? const Color(0xFFD88CA8)
        : const Color(0xFFFF867C);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-38, 16), width: 26, height: 15),
      _fill(blushColor, blushAlpha),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(38, 16), width: 26, height: 15),
      _fill(blushColor, blushAlpha),
    );
  }

  void _drawBeardBase(Canvas canvas) {
    if (archetype == CharacterArchetype.sage) {
      final beard = Path()
        ..moveTo(-36, 30)
        ..cubicTo(-36, 62, -16, 78, 0, 82)
        ..cubicTo(16, 78, 36, 62, 36, 30)
        ..close();
      canvas.drawPath(beard, _fill(const Color(0xFFE3E7F0)));
      canvas.drawPath(
        Path()
          ..moveTo(8, 32)
          ..cubicTo(26, 36, 34, 54, 24, 68)
          ..cubicTo(16, 76, 6, 80, 0, 82)
          ..cubicTo(12, 66, 18, 48, 8, 32)
          ..close(),
        _fill(const Color(0xFFC7CEDB), 0.7),
      );
    } else if (archetype == CharacterArchetype.mariner && !_isYouthfulMariner) {
      final beard = Path()
        ..moveTo(-40, 26)
        ..cubicTo(-42, 58, -22, 72, 0, 74)
        ..cubicTo(22, 72, 42, 58, 40, 26)
        ..cubicTo(22, 34, -22, 34, -40, 26)
        ..close();
      canvas.drawPath(beard, _fill(_hairBase));
    } else if (archetype == CharacterArchetype.knight) {
      final goatee = Path()
        ..moveTo(-14, 46)
        ..quadraticBezierTo(0, 70, 14, 46)
        ..close();
      canvas.drawPath(goatee, _fill(_hairBase));
    }
  }

  void _drawDuolingoEyes(Canvas canvas) {
    final blink = _blinkAmount;
    final bool isJoyArc = emotion == ParleyEmotion.joyful;
    final bool isSparkleStar = emotion == ParleyEmotion.enthusiastic;

    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 25.0, -3.0);

      if (isJoyArc) {
        // Classic joyful Duolingo happy arched eyes!
        final happyArc = Path()
          ..moveTo(-13, 3)
          ..quadraticBezierTo(0, -13, 13, 3);
        canvas.drawPath(happyArc, _stroke(const Color(0xFF281914), 5.4));
        canvas.restore();
        continue;
      }

      // Expressive Duolingo Sclera
      final eyeScale = emotion == ParleyEmotion.curious ? 1.08 : 1.0;
      canvas.scale(eyeScale, eyeScale);

      final sclera = Rect.fromCenter(center: Offset.zero, width: 29, height: 34);
      canvas.drawOval(sclera, _fill(Colors.white));
      canvas.drawOval(sclera, _stroke(_skinShadow, 1.5, alpha: 0.7));

      // Clip pupil + eyelids cleanly inside sclera
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 28, height: 33)));

      // Emotion-based pupil gaze offset
      double px = 0.0;
      double py = 0.0;
      switch (emotion) {
        case ParleyEmotion.thoughtful:
          px = 3.5;
          py = -3.0;
          break;
        case ParleyEmotion.melancholy:
          py = 4.2;
          break;
        case ParleyEmotion.amused:
          px = 3.0;
          py = -1.0;
          break;
        case ParleyEmotion.curious:
          px = -1.5;
          py = -1.5;
          break;
        case ParleyEmotion.enthusiastic:
          py = -1.5;
          break;
        default:
          break;
      }

      canvas.save();
      canvas.translate(px, py);

      // Rich colored iris + dark pupil center + luminous lower iris crescent
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 20, height: 24),
        _fill(_darken(_irisColor, 0.42)),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 3), width: 16, height: 17),
        _fill(_irisColor),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -1), width: 11, height: 13),
        _fill(const Color(0xFF1A1210)),
      );
      // Warm glowing lower iris highlight
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 7.5), width: 11, height: 5.5),
        _fill(_lighten(_irisColor, 0.36), 0.72),
      );

      // Dual Duolingo glossy white catchlights (or sparkling 4-point star for Enthusiastic!)
      if (isSparkleStar) {
        final starPulse = 1.0 + math.sin(t * 4 * math.pi) * 0.16;
        canvas.save();
        canvas.translate(-3.5, -4.5);
        canvas.scale(starPulse, starPulse);
        _drawFourPointStar(canvas, 5.2, const Color(0xFFFFF8D6));
        canvas.restore();
        canvas.drawCircle(const Offset(4.0, 4.0), 2.2, _fill(Colors.white, 0.92));
      } else {
        canvas.drawCircle(const Offset(-3.8, -4.8), 4.0, _fill(Colors.white));
        canvas.drawCircle(const Offset(3.6, 3.8), 1.9, _fill(Colors.white, 0.88));
      }

      // Soft glistening tear-light for melancholy
      if (emotion == ParleyEmotion.melancholy) {
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(-2, 12), width: 10, height: 4),
          _fill(const Color(0xFFBEE3F8), 0.72),
        );
      }

      canvas.restore(); // End pupil

      // Emotion-driven upper & lower eyelids
      double upperY = 0.0;
      double upperRot = 0.0;
      double lowerY = 0.0;

      switch (emotion) {
        case ParleyEmotion.melancholy:
          upperY = 10.5;
          upperRot = side * 17.0;
          break;
        case ParleyEmotion.solemn:
          upperY = 9.5;
          lowerY = -3.0;
          break;
        case ParleyEmotion.resolved:
          upperY = 11.0;
          upperRot = -side * 19.0;
          lowerY = -5.0;
          break;
        case ParleyEmotion.amused:
          upperY = side < 0 ? 10.0 : 5.5;
          lowerY = -4.5;
          break;
        case ParleyEmotion.thoughtful:
          upperY = side < 0 ? 9.0 : 4.0;
          lowerY = -4.0;
          break;
        case ParleyEmotion.warm:
          lowerY = -5.5;
          break;
        case ParleyEmotion.curious:
        case ParleyEmotion.enthusiastic:
        case ParleyEmotion.joyful:
          break;
      }

      // Apply smooth automatic blink on top of emotion lids
      upperY = upperY + (19.0 - upperY) * blink;
      lowerY = lowerY + (-15.0 - lowerY) * blink;

      if (upperY > 0.2) {
        canvas.save();
        canvas.translate(0, upperY);
        canvas.rotate(upperRot * _deg);
        canvas.drawRect(const Rect.fromLTWH(-22, -38, 44, 22), _fill(_skinBase));
        canvas.drawLine(
          const Offset(-22, -16),
          const Offset(22, -16),
          _stroke(_darken(_skinShadow, 0.35), 2.4),
        );
        canvas.restore();
      }
      if (lowerY < -0.2) {
        canvas.save();
        canvas.translate(0, lowerY);
        canvas.drawRect(const Rect.fromLTWH(-22, 18, 44, 20), _fill(_skinBase));
        canvas.drawLine(
          const Offset(-22, 18),
          const Offset(22, 18),
          _stroke(_darken(_skinShadow, 0.25), 1.8),
        );
        canvas.restore();
      }

      canvas.restore(); // End eye clip

      // Subtle feminine lashes for gardenGirl, regencyLady & Nelly Dean
      if (archetype == CharacterArchetype.gardenGirl ||
          archetype == CharacterArchetype.regencyLady ||
          _isFemaleGothic) {
        final lash = Path()
          ..moveTo(side * 12, -11)
          ..quadraticBezierTo(side * 16, -13, side * 17, -16);
        canvas.drawPath(lash, _stroke(const Color(0xFF281914), 2.3));
      }

      canvas.restore(); // End eye pivot
    }
  }

  void _drawNose(Canvas canvas) {
    if (archetype == CharacterArchetype.woodland) {
      // Cute shiny button nose + 3 charming whiskers each side!
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 14), width: 15, height: 11),
        _fill(const Color(0xFF2B1A14)),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(-2.5, 11.5), width: 5, height: 3),
        _fill(Colors.white, 0.8),
      );
      for (final side in const [-1.0, 1.0]) {
        for (final dy in const [-3.0, 2.0, 7.0]) {
          canvas.drawLine(
            Offset(side * 17, 17 + dy * 0.5),
            Offset(side * 44, 15 + dy),
            _stroke(const Color(0xFF5D3A22), 1.9, alpha: 0.72),
          );
        }
      }
      return;
    }

    // Soft cute Duolingo button/curved nose
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 12), width: 11, height: 8),
      _fill(_skinShadow, 0.65),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-1.5, 10.5), width: 5, height: 3),
      _fill(_skinHighlight, 0.55),
    );
  }

  void _drawMouth(Canvas canvas) {
    const double my = 29.0;
    const ink = Color(0xFF3A1D19);

    switch (emotion) {
      case ParleyEmotion.enthusiastic:
      case ParleyEmotion.joyful:
        // Wide joyful open Duolingo mouth with cherry interior, pink tongue & teeth strip!
        final w = emotion == ParleyEmotion.enthusiastic ? 21.0 : 18.0;
        final h = emotion == ParleyEmotion.enthusiastic ? 19.0 : 15.0;
        final mouthPath = Path()
          ..moveTo(-w, my - 2)
          ..quadraticBezierTo(0, my + 2, w, my - 2)
          ..quadraticBezierTo(w * 0.85, my + h, 0, my + h)
          ..quadraticBezierTo(-w * 0.85, my + h, -w, my - 2)
          ..close();
        canvas.drawPath(mouthPath, _fill(const Color(0xFF7B1E2B)));

        canvas.save();
        canvas.clipPath(mouthPath);
        // Upper crisp white teeth strip
        canvas.drawRect(Rect.fromLTWH(-w, my - 3, w * 2, 6.2), _fill(Colors.white));
        // Warm pink tongue arc
        canvas.drawOval(
          Rect.fromCenter(center: Offset(0, my + h - 1), width: w * 1.15, height: h * 0.8),
          _fill(const Color(0xFFFF7A8A)),
        );
        canvas.restore();
        canvas.drawPath(mouthPath, _stroke(ink, 2.4));
        break;

      case ParleyEmotion.warm:
        final p = Path()
          ..moveTo(-16, my)
          ..quadraticBezierTo(0, my + 14, 16, my);
        canvas.drawPath(p, _stroke(ink, 4.0));
        break;

      case ParleyEmotion.amused:
        // Knowing clever Regency/Holmesian half-smirk
        final p = Path()
          ..moveTo(-12, my + 4)
          ..quadraticBezierTo(4, my + 6, 17, my - 4);
        canvas.drawPath(p, _stroke(ink, 3.8));
        break;

      case ParleyEmotion.curious:
        // Intrigued soft open oval / small curious smile
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(1, my + 3), width: 12, height: 10),
          _fill(const Color(0xFF7B1E2B)),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(1, my + 3), width: 12, height: 10),
          _stroke(ink, 2.4),
        );
        break;

      case ParleyEmotion.thoughtful:
        final p = Path()
          ..moveTo(-11, my + 3)
          ..quadraticBezierTo(1, my + 5, 12, my + 1);
        canvas.drawPath(p, _stroke(ink, 3.4));
        break;

      case ParleyEmotion.resolved:
        final p = Path()
          ..moveTo(-14, my + 2)
          ..quadraticBezierTo(0, my + 9, 15, my - 1);
        canvas.drawPath(p, _stroke(ink, 3.8));
        break;

      case ParleyEmotion.solemn:
        final p = Path()
          ..moveTo(-12, my + 4)
          ..quadraticBezierTo(0, my + 2, 12, my + 4);
        canvas.drawPath(p, _stroke(ink, 3.4));
        break;

      case ParleyEmotion.melancholy:
        final p = Path()
          ..moveTo(-13, my + 9)
          ..quadraticBezierTo(0, my - 1, 13, my + 9);
        canvas.drawPath(p, _stroke(ink, 3.6));
        break;
    }

    // Knight's charming curled mustache above mouth
    if (archetype == CharacterArchetype.knight) {
      for (final side in const [-1.0, 1.0]) {
        final stache = Path()
          ..moveTo(0, my - 7)
          ..cubicTo(side * 12, my - 11, side * 24, my - 2, side * 30, my - 8)
          ..cubicTo(side * 24, my + 4, side * 10, my + 2, 0, my - 2)
          ..close();
        canvas.drawPath(stache, _fill(_hairBase));
      }
    }
  }

  void _drawEyebrows(Canvas canvas) {
    final browColor = archetype == CharacterArchetype.sage
        ? const Color(0xFFA7B0C2)
        : _darken(_hairBase, 0.08);

    double lY = -28, rY = -28, lRot = -5, rRot = 5;
    switch (emotion) {
      case ParleyEmotion.joyful:
        lY = -32;
        rY = -32;
        lRot = -11;
        rRot = 11;
        break;
      case ParleyEmotion.enthusiastic:
        final hop = math.sin(t * 4 * math.pi) * 2.2;
        lY = -35 + hop;
        rY = -35 + hop;
        lRot = -12;
        rRot = 12;
        break;
      case ParleyEmotion.warm:
        lY = -31;
        rY = -31;
        lRot = -8;
        rRot = 8;
        break;
      case ParleyEmotion.curious:
        lY = -27;
        rY = -36;
        lRot = -4;
        rRot = 14;
        break;
      case ParleyEmotion.amused:
        lY = -26;
        rY = -34;
        lRot = 8;
        rRot = 14;
        break;
      case ParleyEmotion.thoughtful:
        lY = -26;
        rY = -33;
        lRot = 8;
        rRot = 10;
        break;
      case ParleyEmotion.resolved:
        lY = -25;
        rY = -25;
        lRot = 16;
        rRot = -16;
        break;
      case ParleyEmotion.solemn:
        lY = -25;
        rY = -25;
        lRot = 8;
        rRot = -8;
        break;
      case ParleyEmotion.melancholy:
        lY = -29;
        rY = -29;
        lRot = -19;
        rRot = 19;
        break;
    }

    for (final isRight in const [false, true]) {
      final side = isRight ? 1.0 : -1.0;
      canvas.save();
      canvas.translate(side * 25.0, isRight ? rY : lY);
      canvas.rotate((isRight ? rRot : lRot) * _deg);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-14, -4, 28, 7.5), const Radius.circular(4)),
        _fill(browColor),
      );
      canvas.restore();
    }
  }

  void _drawFrontHairAndHat(Canvas canvas, double angle) {
    final lightHair = _lighten(_hairBase, 0.16);
    final darkCloak = _darken(cloakColor, 0.22);

    switch (archetype) {
      case CharacterArchetype.gardenGirl:
        // Sweeping bangs + twin chestnut temple locks + blooming garden rose & gold ribbon!
        final bangs = Path()
          ..moveTo(-66, -12)
          ..cubicTo(-64, -68, -24, -74, 0, -72)
          ..cubicTo(32, -74, 66, -64, 66, -12)
          ..cubicTo(52, -34, 34, -42, 16, -34)
          ..cubicTo(4, -26, -6, -42, -24, -36)
          ..cubicTo(-44, -30, -54, -22, -66, -12)
          ..close();
        canvas.drawPath(bangs, _fill(_hairBase));
        // Glossy hair highlight arc
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(-16, -50), width: 42, height: 18),
          3.4,
          1.6,
          false,
          _stroke(lightHair, 4.5, alpha: 0.7),
        );
        // Ribbon headband + little pink garden rose on right!
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -24), width: 128, height: 96),
          -2.65,
          2.16,
          false,
          _stroke(accentColor, 6.5),
        );
        // Rose blossom + ivy leaves
        canvas.save();
        canvas.translate(46, -46);
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(-9, 5), width: 16, height: 8),
          _fill(const Color(0xFF2E8B57)),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(9, 7), width: 16, height: 8),
          _fill(const Color(0xFF3CB371)),
        );
        canvas.drawCircle(Offset.zero, 10, _fill(const Color(0xFFE05776)));
        canvas.drawCircle(const Offset(-2, -2), 5.5, _fill(const Color(0xFFFF9EB5)));
        canvas.restore();
        break;

      case CharacterArchetype.woodland:
        // Cute soft head-fur tuft between ears
        final tuft = Path()
          ..moveTo(-14, -60)
          ..quadraticBezierTo(-4, -76, 6, -62)
          ..quadraticBezierTo(14, -74, 18, -58)
          ..quadraticBezierTo(2, -52, -14, -60)
          ..close();
        canvas.drawPath(tuft, _fill(_hairBase));
        break;

      case CharacterArchetype.detective:
        // Crisp dark hair sideburns under Sherlock's iconic plaid Deerstalker!
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-64, -24, 12, 24), const Radius.circular(6)),
          _fill(_hairBase),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(52, -24, 12, 24), const Radius.circular(6)),
          _fill(_hairBase),
        );
        // Deerstalker Dome
        final dome = Path()
          ..moveTo(-64, -36)
          ..cubicTo(-58, -94, 58, -94, 64, -36)
          ..close();
        canvas.drawPath(dome, _fill(const Color(0xFF4A5568)));
        // Subtle herringbone plaid band lines
        canvas.drawLine(
          const Offset(-24, -78),
          const Offset(-24, -38),
          _stroke(const Color(0xFF2D3748), 2.5, alpha: 0.65),
        );
        canvas.drawLine(
          const Offset(24, -78),
          const Offset(24, -38),
          _stroke(const Color(0xFF2D3748), 2.5, alpha: 0.65),
        );
        canvas.drawLine(
          const Offset(-56, -54),
          const Offset(56, -54),
          _stroke(accentColor, 2.2, alpha: 0.45),
        );
        // Signature folded top ear-flap + tie ribbon
        final topTie = Path()
          ..moveTo(-16, -78)
          ..quadraticBezierTo(0, -92, 16, -78)
          ..quadraticBezierTo(0, -70, -16, -78)
          ..close();
        canvas.drawPath(topTie, _fill(const Color(0xFF363F4F)));
        canvas.drawCircle(const Offset(0, -82), 4.5, _fill(accentColor));
        // Sweeping front visor brim
        final visor = Path()
          ..moveTo(-72, -36)
          ..quadraticBezierTo(0, -20, 72, -36)
          ..quadraticBezierTo(0, -52, -72, -36)
          ..close();
        canvas.drawPath(visor, _fill(const Color(0xFF2D3748)));
        break;

      case CharacterArchetype.mariner:
        // Swept locks peeking out beneath captain's tricorne
        final hairFront = Path()
          ..moveTo(-60, -26)
          ..quadraticBezierTo(-34, -44, -10, -34)
          ..quadraticBezierTo(20, -46, 60, -26)
          ..lineTo(60, -46)
          ..lineTo(-60, -46)
          ..close();
        canvas.drawPath(hairFront, _fill(_hairBase));
        // Tricorne front fold with gold trim & anchor badge
        final frontFold = Path()
          ..moveTo(-78, -38)
          ..quadraticBezierTo(0, -84, 78, -38)
          ..quadraticBezierTo(0, -26, -78, -38)
          ..close();
        canvas.drawPath(frontFold, _fill(cloakColor));
        canvas.drawPath(
          Path()
            ..moveTo(-74, -40)
            ..quadraticBezierTo(0, -80, 74, -40),
          _stroke(accentColor, 4.2),
        );
        // Mini golden anchor medallion on hat front
        canvas.drawCircle(const Offset(0, -52), 7.5, _fill(accentColor));
        canvas.drawCircle(const Offset(0, -52), 3.8, _fill(darkCloak));
        break;

      case CharacterArchetype.regencyLady:
        // Sculpted Regency center-part hair + playful ringlets + golden pearl band
        final crownHair = Path()
          ..moveTo(-64, -10)
          ..cubicTo(-64, -68, -22, -76, 0, -72)
          ..cubicTo(22, -76, 64, -68, 64, -10)
          ..cubicTo(48, -36, 22, -46, 0, -48)
          ..cubicTo(-22, -46, -48, -36, -64, -10)
          ..close();
        canvas.drawPath(crownHair, _fill(_hairBase));
        // Graceful side ringlets
        for (final side in const [-1.0, 1.0]) {
          canvas.drawCircle(Offset(side * 56, 2), 11, _fill(_hairBase));
          canvas.drawCircle(Offset(side * 52, 16), 9, _fill(_hairBase));
        }
        // Pearl & gold diadem ribbon
        canvas.drawArc(
          Rect.fromCenter(center: const Offset(0, -24), width: 122, height: 88),
          -2.6,
          2.06,
          false,
          _stroke(accentColor, 4.5),
        );
        for (final px in const [-26.0, -13.0, 0.0, 13.0, 26.0]) {
          canvas.drawCircle(
            Offset(px, -64 + (px.abs() * 0.22)),
            3.2,
            _fill(const Color(0xFFFFFBF2)),
          );
        }
        break;

      case CharacterArchetype.gothicLord:
        // Dramatic windswept midnight raven hair with silver-amethyst temple streak!
        final gothicHair = Path()
          ..moveTo(-66, -6)
          ..cubicTo(-68, -68, -26, -78, 4, -74)
          ..cubicTo(44, -76, 68, -60, 66, -4)
          ..cubicTo(52, -32, 34, -44, 18, -34)
          ..cubicTo(2, -52, -20, -34, -38, -28)
          ..cubicTo(-52, -24, -58, -16, -66, -6)
          ..close();
        canvas.drawPath(gothicHair, _fill(_hairBase));
        // Signature silver-violet literary streak
        final streak = Path()
          ..moveTo(-22, -68)
          ..quadraticBezierTo(-8, -50, -18, -34)
          ..quadraticBezierTo(-28, -48, -32, -62)
          ..close();
        canvas.drawPath(streak, _fill(_lighten(accentColor, 0.32), 0.85));
        break;

      case CharacterArchetype.knight:
        // Sculpted cavalier plume hat + flowing golden feather!
        final crown = Path()
          ..moveTo(-54, -42)
          ..cubicTo(-48, -94, 48, -94, 54, -42)
          ..close();
        canvas.drawPath(crown, _fill(cloakColor));
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-56, -50, 112, 12), const Radius.circular(6)),
          _fill(accentColor),
        );
        final frontBrim = Path()
          ..moveTo(-84, -42)
          ..quadraticBezierTo(0, -28, 84, -42)
          ..quadraticBezierTo(0, -56, -84, -42)
          ..close();
        canvas.drawPath(frontBrim, _fill(darkCloak));
        // Fluttering golden-white plume!
        final plumeWave = math.sin(angle * 2.0) * 4.0;
        final plume = Path()
          ..moveTo(42, -56)
          ..cubicTo(74, -88 + plumeWave, 96, -62 + plumeWave, 76, -34)
          ..cubicTo(72, -54, 58, -62, 42, -56)
          ..close();
        canvas.drawPath(plume, _fill(const Color(0xFFFFF5D6)));
        break;

      case CharacterArchetype.sage:
        // Wise swept silver crown hair + golden laurel wreath!
        final sageHair = Path()
          ..moveTo(-64, -14)
          ..cubicTo(-64, -68, -24, -76, 0, -74)
          ..cubicTo(24, -76, 64, -68, 64, -14)
          ..cubicTo(48, -38, 22, -46, 0, -44)
          ..cubicTo(-22, -46, -48, -38, -64, -14)
          ..close();
        canvas.drawPath(sageHair, _fill(_hairBase));
        // Golden laurel leaves crowning the temples
        for (final side in const [-1.0, 1.0]) {
          for (int i = 0; i < 3; i++) {
            canvas.save();
            canvas.translate(side * (46.0 - i * 11.0), -46.0 - i * 8.0);
            canvas.rotate(side * (-0.55 + i * 0.22));
            canvas.drawOval(
              Rect.fromCenter(center: Offset.zero, width: 15, height: 7),
              _fill(accentColor),
            );
            canvas.restore();
          }
        }
        break;
    }
  }

  void _drawEmotionFX(Canvas canvas, double angle) {
    final bob = math.sin(angle * 2.0) * 4.0;

    switch (emotion) {
      case ParleyEmotion.enthusiastic:
      case ParleyEmotion.joyful:
        canvas.save();
        canvas.translate(42, 60 + bob);
        _drawFourPointStar(canvas, 10, const Color(0xFFFFD84D));
        canvas.restore();
        canvas.save();
        canvas.translate(218, 72 - bob);
        _drawFourPointStar(canvas, 8, const Color(0xFFFFF3B0));
        canvas.restore();
        if (emotion == ParleyEmotion.enthusiastic) {
          canvas.save();
          canvas.translate(206, 44 + bob * 0.7);
          _drawFourPointStar(canvas, 6, accentColor);
          canvas.restore();
        }
        break;

      case ParleyEmotion.warm:
        // Soft floating warm ember sparkles
        canvas.drawCircle(Offset(46, 76 + bob), 4.5, _fill(const Color(0xFFFF9F43), 0.78));
        canvas.drawCircle(Offset(214, 68 - bob), 3.5, _fill(const Color(0xFFFFB8B8), 0.8));
        break;

      case ParleyEmotion.curious:
        // Playful golden curiosity glint dots
        canvas.drawCircle(Offset(212, 56 + bob), 5.0, _fill(accentColor, 0.9));
        canvas.drawCircle(Offset(224, 42 + bob * 0.6), 3.2, _fill(const Color(0xFFFFF3B0), 0.85));
        break;

      case ParleyEmotion.thoughtful:
        // Rising calm contemplation bubbles
        canvas.drawCircle(Offset(204, 72 + bob * 0.5), 3.6, _fill(Colors.white, 0.45));
        canvas.drawCircle(Offset(216, 56 + bob * 0.7), 5.2, _fill(Colors.white, 0.55));
        break;

      case ParleyEmotion.resolved:
        canvas.save();
        canvas.translate(212, 62 + bob * 0.4);
        _drawFourPointStar(canvas, 8.5, accentColor);
        canvas.restore();
        break;

      case ParleyEmotion.melancholy:
        // Soft descending moonlight mist teardrop
        final drop = Path()
          ..moveTo(212, 60 + bob.abs() * 1.4)
          ..quadraticBezierTo(219, 72 + bob.abs() * 1.4, 212, 76 + bob.abs() * 1.4)
          ..quadraticBezierTo(205, 72 + bob.abs() * 1.4, 212, 60 + bob.abs() * 1.4)
          ..close();
        canvas.drawPath(drop, _fill(const Color(0xFFB5D8FF), 0.65));
        break;

      case ParleyEmotion.amused:
      case ParleyEmotion.solemn:
        break;
    }
  }

  void _drawFourPointStar(Canvas canvas, double r, Color color) {
    final p = Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(r * 0.18, -r * 0.18, r, 0)
      ..quadraticBezierTo(r * 0.18, r * 0.18, 0, r)
      ..quadraticBezierTo(-r * 0.18, r * 0.18, -r, 0)
      ..quadraticBezierTo(-r * 0.18, -r * 0.18, 0, -r)
      ..close();
    canvas.drawPath(p, _fill(color));
  }

  @override
  bool shouldRepaint(covariant _DuolingoParleyCharacterPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.popWave != popWave ||
      oldDelegate.emotion != emotion ||
      oldDelegate.archetype != archetype ||
      oldDelegate.cloakColor != cloakColor ||
      oldDelegate.accentColor != accentColor;
}
