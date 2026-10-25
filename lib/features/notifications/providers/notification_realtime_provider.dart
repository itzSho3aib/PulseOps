import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/notifications_provider.dart';

/// Connects the signed-in client to the backend notification channel and
/// keeps the in-app notification centre in sync with real server events.
///
/// The connection is best-effort: reconnects use a small exponential backoff.
class NotificationRealtimeService {
  NotificationRealtimeService(this._ref);

  final Ref _ref;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  Timer? _pingTimer;
  Timer? _syncTimer;
  bool _shouldRun = false;
  bool _connecting = false;
  bool _syncing = false;
  int _attempt = 0;
  String? _token;

  Future<void> start() async {
    final token = await ApiClient().getToken();
    if (token == null || token.isEmpty) return;

    if (_shouldRun && _token == token && _channel != null) return;

    _shouldRun = true;
    _token = token;

    await _ref.read(notificationsProvider.notifier).loadFromBackend();
    _startSyncTimer();
    await _connect();
  }

  /// WebSocket is the primary transport. This periodic sync covers browsers and
  /// networks that close long-lived sockets, and recovers events missed while
  /// the app was suspended.
  void _startSyncTimer() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      unawaited(_syncNotifications());
    });
  }

  Future<void> _syncNotifications() async {
    if (!_shouldRun || _syncing) return;
    _syncing = true;
    try {
      await _ref
          .read(notificationsProvider.notifier)
          .loadFromBackend(notifyNew: true);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _connect() async {
    final token = _token;
    if (!_shouldRun || token == null || _connecting) return;
    _connecting = true;

    try {
      _reconnectTimer?.cancel();
      await _subscription?.cancel();
      await _channel?.sink.close();

      final channel = WebSocketChannel.connect(
        Uri.parse(ApiEndpoints.websocketUrl(token)),
      );
      _channel = channel;

      await channel.ready.timeout(const Duration(seconds: 10));

      _attempt = 0;
      _subscription = channel.stream.listen(
        _handleMessage,
        onError: (Object error) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: true,
      );

      _pingTimer?.cancel();
      _pingTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        try {
          _channel?.sink.add('ping');
        } catch (_) {}
      });
    } catch (error) {
      debugPrint('PulseOps realtime notifications unavailable: $error');
      _scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  void _handleMessage(dynamic message) {
    if (message is! String) return;
    try {
      final decoded = jsonDecode(message);
      if (decoded is! Map) return;
      if (decoded['type'] != 'notification.created') return;
      final data = decoded['data'];
      if (data is Map) {
        _ref
            .read(notificationsProvider.notifier)
            .addFromBackend(Map<String, dynamic>.from(data));
      }
    } catch (_) {}
  }

  void _scheduleReconnect() {
    if (!_shouldRun) return;
    _attempt++;
    _pingTimer?.cancel();
    _reconnectTimer?.cancel();

    final delaySeconds = (_attempt * 5).clamp(5, 60);
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      _connect();
    });
  }

  Future<void> stop() async {
    _shouldRun = false;
    _reconnectTimer?.cancel();
    _pingTimer?.cancel();
    _syncTimer?.cancel();
    await _subscription?.cancel();
    _subscription = null;
    await _channel?.sink.close();
    _channel = null;
  }
}

/// Kept alive by `PulseOpsApp`; reacts to authentication changes.
final notificationRealtimeProvider = Provider<NotificationRealtimeService>((
  ref,
) {
  final service = NotificationRealtimeService(ref);
  ref.onDispose(service.stop);

  ref.listen<AuthState>(authProvider, (previous, next) {
    if (next.isAuthenticated) {
      unawaited(service.start());
    } else {
      unawaited(service.stop());
      ref.read(notificationsProvider.notifier).clear();
    }
  }, fireImmediately: true);

  return service;
});
