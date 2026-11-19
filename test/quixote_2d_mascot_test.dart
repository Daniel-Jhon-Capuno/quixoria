import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quixoria/core/services/sound_service.dart';
import 'package:quixoria/core/state/app_state.dart';
import 'package:quixoria/models/mascot_wardrobe.dart';
import 'package:quixoria/models/user_profile.dart';
import 'package:quixoria/shared/widgets/mascot_wardrobe_sheet.dart';
import 'package:quixoria/shared/widgets/quixote_2d_character.dart';
import 'package:quixoria/shared/widgets/quixote_2d_engine.dart';
import 'package:quixoria/shared/widgets/quixote_2d_painter.dart';
import 'package:quixoria/shared/widgets/quixote_avatar.dart';
import 'package:quixoria/shared/widgets/quixote_empty_state.dart';
import 'package:quixoria/shared/widgets/quixote_mascot.dart';

void main() {
  group('Quixote2DStateMachine & Keyframe Spec Tests', () {
    test('All 7 clips match exact 30 FPS durations and frame counts', () {
      expect(kQuixote2DFps, 30);
      expect(Quixote2DPose.values.length, 7);
      expect(Quixote2DExpression.values.length, 7);

      expect(kQuixote2DClips[Quixote2DPose.idle]!.duration, 3.0);
      expect(kQuixote2DClips[Quixote2DPose.idle]!.frames, 90);

      expect(kQuixote2DClips[Quixote2DPose.walking]!.duration, 1.1);
      expect(kQuixote2DClips[Quixote2DPose.walking]!.frames, 33);

      expect(kQuixote2DClips[Quixote2DPose.jump]!.duration, 1.4);
      expect(kQuixote2DClips[Quixote2DPose.jump]!.frames, 42);

      expect(kQuixote2DClips[Quixote2DPose.celebration]!.duration, 1.6);
      expect(kQuixote2DClips[Quixote2DPose.celebration]!.frames, 48);

      expect(kQuixote2DClips[Quixote2DPose.reading]!.duration, 3.0);
      expect(kQuixote2DClips[Quixote2DPose.reading]!.frames, 90);

      expect(kQuixote2DClips[Quixote2DPose.thinking]!.duration, 2.4);
      expect(kQuixote2DClips[Quixote2DPose.thinking]!.frames, 72);

      expect(kQuixote2DClips[Quixote2DPose.checklist]!.duration, 2.0);
      expect(kQuixote2DClips[Quixote2DPose.checklist]!.frames, 60);
    });

    test('All 7 clips evaluate exact props, dust puffs, and finite values across full cycle', () {
      // Idle frame 0 matches exported JSON spec
      final idle0 = evaluateQuixote2DClipPose(Quixote2DPose.idle, 0.0);
      expect(idle0.hipsY, -112.0);
      expect(idle0.hatRot, -8.0);
      expect(idle0.spearVisible, 1.0);
      expect(idle0.bookVisible, 1.0);
      expect(idle0.openBookVisible, 0.0);
      expect(idle0.clipboardVisible, 0.0);

      // Jump reaches airborne apex and triggers takeoff/landing dust
      final jumpPeak = evaluateQuixote2DClipPose(Quixote2DPose.jump, 0.42);
      expect(jumpPeak.rootY, lessThan(-70.0));
      final jumpTakeoff = evaluateQuixote2DClipPose(Quixote2DPose.jump, 0.24);
      expect(jumpTakeoff.dustAlpha, greaterThan(0.1));
      final jumpLand = evaluateQuixote2DClipPose(Quixote2DPose.jump, 0.74);
      expect(jumpLand.dustAlpha, greaterThan(0.1));

      // Reading shows seated pose (hipsY = -66 vs standing -112) with open storybook and animated turning page (0.5 < t < 0.85)
      final readMid = evaluateQuixote2DClipPose(Quixote2DPose.reading, 0.68);
      expect(readMid.openBookVisible, 1.0);
      expect(readMid.bookVisible, 0.0);
      expect(readMid.spearVisible, 0.0);
      expect(readMid.pageFlip, greaterThan(0.3));
      expect(readMid.hipsY, -66.0);

      // Thinking hides spear and keeps windmill book
      final thinkMid = evaluateQuixote2DClipPose(Quixote2DPose.thinking, 0.5);
      expect(thinkMid.spearVisible, 0.0);
      expect(thinkMid.bookVisible, 1.0);

      // Checklist displays green-checkmark clipboard and hides spear & closed book
      final checkMid = evaluateQuixote2DClipPose(Quixote2DPose.checklist, 0.5);
      expect(checkMid.clipboardVisible, 1.0);
      expect(checkMid.spearVisible, 0.0);
      expect(checkMid.bookVisible, 0.0);

      // Every clip produces finite values at 30 sampled points
      for (final pose in Quixote2DPose.values) {
        for (int i = 0; i < 30; i++) {
          final p = evaluateQuixote2DClipPose(pose, i / 30.0);
          expect(p.rootX.isFinite, isTrue);
          expect(p.rootY.isFinite, isTrue);
          expect(p.squashY.isFinite, isTrue);
          expect(p.hatRot.isFinite, isTrue);
          expect(p.capeBillow.isFinite, isTrue);
        }
      }
    });

    test('Zone tap triggers, spring impulses, and 4x rapid-tap Super Streak Easter egg work cleanly', () {
      final machine = Quixote2DStateMachine();
      addTearDown(machine.dispose);

      String? lastSpeech;
      String? lastBurst;
      machine.onSpeech = (s) => lastSpeech = s;
      machine.onBurstFX = (b) => lastBurst = b;

      // Tap Hat -> surprised + hat pop velocity
      machine.triggerTap(Quixote2DTapZone.hat);
      expect(machine.expression, Quixote2DExpression.surprised);
      expect(machine.hatPopSpring.velocity, lessThan(-100.0));
      expect(lastSpeech, contains('hat'));
      expect(lastBurst, 'spark');

      // Advance >1.7s so tap window resets
      for (int i = 0; i < 40; i++) {
        machine.update(0.05);
      }

      // Tap Mustache -> happy + mustache wiggle
      machine.triggerTap(Quixote2DTapZone.mustache);
      expect(machine.expression, Quixote2DExpression.happy);
      expect(machine.mustacheWiggle, greaterThan(0.5));
      expect(lastBurst, 'hearts');

      // Advance >1.7s
      for (int i = 0; i < 40; i++) {
        machine.update(0.05);
      }

      // Tap Spear -> determined + action rays
      machine.triggerTap(Quixote2DTapZone.spear);
      expect(machine.expression, Quixote2DExpression.determined);
      expect(machine.actionRaysTimer, greaterThan(1.0));

      // Advance >1.7s
      for (int i = 0; i < 40; i++) {
        machine.update(0.05);
      }

      // 4x Rapid Tap -> Super Streak Celebration Easter Egg + auto-return
      machine.setPose(Quixote2DPose.idle, newExpression: Quixote2DExpression.neutral);
      machine.triggerTap(Quixote2DTapZone.hat);
      machine.update(0.05);
      machine.triggerTap(Quixote2DTapZone.mustache);
      machine.update(0.05);
      machine.triggerTap(Quixote2DTapZone.cape);
      machine.update(0.05);
      machine.triggerTap(Quixote2DTapZone.face);

      expect(machine.pose, Quixote2DPose.celebration);
      expect(machine.expression, Quixote2DExpression.excited);
      expect(lastSpeech, contains('Super Streak'));
      expect(lastBurst, 'celebration');

      // Auto-returns back to idle after clip duration (~1.6s * 1.15)
      for (int i = 0; i < 50; i++) {
        machine.update(0.05);
      }
      expect(machine.pose, Quixote2DPose.idle);
    });

    test('Hit test maps virtual rig zones accurately', () {
      const size = Size(280, 290);
      expect(Quixote2DPainter.hitTestZone(const Offset(140, 50), size), Quixote2DTapZone.hat);
      expect(Quixote2DPainter.hitTestZone(const Offset(140, 105), size), Quixote2DTapZone.face);
      expect(Quixote2DPainter.hitTestZone(const Offset(140, 125), size), Quixote2DTapZone.mustache);
      expect(Quixote2DPainter.hitTestZone(const Offset(80, 170), size), Quixote2DTapZone.spear);
      expect(Quixote2DPainter.hitTestZone(const Offset(190, 170), size), Quixote2DTapZone.book);
    });
  });

  group('DonQuixote2DCharacter, QuixoteMascot & QuixoteAvatar Widget Tests', () {
    testWidgets('Renders all 7 clips and all 7 expressions cleanly at Hero and Avatar sizes', (tester) async {
      for (final pose in Quixote2DPose.values) {
        for (final expr in Quixote2DExpression.values) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DonQuixote2DCharacter(
                        size: 200,
                        pose: pose,
                        expression: expr,
                        animate: true,
                      ),
                      DonQuixote2DCharacter(
                        size: 42,
                        pose: pose,
                        expression: expr,
                        animate: false,
                        showShadow: false,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.byType(DonQuixote2DCharacter), findsNWidgets(2));
        }
      }
    });

    testWidgets('Interactive QuixoteMascot responds to taps and pan drag 2.5D parallax', (tester) async {
      Quixote2DTapZone? tappedZone;
      final machine = Quixote2DStateMachine();
      addTearDown(machine.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: DonQuixote2DCharacter(
                size: 240,
                controller: machine,
                interactive: true,
                onTapZone: (z) => tappedZone = z,
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 50));
      final topLeft = tester.getTopLeft(find.byType(DonQuixote2DCharacter));

      // Tap near hat
      await tester.tapAt(topLeft + const Offset(120, 45));
      await tester.pump(const Duration(milliseconds: 60));
      expect(tappedZone, Quixote2DTapZone.hat);
      expect(machine.expression, Quixote2DExpression.surprised);

      // Drag to drive 2.5D look-at parallax
      final gesture = await tester.startGesture(topLeft + const Offset(120, 120));
      await tester.pump(const Duration(milliseconds: 20));
      await gesture.moveTo(topLeft + const Offset(170, 110));
      await tester.pump(const Duration(milliseconds: 20));
      await gesture.moveTo(topLeft + const Offset(215, 90));
      await tester.pump(const Duration(milliseconds: 60));
      expect(machine.lookX, greaterThan(0.5));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 60));
      expect(machine.lookX, 0.0);

      // Unmount widget cleanly before disposing external controller
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('QuixoteMascot and QuixoteAvatar settle cleanly without timer leaks', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                QuixoteMascot(
                  size: 110,
                  poseOverride: MascotPose.checklist,
                  expression: QuixoteExpression.happy,
                  showSpeechBubble: true,
                  stationary: true,
                ),
                QuixoteAvatar(
                  size: 64,
                  mood: QuixoteMood.triumphant,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('DON QUIXOTE SPEAKS'), findsOneWidget);
      expect(find.byType(DonQuixote2DCharacter), findsNWidgets(2));
    });

    test('Mascot Wardrobe purchase, equip, persistence, map walk queue, and bespoke theme dark modes work cleanly', () {
      final state = AppState();
      final startingGems = state.profile.gems;

      // Default equipped classic outfit
      expect(state.equippedMascotWardrobe, QuixoteWardrobe.classic);
      expect(state.ownsMascotCosmetic('hat_adventurer'), isTrue);
      expect(state.ownsMascotCosmetic('hat_mambrino'), isFalse);

      // Unlock & equip Mambrino's Gold Helm (350 gems)
      final bought = state.purchaseMascotCosmetic('hat_mambrino');
      expect(bought, isTrue);
      expect(state.profile.gems, startingGems - 350);
      expect(state.ownsMascotCosmetic('hat_mambrino'), isTrue);
      expect(state.equippedMascotWardrobe.hatId, 'hat_mambrino');

      // JSON round-trip persistence
      final restored = UserProfile.fromJson(state.profile.toJson());
      expect(restored.equippedMascotHatId, 'hat_mambrino');
      expect(restored.ownedMascotCosmeticIds, contains('hat_mambrino'));

      // Completing the current unconquered level queues physical map walk transition (idx -> idx + 1)
      final lit = state.activeLiterature;
      final activeIdx = lit.questLevels.indexWhere((l) => !l.isCompleted);
      expect(activeIdx, greaterThanOrEqualTo(0));
      state.completeQuestLevel(
        literatureId: lit.id,
        levelId: lit.questLevels[activeIdx].id,
        isPerfectScore: true,
      );
      final walk = state.consumePendingMapWalk(lit.id);
      expect(walk, (activeIdx, activeIdx + 1));
      expect(state.consumePendingMapWalk(lit.id), isNull);

      // All 15 themes have dedicated bespoke dark-mode palettes
      for (final preset in state.themePresets) {
        expect(preset.darkPrimary, isNotNull, reason: '${preset.id} needs darkPrimary');
        expect(preset.darkBackground, isNotNull, reason: '${preset.id} needs darkBackground');
      }

      // Combo pitch ladder climbs steadily with answer streaks
      expect(SoundService.comboPitchForStreak(1), 1.0);
      expect(SoundService.comboPitchForStreak(2), greaterThan(1.0));
      expect(
        SoundService.comboPitchForStreak(5),
        greaterThan(SoundService.comboPitchForStreak(3)),
      );

      // Hidden interactive map landmark drops +5 Gems once per landmark
      final gemsBeforeLandmark = state.profile.gems;
      expect(state.claimHiddenMapLandmark('test_windmill_1'), 5);
      expect(state.profile.gems, gemsBeforeLandmark + 5);
      expect(state.claimHiddenMapLandmark('test_windmill_1'), 0);
      expect(state.profile.gems, gemsBeforeLandmark + 5);
    });

    testWidgets('QuixoteEmptyState renders cleanly and settles without timer leaks', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: QuixoteEmptyState(
              title: 'No scrolls yet',
              subtitle: 'Start reading to fill your archive.',
              pose: Quixote2DPose.reading,
              expression: Quixote2DExpression.neutral,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No scrolls yet'), findsOneWidget);
      expect(find.byType(DonQuixote2DCharacter), findsOneWidget);
    });

    testWidgets('MascotWardrobeSheet renders Dressing Room and all live vector outfits paint cleanly', (tester) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: Scaffold(body: MascotWardrobeSheet()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Don Quixote\'s Wardrobe'), findsOneWidget);
      expect(find.text('Mambrino\'s Gold Helm'), findsOneWidget);

      // Paint every exotic outfit combo directly in DonQuixote2DCharacter
      const outfits = [
        QuixoteWardrobe(
          hatId: 'hat_mambrino',
          capeId: 'cape_starlight',
          weaponId: 'prop_torch',
          accessoryId: 'acc_monocle',
        ),
        QuixoteWardrobe(
          hatId: 'hat_crown',
          capeId: 'cape_royal_gold',
          weaponId: 'prop_gilded',
          accessoryId: 'acc_halo',
        ),
        QuixoteWardrobe(
          hatId: 'hat_wizard',
          capeId: 'cape_obsidian',
          weaponId: 'prop_crystal',
          accessoryId: 'acc_glasses',
        ),
        QuixoteWardrobe(
          hatId: 'hat_beret',
          capeId: 'cape_emerald',
          weaponId: 'prop_walnut',
          accessoryId: 'acc_none',
        ),
      ];
      for (final outfit in outfits) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: DonQuixote2DCharacter(
                  size: 180,
                  pose: Quixote2DPose.idle,
                  expression: Quixote2DExpression.happy,
                  wardrobe: outfit,
                  animate: false,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
      }
    });
  });
}
