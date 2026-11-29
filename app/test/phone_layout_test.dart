import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
import 'package:smart_house/models/house_event.dart';

class PreviewService extends MqttService {
  PreviewService(super.preferences, super.notifications);
  void refresh() => notifyListeners();
}

void main() {
  testWidgets('phone feature layouts fit and can be previewed', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // Real fonts are only needed when exporting previews; normal tests use Flutter test fonts.
    if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
      await (FontLoader(
        'Lora',
      )..addFont(rootBundle.load('assets/fonts/Lora-Variable.ttf'))).load();
      final artifacts = File(Platform.resolvedExecutable)
          .parent
          .parent
          .parent
          .path;
      final fontPath = File('$artifacts/material_fonts/roboto-regular.ttf');
      if (fontPath.existsSync()) {
        await (FontLoader('Roboto')..addFont(
              Future.value(ByteData.sublistView(fontPath.readAsBytesSync())),
            ))
            .load();
      }
      final iconFont = File(
        '$artifacts/material_fonts/materialicons-regular.otf',
      );
      if (iconFont.existsSync()) {
        await (FontLoader('MaterialIcons')..addFont(
              Future.value(ByteData.sublistView(iconFont.readAsBytesSync())),
            ))
            .load();
      }
    }
    SharedPreferences.setMockInitialValues({});
    final service =
        PreviewService(
            await SharedPreferences.getInstance(),
            NotificationService(),
          )
          ..broker = BrokerState.connected
          ..houseOnline = true
          ..gate = const GateStatus(GateState.open, false, false)
          ..door = const DoorStatus(
            DoorState.closed,
            DoorMode.security,
            false,
            true,
            true,
            false,
          )
          ..lamp = const LampStatus(true, LampMode.auto, 2800);
    service.events.addAll([
      HouseEvent(
        feature: 'door',
        level: 'info',
        code: 'DOOR_VISITOR',
        message: 'A visitor is at the front door.',
        uptime: 120,
        receivedAt: DateTime(2026, 11, 29, 10, 32),
      ),
      HouseEvent(
        feature: 'gate',
        level: 'warning',
        code: 'GATE_OBSTRUCTION',
        message: 'Gate closing paused. Check the gateway.',
        uptime: 90,
        receivedAt: DateTime(2026, 11, 29, 10, 30),
      ),
    ]);
    final boundary = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: HouseApp(service: service, connectOnStart: false),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> capture(String name) async {
      expect(tester.takeException(), isNull);
      if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
        await tester.runAsync(() async {
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await render.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final path = File('../.tooling/previews/$name.png')
            ..parent.createSync(recursive: true);
          path.writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    }

    await capture('dashboard');
    for (final title in ['Gate', 'Door', 'Lamp', 'Activity']) {
      await tester.tap(find.text(title).last);
      await tester.pumpAndSettle();
      await capture(title.toLowerCase());
    }
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await capture('settings');
    await tester.tap(find.text('Cloud').last);
    await tester.pumpAndSettle();
    await capture('settings-cloud');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    service.door = const DoorStatus(
      DoorState.closed,
      DoorMode.security,
      true,
      false,
      false,
      false,
    );
    service.refresh();
    await tester.pumpAndSettle();
    await capture('alarm');
    service.broker = BrokerState.disconnected;
    service.houseOnline = false;
    service.door = const DoorStatus(
      DoorState.closed,
      DoorMode.security,
      false,
      false,
      false,
      false,
    );
    service.refresh();
    await tester.pumpAndSettle();
    await capture('offline');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
