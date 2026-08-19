import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'web_push_stub.dart' if (dart.library.html) 'web_push_web.dart' as web_push;

/// Handles push notification permissions/tokens (FCM) and local
/// notifications shown while the app is open. The actual scheduled
/// checks for low-stock components and upcoming dispatch deadlines run
/// server-side (see /functions) and deliver here via FCM; this service
/// also exposes a way to store the device's FCM token against the
/// signed-in user so Cloud Functions can target admin devices.
///
/// `flutter_local_notifications` has no web implementation, and getting an
/// FCM token on web needs a VAPID key + registered service worker, so both
/// are guarded behind `kIsWeb` — the web build still works, it just relies
/// on the in-app dashboard/UI instead of OS-level push notifications unless
/// you complete the web push setup described in README.md.
class NotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();

  // Fill this in from Firebase console → Project settings → Cloud Messaging
  // → Web configuration → Web Push certificates, if you want web push.
  static const String? _webVapidKey = null;

  Future<void> init() async {
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    if (kIsWeb) {
      // No local-notifications plugin on web — ask permission for the
      // browser's own desktop notifications instead, used by
      // showLocalNotification() below (e.g. the admin's "new order"
      // alert) so it still shows up even if this tab isn't focused.
      await web_push.requestWebNotificationPermission();
      return;
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _local.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    // Foreground messages: show as a local notification too.
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification != null) {
        _local.show(
          notification.hashCode,
          notification.title,
          notification.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'himachal_photo_house_channel',
              'Himachal Photo House',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
      }
    });
  }

  /// Saves this device's FCM token on the user's profile so Cloud Functions
  /// can send them targeted pushes (e.g. admin low-stock / deadline alerts,
  /// or a customer's dispatch/delivery updates).
  Future<void> registerTokenForUser(String uid) async {
    if (kIsWeb && _webVapidKey == null) {
      // Skip silently until a VAPID key is configured — see README.md.
      return;
    }

    final token = kIsWeb ? await _messaging.getToken(vapidKey: _webVapidKey) : await _messaging.getToken();
    if (token == null) return;
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'fcmTokens': FieldValue.arrayUnion([token]),
    });

    _messaging.onTokenRefresh.listen((newToken) {
      FirebaseFirestore.instance.collection('users').doc(uid).update({
        'fcmTokens': FieldValue.arrayUnion([newToken]),
      });
    });
  }

  Future<void> showLocalNotification({required String title, required String body}) async {
    if (kIsWeb) {
      web_push.showWebNotification(title: title, body: body);
      return;
    }
    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'himachal_photo_house_channel',
          'Himachal Photo House',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
