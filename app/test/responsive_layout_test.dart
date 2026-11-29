import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_house/app.dart';
import 'package:smart_house/core/connection_status.dart';
import 'package:smart_house/core/mqtt_service.dart';
import 'package:smart_house/core/notification_service.dart';
import 'package:smart_house/models/gate_status.dart';
import 'package:smart_house/models/door_status.dart';
import 'package:smart_house/models/lamp_status.dart';

void main() {
  for (final layout in [
    (size: const Size(320, 740), scale: 1.0),
    (size: const Size(390, 844), scale: 1.8),
    (size: const Size(1180, 860), scale: 1.2),
  ]) {
    testWidgets(
      'all screens fit ${layout.size} at text scale ${layout.scale}',
      (tester) async {
        await tester.binding.setSurfaceSize(layout.size);
        tester.platformDispatcher.textScaleFactorTestValue = layout.scale;
        addTearDown(() async {
          tester.platformDispatcher.clearTextScaleFactorTestValue();
          await tester.binding.setSurfaceSize(null);
        });
        SharedPreferences.setMockInitialValues({});
        final service =
            MqttService(
                await SharedPreferences.getInstance(),
                NotificationService(),
              )
              ..broker = BrokerState.connected
              ..houseOnline = true
              ..gate = const GateStatus(GateState.open, false, true)
              ..door = const DoorStatus(
                DoorState.closed,
                DoorMode.security,
                true,
                true,
                true,
                false,
              )
              ..lamp = const LampStatus(true, LampMode.forcedOn, 2800);
        await tester.pumpWidget(
          HouseApp(service: service, connectOnStart: false),
        );
        await tester.pumpAndSettle();
        for (final page in ['Home', 'Gate', 'Door', 'Lamp', 'Activity']) {
          await tester.tap(find.text(page).last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: page);
          for (var i = 0; i < 4; i++) {
            await tester.drag(
              find.byType(Scrollable).hitTestable().first,
              const Offset(0, -450),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: '$page after scrolling',
            );
          }
        }
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        for (var i = 0; i < 5; i++) {
          await tester.drag(
            find.byType(Scrollable).hitTestable().first,
            const Offset(0, -450),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'Settings');
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  }
}
