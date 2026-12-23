import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

final FlutterLocalNotificationsPlugin _localNotifications =
    FlutterLocalNotificationsPlugin();

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  static const _channel = AndroidNotificationChannel(
    'messages',
    'Tin nhắn',
    description: 'Thông báo tin nhắn DeliSocial',
    importance: Importance.high,
  );

  bool Function(String id, bool group)? isViewing;
  bool _ready = false;
  bool _registered = false;
  int _session = 0;
  Timer? _retry;
  void Function(String)? _onTap;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;

  Future<void> initialize({required void Function(String route) onTap}) async {
    _onTap = onTap;
    if (kIsWeb || _ready || Firebase.apps.isEmpty) return;
    _ready = true;

    final session = ++_session;
    try {
      const android = AndroidInitializationSettings('ic_stat_message');
      await _localNotifications.initialize(
        const InitializationSettings(android: android),
        onDidReceiveNotificationResponse: (response) {
          final route = response.payload;
          if (route != null && route.isNotEmpty) _onTap?.call(route);
        },
      );
      final launch = await _localNotifications
          .getNotificationAppLaunchDetails();
      final launchPayload = launch?.didNotificationLaunchApp == true
          ? launch?.notificationResponse?.payload
          : null;
      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channel);

      final messaging = FirebaseMessaging.instance;
      if (session != _session) return;
      _messageSubscription = FirebaseMessaging.onMessage.listen((
        message,
      ) async {
        try {
          await _showForeground(message);
        } catch (_) {
          debugPrint('Không hiển thị được thông báo tin nhắn.');
        }
      });
      _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen((
        message,
      ) {
        _onTap?.call(_routeFor(message.data));
      });
      final initial = await messaging.getInitialMessage();
      if (session != _session) return;
      if (initial != null) {
        _onTap?.call(_routeFor(initial.data));
      } else if (launchPayload != null && launchPayload.isNotEmpty) {
        _onTap?.call(launchPayload);
      }
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      if (session != _session) return;
      _tokenSubscription = messaging.onTokenRefresh.listen(
        (token) => _registerToken(session, token),
      );
      await _registerToken(session);
    } catch (_) {
      if (session != _session) return;
      await _stop();
      debugPrint('Không khởi tạo được thông báo Android.');
    }
  }

  Future<void> _stop() async {
    _session++;
    _ready = false;
    _registered = false;
    _retry?.cancel();
    await _tokenSubscription?.cancel();
    await _messageSubscription?.cancel();
    await _openedSubscription?.cancel();
  }

  Future<void> unregister() async {
    _onTap = null;
    isViewing = null;
    await _stop();
    if (kIsWeb || Firebase.apps.isEmpty) return;
    final messaging = FirebaseMessaging.instance;
    try {
      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await SocialApi.deleteWithBody('/push/tokens', {'token': token});
      }
    } catch (_) {
      debugPrint('Không gỡ được thiết bị khỏi máy chủ.');
    }
    try {
      await messaging.deleteToken();
      await _localNotifications.cancelAll();
    } catch (_) {
      debugPrint('Không xóa được đăng ký Firebase.');
    }
  }

  Future<void> _registerToken(int session, [String? value]) async {
    if (session != _session) return;
    _retry?.cancel();
    try {
      final token = value ?? await FirebaseMessaging.instance.getToken();
      if (session != _session) return;
      if (token == null || token.isEmpty) throw StateError('FCM');
      final result = await SocialApi.post(
        '/push/tokens',
        body: {'token': token, 'platform': 'ANDROID'},
      );
      if (result?['success'] != true) throw StateError('FCM');
      if (session == _session) _registered = true;
    } catch (_) {
      if (session != _session || _registered && value == null) return;
      _registered = false;
      debugPrint('Đăng ký thông báo chưa thành công. Thử lại sau 30 giây.');
      _retry = Timer(
        const Duration(seconds: 30),
        () => _registerToken(session),
      );
    }
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('settings.notifications') ?? true)) return;
    final group = message.data['groupId'] != null;
    final id = (message.data['groupId'] ?? message.data['senderId'])
        ?.toString();
    if (id != null && isViewing?.call(id, group) == true) return;
    final title =
        message.notification?.title ??
        message.data['title']?.toString() ??
        'Tin nhắn mới';
    final body =
        message.notification?.body ??
        message.data['body']?.toString() ??
        'Bạn có tin nhắn mới';
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'messages',
          'Tin nhắn',
          channelDescription: 'Thông báo tin nhắn DeliSocial',
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_stat_message',
        ),
      ),
      payload: _routeFor(message.data),
    );
  }

  String _routeFor(Map<String, dynamic> data) {
    final raw = data['route']?.toString();
    if (raw != null && raw.startsWith('/')) return raw;
    final groupId = data['groupId']?.toString();
    if (groupId != null && groupId.isNotEmpty) {
      final name = Uri.encodeComponent(data['groupName']?.toString() ?? 'Nhóm');
      return '/messages/group/$groupId?title=$name';
    }
    final senderId = (data['senderId'] ?? data['receiverId'])?.toString();
    if (senderId != null && senderId.isNotEmpty) {
      final name = Uri.encodeComponent(
        data['senderName']?.toString() ?? 'Tin nhắn',
      );
      return '/messages/private/$senderId?title=$name';
    }
    return '/messages';
  }
}
