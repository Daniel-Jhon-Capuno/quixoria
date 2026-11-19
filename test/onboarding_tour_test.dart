import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quixoria/core/state/app_state.dart';
import 'package:quixoria/features/onboarding/onboarding_screen.dart';
import 'package:quixoria/features/profile/profile_screen.dart';
import 'package:quixoria/shared/widgets/realm_walkthrough_overlay.dart';

void main() {
  testWidgets(
      'OnboardingScreen Step 6 presents tailored candidate books and launches the 6-tab Realm Walkthrough for new accounts',
      (tester) async {
    final appState = AppState();
    bool finished = false;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: MaterialApp(
          home: OnboardingScreen(onFinish: () => finished = true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    // Step through the 6 preference steps to Candidate Selection
    for (int i = 0; i < 6; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pump(const Duration(milliseconds: 400));
      if (i == 5) {
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    // Candidate Selection screen
    expect(find.text('Choose Thy Starter Masterwork'), findsOneWidget);
    expect(find.text('Confirm Starter Masterwork (+100 Gems)'), findsOneWidget);
    expect(find.textContaining('MATCH'), findsWidgets);

    // Tap Confirm button
    await tester.tap(find.text('Confirm Starter Masterwork (+100 Gems)'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Huzzah, Valiant Scholar!'), findsOneWidget);
    expect(find.text('Enter Quixoria'), findsOneWidget);

    await tester.tap(find.text('Enter Quixoria'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(appState.hasCompletedOnboarding, isTrue);
    // New accounts MUST automatically launch the interactive 6-tab walkthrough
    expect(appState.hasSeenGuidedTour, isFalse);
    // Day-1 What's New popup is suppressed so it never collides with the walkthrough
    expect(appState.shouldShowWhatsNew, isFalse);
    expect(finished, isTrue);
  });

  testWidgets(
      'RealmWalkthroughOverlay guides through all 6 tabs live on compact 360x640 with Back, Next, Step dots, and Finish',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final appState = AppState();
    appState.restartGuidedTour();
    int activeTab = 0;
    bool completed = false;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: StatefulBuilder(
          builder: (context, setState) {
            return MaterialApp(
              theme: appState.currentThemeData,
              home: Scaffold(
                body: Stack(
                  children: [
                    Positioned.fill(
                      child: RealmWalkthroughOverlay(
                        currentTabIndex: activeTab,
                        onNavigateTab: (idx) => setState(() => activeTab = idx),
                        onComplete: () => setState(() {
                          completed = true;
                          appState.completeGuidedTour();
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    final expectedTitles = [
      'Thy Quest Map',
      'The Grand Library',
      'Thy Reading Notebook',
      'The Bazaar Shop',
      'Community & Messages',
      'Thy Knight\'s Profile',
    ];

    // Step forward through all 6 tabs verifying live tab switching & spotlight pointers
    for (int i = 0; i < expectedTitles.length; i++) {
      expect(activeTab, i);
      expect(find.text(expectedTitles[i]), findsOneWidget);
      expect(find.byKey(Key('walkthrough_tab_pointer_$i')), findsOneWidget);
      if (i == 0) {
        expect(find.byKey(const Key('walkthrough_back_btn')), findsNothing);
      } else {
        expect(find.byKey(const Key('walkthrough_back_btn')), findsOneWidget);
      }
      if (i < expectedTitles.length - 1) {
        await tester.tap(find.byKey(const Key('walkthrough_next_btn')));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    // Back button steps back from Profile (5) -> Feed (4)
    await tester.tap(find.byKey(const Key('walkthrough_back_btn')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(activeTab, 4);
    expect(find.text('Community & Messages'), findsOneWidget);

    // Tapping final step dot jumps to Profile (5) and finishing completes tour & returns to Quest (0)
    await tester.tap(find.byKey(const Key('walkthrough_step_dot_5')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(activeTab, 5);
    expect(find.text('Begin Thy Quest!'), findsOneWidget);

    await tester.tap(find.byKey(const Key('walkthrough_next_btn')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(completed, isTrue);
    expect(activeTab, 0);
    expect(appState.hasSeenGuidedTour, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProfileScreen Realm Walkthrough menu tile replays the walkthrough on Tab 0',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final appState = AppState();
    appState.completeGuidedTour();
    int? navigatedTab;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: appState,
        child: MaterialApp(
          theme: appState.currentThemeData,
          home: ProfileScreen(onNavigateTab: (idx) => navigatedTab = idx),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    // Open Settings bottom sheet from Profile header gear icon
    await tester.tap(find.byIcon(Icons.settings_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final tile = find.byKey(const Key('profile_replay_walkthrough_tile'));
    await tester.scrollUntilVisible(
      tile,
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tile, findsOneWidget);

    await tester.tap(tile);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(navigatedTab, 0);
    expect(appState.hasSeenGuidedTour, isFalse);
    expect(tester.takeException(), isNull);
  });
}
