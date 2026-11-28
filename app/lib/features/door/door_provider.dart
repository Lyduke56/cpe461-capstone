import '../../core/feature_controller.dart';
import '../../core/topics.dart';
import '../../models/door_status.dart';

class DoorProvider extends FeatureController {
  DoorProvider(super.service);
  DoorStatus? get status => service.door;
  Future<void> open() =>
      run('door', Topics.open, () => status?.state == DoorState.open);
  Future<void> close() =>
      run('door', Topics.close, () => status?.state == DoorState.closed);
  Future<void> mode(DoorMode mode) => run(
    'door',
    mode == DoorMode.auto ? Topics.modeAuto : Topics.modeSecurity,
    () => status?.mode == mode,
  );
  Future<void> disarm() =>
      run('door', Topics.disarm, () => status?.alarm == false);
}
