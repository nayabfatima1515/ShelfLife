import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  

  static final FlutterLocalNotificationsPlugin
      flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // =========================
  // INIT
  // =========================
  static Future init() async {

    const AndroidInitializationSettings android =
        AndroidInitializationSettings('ic_notification');

    const InitializationSettings settings =
        InitializationSettings(android: android);

    await flutterLocalNotificationsPlugin.initialize(settings);

    // Request permissions for Android 13+
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  // =========================
  // SIMPLE NOTIFICATION
  // =========================
  static Future scheduleNotification({
    required int id,
    required String title,
    required String body,
  }) async {

    await flutterLocalNotificationsPlugin.show(

      id,

      title,

      body,

      const NotificationDetails(
        android: AndroidNotificationDetails(
          'expiry_channel',
          'Expiry Alerts',
          channelDescription: 'Food expiry reminders',

          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }
  static Future showDailyExpiryCheck(
    List<Map<String, String>> items) async {

  DateTime now = DateTime.now();

  for (var item in items) {

    DateTime expiry =
        DateTime.parse(item["expiryDate"]!);

    int daysLeft =
        expiry.difference(now).inDays;

    // ⚠️ expires tomorrow
    if (daysLeft == 1) {

      await flutterLocalNotificationsPlugin.show(

        item.hashCode,

        "Expiring Tomorrow ⚠️",

        "${item["name"]} expires tomorrow",

        const NotificationDetails(
          android: AndroidNotificationDetails(
            'expiry_channel',
            'Expiry Alerts',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    }

    // ❌ expires today
    if (daysLeft == 0) {

      await flutterLocalNotificationsPlugin.show(

        item.hashCode + 1,

        "Expires Today ❌",

        "${item["name"]} expires today",

        const NotificationDetails(
          android: AndroidNotificationDetails(
            'expiry_channel',
            'Expiry Alerts',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
      );
    }
  }
}
}