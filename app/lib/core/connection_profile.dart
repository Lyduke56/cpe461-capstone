import '../config/app_defaults.dart';

enum ProfileKind { cloud, local }

class ConnectionProfile {
  const ConnectionProfile({
    required this.kind,
    required this.host,
    required this.port,
    required this.deviceId,
    this.username = '',
    this.password = '',
  });
  final ProfileKind kind;
  final String host, deviceId, username, password;
  final int port;
  bool get tls => kind == ProfileKind.cloud;
  String get label => tls ? 'Cloud (AWS)' : 'Local (Hotspot)';
  String? get validationError {
    if (host.trim().isEmpty ||
        host.contains('://') ||
        RegExp(r'\s').hasMatch(host)) {
      return 'Enter a hostname or IP address without a URL scheme or spaces.';
    }
    if (port < 1 || port > 65535) return 'Port must be 1–65535.';
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,48}$').hasMatch(deviceId)) {
      return 'Device ID must be 1–48 letters, numbers, underscores or hyphens.';
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'host': host,
    'port': port,
    'deviceId': deviceId,
    'username': username,
    'password': password,
  };
  factory ConnectionProfile.fromJson(Map<String, dynamic> json) {
    final p = ConnectionProfile(
      kind: ProfileKind.values.byName(json['kind'] as String),
      host: json['host'] as String,
      port: json['port'] as int,
      deviceId: json['deviceId'] as String,
      username: json['username'] as String? ?? '',
      password: json['password'] as String? ?? '',
    );
    final problem = p.validationError;
    if (problem != null) {
      throw FormatException(problem);
    }
    return p;
  }
  static ConnectionProfile defaults(ProfileKind kind) => ConnectionProfile(
    kind: kind,
    host: kind == ProfileKind.cloud ? defaultAwsHost : defaultLocalHost,
    port: kind == ProfileKind.cloud ? 8883 : 1883,
    deviceId: defaultDeviceId,
  );
}
