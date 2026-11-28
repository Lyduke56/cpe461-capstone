class HouseEvent {
  const HouseEvent({
    required this.feature,
    required this.level,
    required this.code,
    required this.message,
    required this.uptime,
    required this.receivedAt,
  });
  final String feature, level, code, message;
  final int uptime;
  final DateTime receivedAt;
  factory HouseEvent.fromJson(Map<String, dynamic> j, {DateTime? receivedAt}) {
    final feature = j['feature'] as String, level = j['level'] as String;
    if (!['gate', 'door', 'lamp'].contains(feature) ||
        !['info', 'warning', 'alert'].contains(level)) {
      throw const FormatException('Unknown event feature or severity');
    }
    return HouseEvent(
      feature: feature,
      level: level,
      code: j['code'] as String,
      message: j['message'] as String,
      uptime: j['uptime'] as int,
      receivedAt: receivedAt ?? DateTime.now(),
    );
  }
}
