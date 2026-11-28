enum DoorState { closed, opening, open, closing }

enum DoorMode { auto, security }

class DoorStatus {
  const DoorStatus(
    this.state,
    this.mode,
    this.alarm,
    this.visitor,
    this.outside,
    this.inside,
  );
  final DoorState state;
  final DoorMode mode;
  final bool alarm, visitor, outside, inside;
  factory DoorStatus.fromJson(Map<String, dynamic> j) => DoorStatus(
    DoorState.values.byName((j['state'] as String).toLowerCase()),
    DoorMode.values.byName((j['mode'] as String).toLowerCase()),
    j['alarm'] as bool,
    j['visitor'] as bool,
    j['outside'] as bool,
    j['inside'] as bool,
  );
}
