import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/gate_status.dart';
import '../models/door_status.dart';
import '../models/lamp_status.dart';
import '../models/house_event.dart';
import 'connection_profile.dart';
import 'connection_status.dart';
import 'notification_service.dart';
import 'topics.dart';

class MqttService extends ChangeNotifier {
  MqttService(this.preferences, this.notifications) {
    for (final kind in ProfileKind.values) {
      try {
        profiles[kind] = ConnectionProfile.fromJson(
          jsonDecode(preferences.getString('profile.${kind.name}') ?? '')
              as Map<String, dynamic>,
        );
      } catch (_) {
        profiles[kind] = ConnectionProfile.defaults(kind);
      }
    }
    active = preferences.getString('active') == ProfileKind.cloud.name
        ? ProfileKind.cloud
        : ProfileKind.local;
    suffix =
        preferences.getString('clientSuffix') ??
        Random.secure().nextInt(0x7fffffff).toRadixString(16);
    unawaited(preferences.setString('clientSuffix', suffix));
  }
  static const certificateAssets = [
    'assets/certs/AmazonRootCA1.pem',
    'assets/certs/app-certificate.pem.crt',
    'assets/certs/app-private.pem.key',
  ];
  final SharedPreferences preferences;
  final NotificationService notifications;
  final profiles = <ProfileKind, ConnectionProfile>{};
  late ProfileKind active;
  late final String suffix;
  ConnectionProfile get profile => profiles[active]!;
  BrokerState broker = BrokerState.disconnected;
  bool houseOnline = false;
  GateStatus? gate;
  DoorStatus? door;
  LampStatus? lamp;
  String? error;
  final events = <HouseEvent>[];
  final _eventStream = StreamController<HouseEvent>.broadcast();
  Stream<HouseEvent> get eventStream => _eventStream.stream;
  MqttServerClient? _client;
  StreamSubscription<dynamic>? _updates;
  Timer? _retry, _subscriptionTimeout;
  int _generation = 0, _backoff = 1;
  bool _disposed = false;
  final _subscribed = <String>{};
  final revisions = <String, int>{'gate': 0, 'door': 0, 'lamp': 0};
  bool get controlsEnabled =>
      broker == BrokerState.connected &&
      houseOnline &&
      gate != null &&
      door != null &&
      lamp != null;
  String get disabledReason => broker != BrokerState.connected
      ? 'Connect to the broker to use controls.'
      : !houseOnline
      ? 'The house is offline or has not reported its status.'
      : 'Waiting for fresh house status.';
  String get connectionLabel => switch (broker) {
    BrokerState.connected => 'Connected',
    BrokerState.connecting => 'Connecting…',
    BrokerState.disconnected => 'Disconnected',
  };
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<bool> certificatesFound() async {
    try {
      for (final path in certificateAssets) {
        await rootBundle.load(path);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> saveProfile(
    ConnectionProfile value, {
    bool activate = true,
  }) async {
    final problem = value.validationError;
    if (problem != null) {
      throw FormatException(problem);
    }
    profiles[value.kind] = value;
    await preferences.setString(
      'profile.${value.kind.name}',
      jsonEncode(value.toJson()),
    );
    if (activate) {
      active = value.kind;
      await preferences.setString('active', active.name);
      await connect();
    }
  }

  Future<void> connect({bool retry = false}) async {
    final token = ++_generation;
    _retry?.cancel();
    _subscriptionTimeout?.cancel();
    final previous = _client;
    _client = null;
    previous?.onDisconnected = null;
    previous?.disconnect();
    await _updates?.cancel();
    _updates = null;
    if (_disposed || token != _generation) return;
    if (!retry) _backoff = 1;
    broker = BrokerState.connecting;
    houseOnline = false;
    gate = null;
    door = null;
    lamp = null;
    _subscribed.clear();
    error = null;
    _notify();
    final selected = profile;
    final client = MqttServerClient.withPort(
      selected.host,
      '${selected.deviceId}-app-$suffix',
      selected.port,
    );
    _client = client;
    try {
      final problem = selected.validationError;
      if (problem != null) {
        throw FormatException(problem);
      }
      client.logging(on: false);
      client.keepAlivePeriod = 30;
      client.connectTimeoutPeriod = 8000;
      client.setProtocolV311();
      client.autoReconnect = false;
      if (selected.tls) {
        final context = SecurityContext(withTrustedRoots: false);
        final pem = await Future.wait(certificateAssets.map(rootBundle.load));
        context.setTrustedCertificatesBytes(
          pem[0].buffer.asUint8List(pem[0].offsetInBytes, pem[0].lengthInBytes),
        );
        context.useCertificateChainBytes(
          pem[1].buffer.asUint8List(pem[1].offsetInBytes, pem[1].lengthInBytes),
        );
        context.usePrivateKeyBytes(
          pem[2].buffer.asUint8List(pem[2].offsetInBytes, pem[2].lengthInBytes),
        );
        if (selected.port == 443) {
          context.setAlpnProtocols(['x-amzn-mqtt-ca'], false);
        }
        client.secure = true;
        client.securityContext = context;
      }
      if (token != _generation || _disposed) {
        client.disconnect();
        return;
      }
      client.connectionMessage = MqttConnectMessage()
          .withClientIdentifier('${selected.deviceId}-app-$suffix')
          .startClean();
      client.onDisconnected = () {
        if (token == _generation && !_disposed) _lost('Broker connection lost');
      };
      client.onSubscribed = (topic) {
        if (token != _generation) return;
        _subscribed.add(topic);
        if (_subscribed.length == 2) {
          _subscriptionTimeout?.cancel();
          _backoff = 1;
          broker = BrokerState.connected;
          _publish(Topics.systemCommand(selected.deviceId), Topics.sync);
          _notify();
        }
      };
      await client.connect(
        selected.username.isEmpty ? null : selected.username,
        selected.password.isEmpty ? null : selected.password,
      );
      if (token != _generation || _disposed) {
        client.disconnect();
        return;
      }
      if (client.connectionStatus?.state != MqttConnectionState.connected) {
        throw StateError(
          'Broker rejected the connection: ${client.connectionStatus?.returnCode}',
        );
      }
      _updates = client.updates!.listen((messages) {
        if (token != _generation) return;
        for (final message in messages) {
          final payload = message.payload as MqttPublishMessage;
          _receive(
            message.topic,
            MqttPublishPayload.bytesToStringAsString(payload.payload.message),
            selected.deviceId,
          );
        }
      });
      client.subscribe(Topics.statuses(selected.deviceId), MqttQos.atLeastOnce);
      client.subscribe(Topics.events(selected.deviceId), MqttQos.atLeastOnce);
      _subscriptionTimeout = Timer(const Duration(seconds: 8), () {
        if (token == _generation && broker != BrokerState.connected) {
          _lost('Topic subscription timed out');
        }
      });
    } catch (e) {
      if (token == _generation && !_disposed) {
        _lost('Connection failed: $e');
      } else {
        client.disconnect();
      }
    }
  }

  void _lost(String message) {
    if (_disposed) return;
    _subscriptionTimeout?.cancel();
    final client = _client;
    _client = null;
    client?.onDisconnected = null;
    client?.disconnect();
    broker = BrokerState.disconnected;
    houseOnline = false;
    error = message;
    _notify();
    _retry?.cancel();
    _retry = Timer(Duration(seconds: _backoff), () {
      unawaited(connect(retry: true));
    });
    _backoff = min(_backoff * 2, 30);
  }

  void _receive(String topic, String payload, String id) {
    try {
      if (topic == Topics.online(id)) {
        houseOnline = payload == Topics.onlineValue;
      } else if (topic == Topics.gateStatus(id)) {
        gate = GateStatus.fromJson(jsonDecode(payload) as Map<String, dynamic>);
        revisions['gate'] = revisions['gate']! + 1;
      } else if (topic == Topics.doorStatus(id)) {
        door = DoorStatus.fromJson(jsonDecode(payload) as Map<String, dynamic>);
        revisions['door'] = revisions['door']! + 1;
      } else if (topic == Topics.lampStatus(id)) {
        lamp = LampStatus.fromJson(jsonDecode(payload) as Map<String, dynamic>);
        revisions['lamp'] = revisions['lamp']! + 1;
      } else if (topic == Topics.events(id)) {
        final event = HouseEvent.fromJson(
          jsonDecode(payload) as Map<String, dynamic>,
        );
        events.insert(0, event);
        if (events.length > 200) events.removeLast();
        _eventStream.add(event);
        unawaited(notifications.show(event));
      } else {
        return;
      }
      _notify();
    } catch (e) {
      error = 'Ignored malformed house message: $e';
      _notify();
    }
  }

  void _publish(String topic, String command) {
    final client = _client;
    if (client?.connectionStatus?.state != MqttConnectionState.connected) {
      throw StateError('Broker is disconnected');
    }
    final builder = MqttClientPayloadBuilder()..addString(command);
    client!.publishMessage(
      topic,
      MqttQos.atLeastOnce,
      builder.payload!,
      retain: false,
    );
  }

  Future<void> command(
    String feature,
    String value,
    bool Function() matches,
  ) async {
    if (!controlsEnabled) throw StateError(disabledReason);
    final initialRevision = revisions[feature]!;
    final completer = Completer<void>();
    void check() {
      if (!controlsEnabled && !completer.isCompleted) {
        completer.completeError(StateError('Connection to the house was lost'));
      } else if (revisions[feature]! > initialRevision &&
          matches() &&
          !completer.isCompleted) {
        completer.complete();
      }
    }

    addListener(check);
    try {
      final topic = switch (feature) {
        'gate' => Topics.gateCommand(profile.deviceId),
        'door' => Topics.doorCommand(profile.deviceId),
        'lamp' => Topics.lampCommand(profile.deviceId),
        _ => throw ArgumentError('Unknown feature'),
      };
      _publish(topic, value);
      await completer.future.timeout(const Duration(seconds: 5));
    } finally {
      removeListener(check);
    }
  }

  void clearEvents() {
    events.clear();
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _retry?.cancel();
    _subscriptionTimeout?.cancel();
    _client?.onDisconnected = null;
    _client?.disconnect();
    unawaited(_updates?.cancel());
    unawaited(_eventStream.close());
    super.dispose();
  }
}
