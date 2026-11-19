import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quixoria/core/services/community_service.dart';
import 'package:quixoria/core/services/difficulty_quiz_engine.dart';
import 'package:quixoria/core/state/app_state.dart';
import 'package:quixoria/features/community/community_feed_screen.dart';
import 'package:quixoria/features/profile/profile_screen.dart';
import 'package:quixoria/features/quest/quest_screen.dart';
import 'package:quixoria/features/quiz/quiz_screen.dart';
import 'package:quixoria/features/shop/cosmetics_shop_tab.dart';
import 'package:quixoria/features/shop/shop_screen.dart';
import 'package:quixoria/features/special_nodes/lightning_duel_screen.dart';
import 'package:quixoria/features/special_nodes/milestone_chest_dialog.dart';
import 'package:quixoria/features/special_nodes/zone_gatekeeper_screen.dart';
import 'package:quixoria/models/quest_level.dart';
import 'package:quixoria/models/quiz_question.dart';
import 'package:quixoria/shared/widgets/animated_reward_chest.dart';
import 'package:quixoria/shared/widgets/currency_bar.dart';
import 'package:quixoria/shared/widgets/offline_warning_dialog.dart';
import 'package:quixoria/shared/widgets/profile_analytics_and_trophies.dart';
import 'package:quixoria/shared/widgets/streak_overview_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CommunityService.instance.enableRealtime = false;
  });

  group('Minimal Profile, 2D Achievement Medals & Collapsible Quixoria Toggles', () {
    testWidgets(
        'Profile shows User Hero, 2D Achievement Medals Grid (tap for description), and collapsed Duolingo toggles',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Achievement medal icons are visible, while long descriptions are NOT dumped inline
      final firstAch = state.achievements.first;
      expect(find.byKey(Key('achievement_medal_${firstAch.id}')), findsOneWidget);
      expect(find.text(firstAch.description), findsNothing);

      // Streak Board is removed from Profile (moved to top-bar Streak Flame pop-down)
      expect(find.byKey(const Key('profile_toggle_streak')), findsNothing);
      expect(find.byType(StreakOverviewCard), findsNothing);

      // Remaining collapsible toggles are present and collapsed by default
      expect(find.byKey(const Key('profile_toggle_buddies')), findsOneWidget);
      expect(find.byKey(const Key('profile_toggle_trophies')), findsOneWidget);
      expect(find.byKey(const Key('profile_toggle_overview')), findsOneWidget);
      expect(find.text('Trophy Showcase Shelf'), findsNothing);

      // Tapping an achievement medal opens its full description sheet
      final medalFinder = find.byKey(Key('achievement_medal_${firstAch.id}'));
      await tester.ensureVisible(medalFinder);
      await tester.pump();
      await tester.tap(medalFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        find.byKey(Key('achievement_detail_sheet_${firstAch.id}')),
        findsOneWidget,
      );
      expect(find.text(firstAch.description), findsOneWidget);
      Navigator.of(tester.element(find.byKey(Key('achievement_detail_sheet_${firstAch.id}')))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tapping the Trophy Shelf & Rank Ladder toggle expands it smoothly
      final trophyToggle = find.byKey(const Key('profile_toggle_trophies'));
      await tester.ensureVisible(trophyToggle);
      await tester.pump();
      await tester.tap(trophyToggle);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Trophy Showcase Shelf'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Cartoony 2D-3D Treasure Chest & Bouncy 3D Reward Tokens', () {
    testWidgets(
        'AnimatedRewardChest opens into 3D-shaded 2D reward cards for gems, XP, hearts, and keys',
        (tester) async {
      bool opened = false;
      late StateSetter setOuter;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: StatefulBuilder(
                builder: (context, setState) {
                  setOuter = setState;
                  return AnimatedRewardChest(
                    outcome: const QuizRewardOutcome(
                      chestRarity: ChestRarity.legendary,
                      gemsEarned: 75,
                      leaderboardXpEarned: 90,
                      bonusHearts: 1,
                      difficultyMultiplier: 1.35,
                      difficultyLabel: 'Scholarly',
                    ),
                    isOpened: opened,
                    awardsGoldenKey: true,
                    onOpenChest: (_) => setOuter(() => opened = true),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(DuoCartoonyChestWidget), findsOneWidget);
      expect(find.text('TAP TO OPEN LEGENDARY CHEST'), findsOneWidget);

      await tester.tap(find.text('TAP TO OPEN LEGENDARY CHEST'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 850));

      expect(find.byType(Duo3DRewardToken), findsNWidgets(4));
      expect(find.text('+75'), findsOneWidget);
      expect(find.text('+90'), findsOneWidget);
      expect(find.text('Gold Key'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Discord-Style Private Direct Messages for Mutual Followers', () {
    testWidgets(
        'Following tab toggles to Private Messages showing only mutuals, isolates 1-on-1 chat, and navigates back to switch friends',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final community = CommunityService.instance;
      const myHandle = 'alonso.quijano@la-mancha.literary';

      // Make sancho_panza and dulcinea_reads mutuals; one_way_reader is followed only by me
      await community.toggleFollow(myHandle: myHandle, targetInput: 'sancho_panza');
      community.registerFollowerLocally('sancho_panza');
      await community.toggleFollow(myHandle: myHandle, targetInput: 'dulcinea_reads');
      community.registerFollowerLocally('dulcinea_reads');
      await community.toggleFollow(myHandle: myHandle, targetInput: 'one_way_reader');

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: CommunityFeedScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Switch to Following tab -> opens Private Messages roster directly (no redundant sub-buttons)
      await tester.tap(find.textContaining('Following ('));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const Key('following_mode_feed_btn')), findsNothing);
      expect(find.byKey(const Key('following_mode_dm_btn')), findsNothing);

      // Only mutuals appear in the Private Messages roster (NOT one_way_reader)
      expect(find.byKey(const Key('dm_mutual_friends_list')), findsOneWidget);
      expect(find.byKey(const Key('dm_peer_tile_sancho_panza')), findsOneWidget);
      expect(find.byKey(const Key('dm_peer_tile_dulcinea_reads')), findsOneWidget);
      expect(find.byKey(const Key('dm_peer_tile_one_way_reader')), findsNothing);

      // Open Sancho's private conversation and send a private message
      await tester.tap(find.byKey(const Key('dm_peer_tile_sancho_panza')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const Key('dm_conversation_view_sancho_panza')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('dm_message_input')),
        'Meet me by the windmills!',
      );
      await tester.tap(find.byKey(const Key('dm_send_btn')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Meet me by the windmills!'), findsOneWidget);

      // Press Back -> return to Mutual Friends roster & pick Dulcinea instead
      await tester.tap(find.byKey(const Key('dm_back_to_list_btn')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const Key('dm_mutual_friends_list')), findsOneWidget);

      await tester.tap(find.byKey(const Key('dm_peer_tile_dulcinea_reads')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const Key('dm_conversation_view_dulcinea_reads')), findsOneWidget);
      // Sancho's private message does NOT leak into Dulcinea's private convo!
      expect(find.text('Meet me by the windmills!'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Top-Bar Pop-Down Streak Board & Simplified Quest Unit Guidebook Dropdown', () {
    testWidgets(
        'Tapping Streak Flame icon in top bar pops Streak Board from the top with live streak & 30-day grid',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: QuestScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('streak_top_board')), findsNothing);

      // Tap the Streak Flame icon on the top bar
      await tester.tap(find.byKey(CurrencyBar.streakKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byKey(const Key('streak_top_board')), findsOneWidget);
      expect(find.text('Streak Board'), findsOneWidget);
      expect(find.byType(StreakOverviewCard), findsOneWidget);
      expect(find.byType(ReadingStatsHeatmapCard), findsOneWidget);

      // Close cleanly via close button
      await tester.tap(find.byKey(const Key('streak_top_board_close_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byKey(const Key('streak_top_board')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Quest tab hides lengthy descriptions by default and expands Unit Guidebook & Zone dropdowns on tap',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final activeWork = state.activeLiterature;
      final activeLevel = activeWork.questLevels.firstWhere(
        (l) => !l.isCompleted && !l.isLocked,
        orElse: () => activeWork.questLevels.first,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: QuestScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Collapsed by default: lengthy step & book descriptions are hidden!
      expect(find.byKey(const Key('quest_unit_guidebook_toggle')), findsOneWidget);
      expect(find.byKey(const Key('quest_unit_guidebook_dropdown')), findsNothing);
      expect(find.text(activeLevel.description), findsNothing);
      expect(find.byKey(const Key('quest_zone_desc_0')), findsNothing);

      // Tap Unit Guidebook to drop down descriptions & key words
      await tester.tap(find.byKey(const Key('quest_unit_guidebook_toggle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('quest_unit_guidebook_dropdown')), findsOneWidget);
      expect(find.text(activeLevel.description), findsOneWidget);
      expect(find.text('Story Overview'), findsOneWidget);
      expect(find.text('Key Words (tap to peek)'), findsOneWidget);

      // Tap again to collapse cleanly
      await tester.tap(find.byKey(const Key('quest_unit_guidebook_toggle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('quest_unit_guidebook_dropdown')), findsNothing);

      // Tap Zone 1 header to reveal its description on demand
      final zoneHeader = find.byKey(const Key('quest_zone_header_0'));
      await tester.ensureVisible(zoneHeader);
      await tester.pump();
      await tester.tap(zoneHeader);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));

      expect(find.byKey(const Key('quest_zone_desc_0')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Compact 360x640 Overflow Safety & Offline Transaction Hardening', () {
    testWidgets(
        'Compact 360x640 renders MilestoneChestDialog open state & Profile medals with zero overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final book = state.activeLiterature;
      final level = book.questLevels.first;

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Scaffold(
              body: MilestoneChestDialog(literature: book, level: level),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byType(DuoCartoonyChestWidget));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 850));

      expect(find.text('RETURN TO MAP'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Now verify Profile 4-column Achievement Medals Grid at 360x640
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'CurrencyBar Energy Refill blocks spending 50 gems when offline',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      state.addGems(200);
      state.spendEnergy(2);
      state.toggleOnlineStatus(false);
      final gemsBefore = state.profile.gems;

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: Scaffold(body: CurrencyBar())),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byKey(CurrencyBar.energyKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('currency_energy_refill_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Gems must NOT be spent offline and OfflineWarningDialog must show!
      expect(state.profile.gems, gemsBefore);
      expect(find.byType(OfflineWarningDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Clean Duolingo-Style Quiz & Challenge Mode UI', () {
    testWidgets(
        'QuizScreen renders minimal Duolingo top bar, open prompt without box clutter, and crisp feedback at 360x640',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final book = state.activeLiterature;
      final level = book.questLevels.firstWhere(
        (l) => l.type == LevelType.practice,
        orElse: () => book.questLevels.first,
      );
      const questions = [
        QuizQuestion(
          id: 'duo_q1',
          prompt: 'Who leads Mary to the buried key?',
          options: ['The robin', 'The butler', 'The coachman', 'The doctor'],
          correctAnswerIndex: 0,
          explanation: 'The friendly red-breasted robin hops right to the buried key.',
          contextHint: 'Think of the small garden bird.',
        ),
      ];

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: QuizScreen(
              literatureId: book.id,
              level: level,
              questions: questions,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Minimal Duolingo UI: single top bar, zero verbose companion/counter/practice banners
      expect(find.byKey(const Key('quiz_duo_top_bar')), findsOneWidget);
      expect(find.text('Select the correct answer'), findsOneWidget);
      expect(find.text('Who leads Mary to the buried key?'), findsOneWidget);
      expect(find.textContaining('Don Quixote says'), findsNothing);
      expect(find.textContaining('QUESTION 1 OF'), findsNothing);
      expect(find.textContaining('Safe Practice Arena'), findsNothing);

      // Hint stays hidden until user taps the subtle lightbulb icon
      expect(find.text('Think of the small garden bird.'), findsNothing);
      await tester.tap(find.byKey(const Key('quiz_hint_toggle')));
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Think of the small garden bird.'), findsOneWidget);

      // Select correct answer and verify crisp Duolingo feedback drawer
      await tester.tap(find.text('The robin'));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Check Answer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Nicely done!'), findsOneWidget);
      expect(find.byKey(const Key('duo_mascot_speech_prompt')), findsOneWidget);
      expect(find.byKey(const Key('quiz_2x2_grid')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'QuizScreen triggers Duolingo 3-in-a-row streak intermission and end-of-lesson Mistake Review round',
        (tester) async {
      tester.view.physicalSize = const Size(360, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final book = state.activeLiterature;
      final level = book.questLevels.firstWhere(
        (l) => l.type == LevelType.practice,
        orElse: () => book.questLevels.first,
      );
      const questions = [
        QuizQuestion(
          id: 'pace_q1',
          prompt: 'Q1: First short test?',
          options: ['Right 1', 'Wrong A1', 'Wrong B1', 'Wrong C1'],
          correctAnswerIndex: 0,
          explanation: 'Right 1 is correct.',
        ),
        QuizQuestion(
          id: 'pace_q2',
          prompt: 'Q2: Second short test?',
          options: ['Right 2', 'Wrong A2', 'Wrong B2', 'Wrong C2'],
          correctAnswerIndex: 0,
          explanation: 'Right 2 is correct.',
        ),
        QuizQuestion(
          id: 'pace_q3',
          prompt: 'Q3: Third short test?',
          options: ['Right 3', 'Wrong A3', 'Wrong B3', 'Wrong C3'],
          correctAnswerIndex: 0,
          explanation: 'Right 3 is correct.',
        ),
        QuizQuestion(
          id: 'pace_q4',
          prompt: 'Q4: Fourth short test?',
          options: ['Right 4', 'Wrong A4', 'Wrong B4', 'Wrong C4'],
          correctAnswerIndex: 0,
          explanation: 'Right 4 is correct.',
        ),
      ];

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: QuizScreen(
              literatureId: book.id,
              level: level,
              questions: questions,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Answer first 3 questions correctly (regardless of shuffle order) -> 3-in-a-row intermission!
      for (int step = 0; step < 3; step++) {
        expect(find.byKey(const Key('quiz_2x2_grid')), findsOneWidget);
        final rightBtn = find.textContaining('Right ').first;
        await tester.tap(rightBtn);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.text('Check Answer'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(find.text('Continue'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
      }

      // Mid-lesson Hot Streak intermission appears!
      expect(find.byKey(const Key('quiz_streak_intermission')), findsOneWidget);
      expect(find.text('3 in a row!'), findsOneWidget);
      await tester.tap(find.byKey(const Key('duo_intermission_continue_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Intentionally miss the 4th question -> triggers Mistake Review intro before finishing!
      await tester.tap(find.textContaining('Wrong A').first);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Check Answer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byKey(const Key('quiz_mistake_review_intro')), findsOneWidget);
      expect(find.text("Let's review the ones you missed!"), findsOneWidget);

      await tester.tap(find.byKey(const Key('duo_intermission_continue_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Now in Mistake Review round: shows PREVIOUS MISTAKE eyebrow and replays missed question!
      expect(find.text('PREVIOUS MISTAKE'), findsOneWidget);
      await tester.tap(find.textContaining('Right ').first);
      await tester.pump(const Duration(milliseconds: 150));
      await tester.tap(find.text('Check Answer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Finish Quiz'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Assessment Complete!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'LightningDuelScreen and ZoneGatekeeperScreen render clean container-free UI at 360x640',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final book = state.activeLiterature;
      final duelLevel = book.questLevels.firstWhere(
        (l) => l.type == LevelType.lightningDuel,
        orElse: () => book.questLevels.first,
      );
      final gateLevel = book.questLevels.firstWhere(
        (l) => l.type == LevelType.zoneGatekeeper,
        orElse: () => book.questLevels.last,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: LightningDuelScreen(literature: book, level: duelLevel),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('True or False?'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: ZoneGatekeeperScreen(literature: book, level: gateLevel),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    });
  });

  group('Shop Hierarchy, Owned-at-Bottom Sections & Clean Quest Tab', () {
    testWidgets(
        'Gems & Pass orders Daily Chest -> Caballero Pass -> Gem Packs -> Utilities, and moves owned pass/utilities to bottom Already Owned',
        (tester) async {
      tester.view.physicalSize = const Size(412, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: ShopScreen(initialTabIndex: 3)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      final dailyY = tester.getTopLeft(find.byKey(const Key('shop_section_daily_chest'))).dy;
      final passY = tester.getTopLeft(find.byKey(const Key('shop_section_caballero_pass'))).dy;
      final packsY = tester.getTopLeft(find.byKey(const Key('shop_section_gem_packs'))).dy;
      final utilY = tester.getTopLeft(find.byKey(const Key('shop_section_utilities'))).dy;

      expect(dailyY, lessThan(passY));
      expect(passY, lessThan(packsY));
      expect(packsY, lessThan(utilY));
      expect(find.byKey(const Key('shop_section_owned_gems_tab')), findsNothing);

      // Once user owns Caballero Pass, it leaves the top slot and moves into bottom Already Owned!
      state.activatePremiumSubscription('Caballero Guild Pass');
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('shop_section_caballero_pass')), findsNothing);
      expect(find.byKey(const Key('shop_section_owned_gems_tab')), findsOneWidget);
      final utilAfterY = tester.getTopLeft(find.byKey(const Key('shop_section_utilities'))).dy;
      final ownedAfterY =
          tester.getTopLeft(find.byKey(const Key('shop_section_owned_gems_tab'))).dy;
      expect(utilAfterY, lessThan(ownedAfterY));
      expect(find.byKey(const Key('shop_owned_caballero_pass')), findsOneWidget);
      expect(find.byKey(const Key('shop_owned_infinite_energy')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Literature, Themes, and Cosmetics tabs move Already Owned items to the bottom section',
        (tester) async {
      tester.view.physicalSize = const Size(412, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();

      // 1. Literature tab: Owned books placed in last section below Masterwork Quest
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: ShopScreen(key: ValueKey('shop_lit'), initialTabIndex: 0),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      final masterworkY = tester.getTopLeft(find.text('Masterwork Quest')).dy;
      final ownedBooksY =
          tester.getTopLeft(find.byKey(const Key('shop_owned_books_section'))).dy;
      expect(masterworkY, lessThan(ownedBooksY));
      final litErr = tester.takeException();
      expect(litErr, isNull, reason: litErr?.toString());

      // 2. Themes tab: Already Owned themes placed below Available Presets
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: ShopScreen(key: ValueKey('shop_themes'), initialTabIndex: 1),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      final availThemesY = tester.getTopLeft(find.textContaining('Available Presets')).dy;
      final ownedThemesY =
          tester.getTopLeft(find.byKey(const Key('shop_owned_themes_section'))).dy;
      expect(availThemesY, lessThan(ownedThemesY));
      final themesErr = tester.takeException();
      expect(themesErr, isNull, reason: themesErr?.toString());

      // 3. Cosmetics tab: Owned border placed below unowned borders in Already Owned section
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: Scaffold(body: CosmeticsShopTab())),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      final firstBuyY = tester.getTopLeft(find.textContaining('Buy for ').first).dy;
      final ownedCosmY =
          tester.getTopLeft(find.byKey(const Key('shop_owned_cosmetics_section'))).dy;
      expect(firstBuyY, lessThan(ownedCosmY));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'QuestScreen omits redundant Current Expedition and Continue Read Now cards',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: QuestScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('quest_continue_reading_btn')), findsNothing);
      expect(find.text('Read Now'), findsNothing);
      expect(find.text('CURRENT EXPEDITION'), findsNothing);
      expect(find.byKey(const Key('quest_unit_guidebook_toggle')), findsOneWidget);
      expect(find.text('Quests'), findsOneWidget);
      expect(find.text('Leaderboard'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
