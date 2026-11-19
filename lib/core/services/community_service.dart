import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase/supabase.dart';
import 'supabase_service.dart';

/// Delivery lifecycle for optimistic Community Feed posts and Private DMs.
enum MessageDeliveryStatus {
  sending,
  sent,
  failed,
}

MessageDeliveryStatus _parseDeliveryStatus(dynamic raw) {
  switch (raw?.toString()) {
    case 'sending':
      return MessageDeliveryStatus.sending;
    case 'failed':
      return MessageDeliveryStatus.failed;
    default:
      return MessageDeliveryStatus.sent;
  }
}

class DirectMessage {
  final String id;
  final String senderHandle;
  final String senderName;
  final String recipientHandle;
  final String content;
  final DateTime createdAt;
  final MessageDeliveryStatus deliveryStatus;

  const DirectMessage({
    required this.id,
    required this.senderHandle,
    required this.senderName,
    required this.recipientHandle,
    required this.content,
    required this.createdAt,
    this.deliveryStatus = MessageDeliveryStatus.sent,
  });

  DirectMessage copyWith({
    MessageDeliveryStatus? deliveryStatus,
    DateTime? createdAt,
  }) {
    return DirectMessage(
      id: id,
      senderHandle: senderHandle,
      senderName: senderName,
      recipientHandle: recipientHandle,
      content: content,
      createdAt: createdAt ?? this.createdAt,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
    );
  }

  Map<String, dynamic> toCloudJson() => {
        'id': id,
        'sender_handle': senderHandle,
        'sender_name': senderName,
        'recipient_handle': recipientHandle,
        'content': content,
        'created_at': createdAt.toIso8601String(),
      };

  Map<String, dynamic> toJson() => {
        ...toCloudJson(),
        'delivery_status': deliveryStatus.name,
      };

  factory DirectMessage.fromJson(Map<String, dynamic> json) => DirectMessage(
        id: (json['id'] ?? '').toString(),
        senderHandle: CommunityService.normalizeHandle((json['sender_handle'] ?? '').toString()),
        senderName: (json['sender_name'] ?? 'Scholar').toString(),
        recipientHandle:
            CommunityService.normalizeHandle((json['recipient_handle'] ?? '').toString()),
        content: (json['content'] ?? '').toString(),
        createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ?? DateTime.now(),
        deliveryStatus: _parseDeliveryStatus(json['delivery_status']),
      );
}

class CommunityComment {
  final String id;
  final String postId;
  final String authorHandle;
  final String authorName;
  final String content;
  final DateTime createdAt;
  final MessageDeliveryStatus deliveryStatus;

  const CommunityComment({
    required this.id,
    required this.postId,
    required this.authorHandle,
    required this.authorName,
    required this.content,
    required this.createdAt,
    this.deliveryStatus = MessageDeliveryStatus.sent,
  });

  CommunityComment copyWith({
    MessageDeliveryStatus? deliveryStatus,
  }) {
    return CommunityComment(
      id: id,
      postId: postId,
      authorHandle: authorHandle,
      authorName: authorName,
      content: content,
      createdAt: createdAt,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
    );
  }

  Map<String, dynamic> toCloudJson() => {
        'id': id,
        'post_id': postId,
        'author_handle': authorHandle,
        'author_name': authorName,
        'content': content,
        'created_at': createdAt.toIso8601String(),
      };

  Map<String, dynamic> toJson() => {
        ...toCloudJson(),
        'delivery_status': deliveryStatus.name,
      };

  factory CommunityComment.fromJson(Map<String, dynamic> json) => CommunityComment(
        id: (json['id'] ?? '').toString(),
        postId: (json['post_id'] ?? '').toString(),
        authorHandle: CommunityService.normalizeHandle(
          (json['author_handle'] ?? '').toString(),
        ),
        authorName: (json['author_name'] ?? 'Scholar').toString(),
        content: (json['content'] ?? '').toString(),
        createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ?? DateTime.now(),
        deliveryStatus: _parseDeliveryStatus(json['delivery_status']),
      );
}

class CommunityPost {
  final String id;
  final String authorHandle;
  final String authorName;
  final String authorTitle;
  final String content;
  final String? bookTag;
  final DateTime createdAt;
  final List<CommunityComment> comments;
  final Map<String, Set<String>> reactionsByEmoji; // emoji -> set of userHandles
  final String authorAvatarIconId;
  final String authorFrameId;
  final String authorBannerId;
  final int authorStreak;
  final int authorXp;
  final int authorAchievements;
  final int authorBooks;
  final MessageDeliveryStatus deliveryStatus;

  const CommunityPost({
    required this.id,
    required this.authorHandle,
    required this.authorName,
    required this.authorTitle,
    required this.content,
    this.bookTag,
    required this.createdAt,
    this.comments = const [],
    this.reactionsByEmoji = const {},
    this.authorAvatarIconId = 'don_quixote',
    this.authorFrameId = 'frame_parchment',
    this.authorBannerId = 'banner_classic',
    this.authorStreak = 1,
    this.authorXp = 0,
    this.authorAchievements = 0,
    this.authorBooks = 0,
    this.deliveryStatus = MessageDeliveryStatus.sent,
  });

  int reactionCount(String emoji) => reactionsByEmoji[emoji]?.length ?? 0;

  bool hasReacted(String emoji, String userHandle) =>
      reactionsByEmoji[emoji]?.contains(userHandle.toLowerCase()) ?? false;

  Map<String, dynamic> toJson() => {
        'id': id,
        'author_handle': authorHandle,
        'author_name': authorName,
        'author_title': authorTitle,
        'content': content,
        'book_tag': bookTag,
        'created_at': createdAt.toIso8601String(),
        'comments': comments.map((c) => c.toJson()).toList(),
        'reactions': reactionsByEmoji.map((k, v) => MapEntry(k, v.toList())),
        'author_avatar_icon_id': authorAvatarIconId,
        'author_frame_id': authorFrameId,
        'author_banner_id': authorBannerId,
        'author_streak': authorStreak,
        'author_xp': authorXp,
        'author_achievements': authorAchievements,
        'author_books': authorBooks,
        'delivery_status': deliveryStatus.name,
      };

  factory CommunityPost.fromJson(Map<String, dynamic> json) {
    final rawComments = (json['comments'] as List?) ?? const [];
    final rawReactions = (json['reactions'] as Map?) ?? const {};
    final parsedReactions = <String, Set<String>>{};
    rawReactions.forEach((k, v) {
      if (v is List) {
        parsedReactions[k.toString()] = v.map((e) => e.toString().toLowerCase()).toSet();
      }
    });
    return CommunityPost(
      id: (json['id'] ?? '').toString(),
      authorHandle: (json['author_handle'] ?? '').toString().toLowerCase(),
      authorName: (json['author_name'] ?? 'Scholar').toString(),
      authorTitle: (json['author_title'] ?? 'Scholar').toString(),
      content: (json['content'] ?? '').toString(),
      bookTag: json['book_tag']?.toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ?? DateTime.now(),
      comments: rawComments
          .whereType<Map>()
          .map((m) => CommunityComment.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
      reactionsByEmoji: parsedReactions,
      authorAvatarIconId: (json['author_avatar_icon_id'] ?? 'don_quixote').toString(),
      authorFrameId: (json['author_frame_id'] ?? 'frame_parchment').toString(),
      authorBannerId: (json['author_banner_id'] ?? 'banner_classic').toString(),
      authorStreak: (json['author_streak'] as num?)?.toInt() ?? 1,
      authorXp: (json['author_xp'] as num?)?.toInt() ?? 0,
      authorAchievements: (json['author_achievements'] as num?)?.toInt() ?? 0,
      authorBooks: (json['author_books'] as num?)?.toInt() ?? 0,
      deliveryStatus: _parseDeliveryStatus(json['delivery_status']),
    );
  }

  CommunityPost copyWith({
    List<CommunityComment>? comments,
    Map<String, Set<String>>? reactionsByEmoji,
    MessageDeliveryStatus? deliveryStatus,
  }) {
    return CommunityPost(
      id: id,
      authorHandle: authorHandle,
      authorName: authorName,
      authorTitle: authorTitle,
      content: content,
      bookTag: bookTag,
      createdAt: createdAt,
      comments: comments ?? this.comments,
      reactionsByEmoji: reactionsByEmoji ?? this.reactionsByEmoji,
      authorAvatarIconId: authorAvatarIconId,
      authorFrameId: authorFrameId,
      authorBannerId: authorBannerId,
      authorStreak: authorStreak,
      authorXp: authorXp,
      authorAchievements: authorAchievements,
      authorBooks: authorBooks,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
    );
  }
}

/// Manages Live Community Feed posts, comments, reactions, username/email
/// follows, Private Direct Messages (with optimistic sending, offline failure,
/// unsend, and persisted read receipts), Supabase Realtime, and anti-spam.
class CommunityService extends ChangeNotifier {
  static final CommunityService instance = CommunityService._();
  CommunityService._();

  static const int spamCooldownSeconds = 5;
  static const String _postsCacheKey = 'quixoria_community_posts_v1';
  static const String _followsCacheKey = 'quixoria_community_follows_v1';
  static const String _seenFollowersCacheKey = 'quixoria_seen_followers_v1';
  static const String _dmsCacheKey = 'quixoria_community_dms_v1';
  static const String _dmReadCacheKey = 'quixoria_community_dm_reads_v1';

  final List<CommunityPost> _posts = [];
  final List<DirectMessage> _directMessages = [];
  final Map<String, DateTime> _lastReadDmByPeer = {};
  final Set<String> _following = {};
  final Set<String> _followers = {};
  final Set<String> _seenFollowerHandles = {};
  final Set<String> _onlineHandles = {};

  String _activeAccountHandle = '';
  bool _isLoading = false;
  bool _initialized = false;
  bool enableRealtime = true;
  DateTime? _lastSentAt;
  Timer? _cooldownTimer;
  RealtimeChannel? _channel;
  RealtimeChannel? _presenceChannel;
  final Set<String> _seenMentionIds = {};

  /// Optional callback invoked live when a new post or comment mentions the
  /// current user (`@myHandle`).
  void Function(String senderName, String excerpt)? onMentionReceived;

  /// Optional callback invoked when a real user follows the current user.
  void Function(String followerHandle, String followerName)? onNewFollowerReceived;

  /// Optional callback invoked whenever the set of mutual follows changes.
  void Function(Set<String> mutualHandles)? onMutualsChanged;

  /// Extracts all normalized `@handle` mentions from [text].
  static Set<String> extractMentions(String text) {
    final regex = RegExp(r'@([A-Za-z0-9._-]+)');
    return regex
        .allMatches(text)
        .map((m) => normalizeHandle(m.group(1) ?? ''))
        .where((h) => h.isNotEmpty)
        .toSet();
  }

  List<CommunityPost> get posts => List.unmodifiable(_posts);
  List<DirectMessage> get directMessages => List.unmodifiable(_directMessages);
  Set<String> get following => Set.unmodifiable(_following);
  Set<String> get followers => Set.unmodifiable(_followers);
  Set<String> get mutualHandles => _following.intersection(_followers);
  Set<String> get onlineHandles => Set.unmodifiable(_onlineHandles);
  bool isUserOnline(String handle) =>
      _onlineHandles.contains(normalizeHandle(handle));
  bool isFollowedBy(String handle) => _followers.contains(normalizeHandle(handle));
  bool isMutual(String handle) => isFollowing(handle) && isFollowedBy(handle);
  bool get isLoading => _isLoading;

  /// Updates a single scholar's online presence locally (used for tests or instant updates).
  void setUserOnlineLocally(String handle, bool isOnline) {
    final norm = normalizeHandle(handle);
    if (norm.isEmpty) return;
    final changed =
        isOnline ? _onlineHandles.add(norm) : _onlineHandles.remove(norm);
    if (changed) notifyListeners();
  }

  /// Replaces the set of currently online scholar handles locally.
  void setOnlineHandlesLocally(Iterable<String> handles) {
    _onlineHandles
      ..clear()
      ..addAll(handles.map(normalizeHandle).where((h) => h.isNotEmpty));
    notifyListeners();
  }

  /// Returns the latest community post authored by [handle] (if any), useful for
  /// showing their equipped avatar icon and frame in Private Messages.
  CommunityPost? latestPostByHandle(String handle) {
    final norm = normalizeHandle(handle);
    for (final p in _posts) {
      if (p.authorHandle == norm) return p;
    }
    return null;
  }

  /// Returns all private 1-on-1 direct messages between [myHandle] and [peerHandle],
  /// sorted oldest-to-newest so newest messages always sit at the bottom of the chat.
  List<DirectMessage> directMessagesWith(String myHandle, String peerHandle) {
    final me = normalizeHandle(myHandle);
    final peer = normalizeHandle(peerHandle);
    if (me.isEmpty || peer.isEmpty) return const [];
    final thread = _directMessages.where((m) {
      return (m.senderHandle == me && m.recipientHandle == peer) ||
          (m.senderHandle == peer && m.recipientHandle == me);
    }).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return thread;
  }

  /// Returns the most recent private message in a 1-on-1 conversation (or null).
  DirectMessage? lastDirectMessageWith(String myHandle, String peerHandle) {
    final thread = directMessagesWith(myHandle, peerHandle);
    return thread.isEmpty ? null : thread.last;
  }

  /// Counts unread incoming direct messages from [peerHandle].
  int unreadDirectMessagesFrom(String myHandle, String peerHandle) {
    final me = normalizeHandle(myHandle);
    final peer = normalizeHandle(peerHandle);
    final lastRead = _lastReadDmByPeer[peer];
    return _directMessages.where((m) {
      if (m.senderHandle != peer || m.recipientHandle != me) return false;
      if (m.deliveryStatus == MessageDeliveryStatus.failed) return false;
      if (lastRead == null) return true;
      return m.createdAt.isAfter(lastRead);
    }).length;
  }

  /// Total unread incoming direct messages across all mutual followers.
  int totalUnreadDirectMessages(String myHandle) {
    int total = 0;
    for (final peer in mutualHandles) {
      total += unreadDirectMessagesFrom(myHandle, peer);
    }
    return total;
  }

  /// Marks a 1-on-1 conversation with [peerHandle] as read right now and
  /// persists the read watermark so the red unread dot stays cleared even
  /// across app restarts or minor server clock skew.
  void markDirectConversationRead(String peerHandle) {
    final peer = normalizeHandle(peerHandle);
    if (peer.isEmpty) return;
    DateTime watermark = DateTime.now();
    for (final m in _directMessages) {
      if ((m.senderHandle == peer || m.recipientHandle == peer) &&
          m.createdAt.isAfter(watermark)) {
        watermark = m.createdAt;
      }
    }
    _lastReadDmByPeer[peer] = watermark.add(const Duration(milliseconds: 1));
    notifyListeners();
    unawaited(_saveLocalCache());
  }

  /// Injects an incoming DM locally (useful for tests or instant push delivery).
  void receiveDirectMessageLocally(DirectMessage message) {
    if (_directMessages.any((m) => m.id == message.id)) return;
    _directMessages.add(message);
    _directMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    notifyListeners();
    unawaited(_saveLocalCache());
  }

  /// Registers a follower handle locally (useful when syncing external follow signals or tests).
  void registerFollowerLocally(String followerHandle) {
    final norm = normalizeHandle(followerHandle);
    if (norm.isEmpty) return;
    if (_followers.add(norm)) {
      onMutualsChanged?.call(mutualHandles);
      notifyListeners();
    }
  }

  /// Sends a private 1-on-1 direct message to a mutual follower with optimistic
  /// `sending` -> `sent` / `failed` delivery status (marks `failed` immediately
  /// when offline or if cloud delivery fails so the UI shows an `X` + "Not sent").
  Future<String?> sendDirectMessage({
    required String senderHandle,
    required String senderName,
    required String recipientHandle,
    required String content,
    bool isOnline = true,
  }) async {
    final clean = content.trim();
    if (clean.isEmpty) return 'Write a message first.';
    if (clean.length > 500) return 'Message is too long (max 500 characters).';

    final me = normalizeHandle(senderHandle);
    final peer = normalizeHandle(recipientHandle);
    if (peer.isEmpty || peer == me) return 'Select a mutual friend to message.';
    if (!isMutual(peer)) {
      return 'Private messages are only available with mutual followers.';
    }

    final initialStatus =
        isOnline ? MessageDeliveryStatus.sending : MessageDeliveryStatus.failed;
    final dm = DirectMessage(
      id: 'dm_${DateTime.now().microsecondsSinceEpoch}_${me.hashCode.abs()}',
      senderHandle: me,
      senderName: senderName.trim().isEmpty ? 'Scholar' : senderName.trim(),
      recipientHandle: peer,
      content: clean,
      createdAt: DateTime.now(),
      deliveryStatus: initialStatus,
    );

    _directMessages.add(dm);
    _lastReadDmByPeer[peer] = dm.createdAt.add(const Duration(milliseconds: 1));
    notifyListeners();
    await _saveLocalCache();

    if (!isOnline) {
      return null;
    }

    await _deliverDirectMessage(dm.id);
    return null;
  }

  Future<void> _deliverDirectMessage(String messageId) async {
    final idx = _directMessages.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    final dm = _directMessages[idx];

    if (SupabaseService.instance.isConfigured) {
      try {
        final client = SupabaseService.instance.client;
        if (client == null) {
          _updateDmStatus(messageId, MessageDeliveryStatus.failed);
          return;
        }
        await client
            .from('community_direct_messages')
            .insert(dm.toCloudJson())
            .timeout(const Duration(seconds: 10));
        _updateDmStatus(messageId, MessageDeliveryStatus.sent);
      } catch (e) {
        debugPrint('[CommunityService] Cloud DM insert notice: $e');
        _updateDmStatus(messageId, MessageDeliveryStatus.failed);
      }
    } else {
      _updateDmStatus(messageId, MessageDeliveryStatus.sent);
    }
  }

  void _updateDmStatus(String messageId, MessageDeliveryStatus status) {
    final idx = _directMessages.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    _directMessages[idx] = _directMessages[idx].copyWith(deliveryStatus: status);
    notifyListeners();
    unawaited(_saveLocalCache());
  }

  /// Retries delivering a previously failed direct message.
  Future<void> retryDirectMessage(String messageId, {required bool isOnline}) async {
    final idx = _directMessages.indexWhere((m) => m.id == messageId);
    if (idx == -1) return;
    if (!isOnline) {
      _updateDmStatus(messageId, MessageDeliveryStatus.failed);
      return;
    }
    _updateDmStatus(messageId, MessageDeliveryStatus.sending);
    await _deliverDirectMessage(messageId);
  }

  /// Unsends (permanently removes) a private direct message authored by [senderHandle].
  Future<void> unsendDirectMessage({
    required String messageId,
    required String senderHandle,
  }) async {
    final normMe = normalizeHandle(senderHandle);
    final idx = _directMessages.indexWhere(
      (m) => m.id == messageId && m.senderHandle == normMe,
    );
    if (idx == -1) return;
    _directMessages.removeAt(idx);
    notifyListeners();
    await _saveLocalCache();

    if (SupabaseService.instance.isConfigured) {
      try {
        final client = SupabaseService.instance.client;
        if (client != null) {
          await client
              .from('community_direct_messages')
              .delete()
              .eq('id', messageId)
              .eq('sender_handle', normMe);
        }
      } catch (e) {
        debugPrint('[CommunityService] Cloud DM unsend notice: $e');
      }
    }
  }

  /// Resolves a readable display name for a real Supabase handle from known
  /// community posts, or formats the handle cleanly without exposing an email domain.
  String displayNameForHandle(String handle) {
    final norm = normalizeHandle(handle);
    for (final p in _posts) {
      if (p.authorHandle == norm && p.authorName.trim().isNotEmpty) {
        return p.authorName.trim();
      }
      for (final c in p.comments) {
        if (normalizeHandle(c.authorHandle) == norm && c.authorName.trim().isNotEmpty) {
          return c.authorName.trim();
        }
      }
    }
    for (final m in _directMessages) {
      if (m.senderHandle == norm && m.senderName.trim().isNotEmpty) {
        return m.senderName.trim();
      }
    }
    if (norm.contains('@')) {
      final local = norm.split('@').first;
      if (local.isNotEmpty) return local;
    }
    return norm.isEmpty ? 'Scholar' : norm;
  }

  int get cooldownRemaining {
    if (_lastSentAt == null) return 0;
    final elapsed = DateTime.now().difference(_lastSentAt!).inSeconds;
    return (spamCooldownSeconds - elapsed).clamp(0, spamCooldownSeconds);
  }

  bool get isOnCooldown => cooldownRemaining > 0;

  static String normalizeHandle(String raw) {
    var clean = raw.trim().toLowerCase();
    if (clean.startsWith('@')) clean = clean.substring(1);
    if (clean.startsWith('user:')) clean = clean.substring(5);
    return clean.trim();
  }

  String _scopedCacheKey(String baseKey, String handle) {
    final norm = normalizeHandle(handle);
    if (norm.isEmpty) return baseKey;
    return '${baseKey}_$norm';
  }

  Future<void> init(String myHandle) async {
    final normalizedMe = normalizeHandle(myHandle);
    // If switching accounts on the same device, wipe previous account's memory &
    // Realtime channels before loading the new account's scoped cache!
    if (normalizedMe.isNotEmpty &&
        _activeAccountHandle.isNotEmpty &&
        _activeAccountHandle != normalizedMe) {
      _clearInMemoryAccountState();
      unsubscribeRealtime();
      _initialized = false;
    }
    if (normalizedMe.isNotEmpty) {
      _activeAccountHandle = normalizedMe;
    }
    if (!_initialized) {
      _initialized = true;
      await _loadLocalCache(accountHandle: _activeAccountHandle);
    }
    final synced = await refreshFromCloud(normalizedMe);
    if (synced) {
      _subscribeRealtime(normalizedMe);
      _subscribePresence(normalizedMe);
    }
  }

  /// Clears account-specific in-memory data and disconnects Realtime/Presence
  /// on sign-out so a subsequent account on the same device never sees stale DMs or follows.
  void clearSessionOnLogout() {
    cancelTimers();
    _clearInMemoryAccountState();
    _posts.clear();
    _activeAccountHandle = '';
    _initialized = false;
    _lastSentAt = null;
    notifyListeners();
  }

  void _clearInMemoryAccountState() {
    _directMessages.clear();
    _lastReadDmByPeer.clear();
    _following.clear();
    _followers.clear();
    _seenFollowerHandles.clear();
    _seenMentionIds.clear();
    _onlineHandles.clear();
  }

  Future<void> _loadLocalCache({String accountHandle = ''}) async {
    final scope = normalizeHandle(
      accountHandle.isNotEmpty ? accountHandle : _activeAccountHandle,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawPosts = prefs.getString(_postsCacheKey);
      if (rawPosts != null && rawPosts.isNotEmpty) {
        final decoded = jsonDecode(rawPosts);
        if (decoded is List) {
          _posts
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map>()
                  .map((m) => CommunityPost.fromJson(Map<String, dynamic>.from(m))),
            );
        }
      }
      final rawFollows =
          prefs.getStringList(_scopedCacheKey(_followsCacheKey, scope));
      if (rawFollows != null) {
        _following
          ..clear()
          ..addAll(rawFollows.map(normalizeHandle));
      }
      final rawSeenFollowers =
          prefs.getStringList(_scopedCacheKey(_seenFollowersCacheKey, scope));
      if (rawSeenFollowers != null) {
        _seenFollowerHandles
          ..clear()
          ..addAll(rawSeenFollowers.map(normalizeHandle));
      }
      final rawDms = prefs.getString(_scopedCacheKey(_dmsCacheKey, scope));
      if (rawDms != null && rawDms.isNotEmpty) {
        final decoded = jsonDecode(rawDms);
        if (decoded is List) {
          _directMessages
            ..clear()
            ..addAll(
              decoded
                  .whereType<Map>()
                  .map((m) => DirectMessage.fromJson(Map<String, dynamic>.from(m))),
            );
        }
      }
      final rawReads =
          prefs.getString(_scopedCacheKey(_dmReadCacheKey, scope));
      if (rawReads != null && rawReads.isNotEmpty) {
        final decoded = jsonDecode(rawReads);
        if (decoded is Map) {
          _lastReadDmByPeer.clear();
          decoded.forEach((k, v) {
            final dt = DateTime.tryParse(v.toString());
            if (dt != null) {
              _lastReadDmByPeer[normalizeHandle(k.toString())] = dt;
            }
          });
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveLocalCache() async {
    final scope = normalizeHandle(_activeAccountHandle);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _postsCacheKey,
        jsonEncode(_posts.take(60).map((p) => p.toJson()).toList()),
      );
      await prefs.setStringList(
        _scopedCacheKey(_followsCacheKey, scope),
        _following.toList(),
      );
      await prefs.setStringList(
        _scopedCacheKey(_seenFollowersCacheKey, scope),
        _seenFollowerHandles.toList(),
      );
      final tailDms = _directMessages.length > 200
          ? _directMessages.sublist(_directMessages.length - 200)
          : _directMessages;
      await prefs.setString(
        _scopedCacheKey(_dmsCacheKey, scope),
        jsonEncode(tailDms.map((m) => m.toJson()).toList()),
      );
      await prefs.setString(
        _scopedCacheKey(_dmReadCacheKey, scope),
        jsonEncode(
          _lastReadDmByPeer.map((k, v) => MapEntry(k, v.toIso8601String())),
        ),
      );
    } catch (_) {}
  }

  Future<bool> refreshFromCloud(String myHandle) async {
    if (!SupabaseService.instance.isConfigured) return false;
    _isLoading = true;
    notifyListeners();
    var succeeded = false;
    try {
      final client = SupabaseService.instance.client;
      if (client == null) return false;
      final postsRows = await client
          .from('community_posts')
          .select()
          .order('created_at', ascending: false)
          .limit(50);
      final commentsRows = await client
          .from('community_comments')
          .select()
          .order('created_at', ascending: true)
          .limit(200);
      final reactionsRows = await client.from('community_reactions').select().limit(500);
      final followsRows = await client.from('user_follows').select().limit(500);

      final commentsByPost = <String, List<CommunityComment>>{};
      for (final row in (commentsRows as List)) {
        final c = CommunityComment.fromJson(Map<String, dynamic>.from(row as Map));
        commentsByPost.putIfAbsent(c.postId, () => []).add(c);
      }

      final reactionsByPost = <String, Map<String, Set<String>>>{};
      for (final row in (reactionsRows as List)) {
        final map = Map<String, dynamic>.from(row as Map);
        final pid = (map['post_id'] ?? '').toString();
        final emoji = (map['emoji'] ?? '').toString();
        final user = normalizeHandle((map['user_handle'] ?? '').toString());
        if (pid.isNotEmpty && emoji.isNotEmpty && user.isNotEmpty) {
          reactionsByPost.putIfAbsent(pid, () => {});
          reactionsByPost[pid]!.putIfAbsent(emoji, () => <String>{}).add(user);
        }
      }

      final loadedPosts = <CommunityPost>[];
      // Preserve any locally pending/failed comments per post during cloud refreshes
      final existingById = {for (final p in _posts) p.id: p};
      for (final row in (postsRows as List)) {
        final base = CommunityPost.fromJson(Map<String, dynamic>.from(row as Map));
        final cloudComments = (commentsByPost[base.id] ?? const <CommunityComment>[])
            .map((c) => c.copyWith(deliveryStatus: MessageDeliveryStatus.sent))
            .toList();
        final cloudCommentIds = cloudComments.map((c) => c.id).toSet();
        final localPendingComments = (existingById[base.id]?.comments ?? const <CommunityComment>[])
            .where(
              (c) =>
                  c.deliveryStatus != MessageDeliveryStatus.sent &&
                  !cloudCommentIds.contains(c.id),
            )
            .toList();
        loadedPosts.add(
          base.copyWith(
            comments: [...cloudComments, ...localPendingComments],
            reactionsByEmoji: reactionsByPost[base.id] ?? const {},
            deliveryStatus: MessageDeliveryStatus.sent,
          ),
        );
      }

      final normMe = normalizeHandle(myHandle);
      final newFollowing = <String>{};
      final newFollowers = <String>{};
      for (final row in (followsRows as List)) {
        final map = Map<String, dynamic>.from(row as Map);
        final f = normalizeHandle((map['follower_handle'] ?? '').toString());
        final t = normalizeHandle((map['target_handle'] ?? '').toString());
        if (f == normMe && t.isNotEmpty) newFollowing.add(t);
        if (t == normMe && f.isNotEmpty) newFollowers.add(f);
      }

      final previousIds = _posts.map((p) => p.id).toSet();
      final hadInitialPosts = _posts.isNotEmpty;

      // Preserve any locally pending/failed optimistic posts not yet in cloud
      final loadedIds = loadedPosts.map((p) => p.id).toSet();
      final pendingLocalPosts = _posts
          .where(
            (p) =>
                p.deliveryStatus != MessageDeliveryStatus.sent &&
                !loadedIds.contains(p.id),
          )
          .toList();

      _posts
        ..clear()
        ..addAll(pendingLocalPosts)
        ..addAll(loadedPosts);
      _following
        ..clear()
        ..addAll(newFollowing);
      _followers
        ..clear()
        ..addAll(newFollowers);

      // Notify the user when a real scholar follows them (if not yet seen & not yet mutual)
      if (normMe.isNotEmpty) {
        for (final follower in newFollowers) {
          if (follower != normMe && !_seenFollowerHandles.contains(follower)) {
            _seenFollowerHandles.add(follower);
            if (!newFollowing.contains(follower)) {
              onNewFollowerReceived?.call(follower, displayNameForHandle(follower));
            }
          }
        }
      }
      onMutualsChanged?.call(mutualHandles);

      // Trigger live mention notification for newly arrived posts mentioning me
      if (hadInitialPosts && normMe.isNotEmpty && onMentionReceived != null) {
        for (final p in loadedPosts) {
          if (!previousIds.contains(p.id) &&
              p.authorHandle != normMe &&
              !_seenMentionIds.contains(p.id) &&
              extractMentions(p.content).contains(normMe)) {
            _seenMentionIds.add(p.id);
            onMentionReceived?.call(p.authorName, p.content);
          }
        }
      }
      // Optional Supabase private direct messages sync (preserves local pending/failed DMs)
      if (normMe.isNotEmpty) {
        try {
          final dmRows = await client
              .from('community_direct_messages')
              .select()
              .or('sender_handle.eq.$normMe,recipient_handle.eq.$normMe')
              .order('created_at', ascending: true)
              .limit(200);
          final cloudDms = (dmRows as List)
              .whereType<Map>()
              .map(
                (r) => DirectMessage.fromJson(Map<String, dynamic>.from(r))
                    .copyWith(deliveryStatus: MessageDeliveryStatus.sent),
              )
              .toList();
          final cloudIds = cloudDms.map((m) => m.id).toSet();
          final localUnsent = _directMessages
              .where(
                (m) =>
                    m.deliveryStatus != MessageDeliveryStatus.sent &&
                    !cloudIds.contains(m.id),
              )
              .toList();
          if (cloudDms.isNotEmpty || localUnsent.isNotEmpty) {
            final byId = <String, DirectMessage>{
              for (final m in cloudDms) m.id: m,
              for (final m in localUnsent) m.id: m,
            };
            _directMessages
              ..clear()
              ..addAll(byId.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt)));
          }
        } catch (dmErr) {
          debugPrint('[CommunityService] Cloud DM refresh notice: $dmErr');
        }
      }

      await _saveLocalCache();
      succeeded = true;
    } catch (e) {
      debugPrint('[CommunityService] Cloud refresh fallback: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return succeeded;
  }

  void _subscribeRealtime(String myHandle) {
    if (!enableRealtime || !SupabaseService.instance.isConfigured) return;
    if (_channel != null) return;
    try {
      final client = SupabaseService.instance.client;
      if (client == null) return;
      _channel = client
          .channel('public:quixoria_community_live')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'community_posts',
            callback: (_) => refreshFromCloud(myHandle),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'community_comments',
            callback: (_) => refreshFromCloud(myHandle),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'community_reactions',
            callback: (_) => refreshFromCloud(myHandle),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'user_follows',
            callback: (_) => refreshFromCloud(myHandle),
          )
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'community_direct_messages',
            callback: (_) => refreshFromCloud(myHandle),
          )
          .subscribe();
    } catch (e) {
      debugPrint('[CommunityService] Realtime subscribe notice: $e');
    }
  }

  void _subscribePresence(String myHandle) {
    final normMe = normalizeHandle(myHandle);
    if (!enableRealtime || !SupabaseService.instance.isConfigured || normMe.isEmpty) {
      return;
    }
    if (_presenceChannel != null) return;
    try {
      final client = SupabaseService.instance.client;
      if (client == null) return;
      final ch = client.channel(
        'presence:quixoria_online_scholars',
        opts: RealtimeChannelConfig(key: normMe),
      );
      ch
          .onPresenceSync((_) => _syncOnlinePresenceState())
          .onPresenceJoin((_) => _syncOnlinePresenceState())
          .onPresenceLeave((_) => _syncOnlinePresenceState())
          .subscribe((status, [error]) {
        if (status == RealtimeSubscribeStatus.subscribed) {
          unawaited(
            ch.track({
              'handle': normMe,
              'online_at': DateTime.now().toUtc().toIso8601String(),
            }),
          );
        }
      });
      _presenceChannel = ch;
    } catch (e) {
      debugPrint('[CommunityService] Presence subscribe notice: $e');
    }
  }

  void _syncOnlinePresenceState() {
    final ch = _presenceChannel;
    if (ch == null) return;
    try {
      final nextOnline = <String>{};
      for (final entry in ch.presenceState()) {
        if (entry.presences.isEmpty) continue;
        final keyHandle = normalizeHandle(entry.key);
        if (keyHandle.isNotEmpty) nextOnline.add(keyHandle);
        for (final p in entry.presences) {
          final payloadHandle = normalizeHandle((p.payload['handle'] ?? '').toString());
          if (payloadHandle.isNotEmpty) nextOnline.add(payloadHandle);
        }
      }
      if (!setEquals(_onlineHandles, nextOnline)) {
        _onlineHandles
          ..clear()
          ..addAll(nextOnline);
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Marks the active user offline in Presence when the app is backgrounded.
  void pausePresence() {
    final ch = _presenceChannel;
    if (ch == null) return;
    try {
      unawaited(ch.untrack());
    } catch (_) {}
  }

  /// Re-tracks the active user online in Presence when returning to foreground.
  void resumePresence(String myHandle) {
    final normMe = normalizeHandle(myHandle);
    if (!enableRealtime || !SupabaseService.instance.isConfigured || normMe.isEmpty) {
      return;
    }
    if (_presenceChannel == null) {
      _subscribePresence(normMe);
      return;
    }
    try {
      unawaited(
        _presenceChannel!.track({
          'handle': normMe,
          'online_at': DateTime.now().toUtc().toIso8601String(),
        }),
      );
    } catch (_) {}
  }

  void _startCooldown() {
    _lastSentAt = DateTime.now();
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (cooldownRemaining <= 0) {
        timer.cancel();
      }
      notifyListeners();
    });
    notifyListeners();
  }

  /// Sends a live post to the Community Feed with optimistic `sending` -> `sent` /
  /// `failed` delivery tracking. Returns a validation/cooldown error string if
  /// blocked before sending, or null once queued.
  Future<String?> sendPost({
    required String authorHandle,
    required String authorName,
    required String authorTitle,
    required String content,
    String? bookTag,
    String authorAvatarIconId = 'don_quixote',
    String authorFrameId = 'frame_parchment',
    String authorBannerId = 'banner_classic',
    int authorStreak = 1,
    int authorXp = 0,
    int authorAchievements = 0,
    int authorBooks = 0,
    bool isOnline = true,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return 'Write something first.';
    if (isOnCooldown) {
      return 'Slow down! Wait ${cooldownRemaining}s before sending again.';
    }

    final post = CommunityPost(
      id: 'post_${DateTime.now().microsecondsSinceEpoch}',
      authorHandle: normalizeHandle(authorHandle),
      authorName: authorName.trim().isEmpty ? 'Scholar' : authorName.trim(),
      authorTitle: authorTitle,
      content: trimmed,
      bookTag: bookTag,
      createdAt: DateTime.now(),
      authorAvatarIconId: authorAvatarIconId,
      authorFrameId: authorFrameId,
      authorBannerId: authorBannerId,
      authorStreak: authorStreak,
      authorXp: authorXp,
      authorAchievements: authorAchievements,
      authorBooks: authorBooks,
      deliveryStatus:
          isOnline ? MessageDeliveryStatus.sending : MessageDeliveryStatus.failed,
    );

    _posts.insert(0, post);
    if (isOnline) {
      _startCooldown();
    } else {
      notifyListeners();
    }
    await _saveLocalCache();

    if (!isOnline) {
      return null;
    }

    await _deliverPost(post.id);
    return null;
  }

  Future<void> _deliverPost(String postId) async {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    final post = _posts[idx];

    if (SupabaseService.instance.isConfigured) {
      try {
        final client = SupabaseService.instance.client;
        if (client == null) {
          _updatePostStatus(postId, MessageDeliveryStatus.failed);
          return;
        }
        final basePayload = {
          'id': post.id,
          'author_handle': post.authorHandle,
          'author_name': post.authorName,
          'author_title': post.authorTitle,
          'content': post.content,
          'book_tag': post.bookTag,
          'created_at': post.createdAt.toIso8601String(),
        };
        try {
          await client.from('community_posts').insert({
            ...basePayload,
            'author_avatar_icon_id': post.authorAvatarIconId,
            'author_frame_id': post.authorFrameId,
            'author_banner_id': post.authorBannerId,
            'author_streak': post.authorStreak,
            'author_xp': post.authorXp,
            'author_achievements': post.authorAchievements,
            'author_books': post.authorBooks,
          }).timeout(const Duration(seconds: 10));
        } catch (_) {
          // Fallback for older DB schema without cosmetic columns
          await client
              .from('community_posts')
              .insert(basePayload)
              .timeout(const Duration(seconds: 10));
        }
        _updatePostStatus(postId, MessageDeliveryStatus.sent);
      } catch (e) {
        debugPrint('[CommunityService] Cloud post insert notice: $e');
        _updatePostStatus(postId, MessageDeliveryStatus.failed);
      }
    } else {
      _updatePostStatus(postId, MessageDeliveryStatus.sent);
    }
  }

  void _updatePostStatus(String postId, MessageDeliveryStatus status) {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    _posts[idx] = _posts[idx].copyWith(deliveryStatus: status);
    notifyListeners();
    unawaited(_saveLocalCache());
  }

  /// Retries delivering a previously failed Community Feed post.
  Future<void> retryPost(String postId, {required bool isOnline}) async {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    if (!isOnline) {
      _updatePostStatus(postId, MessageDeliveryStatus.failed);
      return;
    }
    _updatePostStatus(postId, MessageDeliveryStatus.sending);
    await _deliverPost(postId);
  }

  /// Adds a live comment to a post with optimistic `sending` -> `sent` / `failed`
  /// delivery tracking and 5-second anti-spam cooldown.
  Future<String?> addComment({
    required String postId,
    required String authorHandle,
    required String authorName,
    required String content,
    bool isOnline = true,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return 'Write a comment first.';
    if (isOnCooldown) {
      return 'Wait ${cooldownRemaining}s before commenting again.';
    }

    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return 'Post not found.';

    final comment = CommunityComment(
      id: 'cmt_${DateTime.now().microsecondsSinceEpoch}',
      postId: postId,
      authorHandle: normalizeHandle(authorHandle),
      authorName: authorName.trim().isEmpty ? 'Scholar' : authorName.trim(),
      content: trimmed,
      createdAt: DateTime.now(),
      deliveryStatus:
          isOnline ? MessageDeliveryStatus.sending : MessageDeliveryStatus.failed,
    );

    final updatedComments = [..._posts[idx].comments, comment];
    _posts[idx] = _posts[idx].copyWith(comments: updatedComments);
    if (isOnline) {
      _startCooldown();
    } else {
      notifyListeners();
    }
    await _saveLocalCache();

    if (!isOnline) {
      return null;
    }

    await _deliverComment(postId: postId, commentId: comment.id);
    return null;
  }

  Future<void> _deliverComment({
    required String postId,
    required String commentId,
  }) async {
    final postIdx = _posts.indexWhere((p) => p.id == postId);
    if (postIdx == -1) return;
    final commentIdx = _posts[postIdx].comments.indexWhere((c) => c.id == commentId);
    if (commentIdx == -1) return;
    final comment = _posts[postIdx].comments[commentIdx];

    if (SupabaseService.instance.isConfigured) {
      try {
        final client = SupabaseService.instance.client;
        if (client == null) {
          _updateCommentStatus(postId, commentId, MessageDeliveryStatus.failed);
          return;
        }
        await client
            .from('community_comments')
            .insert(comment.toCloudJson())
            .timeout(const Duration(seconds: 10));
        _updateCommentStatus(postId, commentId, MessageDeliveryStatus.sent);
      } catch (e) {
        debugPrint('[CommunityService] Cloud comment notice: $e');
        _updateCommentStatus(postId, commentId, MessageDeliveryStatus.failed);
      }
    } else {
      _updateCommentStatus(postId, commentId, MessageDeliveryStatus.sent);
    }
  }

  void _updateCommentStatus(
    String postId,
    String commentId,
    MessageDeliveryStatus status,
  ) {
    final postIdx = _posts.indexWhere((p) => p.id == postId);
    if (postIdx == -1) return;
    final comments = List<CommunityComment>.from(_posts[postIdx].comments);
    final cIdx = comments.indexWhere((c) => c.id == commentId);
    if (cIdx == -1) return;
    comments[cIdx] = comments[cIdx].copyWith(deliveryStatus: status);
    _posts[postIdx] = _posts[postIdx].copyWith(comments: comments);
    notifyListeners();
    unawaited(_saveLocalCache());
  }

  /// Retries sending a previously failed comment on [postId].
  Future<void> retryComment({
    required String postId,
    required String commentId,
    required bool isOnline,
  }) async {
    if (!isOnline) {
      _updateCommentStatus(postId, commentId, MessageDeliveryStatus.failed);
      return;
    }
    _updateCommentStatus(postId, commentId, MessageDeliveryStatus.sending);
    await _deliverComment(postId: postId, commentId: commentId);
  }

  /// Unsends (removes) a comment authored by [authorHandle] from [postId].
  Future<void> deleteComment({
    required String postId,
    required String commentId,
    required String authorHandle,
  }) async {
    final normMe = normalizeHandle(authorHandle);
    final postIdx = _posts.indexWhere((p) => p.id == postId);
    if (postIdx == -1) return;
    final comments = List<CommunityComment>.from(_posts[postIdx].comments);
    final cIdx = comments.indexWhere(
      (c) => c.id == commentId && normalizeHandle(c.authorHandle) == normMe,
    );
    if (cIdx == -1) return;
    comments.removeAt(cIdx);
    _posts[postIdx] = _posts[postIdx].copyWith(comments: comments);
    notifyListeners();
    await _saveLocalCache();

    if (SupabaseService.instance.isConfigured) {
      try {
        final client = SupabaseService.instance.client;
        if (client != null) {
          await client
              .from('community_comments')
              .delete()
              .eq('id', commentId)
              .eq('author_handle', normMe);
        }
      } catch (e) {
        debugPrint('[CommunityService] Cloud comment unsend notice: $e');
      }
    }
  }

  /// Toggles an emoji reaction on a post live.
  Future<void> toggleReaction({
    required String postId,
    required String userHandle,
    required String emoji,
  }) async {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx == -1) return;
    final normUser = normalizeHandle(userHandle);
    final currentMap = <String, Set<String>>{};
    _posts[idx].reactionsByEmoji.forEach((k, v) => currentMap[k] = Set<String>.from(v));

    final set = currentMap.putIfAbsent(emoji, () => <String>{});
    final removing = set.contains(normUser);
    if (removing) {
      set.remove(normUser);
    } else {
      set.add(normUser);
    }

    _posts[idx] = _posts[idx].copyWith(reactionsByEmoji: currentMap);
    notifyListeners();
    await _saveLocalCache();

    if (SupabaseService.instance.isConfigured) {
      try {
        final client = SupabaseService.instance.client;
        if (client == null) return;
        if (removing) {
          await client
              .from('community_reactions')
              .delete()
              .eq('post_id', postId)
              .eq('user_handle', normUser)
              .eq('emoji', emoji);
        } else {
          await client.from('community_reactions').upsert({
            'post_id': postId,
            'user_handle': normUser,
            'emoji': emoji,
          });
        }
      } catch (e) {
        debugPrint('[CommunityService] Cloud reaction notice: $e');
      }
    }
  }

  bool isFollowing(String handle) => _following.contains(normalizeHandle(handle));

  /// Follows or unfollows a user by username or email.
  Future<String?> toggleFollow({
    required String myHandle,
    required String targetInput,
  }) async {
    final normMe = normalizeHandle(myHandle);
    final normTarget = normalizeHandle(targetInput);
    if (normTarget.isEmpty) return 'Enter a username or email.';
    if (normTarget == normMe) return 'You cannot follow yourself.';

    final alreadyFollowing = _following.contains(normTarget);
    if (alreadyFollowing) {
      _following.remove(normTarget);
    } else {
      _following.add(normTarget);
    }
    onMutualsChanged?.call(mutualHandles);
    notifyListeners();
    await _saveLocalCache();

    if (SupabaseService.instance.isConfigured) {
      try {
        final client = SupabaseService.instance.client;
        if (client == null) return null;
        if (alreadyFollowing) {
          await client
              .from('user_follows')
              .delete()
              .eq('follower_handle', normMe)
              .eq('target_handle', normTarget);
        } else {
          await client.from('user_follows').upsert({
            'follower_handle': normMe,
            'target_handle': normTarget,
          });
        }
      } catch (e) {
        debugPrint('[CommunityService] Cloud follow notice: $e');
      }
    }
    return null;
  }

  /// Soft-deletes / unsends a post authored by the current user.
  /// Failed unsent posts are removed cleanly; sent posts show `"<Name> deleted a message"`.
  Future<void> deletePost({
    required String postId,
    required String authorHandle,
  }) async {
    final normMe = normalizeHandle(authorHandle);
    final idx = _posts.indexWhere((p) => p.id == postId && p.authorHandle == normMe);
    if (idx == -1) return;
    final original = _posts[idx];

    if (original.deliveryStatus == MessageDeliveryStatus.failed) {
      _posts.removeAt(idx);
      notifyListeners();
      await _saveLocalCache();
      return;
    }

    final tombstone = '${original.authorName} deleted a message';
    _posts[idx] = CommunityPost(
      id: original.id,
      authorHandle: original.authorHandle,
      authorName: original.authorName,
      authorTitle: 'deleted',
      content: tombstone,
      bookTag: null,
      createdAt: original.createdAt,
      comments: const [],
      reactionsByEmoji: const {},
    );
    notifyListeners();
    await _saveLocalCache();

    if (SupabaseService.instance.isConfigured) {
      try {
        final client = SupabaseService.instance.client;
        if (client != null) {
          await client
              .from('community_posts')
              .update({
                'content': tombstone,
                'author_title': 'deleted',
                'book_tag': null,
              })
              .eq('id', postId)
              .eq('author_handle', normMe);
        }
      } catch (e) {
        debugPrint('[CommunityService] Cloud delete post notice: $e');
      }
    }
  }

  /// Unsubscribes from Realtime & Presence WebSocket channels cleanly.
  void unsubscribeRealtime() {
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      try {
        SupabaseService.instance.client?.removeChannel(ch);
      } catch (_) {}
    }
    final presence = _presenceChannel;
    _presenceChannel = null;
    if (presence != null) {
      try {
        unawaited(presence.untrack());
        SupabaseService.instance.client?.removeChannel(presence);
      } catch (_) {}
    }
  }

  /// Cancels any active cooldown timer & realtime channel cleanly.
  void cancelTimers() {
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
    unsubscribeRealtime();
  }

  /// Clears only the anti-spam cooldown window between test fixtures.
  @visibleForTesting
  void clearCooldownForTest() {
    _lastSentAt = null;
    _cooldownTimer?.cancel();
    _cooldownTimer = null;
  }

  /// Clears in-memory state cleanly between automated tests.
  @visibleForTesting
  void resetForTest() {
    cancelTimers();
    _posts.clear();
    _directMessages.clear();
    _lastReadDmByPeer.clear();
    _following.clear();
    _followers.clear();
    _seenFollowerHandles.clear();
    _seenMentionIds.clear();
    _onlineHandles.clear();
    _activeAccountHandle = '';
    _lastSentAt = null;
    _isLoading = false;
    _initialized = false;
    onMentionReceived = null;
    onNewFollowerReceived = null;
    onMutualsChanged = null;
    notifyListeners();
  }
}
