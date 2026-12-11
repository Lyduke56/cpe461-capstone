import 'package:flutter_test/flutter_test.dart';
import 'package:smart_house/core/connection_profile.dart';
import 'package:smart_house/core/topics.dart';
import 'package:smart_house/models/gate_status.dart';
import 'package:smart_house/models/door_status.dart';
import 'package:smart_house/models/lamp_status.dart';
import 'package:smart_house/models/house_event.dart';

void main() {
  test('every gate state parses without changing sensor polarity', () {
    for (final state in GateState.values) {
      final result = GateStatus.fromJson({
        'state': state.name.toUpperCase(),
        'sensorA': true,
        'sensorB': false,
      });
      expect(result.state, state);
      expect(result.sensorA, isTrue);
      expect(result.sensorB, isFalse);
    }
  });
  test('door states, modes, visitor and sensor parse', () {
    for (final state in DoorState.values) {
      for (final mode in DoorMode.values) {
        final d = DoorStatus.fromJson({
          'state': state.name.toUpperCase(),
          'mode': mode.name.toUpperCase(),
          'visitor': true,
          'near': false,
        });
        expect(d.state, state);
        expect(d.mode, mode);
        expect(d.visitor, isTrue);
        expect(d.near, isFalse);
      }
    }
  });
  test('legacy AUTO door mode reads as normal', () {
    final d = DoorStatus.fromJson({
      'state': 'CLOSED',
      'mode': 'AUTO',
      'visitor': false,
    });
    expect(d.mode, DoorMode.normal);
    expect(d.near, isFalse);
  });
  test('all lamp modes and ADC boundaries parse', () {
    for (final name in ['AUTO', 'FORCED_ON', 'FORCED_OFF']) {
      expect(
        LampStatus.fromJson({'on': true, 'mode': name, 'ldr': 4095}).on,
        isTrue,
      );
    }
    expect(LampStatus.fromJson({'on': false, 'mode': 'AUTO', 'ldr': 0}).ldr, 0);
    expect(
      () => LampStatus.fromJson({'on': false, 'mode': 'AUTO', 'ldr': 4096}),
      throwsFormatException,
    );
    expect(
      () => LampStatus.fromJson({'on': false, 'mode': 'bad', 'ldr': 10}),
      throwsFormatException,
    );
  });
  test('event receipt uses phone time and accepts optional source', () {
    final time = DateTime(2026, 11, 28, 10, 30);
    final event = HouseEvent.fromJson({
      'feature': 'door',
      'level': 'warning',
      'code': 'DOOR_VISITOR',
      'message': 'Someone is near your door',
      'uptime': 123456,
      'source': 'automatic',
    }, receivedAt: time);
    expect(event.receivedAt, time);
    expect(event.uptime, 123456);
    expect(event.level, 'warning');
    expect(
      () => HouseEvent.fromJson({'feature': 'unknown', 'level': 'info'}),
      throwsFormatException,
    );
  });
  test('malformed status never silently becomes a plausible default', () {
    expect(
      () => GateStatus.fromJson({
        'state': 'UNKNOWN',
        'sensorA': true,
        'sensorB': false,
      }),
      throwsArgumentError,
    );
    expect(() => DoorStatus.fromJson({'state': 'CLOSED'}), throwsA(anything));
  });
  test('profiles round trip, validate and keep transport choice', () {
    for (final kind in ProfileKind.values) {
      final p = ConnectionProfile.defaults(kind);
      final restored = ConnectionProfile.fromJson(p.toJson());
      expect(restored.kind, kind);
      expect(restored.port, p.port);
      expect(restored.tls, kind == ProfileKind.cloud);
    }
    expect(
      const ConnectionProfile(
        kind: ProfileKind.local,
        host: 'mqtt://host',
        port: 1883,
        deviceId: 'demo',
      ).validationError,
      isNotNull,
    );
    expect(
      const ConnectionProfile(
        kind: ProfileKind.local,
        host: 'localhost',
        port: 0,
        deviceId: 'demo',
      ).validationError,
      isNotNull,
    );
    expect(
      const ConnectionProfile(
        kind: ProfileKind.local,
        host: 'localhost',
        port: 1883,
        deviceId: 'bad/#',
      ).validationError,
      isNotNull,
    );
  });
  test('topic root isolates devices and command payloads match contract', () {
    expect(Topics.gateCommand('demo'), 'smarthouse/demo/cmd/gate');
    expect(Topics.statuses('demo'), 'smarthouse/demo/status/#');
    expect(Topics.modeSecurity, 'mode_security');
    expect(Topics.sync, 'sync');
  });
}
