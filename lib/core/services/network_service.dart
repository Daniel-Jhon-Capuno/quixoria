import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'web_network_stub.dart'
    if (dart.library.html) 'web_network_web.dart' as web_net;

/// Real-time connection strength classification for Quixoria.
enum NetworkQuality {
  /// Fast, healthy Wi-Fi or mobile data connection.
  strong,

  /// Connected, but latency is high or signal is fluctuating / unstable.
  slow,

  /// No reachable internet connection.
  offline,
}

/// Immutable snapshot emitted on every meaningful connectivity/signal update.
class NetworkStatusSnapshot {
  final NetworkQuality quality;
  final int? latencyMs;
  final int consecutiveSlowCount;
  final bool shouldEscalateSlowPopup;

  const NetworkStatusSnapshot({
    required this.quality,
    this.latencyMs,
    this.consecutiveSlowCount = 0,
    this.shouldEscalateSlowPopup = false,
  });

  bool get isOnline => quality != NetworkQuality.offline;
  bool get isStrong => quality == NetworkQuality.strong;
  bool get isSlow => quality == NetworkQuality.slow;
  bool get isOffline => quality == NetworkQuality.offline;
}

/// Real-time Network Monitoring Service for Quixoria.
/// Actively measures both reachability and round-trip latency (RTT) to distinguish
/// between Strong Wi-Fi/Data, Slow/Unstable Signal, and Offline states.
/// Fully CORS-compliant for Web and native platforms (Android/iOS/Desktop).
class NetworkMonitorService {
  NetworkMonitorService._();
  static final NetworkMonitorService instance = NetworkMonitorService._();

  /// Round-trip latency above this threshold (ms) is classified as slow/weak.
  static const int slowLatencyThresholdMs = 1400;

  /// Severe round-trip latency (ms) that immediately escalates to the slow-internet popup.
  static const int severeLatencyThresholdMs = 2600;

  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  final StreamController<NetworkQuality> _qualityController =
      StreamController<NetworkQuality>.broadcast();
  final StreamController<NetworkStatusSnapshot> _snapshotController =
      StreamController<NetworkStatusSnapshot>.broadcast();

  Stream<bool> get onConnectivityChanged => _controller.stream;
  Stream<NetworkQuality> get onQualityChanged => _qualityController.stream;
  Stream<NetworkStatusSnapshot> get onStatusChanged =>
      _snapshotController.stream;

  bool _isOnline = true;
  bool get isOnline => _isOnline;

  NetworkQuality _quality = NetworkQuality.strong;
  NetworkQuality get quality => _quality;

  int? _lastLatencyMs;
  int? get lastLatencyMs => _lastLatencyMs;

  int _consecutiveSlowCount = 0;
  int get consecutiveSlowCount => _consecutiveSlowCount;

  bool _shouldEscalateSlowPopup = false;
  bool get shouldEscalateSlowPopup => _shouldEscalateSlowPopup;

  NetworkStatusSnapshot get currentSnapshot => NetworkStatusSnapshot(
        quality: _quality,
        latencyMs: _lastLatencyMs,
        consecutiveSlowCount: _consecutiveSlowCount,
        shouldEscalateSlowPopup: _shouldEscalateSlowPopup,
      );

  Timer? _pollingTimer;
  StreamSubscription<bool>? _webSubscription;
  bool _isChecking = false;
  bool? _manualOverride;
  NetworkQuality? _qualityOverride;
  int _consecutiveFailures = 0;

  /// Start real-time background connectivity & signal strength polling.
  void startMonitoring({Duration interval = const Duration(seconds: 6)}) {
    _pollingTimer?.cancel();
    _webSubscription?.cancel();

    // On Web, hook into native browser online/offline window events for instant reaction
    final webStream = web_net.getWebConnectivityStream();
    if (webStream != null) {
      _webSubscription = webStream.listen((online) {
        if (!online) {
          _consecutiveFailures = 2;
          _consecutiveSlowCount = 0;
          _updateQuality(NetworkQuality.offline, latencyMs: null);
        } else {
          _consecutiveFailures = 0;
          checkConnectionQuality();
        }
      });
    }

    checkConnectionQuality();
    _pollingTimer = Timer.periodic(interval, (_) => checkConnectionQuality());
  }

  void stopMonitoring() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _webSubscription?.cancel();
    _webSubscription = null;
  }

  /// Manually override online/offline state (preserved for backward compatibility & tests).
  void setOverride(bool? override) {
    _manualOverride = override;
    if (override != null) {
      _qualityOverride = override ? NetworkQuality.strong : NetworkQuality.offline;
      _consecutiveFailures = override ? 0 : 2;
      _consecutiveSlowCount = 0;
      _updateQuality(
        _qualityOverride!,
        latencyMs: override ? 80 : null,
        escalateSlow: false,
      );
    } else {
      _qualityOverride = null;
      checkConnectionQuality();
    }
  }

  /// Manually override detailed signal quality (used in tests and simulation).
  void setQualityOverride(
    NetworkQuality? override, {
    int? latencyMs,
    bool escalateSlow = false,
  }) {
    _qualityOverride = override;
    if (override == null) {
      _manualOverride = null;
      _consecutiveSlowCount = 0;
      _shouldEscalateSlowPopup = false;
      checkConnectionQuality();
      return;
    }
    _manualOverride = override != NetworkQuality.offline;
    _consecutiveFailures = override == NetworkQuality.offline ? 2 : 0;
    if (override == NetworkQuality.slow) {
      _consecutiveSlowCount = escalateSlow ? 2 : (_consecutiveSlowCount + 1);
    } else {
      _consecutiveSlowCount = 0;
    }
    _updateQuality(
      override,
      latencyMs: latencyMs ??
          (override == NetworkQuality.strong
              ? 85
              : (override == NetworkQuality.slow ? 2100 : null)),
      escalateSlow: escalateSlow || _consecutiveSlowCount >= 2,
      forceEmit: true,
    );
  }

  /// Checks whether the device has reachable internet (backward-compatible bool API).
  /// Pass [strict] = true before transactions so a single failed probe immediately
  /// reports offline instead of waiting for 2 background polling strikes.
  Future<bool> checkConnection({bool strict = false}) async {
    final q = await checkConnectionQuality(strict: strict);
    return q != NetworkQuality.offline;
  }

  /// Checks connectivity AND signal speed (RTT) in real time.
  /// Returns [NetworkQuality.strong], [NetworkQuality.slow], or [NetworkQuality.offline].
  Future<NetworkQuality> checkConnectionQuality({bool strict = false}) async {
    if (_qualityOverride != null) {
      final q = _qualityOverride!;
      if (q == NetworkQuality.slow) {
        _consecutiveSlowCount = _consecutiveSlowCount < 1 ? 1 : _consecutiveSlowCount;
      }
      _updateQuality(
        q,
        latencyMs: _lastLatencyMs,
        escalateSlow: _shouldEscalateSlowPopup,
      );
      return q;
    }
    if (_manualOverride != null) {
      final q = _manualOverride! ? NetworkQuality.strong : NetworkQuality.offline;
      _updateQuality(q, latencyMs: _manualOverride! ? 80 : null);
      return q;
    }

    // In web browsers, navigator.onLine provides an immediate offline check
    if (kIsWeb && !web_net.getWebNavigatorOnline()) {
      _consecutiveFailures = 2;
      _consecutiveSlowCount = 0;
      _updateQuality(NetworkQuality.offline, latencyMs: null);
      return NetworkQuality.offline;
    }

    if (_isChecking && !strict) return _quality;
    _isChecking = true;

    bool primarySucceeded = false;
    bool fallbackSucceeded = false;
    int? measuredMs;
    final sw = Stopwatch()..start();

    try {
      // Primary probe: Google Public DNS JSON endpoint (CORS-compliant)
      final response = await http
          .get(
            Uri.parse('https://dns.google/resolve?name=google.com'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(const Duration(milliseconds: 3800));

      sw.stop();
      if (response.statusCode == 200) {
        primarySucceeded = true;
        measuredMs = sw.elapsedMilliseconds;
      }
    } catch (_) {
      sw.stop();
      // Secondary fallback: Cloudflare DNS or Google 204 endpoint
      final swFallback = Stopwatch()..start();
      try {
        final fallback = await http
            .get(
              Uri.parse(kIsWeb
                  ? 'https://cloudflare-dns.com/dns-query?name=cloudflare.com&type=A'
                  : 'https://www.google.com/generate_204'),
              headers: {'Accept': 'application/dns-json'},
            )
            .timeout(const Duration(milliseconds: 3500));
        swFallback.stop();
        if (fallback.statusCode == 200 || fallback.statusCode == 204) {
          fallbackSucceeded = true;
          measuredMs = sw.elapsedMilliseconds + swFallback.elapsedMilliseconds;
        }
      } catch (_) {
        swFallback.stop();
      }
    } finally {
      _isChecking = false;
    }

    if (primarySucceeded) {
      _consecutiveFailures = 0;
      final ms = measuredMs ?? 0;
      if (ms >= slowLatencyThresholdMs) {
        _consecutiveSlowCount += 1;
        final escalate =
            _consecutiveSlowCount >= 2 || ms >= severeLatencyThresholdMs;
        _updateQuality(
          NetworkQuality.slow,
          latencyMs: ms,
          escalateSlow: escalate,
          forceEmit: escalate,
        );
        return NetworkQuality.slow;
      } else {
        _consecutiveSlowCount = 0;
        _updateQuality(
          NetworkQuality.strong,
          latencyMs: ms,
          escalateSlow: false,
        );
        return NetworkQuality.strong;
      }
    }

    if (fallbackSucceeded) {
      // Primary timed out/failed but fallback succeeded -> unstable / slow signal
      _consecutiveFailures = 0;
      _consecutiveSlowCount += 1;
      final ms = measuredMs ?? slowLatencyThresholdMs;
      final escalate =
          _consecutiveSlowCount >= 2 || ms >= severeLatencyThresholdMs;
      _updateQuality(
        NetworkQuality.slow,
        latencyMs: ms,
        escalateSlow: escalate,
        forceEmit: escalate,
      );
      return NetworkQuality.slow;
    }

    // Both probes failed
    if (strict) {
      _consecutiveFailures = 2;
      _consecutiveSlowCount = 0;
      _updateQuality(NetworkQuality.offline, latencyMs: null);
      return NetworkQuality.offline;
    }

    _consecutiveFailures += 1;
    if (_consecutiveFailures == 1) {
      // 1st drop indicates unstable/weak signal -> show weak Wi-Fi indicator first
      _consecutiveSlowCount += 1;
      final escalate = _consecutiveSlowCount >= 2;
      _updateQuality(
        NetworkQuality.slow,
        latencyMs: measuredMs,
        escalateSlow: escalate,
        forceEmit: true,
      );
      return NetworkQuality.slow;
    }

    // 2+ consecutive failures -> definitively offline
    _consecutiveSlowCount = 0;
    _updateQuality(NetworkQuality.offline, latencyMs: null);
    return NetworkQuality.offline;
  }

  void _updateQuality(
    NetworkQuality newQuality, {
    int? latencyMs,
    bool escalateSlow = false,
    bool forceEmit = false,
  }) {
    final prevQuality = _quality;
    final prevOnline = _isOnline;
    final prevEscalate = _shouldEscalateSlowPopup;

    _quality = newQuality;
    _lastLatencyMs = latencyMs;
    _isOnline = newQuality != NetworkQuality.offline;
    _shouldEscalateSlowPopup =
        newQuality == NetworkQuality.slow && escalateSlow;

    if (prevOnline != _isOnline) {
      _controller.add(_isOnline);
      if (kDebugMode) {
        debugPrint(
          '[NetworkMonitorService] Real-time connectivity changed: isOnline=$_isOnline',
        );
      }
    }

    if (prevQuality != _quality ||
        prevEscalate != _shouldEscalateSlowPopup ||
        forceEmit) {
      _qualityController.add(_quality);
      _snapshotController.add(currentSnapshot);
      if (kDebugMode) {
        debugPrint(
          '[NetworkMonitorService] Signal quality=$_quality latency=${latencyMs ?? '-'}ms slowCount=$_consecutiveSlowCount escalate=$_shouldEscalateSlowPopup',
        );
      }
    }
  }
}
