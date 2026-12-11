enum DoorState { closed, opening, open, closing }

/// Normal: the door just opens and locks on command.
/// Security: the door sensor also reports a visitor when someone is near.
enum DoorMode { normal, security }

class DoorStatus {
  const DoorStatus(this.state, this.mode, this.visitor, this.near);
  final DoorState state;
  final DoorMode mode;

  /// Security mode only: someone has been near the door long enough to count.
  final bool visitor;

  /// Live reading of the single door sensor.
  final bool near;
  factory DoorStatus.fromJson(Map<String, dynamic> j) {
    final mode = (j['mode'] as String).toLowerCase();
    return DoorStatus(
      DoorState.values.byName((j['state'] as String).toLowerCase()),
      // Older firmware reported the normal mode as "AUTO".
      mode == 'auto' ? DoorMode.normal : DoorMode.values.byName(mode),
      j['visitor'] as bool,
      j['near'] as bool? ?? false,
    );
  }
}
