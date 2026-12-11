import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/house_event.dart';

class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  int _id = 0;
  Future<void> initialize() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_house'),
          iOS: DarwinInitializationSettings(),
        ),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> show(HouseEvent e) async {
    if (!_ready || e.level == 'info') return;
    final alert = e.level == 'alert';
    try {
      await _plugin.show(
        _id++,
        alert
            ? 'House alarm'
            : e.code == 'DOOR_VISITOR'
            ? 'Door visitor'
            : 'House warning',
        e.message,
        NotificationDetails(
          android: AndroidNotificationDetails(
            alert ? 'house_alerts' : 'house_warnings',
            alert ? 'House alarms' : 'House warnings',
            importance: alert ? Importance.max : Importance.defaultImportance,
            priority: alert ? Priority.high : Priority.defaultPriority,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (_) {
      /* Activity still shows the event if notifications are denied. */
    }
  }
}
