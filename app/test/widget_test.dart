import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_house/app.dart';
import 'package:smart_house/core/mqtt_service.dart';
import 'package:smart_house/core/notification_service.dart';

void main() {
  testWidgets(
    'offline dashboard explains disabled controls and navigation works',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final service = MqttService(
        await SharedPreferences.getInstance(),
        NotificationService(),
      );
      await tester.pumpWidget(
        HouseApp(service: service, connectOnStart: false),
      );
      await tester.pumpAndSettle();
      expect(find.text('Your smart house'), findsOneWidget);
      expect(find.text('Connect to the broker to use controls.'), findsWidgets);
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Open Gate').first,
      );
      expect(button.onPressed, isNull);
      await tester.tap(find.text('Gate').last);
      await tester.pumpAndSettle();
      expect(find.text('Smart gate'), findsOneWidget);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Broker IP address'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
