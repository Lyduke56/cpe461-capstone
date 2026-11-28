import '../../core/feature_controller.dart';
import '../../core/topics.dart';
import '../../models/gate_status.dart';

class GateProvider extends FeatureController {
  GateProvider(super.service);
  GateStatus? get status => service.gate;
  Future<void> open() =>
      run('gate', Topics.open, () => status?.state == GateState.open);
  Future<void> close() =>
      run('gate', Topics.close, () => status?.state == GateState.closed);
}
