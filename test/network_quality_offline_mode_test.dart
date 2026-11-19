import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quixoria/core/services/network_service.dart';
import 'package:quixoria/core/state/app_state.dart';
import 'package:quixoria/features/shop/shop_screen.dart';
import 'package:quixoria/models/quest_level.dart';
import 'package:quixoria/shared/widgets/duo_level_preview_sheet.dart';
import 'package:quixoria/shared/widgets/offline_warning_dialog.dart';
import 'package:quixoria/shared/widgets/quixoria_wifi_indicator.dart';

void main() {
  tearDown(() {
    NetworkMonitorService.instance.setQualityOverride(null);
    NetworkMonitorService.instance.stopMonitoring();
  });

  group('2D Quixoria Wi-Fi Signal Animation & Weak Signal Indicator', () {
    testWidgets('QuixoriaWifiIndicator renders and animates all 4 modes cleanly',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                QuixoriaWifiIndicator(size: 56, mode: QuixoriaWifiMode.weak),
                QuixoriaWifiIndicator(size: 56, mode: QuixoriaWifiMode.connecting),
                QuixoriaWifiIndicator(size: 56, mode: QuixoriaWifiMode.offline),
                QuixoriaWifiIndicator(size: 56, mode: QuixoriaWifiMode.restored),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(QuixoriaWifiIndicator), findsNWidgets(4));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'WeakSignalFloatingIndicator shows on slow signal and hides when signal recovers',
        (tester) async {
      bool isSlow = true;
      late StateSetter setOuterState;

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              setOuterState = setState;
              return Scaffold(
                body: Stack(
                  children: [
                    WeakSignalFloatingIndicator(
                      visible: isSlow,
                      latencyMs: 2200,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byKey(const Key('weak_signal_floating_pill')), findsOneWidget);
      expect(find.text('Weak Signal'), findsOneWidget);
      expect(find.textContaining('2.2s'), findsOneWidget);

      // Signal recovers to normal -> opacity fades out to 0.0
      setOuterState(() => isSlow = false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      final opacity = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
      expect(opacity.opacity, 0.0);
    });
  });

  group('Distinct Slow Internet vs No Internet Prompts & Recovery', () {
    testWidgets('OfflineWarningDialog differentiates Slow Internet from No Internet',
        (tester) async {
      final state = AppState();
      state.updateNetworkStatus(NetworkQuality.slow, latencyMs: 2700);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(
            home: Scaffold(
              body: OfflineWarningDialog(
                issueType: NetworkIssueType.slowInternet,
                latencyMs: 2700,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('SLOW INTERNET'), findsOneWidget);
      expect(find.text('Very Slow Internet Connection'), findsOneWidget);
      expect(find.text('Retry Signal'), findsOneWidget);
      expect(find.text('Proceed Offline'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('Offline -> Strong signal transition sets shouldPromptConnectionRestored', () {
      final state = AppState();
      expect(state.shouldPromptConnectionRestored, isFalse);

      state.updateNetworkStatus(NetworkQuality.offline);
      expect(state.isOfflineRestricted, isTrue);
      expect(state.shouldPromptConnectionRestored, isFalse);

      // Strong signal returns -> should prompt user to restart the game
      state.updateNetworkStatus(NetworkQuality.strong, latencyMs: 75);
      expect(state.isOnline, isTrue);
      expect(state.shouldPromptConnectionRestored, isTrue);

      state.markConnectionRestoredPrompted();
      expect(state.shouldPromptConnectionRestored, isFalse);
    });

    testWidgets('ConnectionRestoredDialog prompts user to restart Quixoria',
        (tester) async {
      bool restarted = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ConnectionRestoredDialog(
                onRestart: () => restarted = true,
                onLater: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Your Connection Is Back!'), findsOneWidget);
      expect(find.text('STRONG SIGNAL DETECTED'), findsOneWidget);
      expect(find.textContaining('restart the game'), findsOneWidget);

      await tester.tap(find.byKey(const Key('connection_restored_restart_btn')));
      await tester.pump();
      expect(restarted, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('Shop Slow Internet Loading & Payment Unsuccessful Protection', () {
    testWidgets(
        'Buying gems on slow internet shows slow loading indicator then Payment Unsuccessful popup without crediting gems',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      NetworkMonitorService.instance.setQualityOverride(
        NetworkQuality.slow,
        latencyMs: 2400,
      );

      final state = AppState();
      state.updateNetworkStatus(NetworkQuality.slow, latencyMs: 2400);
      final initialGems = state.profile.gems;

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: Consumer<AppState>(
            builder: (context, s, _) => MaterialApp(
              theme: s.currentThemeData,
              home: const ShopScreen(initialTabIndex: 3),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Slow signal banner & badge visible in Shop
      expect(find.byKey(const Key('shop_slow_signal_banner')), findsOneWidget);
      expect(find.text('SLOW SIGNAL'), findsOneWidget);

      // Tap Squire's Chest while internet is slow
      final chestBtn = find.byKey(const Key('shop_gem_pack_1500'));
      await tester.ensureVisible(chestBtn);
      await tester.pump();
      await tester.tap(chestBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Loading indicator clearly warns user that internet is slow
      expect(find.byKey(const Key('slow_internet_loading_dialog')), findsOneWidget);
      expect(find.text('Slow Internet Detected'), findsOneWidget);

      // After verification completes on slow signal -> Payment Unsuccessful popup
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        find.byKey(const Key('payment_unsuccessful_slow_dialog')),
        findsOneWidget,
      );
      expect(find.text('Payment Unsuccessful'), findsOneWidget);
      expect(find.textContaining('slow internet'), findsOneWidget);
      expect(state.profile.gems, initialGems);
      expect(tester.takeException(), isNull);
    });
  });

  group('Offline Reading-Only Lock Screen & Quest Node Enforcement', () {
    testWidgets(
        'OfflineFeatureLockScreen displays Sad Don Quixote, No Internet Connection, Retry & Quest Reading button',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      bool wentToQuest = false;
      bool retried = false;

      await tester.pumpWidget(
        MaterialApp(
          home: OfflineFeatureLockScreen(
            featureName: 'Bazaar Shop',
            onRetryConnection: () async {
              retried = true;
              return false;
            },
            onGoToReading: () => wentToQuest = true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('No Internet Connection'), findsOneWidget);
      expect(find.text('BAZAAR SHOP LOCKED'), findsOneWidget);

      final retryBtn = find.byKey(const Key('offline_lock_retry_btn'));
      await tester.ensureVisible(retryBtn);
      await tester.pump();
      await tester.tap(retryBtn);
      await tester.pump(const Duration(milliseconds: 250));
      expect(retried, isTrue);

      final goQuestBtn = find.byKey(const Key('offline_lock_go_quest_btn'));
      await tester.ensureVisible(goQuestBtn);
      await tester.pump();
      await tester.tap(goQuestBtn);
      await tester.pump();
      expect(wentToQuest, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Offline mode keeps Reading nodes open while locking special answering/challenge nodes',
        (tester) async {
      final state = AppState();
      state.updateNetworkStatus(NetworkQuality.offline);
      state.enterProceedOfflineMode();

      final readLevel = QuestLevel(
        id: 'read_lvl_1',
        literatureId: 'lit_test',
        levelNumber: 1,
        title: 'Chapter 1 Reading',
        description: 'Read the opening chapter',
        type: LevelType.read,
        isCompleted: false,
        isLocked: false,
      );

      final duelLevel = QuestLevel(
        id: 'duel_lvl_2',
        literatureId: 'lit_test',
        levelNumber: 2,
        title: 'Lightning Duel',
        description: 'Timed trivia duel',
        type: LevelType.lightningDuel,
        isCompleted: false,
        isLocked: false,
      );

      // Reading node remains OPEN
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Scaffold(
              body: DuoLevelPreviewSheet(
                literature: state.activeLiterature,
                level: readLevel,
                onStart: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('START READING'), findsOneWidget);

      // Answering / challenge node is LOCKED
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Scaffold(
              body: DuoLevelPreviewSheet(
                literature: state.activeLiterature,
                level: duelLevel,
                onStart: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Challenge Locked (Wi-Fi Required)'), findsOneWidget);
      expect(find.text('ENTER LIGHTNING DUEL'), findsNothing);
    });
  });
}
