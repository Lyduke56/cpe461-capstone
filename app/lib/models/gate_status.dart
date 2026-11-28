enum GateState { closed, opening, open, warning, closing }

class GateStatus {
  const GateStatus(this.state, this.sensorA, this.sensorB);
  final GateState state;
  final bool sensorA, sensorB;
  factory GateStatus.fromJson(Map<String, dynamic> j) => GateStatus(
    GateState.values.byName((j['state'] as String).toLowerCase()),
    j['sensorA'] as bool,
    j['sensorB'] as bool,
  );
}
