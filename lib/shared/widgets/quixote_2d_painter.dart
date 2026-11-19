import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../models/mascot_wardrobe.dart';
import 'quixote_2d_engine.dart';

/// 1-to-1 Flutter Dart CustomPainter port of `quixote2DRig.js` + `animationEngine2D.js`,
/// extended with live vector [QuixoteWardrobe] cosmetics across all 7 clips & 7 expressions.
///
/// Virtual coordinate space: `560 × 580`, feet baseline at `(280, 484)`.
class Quixote2DPainter extends CustomPainter {
  final Quixote2DStateMachine machine;
  final bool showShadow;
  final QuixoteWardrobe wardrobe;

  Quixote2DPainter({
    required this.machine,
    this.showShadow = true,
    this.wardrobe = QuixoteWardrobe.classic,
  }) : super(repaint: machine);

  static const double kCanvasW = 560.0;
  static const double kCanvasH = 580.0;
  static const double _degToRad = math.pi / 180.0;

  /// Maps a tap inside the widget to the corresponding interactive rig zone.
  static Quixote2DTapZone hitTestZone(Offset localPos, Size size) {
    final scale = math.min(size.width / kCanvasW, size.height / kCanvasH);
    final dx = (size.width - kCanvasW * scale) * 0.5;
    final dy = (size.height - kCanvasH * scale) * 0.5;
    final vx = (localPos.dx - dx) / scale;
    final vy = (localPos.dy - dy) / scale;

    if (vy < 188) return Quixote2DTapZone.hat;
    if (vy >= 188 && vy <= 275 && (vx - 280).abs() < 115) {
      if (vy > 228) return Quixote2DTapZone.mustache;
      return Quixote2DTapZone.face;
    }
    if (vx < 215 && vy >= 120 && vy <= 470) return Quixote2DTapZone.spear;
    if (vx > 325 && vy >= 260 && vy <= 425) return Quixote2DTapZone.book;
    if (vy > 360 && (vx < 235 || vx > 325)) return Quixote2DTapZone.cape;
    return Quixote2DTapZone.face;
  }

  Paint _fill(Color c, [double opacity = 1.0]) => Paint()
    ..color = opacity < 1.0 ? c.withValues(alpha: opacity.clamp(0.0, 1.0)) : c
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  Paint _stroke(
    Color c,
    double width, {
    StrokeCap cap = StrokeCap.butt,
    StrokeJoin join = StrokeJoin.miter,
    double opacity = 1.0,
  }) =>
      Paint()
        ..color = opacity < 1.0 ? c.withValues(alpha: opacity.clamp(0.0, 1.0)) : c
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = cap
        ..strokeJoin = join
        ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / kCanvasW, size.height / kCanvasH);
    final offsetX = (size.width - kCanvasW * scale) * 0.5;
    final offsetY = (size.height - kCanvasH * scale) * 0.5;

    canvas.save();
    canvas.translate(offsetX, offsetY);
    canvas.scale(scale, scale);

    final p = machine.blendPose;
    final expr = machine.expression;
    final t = machine.elapsedGlobal;
    final lx = machine.smoothLookX;
    final ly = machine.smoothLookY;
    final sadDrop = expr == Quixote2DExpression.sad ? 1.0 : 0.0;
    final detPuff = expr == Quixote2DExpression.determined ? 1.0 : 0.0;
    final airHeight = math.max(0.0, -p.rootY);

    // =========================================================================
    // GROUND CONTACT SHADOW & BOOT DUST PUFFS
    // =========================================================================
    if (showShadow) {
      final shScale = math.max(0.45, 1.0 - airHeight * 0.0045);
      final shOpacity = math.max(0.25, 1.0 - airHeight * 0.0055);
      final rx = 108.0 * shScale;
      final ry = 21.0 * shScale;
      final shadowRect = Rect.fromCenter(
        center: const Offset(280, 488),
        width: rx * 2,
        height: ry * 2,
      );
      final shadowPaint = Paint()
        ..shader = ui.Gradient.radial(
          const Offset(280, 488),
          rx,
          [
            const Color(0xFF5A3A22).withValues(alpha: 0.26 * shOpacity),
            const Color(0xFF5A3A22).withValues(alpha: 0.12 * shOpacity),
            const Color(0xFF5A3A22).withValues(alpha: 0.0),
          ],
          const [0.0, 0.65, 1.0],
          TileMode.clamp,
          Matrix4.diagonal3Values(1.0, ry / rx, 1.0).storage,
        )
        ..isAntiAlias = true;
      canvas.drawOval(shadowRect, shadowPaint);
    }

    if (p.dustAlpha > 0.02) {
      final da = p.dustAlpha.clamp(0.0, 1.0);
      final ds = 0.75 + p.dustSpread * 0.015;
      _drawDustPuff(canvas, 222.0 - p.dustSpread, 482.0, ds, da, -1.0);
      _drawDustPuff(canvas, 338.0 + p.dustSpread, 482.0, ds, da, 1.0);
    }

    // =========================================================================
    // ROOT RIG & VOLUME-PRESERVING SQUASH & STRETCH
    // =========================================================================
    canvas.save();
    canvas.translate(280.0 + p.rootX, 484.0 + p.rootY);
    final sqY = (p.squashY * machine.squashSpring.value).clamp(0.72, 1.30);
    final sqX = 1.0 / math.sqrt(sqY);
    canvas.scale(sqX, sqY);

    // LAYER 1: FLOWING CRIMSON CAPE (Fluid Bezier behind body)
    _drawCape(
      canvas,
      t,
      billow: p.capeBillow + machine.capeBoost * 0.65,
      flutter: p.capeFlutter + machine.capeBoost * 10.0,
      windFreq: p.capeFreq,
      swayX: p.capeSwayX - lx * 0.32,
      liftY: math.min(1.0, airHeight / 95.0),
    );

    // LAYER 2: HIPS & CHUNKY DUOLINGO BOOTS
    canvas.save();
    canvas.translate(0.0, p.hipsY + sadDrop * 6.0);
    canvas.rotate(p.hipsRot * _degToRad);

    _drawLeg(canvas, -1.0, p.rLegY, p.rLegRot, p.rKneeRot);
    _drawLeg(canvas, 1.0, p.lLegY, p.lLegRot, p.lKneeRot);

    // LAYER 3: TORSO, ARMOR, BELT, ARMS, PROPS, OPEN BOOK & 2.5D HEAD
    canvas.save();
    final torsoRot = p.torsoRot + lx * 3.5;
    canvas.translate(0.0, p.torsoY + sadDrop * 4.0 - detPuff * 3.0);
    canvas.rotate(torsoRot * _degToRad);

    // Armor Skirt + Cuirass + Crimson Collar + Gold Clasp + Belt
    _drawArmorBody(canvas, (p.rLegRot + p.lLegRot) * -0.14);

    // Right Arm (-X, holds Spear)
    _drawRightArm(
      canvas,
      p.rArmRot + detPuff * 8.0,
      p.rForearmRot,
      p.spearRot,
      machine.showSpear && p.spearVisible > 0.5,
    );

    // Glossy Shoulder Pauldrons (damp-follow arm raises without flipping)
    _drawPauldron(canvas, -1.0, ((p.rArmRot - 18.0) * 0.16).clamp(-12.0, 18.0));
    _drawPauldron(canvas, 1.0, ((p.lArmRot + 12.0) * 0.16).clamp(-18.0, 12.0));

    // Left Arm (+X, clutches Windmill Book / Clipboard)
    _drawLeftArm(
      canvas,
      p.lArmRot - detPuff * 6.0,
      p.lForearmRot,
      p.bookX,
      p.bookY,
      p.bookRot,
      showBook: p.bookVisible > 0.5,
      showClipboard: p.clipboardVisible > 0.5,
    );

    // LAYER 4: OPEN READING STORYBOOK (Centered in front of chest during Reading)
    if (p.openBookVisible > 0.5) {
      _drawOpenBook(canvas, p.pageFlip);
    }

    // LAYER 5: 2.5D PARALLAX HEAD, EXPRESSIONS, MUSTACHE, BEARD & FELT HAT
    _drawHeadRig(canvas, p, expr, t, lx, ly, sadDrop);

    canvas.restore(); // Torso
    canvas.restore(); // Hips

    // LAYER 6: CRISP 2D EXPRESSIVE FX OVERLAYS
    _drawExpressiveFX(canvas, expr, t);

    canvas.restore(); // Root + SquashStretch
    canvas.restore(); // Viewport scale
  }

  void _drawDustPuff(
    Canvas canvas,
    double x,
    double y,
    double scale,
    double alpha,
    double side,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale, scale);
    canvas.drawCircle(Offset.zero, 14, _fill(const Color(0xFFE8DAC6), alpha));
    canvas.drawCircle(Offset(side * 16, 4), 10, _fill(const Color(0xFFEFE3D1), alpha));
    canvas.drawCircle(Offset(-side * 12, 5), 9, _fill(const Color(0xFFF5ECE0), alpha));
    canvas.restore();
  }

  void _drawCape(
    Canvas canvas,
    double time, {
    required double billow,
    required double flutter,
    required double windFreq,
    required double swayX,
    required double liftY,
  }) {
    final w1 = math.sin(time * windFreq) * flutter;
    final w2 = math.cos(time * (windFreq * 1.45) + 0.8) * (flutter * 0.7);
    final flare = billow * 46.0;

    const topY = -204.0;
    final botY = -28.0 - liftY * 22.0;

    final lx = -78.0 - flare + swayX * 26.0 + w1;
    final rx = 78.0 + flare + swayX * 26.0 + w2;
    final midX = swayX * 24.0 + (w1 + w2) * 0.5;

    final innerPath = Path()
      ..moveTo(-50, topY + 8)
      ..quadraticBezierTo(-68 - flare * 0.4 + swayX * 10, topY + 90, lx + 10, botY + 7)
      ..quadraticBezierTo(midX, botY + 20, rx - 10, botY + 7)
      ..quadraticBezierTo(68 + flare * 0.4 + swayX * 10, topY + 90, 50, topY + 8)
      ..close();

    final outerPath = Path()
      ..moveTo(-54, topY)
      ..quadraticBezierTo(-76 - flare * 0.5 + swayX * 12, topY + 86, lx, botY)
      ..quadraticBezierTo(midX, botY + 14 + w1.abs() * 0.4, rx, botY)
      ..quadraticBezierTo(76 + flare * 0.5 + swayX * 12, topY + 86, 54, topY)
      ..close();

    final foldPath = Path()
      ..moveTo(-16, topY + 12)
      ..quadraticBezierTo(-18 + swayX * 14 + w1 * 0.4, topY + 92, -26 + swayX * 20 + w1 * 0.8, botY + 4)
      ..lineTo(12 + swayX * 20 + w2 * 0.7, botY + 5)
      ..quadraticBezierTo(14 + swayX * 12 + w2 * 0.3, topY + 92, 14, topY + 12)
      ..close();

    // Wardrobe-aware fluid cape colors
    Color innerColor = const Color(0xFFB02A22);
    Color outerColor = const Color(0xFFE64638);
    Color foldColor = const Color(0xFFC9362B);
    Color? trimColor;

    switch (wardrobe.capeId) {
      case 'cape_emerald':
        innerColor = const Color(0xFF187E32);
        outerColor = const Color(0xFF2EC24B);
        foldColor = const Color(0xFF219E3B);
        trimColor = const Color(0xFFFFD166);
        break;
      case 'cape_starlight':
        innerColor = const Color(0xFF1E1B61);
        outerColor = const Color(0xFF3E3AA8);
        foldColor = const Color(0xFF2C2982);
        break;
      case 'cape_obsidian':
        innerColor = const Color(0xFFFF7A18);
        outerColor = const Color(0xFF252A36);
        foldColor = const Color(0xFF161A22);
        trimColor = const Color(0xFFFF9600);
        break;
      case 'cape_royal_gold':
        innerColor = const Color(0xFF1E3A8A);
        outerColor = const Color(0xFF1D4ED8);
        foldColor = const Color(0xFF1E40AF);
        trimColor = const Color(0xFFFFC800);
        break;
      default:
        break;
    }

    canvas.drawPath(innerPath, _fill(innerColor));
    canvas.drawPath(outerPath, _fill(outerColor));
    canvas.drawPath(foldPath, _fill(foldColor, 0.65));

    if (trimColor != null) {
      final hemPath = Path()
        ..moveTo(lx + 4, botY - 4)
        ..quadraticBezierTo(midX, botY + 10 + w1.abs() * 0.4, rx - 4, botY - 4);
      canvas.drawPath(
        hemPath,
        _stroke(trimColor, 7.5, cap: StrokeCap.round),
      );
    }

    if (wardrobe.capeId == 'cape_starlight') {
      final starSpots = [
        Offset(-34 + swayX * 14 + w1 * 0.5, topY + 70),
        Offset(28 + swayX * 16 + w2 * 0.5, topY + 102),
        Offset(-14 + swayX * 20 + w1 * 0.7, botY - 26),
        Offset(40 + swayX * 22 + w2 * 0.7, botY - 18),
      ];
      for (int i = 0; i < starSpots.length; i++) {
        final twinkle = 0.55 + 0.45 * math.sin(time * 5.0 + i * 1.7);
        canvas.drawCircle(
          starSpots[i],
          (i.isEven ? 3.8 : 2.8) * twinkle,
          _fill(const Color(0xFFFFE57F), twinkle),
        );
      }
    }
  }

  void _drawLeg(
    Canvas canvas,
    double side,
    double legY,
    double legRot,
    double kneeRot,
  ) {
    canvas.save();
    canvas.translate(side * 28.0, legY);
    canvas.rotate(legRot * _degToRad);

    // Thigh / pants
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-18, -8, 36, 56), const Radius.circular(16)),
      _fill(const Color(0xFF5B3926)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-18, -8, 12, 52), const Radius.circular(6)),
      _fill(const Color(0xFF472B1B), 0.45),
    );

    // Knee + chunky Duolingo boot
    canvas.save();
    canvas.translate(0.0, 40.0);
    canvas.rotate(kneeRot * _degToRad);

    // Boot cuff collar
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-21, -4, 42, 24), const Radius.circular(10)),
      _fill(const Color(0xFF7B4A2D)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-21, 12, 42, 8), const Radius.circular(4)),
      _fill(const Color(0xFF5B341E)),
    );

    // Boot body & plump rounded toe
    final bootPath = Path();
    if (side < 0) {
      bootPath
        ..moveTo(-22, 14)
        ..lineTo(18, 14)
        ..cubicTo(22, 14, 24, 22, 24, 44)
        ..cubicTo(24, 54, 16, 58, -14, 58)
        ..cubicTo(-36, 58, -40, 48, -36, 36)
        ..cubicTo(-32, 26, -24, 22, -22, 14)
        ..close();
    } else {
      bootPath
        ..moveTo(22, 14)
        ..lineTo(-18, 14)
        ..cubicTo(-22, 14, -24, 22, -24, 44)
        ..cubicTo(-24, 54, -16, 58, 14, 58)
        ..cubicTo(36, 58, 40, 48, 36, 36)
        ..cubicTo(32, 26, 24, 22, 22, 14)
        ..close();
    }
    canvas.drawPath(bootPath, _fill(const Color(0xFF693D24)));

    // Crisp boot toe highlight
    canvas.save();
    canvas.translate(side * 14.0, 35.0);
    canvas.rotate(side * -16.0 * _degToRad);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 20, height: 11),
      _fill(const Color(0xFF8E5838), 0.85),
    );
    canvas.restore();

    // Thick grounded sole
    final soleX = side < 0 ? -38.0 : -24.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(soleX, 49, 62, 13), const Radius.circular(6.5)),
      _fill(const Color(0xFF432515)),
    );

    canvas.restore(); // Knee
    canvas.restore(); // Leg
  }

  void _drawArmorBody(Canvas canvas, double skirtRotDeg) {
    // Flared rounded steel armor skirt (fauld)
    canvas.save();
    canvas.translate(0, 2);
    canvas.rotate(skirtRotDeg * _degToRad);
    final skirtPath = Path()
      ..moveTo(-46, 0)
      ..lineTo(46, 0)
      ..lineTo(62, 56)
      ..cubicTo(42, 64, 14, 66, 0, 60)
      ..cubicTo(-14, 66, -42, 64, -62, 56)
      ..close();
    canvas.drawPath(skirtPath, _fill(const Color(0xFF8997AA)));

    canvas.save();
    canvas.clipPath(skirtPath);
    final skShadow = Path()
      ..moveTo(18, -4)
      ..lineTo(66, -4)
      ..lineTo(66, 70)
      ..lineTo(28, 70)
      ..close();
    canvas.drawPath(skShadow, _fill(const Color(0xFF6A778A), 0.65));

    final skShine = Path()
      ..moveTo(-36, -4)
      ..lineTo(-12, -4)
      ..lineTo(-24, 68)
      ..lineTo(-46, 68)
      ..close();
    canvas.drawPath(skShine, _fill(const Color(0xFFBCCADE), 0.72));

    canvas.drawLine(
      const Offset(0, 6),
      const Offset(0, 60),
      _stroke(const Color(0xFF5C687A), 4, cap: StrokeCap.round),
    );
    final skHem = Path()
      ..moveTo(-64, 49)
      ..cubicTo(-42, 57, -14, 58, 0, 53)
      ..cubicTo(14, 58, 42, 57, 64, 49);
    canvas.drawPath(skHem, _stroke(const Color(0xFF5A6678), 6));
    canvas.restore();
    canvas.restore();

    // Plump Rounded Steel Cuirass (Breastplate)
    canvas.save();
    canvas.translate(0, -34);
    final cuirassPath = Path()
      ..moveTo(-56, -54)
      ..cubicTo(-58, -68, 58, -68, 56, -54)
      ..lineTo(49, 26)
      ..cubicTo(46, 42, -46, 42, -49, 26)
      ..close();
    canvas.drawPath(cuirassPath, _fill(const Color(0xFF94A3B8)));

    canvas.save();
    canvas.clipPath(cuirassPath);
    final cShadow = Path()
      ..moveTo(14, -72)
      ..cubicTo(42, -72, 64, -40, 58, 46)
      ..lineTo(12, 46)
      ..cubicTo(30, 10, 30, -34, 14, -72)
      ..close();
    canvas.drawPath(cShadow, _fill(const Color(0xFF6F7D91), 0.78));
    canvas.drawRect(const Rect.fromLTWH(-62, 18, 124, 28), _fill(const Color(0xFF5F6C7F), 0.5));

    // Signature Duolingo diagonal glossy highlight bars
    final shine1 = Path()
      ..moveTo(-40, -68)
      ..lineTo(-14, -68)
      ..lineTo(-34, 38)
      ..lineTo(-54, 38)
      ..close();
    canvas.drawPath(shine1, _fill(const Color(0xFFC8D6E8), 0.78));

    final shine2 = Path()
      ..moveTo(-6, -68)
      ..lineTo(4, -68)
      ..lineTo(-14, 38)
      ..lineTo(-22, 38)
      ..close();
    canvas.drawPath(shine2, _fill(const Color(0xFFE3ECF7), 0.55));

    final chestContour = Path()
      ..moveTo(-36, -18)
      ..quadraticBezierTo(0, -4, 36, -18);
    canvas.drawPath(chestContour, _stroke(const Color(0xFF687689), 3.5, cap: StrokeCap.round, opacity: 0.45));
    canvas.restore();
    canvas.restore();

    // Crimson cape collar clasp across top of breastplate
    final collarPath = Path()
      ..moveTo(-52, -86)
      ..quadraticBezierTo(0, -64, 52, -86)
      ..quadraticBezierTo(48, -70, 0, -54)
      ..quadraticBezierTo(-48, -70, -52, -86)
      ..close();
    Color collarColor = const Color(0xFFD93B2E);
    Color collarGleam = const Color(0xFFFF7062);
    Color pinColor = const Color(0xFFFFB800);
    switch (wardrobe.capeId) {
      case 'cape_emerald':
        collarColor = const Color(0xFF25A640);
        collarGleam = const Color(0xFF7BE88E);
        pinColor = const Color(0xFFFFD166);
        break;
      case 'cape_starlight':
        collarColor = const Color(0xFF343096);
        collarGleam = const Color(0xFF8C88F0);
        pinColor = const Color(0xFFFFE066);
        break;
      case 'cape_obsidian':
        collarColor = const Color(0xFF1F242D);
        collarGleam = const Color(0xFF4C5568);
        pinColor = const Color(0xFFFF8C1A);
        break;
      case 'cape_royal_gold':
        collarColor = const Color(0xFF1D4ED8);
        collarGleam = const Color(0xFF60A5FA);
        pinColor = const Color(0xFF58CC02);
        break;
      default:
        break;
    }

    canvas.drawPath(collarPath, _fill(collarColor));
    final collarHighlight = Path()
      ..moveTo(-46, -83)
      ..quadraticBezierTo(0, -65, 46, -83);
    canvas.drawPath(collarHighlight, _stroke(collarGleam, 3.5, cap: StrokeCap.round, opacity: 0.55));

    // Cape Clasp Pin at neck
    canvas.drawCircle(const Offset(0, -66), 9, _fill(pinColor));
    canvas.drawCircle(const Offset(-2.5, -68.5), 3.5, _fill(const Color(0xFFFFF2A6)));

    // Thick Chestnut Leather Belt + Gold Buckle
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-53, -12, 106, 22), const Radius.circular(10)),
      _fill(const Color(0xFF6B3E24)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-51, -11, 102, 7), const Radius.circular(4)),
      _fill(const Color(0xFF8B5535), 0.7),
    );
    final buckleRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-16, -15, 32, 28),
      const Radius.circular(9),
    );
    canvas.drawRRect(buckleRect, _fill(const Color(0xFFF5A623)));
    canvas.drawRRect(buckleRect, _stroke(const Color(0xFFC97B08), 3));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-7, -7, 14, 12), const Radius.circular(4)),
      _fill(const Color(0xFF4E2B17)),
    );
    canvas.drawCircle(const Offset(-9, -9), 2.6, _fill(const Color(0xFFFFF4B8)));
  }

  void _drawPauldron(Canvas canvas, double side, double rotDeg) {
    canvas.save();
    canvas.translate(side * 60.0, -78.0);
    canvas.rotate(rotDeg * _degToRad);

    final base = Path()
      ..moveTo(-28, 8)
      ..cubicTo(-30, -24, 30, -24, 28, 8)
      ..cubicTo(22, 18, -22, 18, -28, 8)
      ..close();
    canvas.drawPath(base, _fill(const Color(0xFF97A6BC)));

    final under = Path()
      ..moveTo(-26, 6)
      ..cubicTo(-16, 14, 16, 14, 26, 6)
      ..cubicTo(22, 16, -22, 16, -26, 6)
      ..close();
    canvas.drawPath(under, _fill(const Color(0xFF647285)));

    canvas.save();
    final gx = -side * 4.0 - 4.0;
    canvas.translate(gx, -7.0);
    canvas.rotate(side * 16.0 * _degToRad);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 24, height: 12),
      _fill(const Color(0xFFDCE6F4), 0.85),
    );
    canvas.restore();

    canvas.restore();
  }

  void _drawRightArm(
    Canvas canvas,
    double armRot,
    double forearmRot,
    double spearRot,
    bool showSpear,
  ) {
    canvas.save();
    canvas.translate(-64.0, -76.0);
    canvas.rotate(armRot * _degToRad);

    // Upper sleeve
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-16, -12, 32, 58), const Radius.circular(16)),
      _fill(const Color(0xFF68402A)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-16, -12, 11, 54), const Radius.circular(5)),
      _fill(const Color(0xFF4E2E1D), 0.5),
    );

    // Forearm
    canvas.save();
    canvas.translate(0.0, 40.0);
    canvas.rotate(forearmRot * _degToRad);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-14, -10, 28, 48), const Radius.circular(14)),
      _fill(const Color(0xFF68402A)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-16, 24, 32, 13), const Radius.circular(6)),
      _fill(const Color(0xFF4C2D1B)),
    );

    if (showSpear) {
      _drawSpear(canvas, spearRot);
    }

    // Plump peach fist
    canvas.save();
    canvas.translate(-2.0, 42.0);
    _drawPeachHand(canvas, 1.0);
    canvas.restore();

    canvas.restore();
    canvas.restore();
  }

  void _drawSpear(Canvas canvas, double spearRot) {
    canvas.save();
    canvas.translate(-12.0, 38.0);
    canvas.rotate(spearRot * _degToRad);

    // Wardrobe-aware shaft & spearhead
    final isCrystal = wardrobe.weaponId == 'prop_crystal';
    final isTorch = wardrobe.weaponId == 'prop_torch';
    final isGilded = wardrobe.weaponId == 'prop_gilded';

    final shaftColor = isCrystal
        ? const Color(0xFF5C6F8C)
        : isTorch
            ? const Color(0xFF5B3420)
            : isGilded
                ? const Color(0xFF7B3A24)
                : const Color(0xFF8F5B37);
    final shaftHighlight = isCrystal
        ? const Color(0xFFA8C5E8)
        : isGilded
            ? const Color(0xFFE8B458)
            : const Color(0xFFB67D52);
    final collarColor = isGilded
        ? const Color(0xFFD99400)
        : isCrystal
            ? const Color(0xFF0284C7)
            : const Color(0xFF6A788B);

    // Shaft + highlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-6.5, -220, 13, 348), const Radius.circular(6.5)),
      _fill(shaftColor),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-2.5, -216, 4.5, 340), const Radius.circular(2)),
      _fill(shaftHighlight, 0.75),
    );
    // Butt cap & ferrule collar
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-8, 116, 16, 14), const Radius.circular(6)),
      _fill(collarColor),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-10, -230, 20, 20), const Radius.circular(5)),
      _fill(collarColor),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -228, 6, 16), const Radius.circular(3)),
      _fill(isGilded ? const Color(0xFFFFF2A6) : const Color(0xFFA8B7CA)),
    );

    if (isTorch) {
      // Blazing Campfire Torch Brazier + Live Animated 3-Layer Flame
      final t = machine.elapsedGlobal;
      final flick1 = math.sin(t * 14.0) * 5.0;
      final flick2 = math.cos(t * 19.0) * 3.5;

      // Brazier cup
      final cup = Path()
        ..moveTo(-18, -242)
        ..lineTo(18, -242)
        ..lineTo(11, -222)
        ..lineTo(-11, -222)
        ..close();
      canvas.drawPath(cup, _fill(const Color(0xFF3E4756)));
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-20, -248, 40, 8), const Radius.circular(4)),
        _fill(const Color(0xFF5A6578)),
      );

      // Warm halo glow
      canvas.drawCircle(
        const Offset(0, -278),
        42 + flick2,
        _fill(const Color(0xFFFF9600), 0.22),
      );

      // Outer crimson-orange flame
      final outerFlame = Path()
        ..moveTo(-16, -246)
        ..cubicTo(-28, -274, -10 + flick1, -308, flick1 * 0.8, -326 - flick2)
        ..cubicTo(14 + flick1, -304, 28, -272, 16, -246)
        ..close();
      canvas.drawPath(outerFlame, _fill(const Color(0xFFFF5722)));

      // Mid golden flame
      final midFlame = Path()
        ..moveTo(-11, -246)
        ..cubicTo(-18, -268, -6 - flick2, -294, flick2, -308)
        ..cubicTo(10 - flick2, -290, 18, -266, 11, -246)
        ..close();
      canvas.drawPath(midFlame, _fill(const Color(0xFFFFB703)));

      // Inner bright core
      final coreFlame = Path()
        ..moveTo(-6, -248)
        ..quadraticBezierTo(0, -284, 6, -248)
        ..close();
      canvas.drawPath(coreFlame, _fill(const Color(0xFFFFF8D6)));
    } else {
      // Faceted Spearhead (Classic Steel, Sky Crystal, or Gilded Champion Halberd)
      final rightColor = isCrystal
          ? const Color(0xFF0284C7)
          : isGilded
              ? const Color(0xFFD98A00)
              : const Color(0xFF8B9AAF);
      final leftColor = isCrystal
          ? const Color(0xFF38BDF8)
          : isGilded
              ? const Color(0xFFFFC800)
              : const Color(0xFFC8D5E6);
      final gleamColor = isCrystal
          ? const Color(0xFFE0F7FF)
          : isGilded
              ? const Color(0xFFFFF8C4)
              : const Color(0xFFEEF4FA);

      if (isGilded) {
        // Ornate crescent halberd wing behind blade
        final wing = Path()
          ..moveTo(0, -260)
          ..quadraticBezierTo(36, -268, 28, -230)
          ..quadraticBezierTo(16, -242, 0, -234)
          ..close();
        canvas.drawPath(wing, _fill(const Color(0xFFE8A400)));
      }

      if (isCrystal) {
        canvas.drawCircle(
          const Offset(0, -270),
          34,
          _fill(const Color(0xFF38BDF8), 0.2),
        );
      }

      final bladeRight = Path()
        ..moveTo(0, -318)
        ..lineTo(22, -246)
        ..lineTo(0, -226)
        ..lineTo(-22, -246)
        ..close();
      canvas.drawPath(bladeRight, _fill(rightColor));

      final bladeLeft = Path()
        ..moveTo(0, -318)
        ..lineTo(0, -226)
        ..lineTo(-22, -246)
        ..close();
      canvas.drawPath(bladeLeft, _fill(leftColor));

      final bladeGleam = Path()
        ..moveTo(0, -318)
        ..lineTo(5, -246)
        ..lineTo(0, -230)
        ..close();
      canvas.drawPath(bladeGleam, _fill(gleamColor, 0.88));
    }

    canvas.restore();
  }

  void _drawLeftArm(
    Canvas canvas,
    double armRot,
    double forearmRot,
    double bookX,
    double bookY,
    double bookRot, {
    required bool showBook,
    required bool showClipboard,
  }) {
    canvas.save();
    canvas.translate(64.0, -76.0);
    canvas.rotate(armRot * _degToRad);

    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-16, -12, 32, 58), const Radius.circular(16)),
      _fill(const Color(0xFF68402A)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(5, -12, 11, 54), const Radius.circular(5)),
      _fill(const Color(0xFF4E2E1D), 0.5),
    );

    canvas.save();
    canvas.translate(0.0, 40.0);
    canvas.rotate(forearmRot * _degToRad);

    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-14, -10, 28, 48), const Radius.circular(14)),
      _fill(const Color(0xFF68402A)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-16, 24, 32, 13), const Radius.circular(6)),
      _fill(const Color(0xFF4C2D1B)),
    );

    if (showBook) {
      _drawWindmillBook(canvas, bookX, bookY, bookRot);
    }
    if (showClipboard) {
      _drawChecklistClipboard(canvas, bookX, bookY, bookRot);
    }

    canvas.save();
    canvas.translate(2.0, 42.0);
    _drawPeachHand(canvas, -1.0);
    canvas.restore();

    canvas.restore();
    canvas.restore();
  }

  void _drawPeachHand(Canvas canvas, double thumbDir) {
    canvas.drawCircle(Offset.zero, 18, _fill(const Color(0xFFFFC8A4)));
    // Soft underside shadow crescent clipped to circle
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 18)));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 15), width: 34, height: 16),
      _fill(const Color(0xFFEEAB82)),
    );
    canvas.restore();

    canvas.save();
    canvas.translate(thumbDir * 9.5, -5.0);
    canvas.rotate(thumbDir * -20.0 * _degToRad);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 16, height: 12),
      _fill(const Color(0xFFFFD8BD)),
    );
    canvas.restore();
  }

  void _drawWindmillBook(Canvas canvas, double bx, double by, double rotDeg) {
    canvas.save();
    canvas.translate(bx, by);
    canvas.rotate(rotDeg * _degToRad);

    // Cream page block
    final pagesRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-26, -42, 74, 84),
      const Radius.circular(9),
    );
    canvas.drawRRect(pagesRect, _fill(const Color(0xFFFFF4DC)));
    canvas.drawRRect(pagesRect, _stroke(const Color(0xFFD8C29D), 2));
    canvas.drawLine(
      const Offset(42, -34),
      const Offset(42, 34),
      _stroke(const Color(0xFFDFC9A4), 2),
    );

    // Wardrobe-aware Tome cover palette
    Color coverColor = const Color(0xFF8B4F2B);
    Color spineColor = const Color(0xFF68381B);
    Color ribColor = const Color(0xFF4F2811);
    Color trimColor = const Color(0xFFDFA14E);
    Color emblemColor = const Color(0xFFF8BE58);
    Color sailColor = const Color(0xFFFFD56B);

    if (wardrobe.weaponId == 'prop_crystal') {
      coverColor = const Color(0xFF1E3A8A);
      spineColor = const Color(0xFF172554);
      ribColor = const Color(0xFF0F172A);
      trimColor = const Color(0xFF38BDF8);
      emblemColor = const Color(0xFF7DD3FC);
      sailColor = const Color(0xFFE0F2FE);
    } else if (wardrobe.weaponId == 'prop_torch') {
      coverColor = const Color(0xFF7F1D1D);
      spineColor = const Color(0xFF5A1111);
      ribColor = const Color(0xFF3E0B0B);
      trimColor = const Color(0xFFFF9600);
      emblemColor = const Color(0xFFFFB703);
      sailColor = const Color(0xFFFFE57F);
    } else if (wardrobe.weaponId == 'prop_gilded') {
      coverColor = const Color(0xFFF5EFE0);
      spineColor = const Color(0xFFD99A00);
      ribColor = const Color(0xFFA67200);
      trimColor = const Color(0xFFFFC800);
      emblemColor = const Color(0xFFD99A00);
      sailColor = const Color(0xFFFFC800);
    }

    // Leather cover & spine
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-34, -46, 74, 92), const Radius.circular(10)),
      _fill(coverColor),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-34, -46, 16, 92), const Radius.circular(8)),
      _fill(spineColor),
    );
    for (final sy in const [-24.0, 0.0, 24.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-35, sy - 3, 15, 6), const Radius.circular(3)),
        _fill(ribColor),
      );
    }

    // Stitched inner frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-12, -37, 44, 74), const Radius.circular(5)),
      _stroke(trimColor, 2.4, opacity: 0.82),
    );

    // Embossed Windmill Emblem
    canvas.save();
    canvas.translate(10, 4);
    final tower = Path()
      ..moveTo(-11, 26)
      ..lineTo(-7, -8)
      ..quadraticBezierTo(0, -18, 7, -8)
      ..lineTo(11, 26)
      ..close();
    canvas.drawPath(tower, _fill(emblemColor));

    final door = Path()
      ..moveTo(-3.5, 26)
      ..lineTo(-3.5, 16)
      ..arcToPoint(const Offset(3.5, 16), radius: const Radius.circular(3.5))
      ..lineTo(3.5, 26)
      ..close();
    canvas.drawPath(door, _fill(spineColor));

    for (final deg in const [45.0, 135.0, 225.0, 315.0]) {
      canvas.save();
      canvas.translate(0, -6);
      canvas.rotate(deg * _degToRad);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-2, 0, 4, 24), const Radius.circular(2)),
        _fill(sailColor),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(1, 6, 8, 16), const Radius.circular(2)),
        _stroke(emblemColor, 2.2),
      );
      canvas.restore();
    }
    canvas.drawCircle(const Offset(0, -6), 4, _fill(sailColor));
    canvas.restore();

    canvas.restore();
  }

  void _drawChecklistClipboard(Canvas canvas, double bx, double by, double rotDeg) {
    canvas.save();
    canvas.translate(bx, by);
    canvas.rotate(rotDeg * _degToRad);

    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-32, -46, 68, 90), const Radius.circular(10)),
      _fill(const Color(0xFF9A633C)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-25, -36, 54, 72), const Radius.circular(5)),
      _fill(const Color(0xFFFFFDF8)),
    );
    final clipRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-14, -52, 32, 16),
      const Radius.circular(6),
    );
    canvas.drawRRect(clipRect, _fill(const Color(0xFF8B9AAF)));
    canvas.drawRRect(clipRect, _stroke(const Color(0xFF627084), 2));

    for (int i = 0; i < 3; i++) {
      final cy = -18.0 + i * 22.0;
      canvas.drawCircle(Offset(-13, cy), 7, _fill(const Color(0xFF58CC02)));
      final check = Path()
        ..moveTo(-16.5, cy)
        ..lineTo(-14.0, cy + 2.8)
        ..lineTo(-9.5, cy - 2.8);
      canvas.drawPath(
        check,
        _stroke(Colors.white, 2.5, cap: StrokeCap.round, join: StrokeJoin.round),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-1, cy - 3.5, 24.0 - (i % 2) * 5.0, 7),
          const Radius.circular(3.5),
        ),
        _fill(const Color(0xFFC8B9A6)),
      );
    }

    canvas.restore();
  }

  void _drawOpenBook(Canvas canvas, double pf) {
    canvas.save();
    canvas.translate(0, -18);

    final cover = Path()
      ..moveTo(0, 38)
      ..lineTo(-66, 26)
      ..lineTo(-60, -36)
      ..lineTo(0, -22)
      ..lineTo(60, -36)
      ..lineTo(66, 26)
      ..close();
    canvas.drawPath(cover, _fill(const Color(0xFF7B4424)));

    final leftPage = Path()
      ..moveTo(0, 30)
      ..lineTo(-58, 20)
      ..lineTo(-53, -32)
      ..lineTo(0, -18)
      ..close();
    canvas.drawPath(leftPage, _fill(const Color(0xFFFFF7E4)));
    canvas.drawPath(leftPage, _stroke(const Color(0xFFDFCAA7), 2));

    final rightPage = Path()
      ..moveTo(0, 30)
      ..lineTo(58, 20)
      ..lineTo(53, -32)
      ..lineTo(0, -18)
      ..close();
    canvas.drawPath(rightPage, _fill(const Color(0xFFFAF0D7)));
    canvas.drawPath(rightPage, _stroke(const Color(0xFFDFCAA7), 2));

    // Drop cap & tiny lines
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-44, -20, 13, 13), const Radius.circular(3)),
      _fill(const Color(0xFFE64638)),
    );
    for (int i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-44, -2.0 + i * 7.0, 34, 3.5), const Radius.circular(1.7)),
        _fill(const Color(0xFFBDA98E)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(10, -16.0 + i * 8.0, 34, 3.5), const Radius.circular(1.7)),
        _fill(const Color(0xFFBDA98E)),
      );
    }

    // Animated smooth curved turning page
    final tipX = 48.0 + (-48.0 - 48.0) * pf;
    final archY = math.sin(pf * math.pi) * 14.0;
    final topX = 44.0 + (-44.0 - 44.0) * pf;
    final turning = Path()
      ..moveTo(0, 30)
      ..quadraticBezierTo(tipX * 0.5, 23 - archY, tipX, 16 - archY * 0.4)
      ..lineTo(topX, -34 - archY * 0.5)
      ..quadraticBezierTo(topX * 0.5, -26 - archY, 0, -18)
      ..close();
    canvas.drawPath(turning, _fill(const Color(0xFFFFFBF0)));
    canvas.drawPath(turning, _stroke(const Color(0xFFE0CBA8), 1.8));

    canvas.restore();
  }

  void _drawHeadRig(
    Canvas canvas,
    Quixote2DPoseValues p,
    Quixote2DExpression expr,
    double t,
    double lx,
    double ly,
    double sadDrop,
  ) {
    final headTilt = p.neckRot + lx * 5.5 + machine.headTiltSpring.value + sadDrop * 4.0;
    canvas.save();
    canvas.translate(0.0, -98.0);
    canvas.rotate(headTilt * _degToRad);

    canvas.save();
    canvas.translate(0.0, p.headY + sadDrop * 7.0);

    final surpLift = expr == Quixote2DExpression.surprised ? -14.0 : 0.0;
    final hatY = -48.0 + p.hatOffsetY + machine.hatPopSpring.value + surpLift;
    final hatRot = p.hatRot + machine.hatTiltSpring.value + lx * 4.2;

    // 5A. HAT BACK BRIM (Shifts OPPOSITE to face in 2.5D head turn — wardrobe-aware)
    if (wardrobe.hatId == 'hat_adventurer' ||
        wardrobe.hatId == 'hat_wizard' ||
        wardrobe.hatId == 'hat_mambrino') {
      canvas.save();
      canvas.translate(-lx * 6.0, hatY + ly * 3.0);
      canvas.rotate(hatRot * _degToRad);
      final backDark = wardrobe.hatId == 'hat_wizard'
          ? const Color(0xFF1D2066)
          : wardrobe.hatId == 'hat_mambrino'
              ? const Color(0xFFA86D00)
              : const Color(0xFF7B5032);
      final backMid = wardrobe.hatId == 'hat_wizard'
          ? const Color(0xFF2B3085)
          : wardrobe.hatId == 'hat_mambrino'
              ? const Color(0xFFD9950E)
              : const Color(0xFF9A6C48);
      final brimWidthScale = wardrobe.hatId == 'hat_mambrino' ? 0.84 : 1.0;
      canvas.scale(brimWidthScale, 1.0);
      final backBrim1 = Path()
        ..moveTo(-134, 10)
        ..cubicTo(-114, -34, 114, -34, 134, 10)
        ..cubicTo(122, 50, -122, 50, -134, 10)
        ..close();
      canvas.drawPath(backBrim1, _fill(backDark));
      final backBrim2 = Path()
        ..moveTo(-130, 6)
        ..cubicTo(-110, -32, 110, -32, 130, 6)
        ..cubicTo(110, 30, -110, 30, -130, 6)
        ..close();
      canvas.drawPath(backBrim2, _fill(backMid));
      canvas.restore();
    }

    // 5B. BACK HAIR PUFFS (Opposite 2.5D parallax)
    canvas.save();
    canvas.translate(-lx * 8.5, ly * 3.0);
    canvas.drawCircle(const Offset(-70, -6), 24, _fill(const Color(0xFFF0E9DD)));
    canvas.drawCircle(const Offset(70, -6), 24, _fill(const Color(0xFFF0E9DD)));
    canvas.drawCircle(const Offset(-66, 18), 22, _fill(const Color(0xFFFAF5EC)));
    canvas.drawCircle(const Offset(66, 18), 22, _fill(const Color(0xFFFAF5EC)));
    canvas.restore();

    // 5C. ROUNDED EARS (Opposite 2.5D parallax)
    canvas.save();
    canvas.translate(-lx * 9.5, ly * 3.5);
    for (final side in const [-1.0, 1.0]) {
      canvas.drawCircle(Offset(side * 79, 10), 18, _fill(const Color(0xFFF7BD96)));
      canvas.drawCircle(Offset(side * 79, 11), 10, _fill(const Color(0xFFE89C74)));
    }
    canvas.restore();

    // 5D. CHIBI SQUIRCLE HEAD BASE (Cel-shaded skin)
    final headRRect = RRect.fromRectAndCorners(
      const Rect.fromLTWH(-78, -74, 156, 142),
      topLeft: const Radius.elliptical(66, 62),
      topRight: const Radius.elliptical(66, 62),
      bottomLeft: const Radius.elliptical(66, 62),
      bottomRight: const Radius.elliptical(66, 62),
    );
    canvas.drawRRect(headRRect, _fill(const Color(0xFFFFD0AE)));

    canvas.save();
    canvas.clipRRect(headRRect);
    final headShadow = Path()
      ..moveTo(42, -80)
      ..cubicTo(92, -40, 94, 74, -48, 76)
      ..cubicTo(16, 64, 56, 26, 52, -80)
      ..close();
    canvas.drawPath(headShadow, _fill(const Color(0xFFF2B188), 0.68));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -64), width: 172, height: 56),
      _fill(const Color(0xFFDE9A72), 0.38),
    );
    canvas.save();
    canvas.translate(-28, -38);
    canvas.rotate(-16.0 * _degToRad);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 48, height: 24),
      _fill(const Color(0xFFFFE6D4), 0.65),
    );
    canvas.restore();
    canvas.restore(); // Head clip

    // 5E. FRONT FACE FEATURES LAYER (+1.0x 2.5D parallax)
    canvas.save();
    canvas.translate(lx * 13.0, -ly * 7.0);

    // Rosy cheeks
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-46, 17), width: 36, height: 22),
      _fill(const Color(0xFFFF8A7A), 0.45),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(46, 17), width: 36, height: 22),
      _fill(const Color(0xFFFF8A7A), 0.45),
    );

    // Expressive Duolingo Eyes
    _drawEyes(canvas, expr, t, lx, ly);

    // Face Accessories (Monocle or Round Archivist Spectacles — tracks 2.5D parallax!)
    _drawFaceAccessory(canvas);

    // Floating Chunky Eyebrows
    _drawEyebrows(canvas, expr, t);

    // Pointed Shield Beard
    canvas.save();
    canvas.translate(0, 34);
    final beardMain = Path()
      ..moveTo(-46, 0)
      ..cubicTo(-48, 34, -22, 68, 0, 78)
      ..cubicTo(22, 68, 48, 34, 46, 0)
      ..close();
    canvas.drawPath(beardMain, _fill(const Color(0xFFFAF5EC)));
    final beardShadow = Path()
      ..moveTo(8, 2)
      ..cubicTo(32, 8, 44, 30, 34, 52)
      ..cubicTo(24, 66, 8, 74, 0, 78)
      ..cubicTo(14, 60, 22, 34, 8, 2)
      ..close();
    canvas.drawPath(beardShadow, _fill(const Color(0xFFE4DACB), 0.78));
    canvas.restore();

    // Expressive Mouth
    _drawMouth(canvas, expr, t);

    canvas.restore(); // Face layer

    // 5F. FRONT PROTRUDING LAYER: HANDLEBAR MUSTACHE & BUTTON NOSE (+1.3x 2.5D parallax)
    canvas.save();
    canvas.translate(lx * 18.0, -ly * 9.5);
    _drawMustacheAndNose(canvas, expr, t);
    canvas.restore();

    // 5G. HAT FRONT CROWN & SWEEPING BRIM (+6x 2.5D parallax + spring)
    canvas.save();
    canvas.translate(lx * 6.0, hatY - ly * 2.0);
    canvas.rotate(hatRot * _degToRad);
    _drawHatFront(canvas, t);
    canvas.restore();

    // 5H. FLOATING LAUREL GLORY HALO (Optional Legendary Accessory)
    if (wardrobe.accessoryId == 'acc_halo') {
      final bob = math.sin(t * 3.6) * 4.5;
      canvas.save();
      canvas.translate(lx * 4.0, hatY - 96.0 + bob);
      canvas.rotate(hatRot * 0.25 * _degToRad);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 122, height: 30),
        _stroke(const Color(0xFFFFD84D), 12.0, opacity: 0.26),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 118, height: 26),
        _stroke(const Color(0xFFFFC800), 6.5),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, -1.5), width: 114, height: 22),
        _stroke(const Color(0xFFFFF8C4), 2.5, opacity: 0.9),
      );
      canvas.restore();
    }

    canvas.restore(); // HeadPivot
    canvas.restore(); // NeckPivot
  }

  void _drawEyes(
    Canvas canvas,
    Quixote2DExpression expr,
    double t,
    double lx,
    double ly,
  ) {
    final isReading = machine.pose == Quixote2DPose.reading;
    final showReading = isReading && expr == Quixote2DExpression.neutral;
    final showHappy = !showReading &&
        (expr == Quixote2DExpression.happy ||
            (machine.pose == Quixote2DPose.jump && expr == Quixote2DExpression.neutral));
    final showStar = !showReading && expr == Quixote2DExpression.excited;
    final blinkAmt = machine.blinkAmount;

    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * 30.0, -6.0);

      if (showHappy) {
        final happyPath = Path()
          ..moveTo(-15, 4)
          ..quadraticBezierTo(0, -14, 15, 4);
        canvas.drawPath(happyPath, _stroke(const Color(0xFF2E1C15), 6.5, cap: StrokeCap.round));
      } else if (showReading) {
        final readPath = Path()
          ..moveTo(-14, -2)
          ..quadraticBezierTo(0, 11, 14, -2);
        canvas.drawPath(readPath, _stroke(const Color(0xFF2E1C15), 5.5, cap: StrokeCap.round));
      } else if (showStar) {
        final pulse = 1.0 + math.sin(t * 9.5) * 0.13;
        final rot = math.sin(t * 5.2) * 10.0 * side;
        canvas.scale(pulse, pulse);
        canvas.rotate(rot * _degToRad);
        final star = Path()
          ..moveTo(0, -21)
          ..lineTo(5.8, -7.2)
          ..lineTo(20.5, -6.2)
          ..lineTo(9.2, 3.4)
          ..lineTo(12.8, 18)
          ..lineTo(0, 10)
          ..lineTo(-12.8, 18)
          ..lineTo(-9.2, 3.4)
          ..lineTo(-20.5, -6.2)
          ..lineTo(-5.8, -7.2)
          ..close();
        canvas.drawPath(star, _fill(const Color(0xFFFFC800)));
        canvas.drawPath(star, _stroke(const Color(0xFF3D2418), 3, join: StrokeJoin.round));
        canvas.drawCircle(const Offset(-3, -3), 3.5, _fill(const Color(0xFFFFF9D6)));
      } else {
        // Normal Duolingo Expressive Eye
        final eyeScale = expr == Quixote2DExpression.surprised ? 1.15 : 1.0;
        canvas.scale(eyeScale, eyeScale);

        final scleraRect = Rect.fromCenter(center: Offset.zero, width: 34, height: 40);
        canvas.drawOval(scleraRect, _fill(Colors.white));
        canvas.drawOval(scleraRect, _stroke(const Color(0xFFE5B08E), 1.5));

        canvas.save();
        canvas.clipPath(
          Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 33, height: 39)),
        );

        // Pupil tracking
        double px = lx * 6.5;
        double py = -ly * 5.5;
        if (expr == Quixote2DExpression.thinking) {
          px += 4.5;
          py -= 4.5;
        } else if (expr == Quixote2DExpression.sad) {
          py += 4.5;
        }
        final pupilScale = expr == Quixote2DExpression.surprised ? 0.86 : 1.0;

        canvas.save();
        canvas.translate(px, py);
        canvas.scale(pupilScale, pupilScale);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 23, height: 28),
          _fill(const Color(0xFF2B1A14)),
        );
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, 7), width: 15, height: 9),
          _fill(const Color(0xFF5E3B2B), 0.65),
        );
        canvas.drawCircle(const Offset(-4.2, -5.5), 4.5, _fill(Colors.white));
        canvas.drawCircle(const Offset(4.2, 4.2), 2.1, _fill(Colors.white, 0.9));
        canvas.restore();

        // Eyelids (clipped cleanly inside eye)
        double upperY = 0.0;
        double upperRot = 0.0;
        double lowerY = 0.0;
        if (expr == Quixote2DExpression.sad) {
          upperY = 13.0;
          upperRot = side * 18.0;
        } else if (expr == Quixote2DExpression.determined) {
          upperY = 14.0;
          upperRot = -side * 22.0;
          lowerY = -7.0;
        } else if (expr == Quixote2DExpression.thinking) {
          upperY = side < 0 ? 12.0 : 4.0;
          lowerY = -6.0;
        }

        upperY = upperY + (22.0 - upperY) * blinkAmt;
        lowerY = lowerY + (-16.0 - lowerY) * blinkAmt;

        if (upperY > 0.1) {
          canvas.save();
          canvas.translate(0, upperY);
          canvas.rotate(upperRot * _degToRad);
          canvas.drawRect(const Rect.fromLTWH(-26, -44, 52, 26), _fill(const Color(0xFFF9C4A0)));
          canvas.drawLine(
            const Offset(-26, -18),
            const Offset(26, -18),
            _stroke(const Color(0xFFB67754), 2.5),
          );
          canvas.restore();
        }
        if (lowerY < -0.1) {
          canvas.save();
          canvas.translate(0, lowerY);
          canvas.drawRect(const Rect.fromLTWH(-26, 21, 52, 24), _fill(const Color(0xFFF9C4A0)));
          canvas.drawLine(
            const Offset(-26, 21),
            const Offset(26, 21),
            _stroke(const Color(0xFFC68866), 2.0),
          );
          canvas.restore();
        }

        canvas.restore(); // Eye clip
      }

      canvas.restore(); // Eye pivot
    }
  }

  void _drawEyebrows(Canvas canvas, Quixote2DExpression expr, double t) {
    double rBy = -36, lBy = -36, rBrot = -4, lBrot = 4;
    switch (expr) {
      case Quixote2DExpression.happy:
        rBy = -41;
        lBy = -41;
        rBrot = -10;
        lBrot = 10;
        break;
      case Quixote2DExpression.excited:
        final bPop = math.sin(t * 10.0) * 2.5;
        rBy = -44 + bPop;
        lBy = -44 + bPop;
        rBrot = -12;
        lBrot = 12;
        break;
      case Quixote2DExpression.thinking:
        rBy = -33;
        lBy = -46;
        rBrot = 10;
        lBrot = 14;
        break;
      case Quixote2DExpression.sad:
        rBy = -37;
        lBy = -37;
        rBrot = -20;
        lBrot = 20;
        break;
      case Quixote2DExpression.surprised:
        rBy = -48;
        lBy = -48;
        rBrot = -8;
        lBrot = 8;
        break;
      case Quixote2DExpression.determined:
        rBy = -30;
        lBy = -30;
        rBrot = 22;
        lBrot = -22;
        break;
      case Quixote2DExpression.neutral:
        break;
    }

    for (final spec in [(-31.0, rBy, rBrot), (31.0, lBy, lBrot)]) {
      canvas.save();
      canvas.translate(spec.$1, spec.$2);
      canvas.rotate(spec.$3 * _degToRad);
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-20, -5, 40, 14), const Radius.circular(7)),
        _fill(const Color(0xFFE5DDD0)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-20, -8, 40, 14), const Radius.circular(7)),
        _fill(const Color(0xFFFFFDF8)),
      );
      canvas.restore();
    }
  }

  void _drawMouth(Canvas canvas, Quixote2DExpression expr, double t) {
    final showHappyMouth = expr == Quixote2DExpression.excited ||
        machine.pose == Quixote2DPose.jump ||
        machine.pose == Quixote2DPose.celebration ||
        (expr == Quixote2DExpression.happy &&
            (machine.mustacheWiggle > 0 || machine.pose == Quixote2DPose.checklist));
    final showSurprisedMouth = expr == Quixote2DExpression.surprised && !showHappyMouth;
    final showSadMouth = expr == Quixote2DExpression.sad && !showHappyMouth;

    if (!showHappyMouth && !showSurprisedMouth && !showSadMouth) return;

    canvas.save();
    canvas.translate(0, 38);

    if (showHappyMouth) {
      final mScaleY = 0.94 + math.sin(t * 11.0) * 0.08;
      canvas.scale(1.0, mScaleY);
      final bg = Path()
        ..moveTo(-24, -2)
        ..quadraticBezierTo(0, -6, 24, -2)
        ..cubicTo(24, 22, 14, 31, 0, 31)
        ..cubicTo(-14, 31, -24, 22, -24, -2)
        ..close();
      canvas.drawPath(bg, _fill(const Color(0xFF8E2828)));

      final tongue = Path()
        ..moveTo(-13, 18)
        ..quadraticBezierTo(0, 11, 13, 18)
        ..cubicTo(10, 27, 5, 30, 0, 30)
        ..cubicTo(-5, 30, -10, 27, -13, 18)
        ..close();
      canvas.drawPath(tongue, _fill(const Color(0xFFFF7B7B)));

      final teeth = Path()
        ..moveTo(-18, -2)
        ..quadraticBezierTo(0, -4, 18, -2)
        ..lineTo(15, 5)
        ..quadraticBezierTo(0, 7, -15, 5)
        ..close();
      canvas.drawPath(teeth, _fill(Colors.white));
    } else if (showSurprisedMouth) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 10), width: 24, height: 30),
        _fill(const Color(0xFF8E2828)),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 18), width: 14, height: 9),
        _fill(const Color(0xFFFF7B7B)),
      );
    } else if (showSadMouth) {
      final frown = Path()
        ..moveTo(-14, 14)
        ..quadraticBezierTo(0, 2, 14, 14);
      canvas.drawPath(frown, _stroke(const Color(0xFF8E493C), 4.5, cap: StrokeCap.round));
    }

    canvas.restore();
  }

  void _drawMustacheAndNose(Canvas canvas, Quixote2DExpression expr, double t) {
    double stacheTilt = 0.0;
    if (expr == Quixote2DExpression.happy || expr == Quixote2DExpression.excited) {
      stacheTilt = -8.0;
    } else if (expr == Quixote2DExpression.sad) {
      stacheTilt = 14.0;
    } else if (expr == Quixote2DExpression.surprised) {
      stacheTilt = -5.0;
    } else if (expr == Quixote2DExpression.determined) {
      stacheTilt = 4.0;
    }

    final wiggle = machine.mustacheWiggle > 0
        ? math.sin(t * 38.0) * 12.0 * math.min(1.0, machine.mustacheWiggle * 2.0)
        : 0.0;
    final talkBounce = (machine.pose == Quixote2DPose.celebration ||
            machine.pose == Quixote2DPose.jump)
        ? math.sin(t * 12.0) * 3.5
        : 0.0;
    final totalAngle = stacheTilt + wiggle + talkBounce;

    for (final s in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(s * 4.0, 24.0);
      canvas.rotate((s * totalAngle) * _degToRad);

      final shadowWing = Path()
        ..moveTo(-s * 6, 6)
        ..cubicTo(s * 18, -8, s * 54, -6, s * 84, 16)
        ..cubicTo(s * 98, 24, s * 106, 10, s * 100, -2)
        ..cubicTo(s * 116, 16, s * 100, 40, s * 74, 38)
        ..cubicTo(s * 44, 36, s * 16, 34, -s * 6, 22)
        ..close();
      canvas.drawPath(shadowWing, _fill(const Color(0xFFE3D9CA)));

      final mainWing = Path()
        ..moveTo(-s * 6, 2)
        ..cubicTo(s * 16, -12, s * 54, -10, s * 82, 10)
        ..cubicTo(s * 95, 18, s * 102, 5, s * 96, -6)
        ..cubicTo(s * 112, 12, s * 97, 33, s * 72, 31)
        ..cubicTo(s * 42, 29, s * 16, 27, -s * 6, 16)
        ..close();
      canvas.drawPath(mainWing, _fill(const Color(0xFFFFFDF8)));

      canvas.restore();
    }

    // Rosy Button Nose nestled right above mustache center
    canvas.save();
    canvas.translate(0, 12);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 3), width: 33, height: 26),
      _fill(const Color(0xFFE39772)),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 32, height: 25),
      _fill(const Color(0xFFF8B08A)),
    );
    canvas.save();
    canvas.translate(-4.5, -4);
    canvas.rotate(-16.0 * _degToRad);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 11, height: 6.4),
      _fill(const Color(0xFFFFD8C2), 0.85),
    );
    canvas.restore();
    canvas.restore();
  }

  void _drawFaceAccessory(Canvas canvas) {
    if (wardrobe.accessoryId == 'acc_monocle') {
      const center = Offset(32, -6);
      canvas.drawCircle(center, 26, _fill(const Color(0xFFE0F7FF), 0.24));
      canvas.drawLine(
        const Offset(20, -16),
        const Offset(34, -2),
        _stroke(Colors.white, 3.2, cap: StrokeCap.round, opacity: 0.72),
      );
      canvas.drawCircle(center, 26, _stroke(const Color(0xFFFFC800), 4.5));
      canvas.drawCircle(center, 24.5, _stroke(const Color(0xFFFFF2A6), 1.5, opacity: 0.8));
      // Fine hanging gold chain
      final chain = Path()
        ..moveTo(57, 2)
        ..quadraticBezierTo(68, 22, 62, 46);
      canvas.drawPath(chain, _stroke(const Color(0xFFF5B727), 2.2, cap: StrokeCap.round));
    } else if (wardrobe.accessoryId == 'acc_glasses') {
      for (final cx in const [-32.0, 32.0]) {
        final c = Offset(cx, -6);
        canvas.drawCircle(c, 25, _fill(const Color(0xFFE0F2FE), 0.22));
        canvas.drawLine(
          Offset(cx - 10, -15),
          Offset(cx + 3, -2),
          _stroke(Colors.white, 3.0, cap: StrokeCap.round, opacity: 0.7),
        );
        canvas.drawCircle(c, 25, _stroke(const Color(0xFFF59E0B), 4.2));
      }
      final bridge = Path()
        ..moveTo(-7, -8)
        ..quadraticBezierTo(0, -14, 7, -8);
      canvas.drawPath(bridge, _stroke(const Color(0xFFF59E0B), 4.0, cap: StrokeCap.round));
    }
  }

  void _drawHatFront(Canvas canvas, double t) {
    if (wardrobe.hatId == 'hat_mambrino') {
      _drawMambrinoHelm(canvas, t);
      return;
    }
    if (wardrobe.hatId == 'hat_crown') {
      _drawSovereignCrown(canvas);
      return;
    }
    if (wardrobe.hatId == 'hat_wizard') {
      _drawStarlightWizardHat(canvas, t);
      return;
    }
    if (wardrobe.hatId == 'hat_beret') {
      _drawVelvetBeret(canvas, t);
      return;
    }

    // Classic Adventurer Hat (exact 1-to-1 prototype)
    final crown = Path()
      ..moveTo(-78, 2)
      ..cubicTo(-75, -56, -44, -82, 0, -80)
      ..cubicTo(44, -82, 75, -56, 78, 2)
      ..close();
    canvas.drawPath(crown, _fill(const Color(0xFFC89B6E)));

    // Crown right cel shadow
    final crownShade = Path()
      ..moveTo(14, -79)
      ..cubicTo(52, -74, 75, -48, 78, 2)
      ..lineTo(26, 2)
      ..cubicTo(36, -34, 34, -62, 14, -79)
      ..close();
    canvas.drawPath(crownShade, _fill(const Color(0xFFAD7F54), 0.78));

    // Top dimple + sunlit left gleam
    final dimple = Path()
      ..moveTo(-18, -78)
      ..quadraticBezierTo(0, -69, 18, -78);
    canvas.drawPath(dimple, _stroke(const Color(0xFF9B6F46), 4.5, cap: StrokeCap.round, opacity: 0.55));
    canvas.save();
    canvas.translate(-34, -46);
    canvas.rotate(-30.0 * _degToRad);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 36, height: 17),
      _fill(const Color(0xFFE3BE94), 0.72),
    );
    canvas.restore();

    // Crimson-Brown Leather Hatband + Gold Clasp
    final band = Path()
      ..moveTo(-78, -14)
      ..quadraticBezierTo(0, 2, 78, -14)
      ..lineTo(80, 4)
      ..quadraticBezierTo(0, 20, -80, 4)
      ..close();
    canvas.drawPath(band, _fill(const Color(0xFF7D3C2C)));
    final bandLine = Path()
      ..moveTo(-77, -12)
      ..quadraticBezierTo(0, 3, 77, -12);
    canvas.drawPath(bandLine, _stroke(const Color(0xFFA85642), 3, opacity: 0.6));

    final clasp = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-14, -6, 16, 16),
      const Radius.circular(4),
    );
    canvas.drawRRect(clasp, _fill(const Color(0xFFFFB800)));
    canvas.drawRRect(clasp, _stroke(const Color(0xFFC67B00), 2));

    // Sweeping Curved Front Brim Lip
    final brimBack = Path()
      ..moveTo(-134, 10)
      ..cubicTo(-92, -18, 92, -18, 134, 10)
      ..cubicTo(94, -6, -94, -6, -134, 10)
      ..close();
    canvas.drawPath(brimBack, _fill(const Color(0xFFB6885B)));

    final brimLip = Path()
      ..moveTo(-134, 10)
      ..cubicTo(-88, -26, 88, -26, 134, 10)
      ..cubicTo(128, 18, 118, 20, 112, 15)
      ..cubicTo(66, -8, -66, -8, -112, 15)
      ..cubicTo(-118, 20, -128, 18, -134, 10)
      ..close();
    canvas.drawPath(brimLip, _fill(const Color(0xFFD0A578)));

    final brimHighlight = Path()
      ..moveTo(-126, 7)
      ..cubicTo(-86, -16, -24, -18, 20, -14);
    canvas.drawPath(
      brimHighlight,
      _stroke(const Color(0xFFE9C9A2), 3.5, cap: StrokeCap.round, opacity: 0.78),
    );
  }

  void _drawMambrinoHelm(Canvas canvas, double t) {
    final sway = math.sin(t * 4.2) * 5.0;
    // Flowing crimson knight plume behind crest
    final plume = Path()
      ..moveTo(0, -76)
      ..cubicTo(24, -124, 68 + sway, -118, 66 + sway, -68)
      ..cubicTo(48 + sway * 0.5, -88, 22, -92, 6, -72)
      ..close();
    canvas.drawPath(plume, _fill(const Color(0xFFE64638)));
    final plumeShine = Path()
      ..moveTo(8, -82)
      ..quadraticBezierTo(34 + sway * 0.5, -108, 52 + sway, -86);
    canvas.drawPath(plumeShine, _stroke(const Color(0xFFFF867A), 4.0, cap: StrokeCap.round, opacity: 0.75));

    // Gleaming Golden Mambrino Basin Dome
    final dome = Path()
      ..moveTo(-78, 4)
      ..cubicTo(-76, -58, -42, -84, 0, -82)
      ..cubicTo(42, -84, 76, -58, 78, 4)
      ..close();
    canvas.drawPath(dome, _fill(const Color(0xFFF5B727)));

    final domeShade = Path()
      ..moveTo(14, -81)
      ..cubicTo(52, -74, 76, -48, 78, 4)
      ..lineTo(28, 4)
      ..cubicTo(36, -34, 34, -62, 14, -81)
      ..close();
    canvas.drawPath(domeShade, _fill(const Color(0xFFC98A0C), 0.78));

    // Bold diagonal specular highlight bar
    canvas.save();
    canvas.translate(-32, -44);
    canvas.rotate(-28.0 * _degToRad);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 42, height: 18),
      _fill(const Color(0xFFFFF5B8), 0.85),
    );
    canvas.restore();

    // Central crest ridge & crimson-gold riveted brow band
    final ridge = Path()
      ..moveTo(-6, -82)
      ..quadraticBezierTo(0, -90, 6, -82)
      ..lineTo(8, -10)
      ..lineTo(-8, -10)
      ..close();
    canvas.drawPath(ridge, _fill(const Color(0xFFFFD84D)));

    final brimLip = Path()
      ..moveTo(-112, 10)
      ..cubicTo(-74, -22, 74, -22, 112, 10)
      ..cubicTo(106, 19, 96, 20, 88, 15)
      ..cubicTo(52, -6, -52, -6, -88, 15)
      ..cubicTo(-96, 20, -106, 19, -112, 10)
      ..close();
    canvas.drawPath(brimLip, _fill(const Color(0xFFFFC800)));
    canvas.drawPath(
      Path()
        ..moveTo(-98, 6)
        ..cubicTo(-64, -14, -18, -15, 22, -12),
      _stroke(const Color(0xFFFFF6C2), 3.8, cap: StrokeCap.round, opacity: 0.85),
    );
  }

  void _drawSovereignCrown(Canvas canvas) {
    final base = Path()
      ..moveTo(-74, 8)
      ..lineTo(-84, -46)
      ..lineTo(-42, -20)
      ..lineTo(-28, -64)
      ..lineTo(0, -30)
      ..lineTo(28, -64)
      ..lineTo(42, -20)
      ..lineTo(84, -46)
      ..lineTo(74, 8)
      ..quadraticBezierTo(0, 22, -74, 8)
      ..close();
    canvas.drawPath(base, _fill(const Color(0xFFFFC800)));

    // Right cel shade
    final shade = Path()
      ..moveTo(14, -48)
      ..lineTo(28, -64)
      ..lineTo(42, -20)
      ..lineTo(84, -46)
      ..lineTo(74, 8)
      ..quadraticBezierTo(36, 16, 14, 15)
      ..close();
    canvas.drawPath(shade, _fill(const Color(0xFFD98A00), 0.62));

    // Plush crimson velvet inner cap peek
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -12), width: 100, height: 24),
      _fill(const Color(0xFFB52B49), 0.35),
    );

    // Bottom royal band + jewel studs
    final band = Path()
      ..moveTo(-75, -4)
      ..quadraticBezierTo(0, 10, 75, -4)
      ..lineTo(74, 10)
      ..quadraticBezierTo(0, 24, -74, 10)
      ..close();
    canvas.drawPath(band, _fill(const Color(0xFFE59E00)));

    // Crown tip pearls
    for (final pt in const [
      Offset(-84, -48),
      Offset(-28, -66),
      Offset(28, -66),
      Offset(84, -48),
    ]) {
      canvas.drawCircle(pt, 7.5, _fill(const Color(0xFFFFE57F)));
      canvas.drawCircle(pt + const Offset(-2, -2), 2.6, _fill(Colors.white, 0.85));
    }

    // Center emerald & side rubies
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 2), width: 18, height: 22),
      _fill(const Color(0xFF58CC02)),
    );
    canvas.drawCircle(const Offset(-3, -2), 3.2, _fill(const Color(0xFFD9FFB3)));
    for (final sx in const [-44.0, 44.0]) {
      canvas.drawCircle(Offset(sx, 0), 8.5, _fill(const Color(0xFFFF4B4B)));
      canvas.drawCircle(Offset(sx - 2.5, -2.5), 2.8, _fill(const Color(0xFFFFC4C4)));
    }
  }

  void _drawStarlightWizardHat(Canvas canvas, double t) {
    final sway = math.sin(t * 3.0) * 4.0;
    // Tall curved pointed wizard cone
    final cone = Path()
      ..moveTo(-76, 4)
      ..cubicTo(-64, -56, -18, -118, 46 + sway, -138)
      ..cubicTo(54 + sway, -118, 52, -52, 76, 4)
      ..close();
    canvas.drawPath(cone, _fill(const Color(0xFF343A9E)));

    final coneShade = Path()
      ..moveTo(16, -98)
      ..cubicTo(36, -80, 56, -40, 76, 4)
      ..lineTo(24, 4)
      ..cubicTo(26, -38, 24, -74, 16, -98)
      ..close();
    canvas.drawPath(coneShade, _fill(const Color(0xFF212673), 0.8));

    // Golden stars on cone
    for (final pt in [
      Offset(-24, -44),
      Offset(12 + sway * 0.4, -84),
      Offset(-6, -18),
    ]) {
      canvas.drawCircle(pt, 5.2, _fill(const Color(0xFFFFD166)));
      canvas.drawCircle(pt, 2.2, _fill(const Color(0xFFFFF8D6)));
    }

    // Gold hatband & crescent clasp
    final band = Path()
      ..moveTo(-76, -12)
      ..quadraticBezierTo(0, 4, 76, -12)
      ..lineTo(78, 4)
      ..quadraticBezierTo(0, 20, -78, 4)
      ..close();
    canvas.drawPath(band, _fill(const Color(0xFFFFB800)));
    canvas.drawCircle(const Offset(-6, -1), 10, _fill(const Color(0xFFFFF3B0)));
    canvas.drawCircle(const Offset(-2, -3), 8, _fill(const Color(0xFF343A9E)));

    // Sweeping wide indigo front brim
    final brimLip = Path()
      ..moveTo(-134, 10)
      ..cubicTo(-88, -26, 88, -26, 134, 10)
      ..cubicTo(128, 18, 118, 20, 112, 15)
      ..cubicTo(66, -8, -66, -8, -112, 15)
      ..cubicTo(-118, 20, -128, 18, -134, 10)
      ..close();
    canvas.drawPath(brimLip, _fill(const Color(0xFF454CC2)));
    canvas.drawPath(
      Path()
        ..moveTo(-124, 6)
        ..cubicTo(-82, -16, -24, -18, 20, -14),
      _stroke(const Color(0xFF8C92F5), 3.5, cap: StrokeCap.round, opacity: 0.75),
    );
  }

  void _drawVelvetBeret(Canvas canvas, double t) {
    final sway = math.sin(t * 3.5) * 4.0;
    // Jaunty golden quill feather tucked behind beret
    final feather = Path()
      ..moveTo(56, -20)
      ..quadraticBezierTo(98 + sway, -86, 114 + sway, -94)
      ..quadraticBezierTo(84 + sway, -42, 64, -12)
      ..close();
    canvas.drawPath(feather, _fill(const Color(0xFFFFCA3A)));
    canvas.drawPath(
      Path()
        ..moveTo(60, -16)
        ..quadraticBezierTo(86 + sway * 0.7, -56, 108 + sway, -88),
      _stroke(const Color(0xFFFFF6C2), 2.5, cap: StrokeCap.round),
    );

    // Plush slanted crimson beret puff
    final beret = Path()
      ..moveTo(-88, -8)
      ..cubicTo(-104, -56, -34, -84, 24, -76)
      ..cubicTo(86, -68, 104, -22, 82, 4)
      ..quadraticBezierTo(0, 18, -88, -8)
      ..close();
    canvas.drawPath(beret, _fill(const Color(0xFFB52B49)));

    final shade = Path()
      ..moveTo(22, -76)
      ..cubicTo(78, -68, 100, -24, 82, 4)
      ..lineTo(30, 8)
      ..cubicTo(48, -22, 48, -54, 22, -76)
      ..close();
    canvas.drawPath(shade, _fill(const Color(0xFF8A1C35), 0.75));

    // Velvet top gleam
    canvas.save();
    canvas.translate(-34, -46);
    canvas.rotate(-18.0 * _degToRad);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 46, height: 18),
      _fill(const Color(0xFFE86684), 0.72),
    );
    canvas.restore();

    // Little beret stem
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -86, 8, 14), const Radius.circular(4)),
      _fill(const Color(0xFF8A1C35)),
    );

    // Gold braided trim band
    final band = Path()
      ..moveTo(-80, -4)
      ..quadraticBezierTo(0, 12, 80, -2)
      ..lineTo(78, 10)
      ..quadraticBezierTo(0, 24, -78, 8)
      ..close();
    canvas.drawPath(band, _fill(const Color(0xFFFFC800)));
  }

  void _drawExpressiveFX(Canvas canvas, Quixote2DExpression expr, double t) {
    // A. 3 Bold Golden Action Rays
    final showRays = machine.actionRaysTimer > 0 ||
        expr == Quixote2DExpression.determined ||
        machine.pose == Quixote2DPose.celebration;
    if (showRays) {
      final rs = 0.96 + math.sin(t * 14.0) * 0.08;
      canvas.save();
      canvas.translate(132, -290);
      canvas.scale(rs, rs);
      final rayPaint = _fill(const Color(0xFFFFC800));
      canvas.drawPath(
        Path()
          ..moveTo(8, -14)
          ..lineTo(38, -36)
          ..lineTo(46, -22)
          ..lineTo(12, -6)
          ..close(),
        rayPaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(14, 2)
          ..lineTo(54, -2)
          ..lineTo(54, 14)
          ..lineTo(14, 10)
          ..close(),
        rayPaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(10, 20)
          ..lineTo(42, 32)
          ..lineTo(36, 46)
          ..lineTo(6, 28)
          ..close(),
        rayPaint,
      );
      canvas.restore();
    }

    // B. 5 Orbiting Celebration Sparkles
    if (machine.pose == Quixote2DPose.celebration || expr == Quixote2DExpression.excited) {
      const specs = [
        (-138.0, -285.0, 1.0, Color(0xFFFFC800)),
        (136.0, -325.0, 1.15, Color(0xFFFFC800)),
        (-150.0, -180.0, 0.78, Color(0xFFFF9600)),
        (152.0, -195.0, 0.88, Color(0xFF58CC02)),
        (16.0, -372.0, 0.9, Color(0xFF1CB0F6)),
      ];
      for (int i = 0; i < specs.length; i++) {
        final sp = specs[i];
        final phase = t * 5.0 + i * 1.35;
        final sc = sp.$3 * (0.65 + 0.45 * math.sin(phase));
        final dy = math.sin(phase * 0.8) * 8.0;
        final rot = math.sin(phase * 0.6) * 18.0;
        canvas.save();
        canvas.translate(sp.$1, sp.$2 + dy);
        canvas.scale(sc, sc);
        canvas.rotate(rot * _degToRad);
        final star = Path()
          ..moveTo(0, -22)
          ..quadraticBezierTo(3, -3, 22, 0)
          ..quadraticBezierTo(3, 3, 0, 22)
          ..quadraticBezierTo(-3, 3, -22, 0)
          ..quadraticBezierTo(-3, -3, 0, -22)
          ..close();
        canvas.drawPath(star, _fill(sp.$4));
        canvas.restore();
      }
    }

    // C. Floating Coral Music Note ♪
    if (machine.pose == Quixote2DPose.celebration || machine.pose == Quixote2DPose.reading) {
      final baseY = machine.pose == Quixote2DPose.reading ? -242.0 : -292.0;
      final dy = math.sin(t * 3.8) * 12.0;
      final rot = math.sin(t * 3.8) * 12.0;
      canvas.save();
      canvas.translate(132, baseY + dy);
      canvas.rotate(rot * _degToRad);
      final notePaint = _fill(const Color(0xFFFF6B57));
      canvas.drawPath(
        Path()
          ..moveTo(6, 16)
          ..lineTo(6, -22)
          ..lineTo(30, -28)
          ..lineTo(30, -16)
          ..lineTo(14, -12)
          ..lineTo(14, 16)
          ..close(),
        notePaint,
      );
      canvas.save();
      canvas.translate(2, 18);
      canvas.rotate(-20.0 * _degToRad);
      canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 22, height: 16), notePaint);
      canvas.restore();
      canvas.restore();
    }

    // D. Glowing Thinking Lightbulb
    if (machine.pose == Quixote2DPose.thinking || expr == Quixote2DExpression.thinking) {
      final sc = 0.95 + math.sin(t * 5.5) * 0.08;
      final dy = math.sin(t * 3.4) * 7.0;
      canvas.save();
      canvas.translate(148, -352 + dy);
      canvas.scale(sc, sc);

      // Soft warm glow halo
      final haloPaint = Paint()
        ..color = const Color(0xFFFFE45E).withValues(alpha: 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12)
        ..isAntiAlias = true;
      canvas.drawCircle(const Offset(0, -4), 30, haloPaint);

      // 6 golden rays
      final rayStroke = _stroke(const Color(0xFFFFB800), 4.5, cap: StrokeCap.round);
      for (int i = 0; i < 6; i++) {
        final rad = (-150.0 + i * 36.0) * _degToRad;
        canvas.drawLine(
          Offset(math.cos(rad) * 26, -4 + math.sin(rad) * 26),
          Offset(math.cos(rad) * 38, -4 + math.sin(rad) * 38),
          rayStroke,
        );
      }

      // Bulb glass silhouette
      final bulb = Path()
        ..moveTo(-16, -6)
        ..arcToPoint(const Offset(16, -6), radius: const Radius.circular(18), largeArc: true)
        ..cubicTo(14, 4, 10, 8, 9, 14)
        ..lineTo(-9, 14)
        ..cubicTo(-10, 8, -14, 4, -16, -6)
        ..close();
      canvas.drawPath(bulb, _fill(const Color(0xFFFFE55C)));
      canvas.drawPath(bulb, _stroke(const Color(0xFFE89B00), 3));
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-8, 15, 16, 10), const Radius.circular(4)),
        _fill(const Color(0xFF8B9AAF)),
      );
      canvas.drawPath(
        Path()
          ..moveTo(-5, -4)
          ..quadraticBezierTo(0, -10, 5, -4),
        _stroke(const Color(0xFFFFFBE0), 3, cap: StrokeCap.round),
      );
      canvas.restore();
    }

    // E. Red Snappy Exclamation Marks !!
    if (expr == Quixote2DExpression.surprised) {
      final dy = -math.sin(t * 9.5).abs() * 10.0;
      canvas.save();
      canvas.translate(142, -308 + dy);
      final exclPaint = _fill(const Color(0xFFFF5C4D));
      for (int i = 0; i < 2; i++) {
        canvas.save();
        canvas.translate(i * 22.0, i * -4.0);
        canvas.rotate((10.0 + i * 8.0) * _degToRad);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -34, 10, 36), const Radius.circular(5)),
          exclPaint,
        );
        canvas.drawCircle(const Offset(0, 12), 6, exclPaint);
        canvas.restore();
      }
      canvas.restore();
    }

    // F. Sad Gloomy Scribble Cloud
    if (expr == Quixote2DExpression.sad) {
      final dy = math.sin(t * 3.2) * 6.0;
      final rot = math.sin(t * 6.4) * 5.0;
      canvas.save();
      canvas.translate(144, -326 + dy);
      canvas.rotate(rot * _degToRad);
      final gloom = Path()
        ..moveTo(-18, 8)
        ..cubicTo(-28, 2, -24, -16, -8, -16)
        ..cubicTo(-2, -26, 18, -22, 18, -8)
        ..cubicTo(28, -4, 26, 14, 10, 14)
        ..cubicTo(2, 22, -14, 18, -12, 4)
        ..cubicTo(-10, -8, 8, -10, 8, 2)
        ..cubicTo(8, 10, -4, 10, -2, 0);
      canvas.drawPath(
        gloom,
        _stroke(const Color(0xFF6B7280), 4.5, cap: StrokeCap.round, join: StrokeJoin.round),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant Quixote2DPainter oldDelegate) =>
      oldDelegate.machine != machine ||
      oldDelegate.showShadow != showShadow ||
      oldDelegate.wardrobe != wardrobe;
}
