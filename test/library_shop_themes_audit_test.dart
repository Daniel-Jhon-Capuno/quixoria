import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:quixoria/app/theme/app_typography.dart';
import 'package:quixoria/core/services/network_service.dart';
import 'package:quixoria/core/state/app_state.dart';
import 'package:quixoria/data/mock_theme_presets.dart';
import 'package:quixoria/features/library/library_screen.dart';
import 'package:quixoria/features/profile/profile_screen.dart';
import 'package:quixoria/features/reader/reader_screen.dart';
import 'package:quixoria/features/shop/shop_screen.dart';
import 'package:quixoria/shared/widgets/currency_bar.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = max(la, lb);
  final darker = min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('All 15 Themes Light/Dark Contrast & Typography Reactivity', () {
    test('Every preset builds readable Light & Dark ThemeData with strong WCAG contrast', () {
      final presets = MockThemePresets.getPresets();
      expect(presets.length, greaterThanOrEqualTo(15));

      for (final preset in presets) {
        for (final isDark in [false, true]) {
          final theme = preset.toThemeData(isDarkMode: isDark);
          final cs = theme.colorScheme;

          expect(
            theme.brightness,
            isDark ? Brightness.dark : Brightness.light,
            reason: '${preset.id} (isDark=$isDark) brightness mismatch',
          );

          final textOnSurface = _contrastRatio(cs.onSurface, cs.surface);
          final textOnBg = _contrastRatio(cs.onSurface, theme.scaffoldBackgroundColor);
          final mutedOnSurface = _contrastRatio(cs.onSurfaceVariant, cs.surface);
          final onPrimaryContrast = _contrastRatio(cs.onPrimary, cs.primary);

          expect(
            textOnSurface,
            greaterThanOrEqualTo(7.0),
            reason: '${preset.id} (isDark=$isDark) onSurface vs surface contrast too low: $textOnSurface',
          );
          expect(
            textOnBg,
            greaterThanOrEqualTo(7.0),
            reason: '${preset.id} (isDark=$isDark) onSurface vs background contrast too low: $textOnBg',
          );
          expect(
            mutedOnSurface,
            greaterThanOrEqualTo(4.5),
            reason: '${preset.id} (isDark=$isDark) onSurfaceVariant vs surface contrast too low: $mutedOnSurface',
          );
          expect(
            onPrimaryContrast,
            greaterThanOrEqualTo(4.3),
            reason: '${preset.id} (isDark=$isDark) onPrimary vs primary contrast too low: $onPrimaryContrast',
          );

          // bodyMedium drives Material DefaultTextStyle and must stay crisp primary ink
          expect(theme.textTheme.bodyMedium?.color, equals(cs.onSurface));
          expect(theme.inputDecorationTheme.hintStyle?.color, equals(cs.onSurfaceVariant));
          expect(theme.chipTheme.checkmarkColor, equals(cs.onPrimary));
        }
      }
    });

    test('Classic dark mode uses bespoke emerald dark palette & Dyslexia toggle updates global typography', () {
      final state = AppState();
      state.toggleDarkMode(true);
      final classicDark = state.currentThemeData;
      expect(classicDark.brightness, Brightness.dark);
      expect(classicDark.scaffoldBackgroundColor, const Color(0xFF0E1813));
      expect(classicDark.colorScheme.primary, const Color(0xFF58CC02));

      // Dyslexia font toggle updates both AppTypography & ThemeData
      state.toggleDyslexicFont(true);
      expect(AppTypography.isDyslexic, isTrue);
      final dyslexicTheme = state.currentThemeData;
      expect(
        dyslexicTheme.textTheme.bodyMedium?.fontFamily?.toLowerCase(),
        contains('lexend'),
      );

      state.toggleDyslexicFont(false);
      expect(AppTypography.isDyslexic, isFalse);
      final normalTheme = state.currentThemeData;
      expect(
        normalTheme.textTheme.bodyMedium?.fontFamily?.toLowerCase(),
        contains('nunito'),
      );
    });
  });

  group('Library Book Dossier & Direct Chapter Reader', () {
    testWidgets('Opens Book Dossier with chapters & book highlights and launches ReaderScreen', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final firstBook = state.ownedLiterature.first;
      // Add a saved bookmark + highlight for this book so the dossier surfaces it
      final firstLevelId = firstBook.questLevels.first.id;
      final passageKey = '${firstBook.id}|$firstLevelId|0';
      state.togglePassageBookmark(passageKey);
      state.setParagraphHighlight(passageKey, 'gold');

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: Consumer<AppState>(
            builder: (context, s, _) => MaterialApp(
              theme: s.currentThemeData,
              home: const LibraryScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Open Book Dossier via Chapters button
      final dossierBtn = find.byKey(Key('library_dossier_btn_${firstBook.id}'));
      expect(dossierBtn, findsOneWidget);
      await tester.ensureVisible(dossierBtn);
      await tester.tap(dossierBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Table of Contents'), findsOneWidget);

      // Scroll inside the dossier sheet to verify Chapters & Bookmarks/Highlights sections
      final dossierScrollable = find.descendant(
        of: find.byType(DraggableScrollableSheet),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('dossier_chapter_0')),
        180,
        scrollable: dossierScrollable.first,
      );
      expect(find.byKey(const Key('dossier_chapter_0')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Bookmarks & Highlights'),
        220,
        scrollable: dossierScrollable.first,
      );
      expect(find.text('Bookmarks & Highlights'), findsOneWidget);

      // Scroll back to Chapter 1 and tap to launch ReaderScreen directly
      await tester.scrollUntilVisible(
        find.byKey(const Key('dossier_chapter_0')),
        -220,
        scrollable: dossierScrollable.first,
      );
      await tester.ensureVisible(find.byKey(const Key('dossier_chapter_0')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dossier_chapter_0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.byType(ReaderScreen), findsOneWidget);
    });
  });

  group('Shop Persistent Gems Balance HUD & Narrow-Screen Overflow Safety', () {
    testWidgets('Shop displays live Gems balance across tabs and updates when gems are purchased', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      state.toggleDarkMode(true);
      final initialGems = state.profile.gems;

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: Consumer<AppState>(
            builder: (context, s, _) => MaterialApp(
              theme: s.currentThemeData,
              home: const ShopScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Persistent Gems pill is visible right in the Shop AppBar
      final gemsPill = find.byKey(const Key('shop_gems_balance_pill'));
      expect(gemsPill, findsOneWidget);
      expect(
        find.descendant(of: gemsPill, matching: find.text('$initialGems')),
        findsOneWidget,
      );

      // Buying gems immediately updates the visible header balance
      state.addGems(500);
      await tester.pump();
      expect(
        find.descendant(of: gemsPill, matching: find.text('${initialGems + 500}')),
        findsOneWidget,
      );
    });

    testWidgets('CurrencyBar renders cleanly without overflow at narrow 320dp width with large balances', (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      state.addGems(99999);
      state.profile.goldenKeys = 12;
      state.profile.streakDays = 365;

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: Consumer<AppState>(
            builder: (context, s, _) => MaterialApp(
              theme: s.currentThemeData,
              home: const Scaffold(
                body: SafeArea(child: CurrencyBar()),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(CurrencyBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Production Readiness & Simulated Gem Checkout', () {
    testWidgets('Shop Gem Pack purchase runs Confirm Purchase -> Payment Sheet -> Congratulations & updates live balance when online', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      NetworkMonitorService.instance.setOverride(true);
      addTearDown(() => NetworkMonitorService.instance.setOverride(null));

      final state = AppState();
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

      // Verify Gem Treasury Packs are visible
      expect(find.text('Gem Treasury Packs'), findsOneWidget);
      final chestBtn = find.byKey(const Key('shop_gem_pack_1500'));
      await tester.ensureVisible(chestBtn);
      await tester.pump();
      await tester.tap(chestBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Step 1: Pop-up Purchase Confirmation Dialog
      expect(find.text('Confirm Purchase'), findsOneWidget);
      expect(find.textContaining('1500 Gems'), findsWidgets);
      await tester.tap(find.text('Buy Now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Step 2: Simulated Payment Checkout Sheet
      expect(find.text('Complete Transaction'), findsOneWidget);
      expect(find.text('GCash'), findsOneWidget);
      expect(find.text('Maya'), findsOneWidget);
      await tester.tap(find.text('Maya'));
      await tester.pump();

      final payNowBtn = find.byKey(const Key('shop_simulated_pay_now_btn'));
      await tester.ensureVisible(payNowBtn);
      await tester.pump();
      await tester.tap(payNowBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 350));

      // Step 3: Congratulations Pop-up + Live Balance Credited
      expect(state.profile.gems, initialGems + 1500);
      expect(find.text('Congratulations!'), findsOneWidget);
      expect(find.textContaining('Maya'), findsOneWidget);
      expect(find.textContaining('${initialGems + 1500} Gems'), findsOneWidget);

      await tester.tap(find.text('Awesome! Claim Gems'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Sticky Shop AppBar Gems HUD immediately reflects new balance
      final gemsPill = find.byKey(const Key('shop_gems_balance_pill'));
      expect(
        find.descendant(of: gemsPill, matching: find.text('${initialGems + 1500}')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Shop blocks Gem Pack transaction immediately when offline', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      NetworkMonitorService.instance.setOverride(false);
      addTearDown(() => NetworkMonitorService.instance.setOverride(null));

      final state = AppState();
      state.toggleOnlineStatus(false);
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

      expect(find.text('OFFLINE'), findsOneWidget);
      final chestBtn = find.byKey(const Key('shop_gem_pack_1500'));
      await tester.ensureVisible(chestBtn);
      await tester.pump();
      await tester.tap(chestBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Hard offline popup appears; Confirm Purchase & Checkout NEVER open; gems unchanged
      expect(find.text('Internet Connection Required'), findsOneWidget);
      expect(find.text('Confirm Purchase'), findsNothing);
      expect(find.text('Complete Transaction'), findsNothing);
      expect(state.profile.gems, initialGems);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Shop cancels simulated transaction if internet drops mid-checkout', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      NetworkMonitorService.instance.setOverride(true);
      addTearDown(() => NetworkMonitorService.instance.setOverride(null));

      final state = AppState();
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

      // Open Confirm Purchase & Checkout Sheet while online
      final chestBtn = find.byKey(const Key('shop_gem_pack_1500'));
      await tester.ensureVisible(chestBtn);
      await tester.pump();
      await tester.tap(chestBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('Buy Now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Complete Transaction'), findsOneWidget);

      // Simulate losing internet connection BEFORE tapping Pay Now
      NetworkMonitorService.instance.setOverride(false);

      final payNowBtn = find.byKey(const Key('shop_simulated_pay_now_btn'));
      await tester.ensureVisible(payNowBtn);
      await tester.pump();
      await tester.tap(payNowBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Transaction is blocked, inline error banner appears, state flips offline, 0 gems credited
      expect(find.byKey(const Key('shop_checkout_offline_error')), findsOneWidget);
      expect(find.text('Congratulations!'), findsNothing);
      expect(state.isOnline, isFalse);
      expect(state.profile.gems, initialGems);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Settings has zero test pop-up buttons, demo tour replay, or crash-log dev menus', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: Consumer<AppState>(
            builder: (context, s, _) => MaterialApp(
              theme: s.currentThemeData,
              home: const Scaffold(body: ProfileScreen()),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byKey(const Key('profile_settings_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Test Phone Pop-Up (5s)'), findsNothing);
      expect(find.text('Replay Guided Adventure Tour'), findsNothing);
      expect(find.text('Diagnostics & Crash Log'), findsNothing);
    });
  });
}
