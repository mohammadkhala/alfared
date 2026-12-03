import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';

/// Wraps Firebase Messaging — request permission, subscribe, and forward
/// the device token to our Laravel backend whenever it changes.
class FcmService {
  static final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  /// Call once on app startup AFTER Firebase.initializeApp().
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      // Initialize local notifications (for in-app foreground display)
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );
      await _local.initialize(initSettings);

      // Request permission (iOS) / register (Android)
      await FirebaseMessaging.instance.requestPermission(
        alert: true, badge: true, sound: true,
      );

      // Foreground messages — show as a local notification
      FirebaseMessaging.onMessage.listen(_handleForeground);

      // Listen for token refresh and push to backend
      FirebaseMessaging.instance.onTokenRefresh.listen(_sendTokenToBackend);

      // Initial token
      final token = await fetchToken();
      if (token != null) {
        await _sendTokenToBackend(token);
      }
    } catch (e) {
      // Firebase may not be configured yet — non-fatal
      debugPrint('FCM init skipped: $e');
    }
  }

  /// The device's FCM token, or null if it cannot be obtained.
  ///
  /// On iOS, Firebase cannot mint an FCM token until APNs has handed the app
  /// its own token. Asking before that returns null, and since every caller
  /// swallows the failure, the device is simply never registered and no push
  /// ever arrives — with nothing in the logs to say why. So on iOS we wait
  /// for the APNs token first. Android has no such step.
  static Future<String?> fetchToken({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final messaging = FirebaseMessaging.instance;

    if (!kIsWeb && Platform.isIOS) {
      final deadline = DateTime.now().add(timeout);
      String? apns;
      while (DateTime.now().isBefore(deadline)) {
        apns = await messaging.getAPNSToken();
        if (apns != null) break;
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      if (apns == null) {
        // Permission refused, no provisioning profile, or the Simulator.
        debugPrint('FCM: no APNs token after ${timeout.inSeconds}s');
        return null;
      }
    }

    return messaging.getToken();
  }

  static Future<void> _sendTokenToBackend(String token) async {
    try {
      await ApiService.instance.put('/auth/fcm-token', data: {
        'fcm_token':   token,
        'device_type': Platform.isIOS ? 'ios' : 'android',
      });
    } catch (_) {/* user might not be logged in yet */}
  }

  static void _handleForeground(RemoteMessage msg) {
    final n     = msg.notification;
    final title = n?.title ?? msg.data['title'] ?? '';
    final body  = n?.body  ?? msg.data['body']  ?? '';
    if (title.isEmpty && body.isEmpty) return;

    _local.show(
      msg.hashCode,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'orders_channel',
          'إشعارات الطلبات',
          channelDescription: 'تحديثات حالة الطلبات',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
