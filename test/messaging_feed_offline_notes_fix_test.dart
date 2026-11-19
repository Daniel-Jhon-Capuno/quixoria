import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quixoria/app/app.dart';
import 'package:quixoria/core/services/auth_service.dart';
import 'package:quixoria/core/services/community_service.dart';
import 'package:quixoria/core/services/network_service.dart';
import 'package:quixoria/core/services/persistence_service.dart';
import 'package:quixoria/core/state/app_state.dart';
import 'package:quixoria/features/community/community_feed_screen.dart';
import 'package:quixoria/features/notes/notes_screen.dart';
import 'package:quixoria/models/reading_note.dart';
import 'package:quixoria/shared/widgets/framed_mascot_avatar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    CommunityService.instance.enableRealtime = false;
    CommunityService.instance.cancelTimers();
    CommunityService.instance.resetForTest();
    NetworkMonitorService.instance.setQualityOverride(null);
    NetworkMonitorService.instance.stopMonitoring();
  });

  tearDown(() {
    CommunityService.instance.cancelTimers();
    CommunityService.instance.resetForTest();
    NetworkMonitorService.instance.setQualityOverride(null);
    NetworkMonitorService.instance.stopMonitoring();
  });

  group('Messaging, Feed Filter, Timestamps, Unread Dot & Unsend Fixes', () {
    testWidgets(
        'All Users tab offers Global/Following Feed filter, hides redundant buttons and emails, and Following tab opens DMs directly',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final community = CommunityService.instance;
      const myHandle = 'alonso.quijano@la-mancha.literary';

      // Seed posts from a followed user and an unfollowed user with email handles
      await community.sendPost(
        authorHandle: 'sancho@windmill.org',
        authorName: 'Sancho Panza',
        authorTitle: 'Squire',
        content: 'Followed scholar post about windmills!',
      );
      community.clearCooldownForTest();
      await community.sendPost(
        authorHandle: 'stranger@madrid.org',
        authorName: 'Stranger Reader',
        authorTitle: 'Scholar',
        content: 'Global-only stranger post!',
      );
      community.clearCooldownForTest();

      await community.toggleFollow(
        myHandle: myHandle,
        targetInput: 'sancho@windmill.org',
      );
      community.registerFollowerLocally('sancho@windmill.org');

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: CommunityFeedScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Both posts visible in Global Feed by default
      expect(find.text('Followed scholar post about windmills!'), findsOneWidget);
      expect(find.text('Global-only stranger post!'), findsOneWidget);

      // Emails / @handles are NOT displayed next to usernames in the Feed!
      expect(find.text('@sancho@windmill.org'), findsNothing);
      expect(find.text('@stranger@madrid.org'), findsNothing);
      expect(find.text('Sancho Panza'), findsOneWidget);

      // Filter inside All Users toggles cleanly to Following Feed
      await tester.tap(find.byKey(const Key('feed_filter_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('feed_filter_following')));
      await tester.pumpAndSettle();

      expect(find.text('Followed scholar post about windmills!'), findsOneWidget);
      expect(find.text('Global-only stranger post!'), findsNothing);

      // Switch to Following tab -> goes straight to Private Messages (no redundant sub-buttons)
      await tester.tap(find.byKey(const Key('community_tab_following')));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byKey(const Key('following_mode_feed_btn')), findsNothing);
      expect(find.byKey(const Key('following_mode_dm_btn')), findsNothing);
      expect(find.byKey(const Key('dm_mutual_friends_list')), findsOneWidget);
      expect(find.textContaining('@sancho@windmill.org'), findsNothing);

      // Green online dot sits at the top-right (above bottom-right medal emblem, no overlap!)
      final avatarRect = tester.getRect(find.byType(FramedMascotAvatar).first);
      final dotRect = tester.getRect(
        find.byKey(const Key('dm_peer_online_dot_sancho@windmill.org')),
      );
      expect(dotRect.center.dy, lessThan(avatarRect.center.dy));
      expect(dotRect.center.dx, greaterThan(avatarRect.center.dx));

      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Private DM opens at bottom (most recent), clears input immediately, shows Sending / offline X Not sent, long-press Unsend, tap timestamp, profile-only email, and clears unread red dot',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final community = CommunityService.instance;
      const myHandle = 'alonso.quijano@la-mancha.literary';
      const peerHandle = 'sancho@windmill.org';

      await community.toggleFollow(myHandle: myHandle, targetInput: peerHandle);
      community.registerFollowerLocally(peerHandle);

      // Seed 18 historical messages so the thread overflows vertically and must open at the newest!
      final baseTime = DateTime.now().subtract(const Duration(hours: 3));
      for (int i = 1; i <= 18; i++) {
        community.receiveDirectMessageLocally(
          DirectMessage(
            id: 'dm_hist_$i',
            senderHandle: peerHandle,
            senderName: 'Sancho Panza',
            recipientHandle: myHandle,
            content: 'Historical message #$i',
            createdAt: baseTime.add(Duration(minutes: i * 5)),
          ),
        );
      }

      // Also inject a pending "sending" message from me to verify the Sending... UI indicator
      community.receiveDirectMessageLocally(
        DirectMessage(
          id: 'dm_sending_preview',
          senderHandle: myHandle,
          senderName: state.profile.name,
          recipientHandle: peerHandle,
          content: 'Still in flight...',
          createdAt: DateTime.now().subtract(const Duration(seconds: 2)),
          deliveryStatus: MessageDeliveryStatus.sending,
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: CommunityFeedScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Red unread dot is visible on Following tab BEFORE checking the chat
      expect(find.byKey(const Key('following_tab_unread_dot')), findsOneWidget);

      // Open Following tab -> per-conversation unread red dot is visible
      await tester.tap(find.byKey(const Key('community_tab_following')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const Key('dm_unread_dot_$peerHandle')), findsOneWidget);

      // Tap Sancho's convo -> marks read immediately, red dot disappears, opens at BOTTOM!
      await tester.tap(find.byKey(const Key('dm_peer_tile_$peerHandle')));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const Key('following_tab_unread_dot')), findsNothing);
      expect(find.textContaining('Private Conversation'), findsNothing);
      expect(find.text('@$peerHandle'), findsNothing);

      // Most recent message (#18) and "Sending..." message are immediately visible at the bottom!
      expect(find.text('Historical message #18'), findsOneWidget);
      expect(find.byKey(const Key('dm_status_sending_dm_sending_preview')), findsOneWidget);
      expect(find.text('Sending...'), findsOneWidget);

      // Time-frame divider (Today • ...) is shown in private chat
      expect(find.textContaining('Today •'), findsWidgets);

      // Verify newest message sits visually BELOW older visible message (#17 -> #18 -> sending)
      final y17 = tester.getCenter(find.text('Historical message #17')).dy;
      final y18 = tester.getCenter(find.text('Historical message #18')).dy;
      expect(y18, greaterThan(y17));

      // Tap a DM bubble -> exact sent timestamp reveals; tap again -> hides
      expect(find.byKey(const Key('dm_tap_timestamp_dm_hist_18')), findsNothing);
      await tester.tap(find.byKey(const Key('dm_bubble_dm_hist_18')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const Key('dm_tap_timestamp_dm_hist_18')), findsOneWidget);
      expect(find.textContaining('Sent '), findsOneWidget);

      // Tap header profile -> opens profile sheet WITH peer's email/handle shown!
      await tester.tap(find.byKey(const Key('dm_header_profile_tap')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('dm_profile_email_text')), findsOneWidget);
      expect(find.text(peerHandle), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Simulate going offline (no data/signal) and sending a DM:
      // 1. Input clears immediately
      // 2. Message appears at the bottom below the previous chat
      // 3. Red X icon + "Not sent" indicator appears!
      state.updateNetworkStatus(NetworkQuality.offline);
      await tester.pump();

      await tester.enterText(
        find.byKey(const Key('dm_message_input')),
        'Offline windmill dispatch!',
      );
      await tester.tap(find.byKey(const Key('dm_send_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Input box cleared immediately
      final inputField = tester.widget<TextField>(find.byKey(const Key('dm_message_input')));
      expect(inputField.controller?.text, isEmpty);

      // New message appears at the BOTTOM (greater Y than message #18) with red X + Not sent
      expect(find.text('Offline windmill dispatch!'), findsOneWidget);
      final yNew = tester.getCenter(find.text('Offline windmill dispatch!')).dy;
      final yPrev = tester.getCenter(find.text('Historical message #18')).dy;
      expect(yNew, greaterThan(yPrev));
      expect(find.byIcon(Icons.cancel_rounded), findsOneWidget);
      expect(find.textContaining('Not sent'), findsOneWidget);

      // Long-press the sent message -> Unsend option removes it from conversation!
      await tester.longPress(find.text('Offline windmill dispatch!'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('message_unsend_action')), findsOneWidget);
      await tester.tap(find.byKey(const Key('message_unsend_action')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Offline windmill dispatch!'), findsNothing);

      // Go back to roster -> unread red dot stays GONE!
      await tester.tap(find.byKey(const Key('dm_back_to_list_btn')));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byKey(const Key('dm_unread_dot_$peerHandle')), findsNothing);
      expect(find.byKey(const Key('following_tab_unread_dot')), findsNothing);

      expect(tester.takeException(), isNull);
    });
  });

  group('Follow Scholar Dialog Filtering, Privacy & Disabled Button State', () {
    testWidgets(
        'Follow Scholar excludes own account and already-followed users, hides emails, and disables Follow until valid text is typed',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState();
      final community = CommunityService.instance;
      const myHandle = 'alonso.quijano@la-mancha.literary';

      // Own post (MUST NOT appear in Follow Scholar!)
      await community.sendPost(
        authorHandle: myHandle,
        authorName: state.profile.name,
        authorTitle: 'Knight',
        content: 'My own post',
      );
      community.clearCooldownForTest();

      // Already-followed user (MUST NOT appear in Follow Scholar!)
      await community.sendPost(
        authorHandle: 'sancho@windmill.org',
        authorName: 'Sancho Panza',
        authorTitle: 'Squire',
        content: 'Already followed post',
      );
      community.clearCooldownForTest();
      await community.toggleFollow(
        myHandle: myHandle,
        targetInput: 'sancho@windmill.org',
      );

      // Unfollowed user (SHOULD appear with avatar + username ONLY, NO email!)
      await community.sendPost(
        authorHandle: 'dulcinea@toboso.es',
        authorName: 'Dulcinea Toboso',
        authorTitle: 'Scholar',
        content: 'Unfollowed scholar post',
      );
      community.clearCooldownForTest();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: CommunityFeedScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Open Follow Scholar dialog
      await tester.tap(find.byKey(const Key('community_follow_button')));
      await tester.pumpAndSettle();

      // Own account & already-followed user do NOT appear
      expect(find.byKey(const Key('follow_suggested_row_$myHandle')), findsNothing);
      expect(
        find.byKey(const Key('follow_suggested_row_sancho@windmill.org')),
        findsNothing,
      );

      // Unfollowed scholar DOES appear with username ONLY (no email!)
      expect(
        find.byKey(const Key('follow_suggested_row_dulcinea@toboso.es')),
        findsOneWidget,
      );
      expect(find.text('Dulcinea Toboso'), findsWidgets);
      expect(find.textContaining('dulcinea@toboso.es'), findsNothing);

      // Follow button is DISABLED when input is empty
      ElevatedButton submitBtn() => tester.widget<ElevatedButton>(
            find.byKey(const Key('follow_dialog_submit_btn')),
          );
      expect(submitBtn().onPressed, isNull);

      // Typing own handle keeps button disabled
      await tester.enterText(find.byKey(const Key('follow_scholar_input')), myHandle);
      await tester.pump();
      expect(submitBtn().onPressed, isNull);

      // Typing already-followed handle keeps button disabled
      await tester.enterText(
        find.byKey(const Key('follow_scholar_input')),
        'sancho@windmill.org',
      );
      await tester.pump();
      expect(submitBtn().onPressed, isNull);

      // Typing invalid 1-char or whitespace input keeps button disabled
      await tester.enterText(find.byKey(const Key('follow_scholar_input')), 'a');
      await tester.pump();
      expect(submitBtn().onPressed, isNull);
      await tester.enterText(find.byKey(const Key('follow_scholar_input')), 'two words');
      await tester.pump();
      expect(submitBtn().onPressed, isNull);

      // Typing a valid unfollowed username ENABLES the Follow button!
      await tester.enterText(find.byKey(const Key('follow_scholar_input')), 'rocinante');
      await tester.pump();
      expect(submitBtn().onPressed, isNotNull);

      // Tapping Follow on suggested Dulcinea immediately removes her from the suggested list
      await tester.tap(find.byKey(const Key('follow_suggested_btn_dulcinea@toboso.es')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.byKey(const Key('follow_suggested_row_dulcinea@toboso.es')),
        findsNothing,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('Keyboard Dismissal on Tab Switch', () {
    testWidgets('Switching Community sub-tabs automatically unfocuses the text input',
        (tester) async {
      final state = AppState();
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: CommunityFeedScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // Focus the post composer input
      await tester.tap(find.byKey(const Key('community_post_input')));
      await tester.pump();
      expect(FocusManager.instance.primaryFocus?.hasFocus, isTrue);

      // Switch to Following tab -> focus clears so keyboard dismisses!
      await tester.tap(find.byKey(const Key('community_tab_following')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        FocusManager.instance.primaryFocus is FocusScopeNode ||
            FocusManager.instance.primaryFocus == null,
        isTrue,
      );
    });
  });

  group('Offline Notes Access, Persistence & Auto Cloud Sync', () {
    test('Notes created/edited/deleted offline persist locally, survive cloud merge, and clear pending sync once online',
        () async {
      SharedPreferences.setMockInitialValues({});
      final persistence = await PersistenceService.create();

      final state = AppState(persistence);
      state.addNote(
        literatureId: 'lit_secret_garden',
        literatureTitle: 'The Secret Garden',
        chapterTitle: 'Chapter 1',
        type: NoteType.reflection,
        title: 'Online Note',
        content: 'Saved while online',
      );
      expect(state.hasPendingOfflineNotesSync, isFalse);

      // Snapshot of older cloud state BEFORE going offline
      final staleCloudSnapshot = state.toPersistableJson();

      // Go offline & enter proceed-offline mode
      state.updateNetworkStatus(NetworkQuality.offline);
      state.enterProceedOfflineMode();
      expect(state.isOfflineRestricted, isTrue);

      // Create a note, a vocab word, and a quote card while OFFLINE
      state.addNote(
        literatureId: 'lit_secret_garden',
        literatureTitle: 'The Secret Garden',
        chapterTitle: 'Chapter 2',
        type: NoteType.reflection,
        title: 'Offline Reflection',
        content: 'Written on the train with no signal!',
      );
      state.addOrUpdateVocabCard(
        word: 'Quixotic',
        definition: 'Exceedingly idealistic',
        literatureId: 'lit_secret_garden',
        literatureTitle: 'The Secret Garden',
      );
      state.addQuoteCard(
        quoteText: 'Wherever you look, a garden blooms.',
        literatureId: 'lit_secret_garden',
        literatureTitle: 'The Secret Garden',
        author: 'Frances Hodgson Burnett',
        chapterTitle: 'Chapter 2',
      );

      expect(state.hasPendingOfflineNotesSync, isTrue);
      expect(state.pendingOfflineNotesCount, greaterThanOrEqualTo(3));

      // Simulate app restart while still offline -> offline notes & pending queue survive!
      final reloaded = AppState(persistence);
      expect(reloaded.hasPendingOfflineNotesSync, isTrue);
      expect(reloaded.notes.any((n) => n.title == 'Offline Reflection'), isTrue);
      expect(reloaded.vocabDeck.any((v) => v.word == 'Quixotic'), isTrue);
      expect(
        reloaded.quoteCards.any((q) => q.quoteText.contains('garden blooms')),
        isTrue,
      );

      // Simulate reconnecting when cloud returns STALE snapshot from before offline session:
      // mergeOfflineNotesWithCloudState MUST preserve every offline note/vocab/quote!
      reloaded.mergeOfflineNotesWithCloudState(staleCloudSnapshot);
      expect(reloaded.notes.any((n) => n.title == 'Offline Reflection'), isTrue);
      expect(reloaded.notes.any((n) => n.title == 'Online Note'), isTrue);
      expect(reloaded.vocabDeck.any((v) => v.word == 'Quixotic'), isTrue);
      expect(
        reloaded.quoteCards.any((q) => q.quoteText.contains('garden blooms')),
        isTrue,
      );

      // Returning to strong signal flushes & clears pending offline sync flag!
      reloaded.updateNetworkStatus(NetworkQuality.strong, latencyMs: 65);
      await reloaded.flushCloudSync();
      expect(reloaded.hasPendingOfflineNotesSync, isFalse);
      expect(reloaded.notes.any((n) => n.title == 'Offline Reflection'), isTrue);
    });

    testWidgets('NotesScreen remains fully accessible offline with an offline sync banner',
        (tester) async {
      final state = AppState();
      state.updateNetworkStatus(NetworkQuality.offline);
      state.enterProceedOfflineMode();

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: NotesScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Reading Notebook'), findsOneWidget);
      expect(find.byKey(const Key('notes_offline_sync_banner')), findsOneWidget);
      expect(find.textContaining('sync once online'), findsOneWidget);
      expect(find.text('Add Note'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Main navigation keeps Notes tab unlocked offline while locking Shop/Feed',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // Prepare authenticated session with completed onboarding
      SharedPreferences.setMockInitialValues({
        'quixoria_is_authenticated': true,
        'quixoria_user_name': 'Offline Scholar',
        'quixoria_user_email': 'offline@scholar.realm',
      });
      await AuthService.instance.init();
      final persistence = await PersistenceService.create();
      final preloadState = AppState(persistence);
      preloadState.completeOnboarding(
        genres: const ['Classics'],
        ageRange: '18-24',
        difficulty: 'Scholar',
        dailyGoalMinutes: 15,
      );
      preloadState.markWhatsNewSeen();
      await preloadState.flushCloudSync();

      // Force offline network quality
      NetworkMonitorService.instance.setQualityOverride(NetworkQuality.offline);

      await tester.pumpWidget(QuixoriaApp(persistence: persistence));
      // Advance through splash animation cleanly
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }

      // Dismiss OfflineWarningDialog via "Proceed Offline" if shown
      final proceedBtn = find.byKey(const Key('offline_dialog_proceed_btn'));
      if (proceedBtn.evaluate().isNotEmpty) {
        await tester.tap(proceedBtn);
        await tester.pump(const Duration(milliseconds: 400));
      }

      // Tap Notes tab in bottom bar -> MUST render NotesScreen (NOT OfflineFeatureLockScreen!)
      await tester.tap(find.text('Notes'));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Reading Notebook'), findsOneWidget);
      expect(find.text('NOTES LOCKED'), findsNothing);
      expect(tester.takeException(), isNull);

      NetworkMonitorService.instance.stopMonitoring();
      CommunityService.instance.cancelTimers();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
