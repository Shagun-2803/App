import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/alert.dart';


/// ─────────────────────────────────────────────
///  NotificationService — handles:
///  1. In-app banners (flutter_local_notifications)
///  2. Push notifications via FCM (when app closed)
///
///  TODO HARDWARE CHECKLIST:
///  1. Add google-services.json to android/app/
///  2. Add GoogleService-Info.plist to ios/Runner/
///  3. Enable Firebase Messaging in Firebase Console
///  4. In FastAPI: use firebase-admin to send FCM
///     when ESP32 reports critical events
/// ─────────────────────────────────────────────
class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final _localNotif = FlutterLocalNotificationsPlugin();

  // Callback for when user taps a notification
  Function(VehicleAlert)? onAlertTapped;

  Future<void> init() async {
    // ── Local notifications setup ─────────────
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit     = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _localNotif.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (details) {
        // TODO: Parse payload and call onAlertTapped
      },
    );

    // ── FCM setup (push when app is closed) ───
    // TODO: FCM will only work after adding Firebase config files
    await FirebaseMessaging.instance.requestPermission(
      alert: true, badge: true, sound: true,
    );

    // Handle FCM messages when app is in foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _handleFcmMessage(message);
    });

    // Handle FCM tap when app is in background (opened from notification)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      // TODO: Navigate to Alerts screen
    });

    // Get FCM token and send to FastAPI so it can push to this device
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      // TODO: Send token to FastAPI: POST /device/register {"fcm_token": token}
      // ApiService().registerFcmToken(token);
    }
  }

  /// Handle incoming FCM message (app is open)
  void _handleFcmMessage(RemoteMessage message) {
    final data = message.data;
    // TODO: Parse FCM data into VehicleAlert and show local notification
    // FastAPI should send: {"type":"anti_theft","severity":"critical","title":"...","desc":"..."}
    showLocalNotification(
      title: message.notification?.title ?? data['title'] ?? 'Valorian EV',
      body:  message.notification?.body  ?? data['desc']  ?? '',
      isCritical: data['severity'] == 'critical',
    );
  }

  /// Show a local notification (used when app is open)
  Future<void> showLocalNotification({
    required String title,
    required String body,
    bool isCritical = false,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      isCritical ? 'valorian_critical' : 'valorian_warning',
      isCritical ? 'Critical Alerts'   : 'Warnings',
      importance: isCritical ? Importance.max    : Importance.high,
      priority:   isCritical ? Priority.max      : Priority.high,
      color: isCritical
          ? Color(0xFFFF3355)
          : Color(0xFFFF8C00),
    );
    await _localNotif.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title, body,
      NotificationDetails(android: androidDetails),
    );
  }
}

// Required: background message handler must be top-level function
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // TODO: Handle FCM messages when app is completely closed
  // This runs in a separate isolate — keep it minimal
}
