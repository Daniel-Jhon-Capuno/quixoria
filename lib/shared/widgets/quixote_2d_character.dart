import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/sound_service.dart';
import '../../core/state/app_state.dart';
import '../../models/mascot_wardrobe.dart';
import 'quixote_2d_engine.dart';
import 'quixote_2d_painter.dart';

/// Live 60/120 FPS Duolingo-grade 2D lineless vector Don Quixote widget.
///
/// Driven directly by a Flutter [Ticker] stepping [Quixote2DStateMachine]
/// (underdamped springs, 0.22s smooth crossfades, 30 FPS keyframe timings,
/// 2.5D head-turn parallax, auto-blink, and zone-aware tap reactions) and
/// painting into a [RepaintBoundary] via [Quixote2DPainter] without rebuilding
/// the surrounding widget tree.
class DonQuixote2DCharacter extends StatefulWidget {
  final double size;
  final double? width;
  final double? height;
  final Quixote2DPose pose;
  final Quixote2DExpression expression;
  final bool animate;
  final bool pauseTickerInTests;
  final bool interactive;
  final bool showShadow;
  final double speed;
  final double lookX;
  final double lookY;
  final bool cursorTracking;
  final bool autoBlink;
  final int? fixedFrame;
  final Quixote2DStateMachine? controller;
  final QuixoteWardrobe? wardrobe;
  final bool playTapSfx;
  final void Function(String speech)? onSpeech;
  final void Function(Quixote2DTapZone zone)? onTapZone;
  final void Function(String burstType)? onBurstFX;

  const DonQuixote2DCharacter({
    super.key,
    required this.size,
    this.width,
    this.height,
    this.pose = Quixote2DPose.idle,
    this.expression = Quixote2DExpression.neutral,
    this.animate = true,
    this.pauseTickerInTests = false,
    this.interactive = false,
    this.showShadow = true,
    this.speed = 1.0,
    this.lookX = 0.0,
    this.lookY = 0.0,
    this.cursorTracking = true,
    this.autoBlink = true,
    this.fixedFrame,
    this.controller,
    this.wardrobe,
    this.playTapSfx = true,
    this.onSpeech,
    this.onTapZone,
    this.onBurstFX,
  });

  @override
  State<DonQuixote2DCharacter> createState() => _DonQuixote2DCharacterState();
}

class _DonQuixote2DCharacterState extends State<DonQuixote2DCharacter>
    with SingleTickerProviderStateMixin {
  Quixote2DStateMachine? _ownedMachine;
  late Quixote2DStateMachine _machine;
  late Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  bool _isDragging = false;

  bool get _isAutomatedWidgetTest {
    final name = WidgetsBinding.instance.runtimeType.toString();
    return name.contains('TestWidgetsFlutterBinding') ||
        name.contains('AutomatedTestWidgetsFlutterBinding');
  }

  bool get _shouldTick =>
      widget.animate && !(widget.pauseTickerInTests && _isAutomatedWidgetTest);

  static int _restingFrameForPose(Quixote2DPose pose) {
    switch (pose) {
      case Quixote2DPose.idle:
        return 12;
      case Quixote2DPose.walking:
        return 8;
      case Quixote2DPose.jump:
        return 16;
      case Quixote2DPose.celebration:
        return 12;
      case Quixote2DPose.reading:
        return 61;
      case Quixote2DPose.thinking:
        return 24;
      case Quixote2DPose.checklist:
        return 22;
    }
  }

  @override
  void initState() {
    super.initState();
    _initMachine();
    _ticker = createTicker(_onTick);
    if (_shouldTick) {
      _ticker.start();
    } else {
      _applyStaticFrame();
    }
  }

  void _initMachine() {
    if (widget.controller != null) {
      _machine = widget.controller!;
      _ownedMachine = null;
    } else {
      _ownedMachine = Quixote2DStateMachine(
        initialPose: widget.pose,
        initialExpression: widget.expression,
      );
      _machine = _ownedMachine!;
    }
    _syncMachineConfig(initial: true);
  }

  void _syncMachineConfig({bool initial = false}) {
    _machine.speed = widget.speed;
    _machine.cursorTracking = widget.cursorTracking;
    _machine.autoBlink = widget.autoBlink;
    if (!_isDragging) {
      _machine.setPointerLook(widget.lookX, widget.lookY);
    }
    if (_ownedMachine != null) {
      _ownedMachine!.onSpeech = widget.onSpeech;
      _ownedMachine!.onBurstFX = widget.onBurstFX;
      if (initial) {
        if (widget.expression == Quixote2DExpression.determined) {
          _ownedMachine!.actionRaysTimer = 1.4;
        }
      }
    }
  }

  void _applyStaticFrame() {
    final frame = widget.fixedFrame ?? _restingFrameForPose(_machine.pose);
    _machine.setFrame(frame);
    if (!_isDragging) {
      _machine.smoothLookX = widget.lookX;
      _machine.smoothLookY = widget.lookY;
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastElapsed == Duration.zero
        ? (1.0 / 60.0)
        : (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    _machine.update(dt);
  }

  @override
  void didUpdateWidget(covariant DonQuixote2DCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.controller != oldWidget.controller) {
      _ownedMachine?.dispose();
      _initMachine();
    } else {
      _syncMachineConfig();
      if (_ownedMachine != null) {
        if (widget.pose != oldWidget.pose) {
          _ownedMachine!.setPose(
            widget.pose,
            newExpression: widget.expression,
          );
        } else if (widget.expression != oldWidget.expression) {
          _ownedMachine!.setExpression(widget.expression);
        }
      }
    }

    if (_shouldTick) {
      if (!_ticker.isActive) {
        _lastElapsed = Duration.zero;
        _ticker.start();
      }
    } else {
      if (_ticker.isActive) {
        _ticker.stop();
      }
      _applyStaticFrame();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _ownedMachine?.dispose();
    super.dispose();
  }

  void _handleTapUp(TapUpDetails details, Size boxSize) {
    if (!widget.interactive) return;
    final zone = Quixote2DPainter.hitTestZone(details.localPosition, boxSize);
    final prevPose = _machine.pose;
    _machine.triggerTap(zone);
    if (widget.playTapSfx) {
      if (_machine.pose == Quixote2DPose.celebration &&
          prevPose != Quixote2DPose.celebration &&
          zone != Quixote2DTapZone.book) {
        // 4x Rapid Tap Super Streak Easter Egg fanfare!
        SoundService.instance.play(Sfx.streak);
        HapticService.instance.celebration();
      } else {
        switch (zone) {
          case Quixote2DTapZone.hat:
            SoundService.instance.play(Sfx.toggle);
            HapticService.instance.light();
            break;
          case Quixote2DTapZone.mustache:
            SoundService.instance.play(Sfx.tap);
            HapticService.instance.light();
            break;
          case Quixote2DTapZone.book:
            SoundService.instance.play(Sfx.pageTurn);
            HapticService.instance.medium();
            break;
          case Quixote2DTapZone.spear:
            SoundService.instance.play(Sfx.guide);
            HapticService.instance.medium();
            break;
          case Quixote2DTapZone.cape:
            SoundService.instance.play(Sfx.toggle);
            HapticService.instance.light();
            break;
          case Quixote2DTapZone.face:
            SoundService.instance.play(Sfx.correct);
            HapticService.instance.medium();
            break;
        }
      }
    }
    widget.onTapZone?.call(zone);
  }

  void _handlePanStart(DragStartDetails details) {
    if (!widget.interactive) return;
    _isDragging = true;
  }

  void _handlePanUpdate(DragUpdateDetails details, Size boxSize) {
    if (!widget.interactive) return;
    final w = boxSize.width > 0 ? boxSize.width : widget.size;
    final h = boxSize.height > 0 ? boxSize.height : widget.size;
    final nx = ((details.localPosition.dx / w) * 2.0 - 1.0).clamp(-1.0, 1.0);
    final ny = ((details.localPosition.dy / h) * 2.0 - 1.0).clamp(-1.0, 1.0);
    _machine.setPointerLook(nx, ny);
  }

  void _handlePanEnd() {
    if (!widget.interactive) return;
    _isDragging = false;
    _machine.setPointerLook(widget.lookX, widget.lookY);
  }

  QuixoteWardrobe _resolveWardrobe(BuildContext context) {
    if (widget.wardrobe != null) return widget.wardrobe!;
    try {
      return context.select<AppState, QuixoteWardrobe>(
        (s) => s.equippedMascotWardrobe,
      );
    } catch (_) {
      return QuixoteWardrobe.classic;
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width ?? widget.size;
    final h = widget.height ?? widget.size;
    final boxSize = Size(w, h);
    final activeWardrobe = _resolveWardrobe(context);

    final painterWidget = RepaintBoundary(
      child: SizedBox(
        width: w,
        height: h,
        child: CustomPaint(
          size: boxSize,
          painter: Quixote2DPainter(
            machine: _machine,
            showShadow: widget.showShadow,
            wardrobe: activeWardrobe,
          ),
        ),
      ),
    );

    if (!widget.interactive) {
      return painterWidget;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) => _handleTapUp(details, boxSize),
      onPanStart: _handlePanStart,
      onPanUpdate: (details) => _handlePanUpdate(details, boxSize),
      onPanEnd: (_) => _handlePanEnd(),
      onPanCancel: _handlePanEnd,
      child: painterWidget,
    );
  }
}
