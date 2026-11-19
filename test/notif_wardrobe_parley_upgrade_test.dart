import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quixoria/core/state/app_state.dart';
import 'package:quixoria/data/special_nodes_data.dart';
import 'package:quixoria/features/special_nodes/campfire_parley_screen.dart';
import 'package:quixoria/models/app_notification.dart';
import 'package:quixoria/models/quest_level.dart';
import 'package:quixoria/shared/widgets/mascot_wardrobe_sheet.dart';
import 'package:quixoria/shared/widgets/notification_center_sheet.dart';
import 'package:quixoria/shared/widgets/parley_2d_character.dart';
import 'package:quixoria/shared/widgets/quixote_2d_character.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Dark-Mode Duolingo Notifications Visibility & Live Actions', () {
    testWidgets('Renders crisp dark-mode notifications across themes and updates live on Mark read / Clear', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      state.addNotification(
        AppNotification(
          id: 'test_theme_notif_1',
          title: 'Realm Aesthetic Equipped',
          message: 'You have donned the Sakura Koi Sanctuary visual theme across Quixoria.',
          type: NotificationType.themeEquipped,
          timestamp: DateTime.now().subtract(const Duration(minutes: 3)),
          isRead: false,
        ),
      );

      // Test in Sakura dark mode (same theme from user report!)
      final sakuraPreset = state.themePresets.firstWhere(
        (p) => p.name.toLowerCase().contains('sakura'),
        orElse: () => state.themePresets.first,
      );
      final darkTheme = sakuraPreset.toThemeData(isDarkMode: true);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            theme: darkTheme,
            home: Scaffold(
              body: NotificationCenterSheet(state: state),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const Key('notification_center_sheet')), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Realm Aesthetic Equipped'), findsOneWidget);
      expect(
        find.text('You have donned the Sakura Koi Sanctuary visual theme across Quixoria.'),
        findsOneWidget,
      );

      // Verify body text color in dark mode has high luminance (readable light text, never dark ink!)
      final bodyText = tester.widget<Text>(
        find.text('You have donned the Sakura Koi Sanctuary visual theme across Quixoria.'),
      );
      expect(
        bodyText.style!.color!.computeLuminance(),
        greaterThan(0.45),
        reason: 'Notification message text must be light and crisp in dark mode',
      );

      // Mark read updates live inside the sheet without reopening!
      await tester.tap(find.byKey(const Key('notif_mark_read_btn')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(state.notifications.every((n) => n.isRead), isTrue);
      expect(find.byKey(const Key('notif_mark_read_btn')), findsNothing);

      // Clear transitions cleanly to Don Quixote empty state
      await tester.tap(find.byKey(const Key('notif_clear_btn')));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('No notifications'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Don Quixote Wardrobe Up-Close Reaction Studio', () {
    testWidgets('Expands to Up-Close studio with all 7 reactions and collapses cleanly at 360x640', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: Scaffold(body: MascotWardrobeSheet()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byKey(const Key('wardrobe_standard_body')), findsOneWidget);
      expect(find.byKey(const Key('wardrobe_expand_stage_btn')), findsOneWidget);
      expect(find.text('Up Close'), findsOneWidget);

      // Tap Up Close to enter Expanded Reaction Studio
      await tester.tap(find.byKey(const Key('wardrobe_expand_stage_btn')));
      await tester.pump(const Duration(milliseconds: 380));

      expect(find.byKey(const Key('wardrobe_expanded_stage')), findsOneWidget);
      expect(find.byKey(const Key('wardrobe_up_close_mascot')), findsOneWidget);
      expect(find.byKey(const Key('wardrobe_expression_bar')), findsOneWidget);
      expect(find.text('REACTIONS'), findsOneWidget);
      expect(find.text('ANIMATIONS'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);

      // Select an expression chip in Up-Close view (scroll horizontally if compact 360px width)
      final excitedChip = find.text('Excited ★');
      await tester.ensureVisible(excitedChip);
      await tester.pump();
      await tester.tap(excitedChip);
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Reaction: Excited ★'), findsOneWidget);

      // Collapse back to standard Dressing Room
      await tester.tap(find.byKey(const Key('wardrobe_collapse_stage_btn')));
      await tester.pump(const Duration(milliseconds: 380));
      expect(find.byKey(const Key('wardrobe_standard_body')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Alive 2D Campfire Parley, Book-Authentic Emotions & Duolingo Buttons', () {
    test('Book-specific emotion bounds restrict Gothic & Detective characters authentically', () {
      final state = AppState();

      // Frankenstein must stay brooding/solemn/thoughtful/resolved — never joyful/enthusiastic!
      final frankenstein = state.catalog.firstWhere((b) => b.id == 'lit_frankenstein');
      final fScenario = SpecialNodesData.parleyForBook(frankenstein);
      expect(fScenario.openingEmotion, ParleyEmotion.melancholy);
      expect(fScenario.allowedEmotions, isNot(contains(ParleyEmotion.joyful)));
      expect(fScenario.allowedEmotions, isNot(contains(ParleyEmotion.enthusiastic)));
      expect(
        fScenario.allowedEmotions.contains(fScenario.clampEmotion(ParleyEmotion.joyful)),
        isTrue,
      );

      // Sherlock Holmes stays sharp & analytical
      final sherlock = state.catalog.firstWhere((b) => b.id == 'lit_study_in_scarlet');
      final sScenario = SpecialNodesData.parleyForBook(sherlock);
      expect(sScenario.openingEmotion, ParleyEmotion.thoughtful);
      expect(sScenario.allowedEmotions, contains(ParleyEmotion.amused));
      expect(sScenario.allowedEmotions, isNot(contains(ParleyEmotion.melancholy)));
      expect(sScenario.allowedEmotions, isNot(contains(ParleyEmotion.joyful)));

      // Mary Lennox blossoms into warmth/joy/enthusiasm
      final garden = state.catalog.firstWhere((b) => b.id == 'lit_secret_garden');
      final gScenario = SpecialNodesData.parleyForBook(garden);
      expect(gScenario.openingEmotion, ParleyEmotion.curious);
      expect(gScenario.allowedEmotions, containsAll([ParleyEmotion.warm, ParleyEmotion.joyful, ParleyEmotion.enthusiastic]));
    });

    testWidgets('Parley2DCharacter paints every archetype and emotion cleanly', (tester) async {
      for (final archetype in CharacterArchetype.values) {
        for (final emotion in ParleyEmotion.values) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: Parley2DCharacter(
                    characterName: archetype == CharacterArchetype.mariner
                        ? 'Jim Hawkins'
                        : 'Character ${archetype.name}',
                    archetype: archetype,
                    cloakColor: const Color(0xFF2E6B4E),
                    accentColor: const Color(0xFFE5B842),
                    emotion: emotion,
                    size: 160,
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('CampfireParleyScreen renders live Don Quixote & Gothic Frankenstein with Duolingo buttons cleanly at 360x640', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final quixoteBook = state.catalog.firstWhere((b) => b.id == 'lit_don_quixote');
      final quixoteParley = quixoteBook.questLevels.firstWhere((l) => l.type == LevelType.campfireParley);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: CampfireParleyScreen(
              literature: quixoteBook,
              level: quixoteParley,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 220));

      // Don Quixote's Campfire Parley renders the real live DonQuixote2DCharacter!
      expect(find.byType(DonQuixote2DCharacter), findsOneWidget);
      expect(find.byKey(const Key('parley_emotion_pill')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Now verify Gothic Frankenstein stays within brooding emotions when tapped & chosen
      final frankBook = state.catalog.firstWhere((b) => b.id == 'lit_frankenstein');
      final frankParley = frankBook.questLevels.firstWhere((l) => l.type == LevelType.campfireParley);
      final frankScenario = SpecialNodesData.parleyForBook(frankBook);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: CampfireParleyScreen(
              literature: frankBook,
              level: frankParley,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 220));

      expect(find.text('Melancholy'), findsOneWidget);
      await tester.tap(find.byKey(const Key('parley_emotion_pill')));
      await tester.pump(const Duration(milliseconds: 120));
      // Cycles strictly to next allowed emotion ('Solemn'), never 'Joyful'!
      expect(find.text('Solemn'), findsOneWidget);

      final choiceFinder = find.text(frankScenario.choices[1].label);
      await tester.ensureVisible(choiceFinder);
      await tester.tap(choiceFinder);
      await tester.pump(const Duration(milliseconds: 360));

      expect(find.text('INSPIRED'), findsOneWidget);
      expect(find.text('Resolved'), findsOneWidget);
      expect(find.text('LITERARY INSIGHT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
