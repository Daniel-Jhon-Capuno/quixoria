import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quixoria/core/state/app_state.dart';
import 'package:quixoria/features/onboarding/onboarding_screen.dart';

void main() {
  testWidgets('OnboardingScreen Step 6 presents tailored candidate books and enters Quixoria directly with zero demo tour', (tester) async {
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

    // Direct entry into Quixoria (no demo guided tour prompt)
    expect(find.text('Huzzah, Valiant Scholar!'), findsOneWidget);
    expect(find.text('Enter Quixoria'), findsOneWidget);
    expect(find.text('Enter Quixoria & Tour Realm'), findsNothing);

    await tester.tap(find.text('Enter Quixoria'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(appState.hasCompletedOnboarding, isTrue);
    expect(appState.hasSeenGuidedTour, isTrue);
    expect(finished, isTrue);
  });
}
