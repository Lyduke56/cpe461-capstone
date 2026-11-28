import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_house/core/connection_profile.dart';
import 'package:smart_house/core/mqtt_service.dart';
import 'package:smart_house/core/notification_service.dart';
import 'package:smart_house/core/topics.dart';
import 'package:smart_house/models/gate_status.dart';

// A small real TCP peer checks wire behavior without AWS credentials or hardware.
class TestBroker {
  TestBroker(this.server);
  final ServerSocket server;
  final sockets = <Socket>[];
  final commands = <String>[];
  Socket? active;
  String deviceId = 'test-house';
  Future<void> start() async {
    server.listen((socket) {
      sockets.add(socket);
      active = socket;
      final bytes = <int>[];
      socket.listen((chunk) {
        bytes.addAll(chunk);
        while (bytes.length >= 2) {
          var multiplier = 1, length = 0, headerLength = 1, complete = false;
          for (var i = 1; i < bytes.length && i <= 4; i++) {
            final b = bytes[i];
            length += (b & 127) * multiplier;
            multiplier *= 128;
            headerLength++;
            if (b < 128) {
              complete = true;
              break;
            }
          }
          if (!complete || bytes.length < headerLength + length) break;
          final header = bytes[0],
              body = bytes.sublist(headerLength, headerLength + length);
          bytes.removeRange(0, headerLength + length);
          final type = header >> 4;
          if (type == 1) socket.add([0x20, 2, 0, 0]);
          if (type == 8) socket.add([0x90, 3, body[0], body[1], 1]);
          if (type == 12) socket.add([0xd0, 0]);
          if (type == 3) {
            final topicLength = body[0] * 256 + body[1],
                qos = (header >> 1) & 3;
            final topic = utf8.decode(body.sublist(2, 2 + topicLength));
            var offset = 2 + topicLength;
            if (qos == 1) {
              socket.add([0x40, 2, body[offset], body[offset + 1]]);
              offset += 2;
            }
            final payload = utf8.decode(body.sublist(offset));
            commands.add('$topic=$payload');
            if (topic == Topics.systemCommand(deviceId) &&
                payload == Topics.sync) {
              snapshot();
            }
          }
        }
      }, onError: (_) {});
    });
  }

  void publish(String topic, String payload) {
    final name = utf8.encode(topic),
        body = [
          name.length >> 8,
          name.length & 255,
          ...name,
          ...utf8.encode(payload),
        ];
    var remaining = body.length;
    final header = <int>[0x30];
    do {
      var digit = remaining % 128;
      remaining ~/= 128;
      if (remaining > 0) digit |= 128;
      header.add(digit);
    } while (remaining > 0);
    active!.add([...header, ...body]);
  }

  void snapshot() {
    publish(Topics.online(deviceId), Topics.onlineValue);
    publish(
      Topics.gateStatus(deviceId),
      '{"state":"CLOSED","sensorA":false,"sensorB":false}',
    );
    publish(
      Topics.doorStatus(deviceId),
      '{"state":"CLOSED","mode":"AUTO","alarm":false,"visitor":false,"outside":false,"inside":false}',
    );
    publish(
      Topics.lampStatus(deviceId),
      '{"on":false,"mode":"AUTO","ldr":1834}',
    );
  }

  Future<void> close() async {
    for (final socket in sockets) {
      socket.destroy();
    }
    await server.close();
  }
}

Future<void> until(bool Function() ready) async {
  final limit = DateTime.now().add(const Duration(seconds: 4));
  while (!ready()) {
    if (DateTime.now().isAfter(limit)) {
      fail('Timed out waiting for MQTT test peer');
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TestBroker broker;
  late MqttService service;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    broker = TestBroker(
      await ServerSocket.bind(InternetAddress.loopbackIPv4, 0),
    );
    await broker.start();
    service = MqttService(
      await SharedPreferences.getInstance(),
      NotificationService(),
    );
    service.active = ProfileKind.local;
    service.profiles[ProfileKind.local] = ConnectionProfile(
      kind: ProfileKind.local,
      host: '127.0.0.1',
      port: broker.server.port,
      deviceId: broker.deviceId,
    );
  });
  tearDown(() async {
    service.dispose();
    await broker.close();
  });
  test('subscribes, sends sync and requires complete house state', () async {
    expect(service.controlsEnabled, isFalse);
    await service.connect();
    await until(() => service.controlsEnabled);
    expect(
      broker.commands,
      contains('${Topics.systemCommand(broker.deviceId)}=sync'),
    );
    expect(service.gate?.state, GateState.closed);
    expect(service.lamp?.ldr, 1834);
  });
  test(
    'command does not optimistically change UI and needs a new matching status',
    () async {
      await service.connect();
      await until(() => service.controlsEnabled);
      var completed = false;
      final result = service
          .command(
            'gate',
            Topics.open,
            () => service.gate?.state == GateState.open,
          )
          .then((_) => completed = true);
      await until(
        () => broker.commands.any((c) => c.endsWith('/cmd/gate=open')),
      );
      expect(service.gate?.state, GateState.closed);
      expect(completed, isFalse);
      broker.publish(
        Topics.gateStatus(broker.deviceId),
        '{"state":"OPENING","sensorA":false,"sensorB":false}',
      );
      await until(() => service.gate?.state == GateState.opening);
      expect(completed, isFalse);
      broker.publish(
        Topics.gateStatus(broker.deviceId),
        '{"state":"OPEN","sensorA":false,"sensorB":false}',
      );
      await result;
      expect(completed, isTrue);
    },
  );
  test(
    'offline disables controls and malformed status preserves valid state',
    () async {
      await service.connect();
      await until(() => service.controlsEnabled);
      broker.publish(Topics.gateStatus(broker.deviceId), '{"state":"INVALID"}');
      await until(() => service.error != null);
      expect(service.gate?.state, GateState.closed);
      broker.publish(Topics.online(broker.deviceId), Topics.offlineValue);
      await until(() => !service.controlsEnabled);
      await expectLater(
        service.command('gate', Topics.open, () => true),
        throwsStateError,
      );
    },
  );
  test('keeps only 200 newest session events', () async {
    await service.connect();
    await until(() => service.controlsEnabled);
    for (var i = 0; i < 205; i++) {
      broker.publish(
        Topics.events(broker.deviceId),
        jsonEncode({
          'feature': 'lamp',
          'level': 'info',
          'code': 'LAMP_NIGHT',
          'message': 'Event $i',
          'uptime': i,
        }),
      );
    }
    await until(
      () => service.events.isNotEmpty && service.events.first.uptime == 204,
    );
    expect(service.events.length, 200);
    expect(service.events.last.uptime, 5);
    service.clearEvents();
    expect(service.events, isEmpty);
  });

  test(
    'reconnects and sends a new sync after the broker drops the socket',
    () async {
      await service.connect();
      await until(() => service.controlsEnabled);
      final firstSocket = broker.active;
      firstSocket!.destroy();
      await until(() => !service.controlsEnabled);
      await until(
        () => broker.active != firstSocket && service.controlsEnabled,
      );
      expect(
        broker.commands.where((c) => c.endsWith('/cmd/system=sync')).length,
        2,
      );
    },
  );
  test(
    'switching profiles clears state and directs commands to the new device',
    () async {
      await service.connect();
      await until(() => service.controlsEnabled);
      final second = TestBroker(
        await ServerSocket.bind(InternetAddress.loopbackIPv4, 0),
      );
      second.deviceId = 'second-house';
      await second.start();
      try {
        await service.saveProfile(
          ConnectionProfile(
            kind: ProfileKind.local,
            host: '127.0.0.1',
            port: second.server.port,
            deviceId: second.deviceId,
          ),
        );
        await until(() => service.controlsEnabled);
        expect(
          second.commands,
          contains('${Topics.systemCommand(second.deviceId)}=sync'),
        );
        expect(service.profile.deviceId, 'second-house');
        final restored = ConnectionProfile.fromJson(
          jsonDecode(service.preferences.getString('profile.local')!)
              as Map<String, dynamic>,
        );
        expect(restored.port, second.server.port);
      } finally {
        // Stop automatic retries before closing the second broker.
        service.profiles[ProfileKind.local] = ConnectionProfile(
          kind: ProfileKind.local,
          host: '127.0.0.1',
          port: broker.server.port,
          deviceId: broker.deviceId,
        );
        await service.connect();
        await second.close();
      }
    },
  );
  test('an unconfirmed command times out after five seconds', () async {
    await service.connect();
    await until(() => service.controlsEnabled);
    final start = DateTime.now();
    await expectLater(
      service.command(
        'gate',
        Topics.open,
        () => service.gate?.state == GateState.open,
      ),
      throwsA(isA<TimeoutException>()),
    );
    expect(
      DateTime.now().difference(start).inMilliseconds,
      greaterThanOrEqualTo(4900),
    );
    expect(service.gate?.state, GateState.closed);
  });
}
