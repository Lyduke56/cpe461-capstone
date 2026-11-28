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

void main() {
  testWidgets('phone feature layouts fit and can be previewed', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // Real fonts are only needed when exporting previews; normal tests use Flutter test fonts.
    if (const bool.fromEnvironment('CAPTURE_PREVIEWS')) {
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
        MqttService(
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
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
