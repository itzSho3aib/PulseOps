import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Flutter's generated web registrant currently omits this federated plugin.
/// Register its platform implementation explicitly before notifications start.
void registerWebNotificationPlugin() {
  FlutterLocalNotificationsPlatform.instance =
      WebFlutterLocalNotificationsPlugin();
}
