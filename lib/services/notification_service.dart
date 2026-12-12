import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// System (status-bar) notifications. They fire while the app is open or still alive in the
/// background. Notifications when the app is fully closed need Firebase Cloud Messaging plus a server.
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(const InitializationSettings(android: android));
      // The same high-importance channel is used by pushes that arrive while the app is closed.
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
            'budvmart_updates', 'Orders & offers',
            description: 'Order updates, delivery requests and new arrivals', importance: Importance.high));
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  /// Android 13+ asks the user to allow notifications.
  /// Shows Android's "Allow notifications" prompt (Android 13+). Returns false if the person said no.
  static Future<bool> requestPermission() async {
    try {
      return await _plugin
              .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
              ?.requestNotificationsPermission() ??
          true;
    } catch (_) {
      return true;
    }
  }

  /// Clears this app's notifications, so the next person to sign in does not see the previous one's.
  static Future<void> cancelAll() async {
    if (!_ready) return;
    try { await _plugin.cancelAll(); } catch (_) {}
  }

  static Future<void> show(String id, String title, String body) async {
    if (!_ready) return;
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'budvmart_updates', 'Orders & offers',
          channelDescription: 'Order updates, delivery requests and new arrivals',
          importance: Importance.high, priority: Priority.high,
        ),
      );
      await _plugin.show(id.hashCode & 0x7fffffff, title, body, details);
    } catch (_) {}
  }
}
