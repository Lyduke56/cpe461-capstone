import '../../core/feature_controller.dart';
import '../../core/topics.dart';
import '../../models/lamp_status.dart';

class LampProvider extends FeatureController {
  LampProvider(super.service);
  LampStatus? get status => service.lamp;
  Future<void> mode(LampMode mode) => run('lamp', switch (mode) {
    LampMode.auto => Topics.auto,
    LampMode.forcedOn => Topics.on,
    LampMode.forcedOff => Topics.off,
  }, () => status?.mode == mode);
}
