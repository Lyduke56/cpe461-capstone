import 'package:flutter/foundation.dart';

import 'mqtt_service.dart';

// A command is pending until reported state confirms it, never until publish returns.
abstract class FeatureController extends ChangeNotifier {
  FeatureController(this.service) {
    service.addListener(_changed);
  }
  final MqttService service;
  bool pending = false;
  void _changed() {
    notifyListeners();
  }

  Future<void> run(
    String feature,
    String value,
    bool Function() matches,
  ) async {
    if (pending) return;
    pending = true;
    notifyListeners();
    try {
      await service.command(feature, value, matches);
    } finally {
      pending = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    service.removeListener(_changed);
    super.dispose();
  }
}
