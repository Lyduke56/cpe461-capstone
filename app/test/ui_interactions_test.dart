import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_house/app.dart';
import 'package:smart_house/core/connection_profile.dart';
import 'package:smart_house/core/connection_status.dart';
import 'package:smart_house/core/mqtt_service.dart';
import 'package:smart_house/core/notification_service.dart';
import 'package:smart_house/core/motion.dart';
import 'package:smart_house/models/house_event.dart';

class RecordingService extends MqttService {
  RecordingService(super.preferences, super.notifications);
  final saved = <ConnectionProfile>[];
  void addEvents(Iterable<HouseEvent> values) {
    events.addAll(values);
    notifyListeners();
  }

  @override
  Future<void> saveProfile(
    ConnectionProfile value, {
    bool activate = true,
  }) async {
    saved.add(value);
    profiles[value.kind] = value;
    if (activate) active = value.kind;
  }
}

Future<RecordingService> mount(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  SharedPreferences.setMockInitialValues({});
  final service = RecordingService(
    await SharedPreferences.getInstance(),
    NotificationService(),
  );
  await tester.pumpWidget(HouseApp(service: service, connectOnStart: false));
  await tester.pumpAndSettle();
  return service;
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets(
    'unsaved settings are protected and the save action stays visible',
    (tester) async {
      final service = await mount(tester);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.enterText(field('Broker IP address'), '192.168.10.99');
      await tester.pumpAndSettle();
      expect(find.text('Unsaved connection edits'), findsOneWidget);
      final save = find.widgetWithText(FilledButton, 'Save & Reconnect');
      expect(save.hitTestable(), findsOneWidget);
      await tester.drag(
        find.byType(Scrollable).hitTestable().first,
        const Offset(0, -800),
      );
      await tester.pumpAndSettle();
      expect(save.hitTestable(), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Leave your edits?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('Connections'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard edits'));
      await tester.pumpAndSettle();
      expect(find.text('Your smart house'), findsOneWidget);
      expect(service.saved, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('animated navigation preserves each page scroll position', (
    tester,
  ) async {
    await mount(tester);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    final scroller = find.byType(Scrollable).hitTestable().first;
    await tester.drag(scroller, const Offset(0, -350));
    await tester.pumpAndSettle();
    final offset = tester.state<ScrollableState>(scroller).position.pixels;
    expect(offset, greaterThan(0));
    await tester.tap(find.text('Gate').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .state<ScrollableState>(find.byType(Scrollable).hitTestable().first)
          .position
          .pixels,
      closeTo(offset, .1),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'reduced motion shows navigation immediately without custom animation',
    (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await mount(tester);
      await tester.tap(find.text('Gate').last);
      await tester.pump();
      expect(find.text('Smart gate').hitTestable(), findsOneWidget);
      final transition = tester.widget<FadeTransition>(
        find
            .descendant(
              of: find.byType(PageReveal),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(transition.opacity.value, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('profile drafts survive switching and apply only on save', (
    tester,
  ) async {
    final service = await mount(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Broker IP address'), '192.168.10.42');
    await tester.tap(find.text('Cloud').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(field('AWS IoT endpoint')).controller!.text,
      service.profiles[ProfileKind.cloud]!.host,
    );
    await tester.enterText(field('AWS IoT endpoint'), 'draft.example.com');
    await tester.tap(find.text('Local').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(field('Broker IP address')).controller!.text,
      '192.168.10.42',
    );
    expect(service.active, ProfileKind.local);
    expect(service.broker, BrokerState.disconnected);
    expect(service.saved, isEmpty);
    await tester.tap(find.text('Cloud').last);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextFormField>(field('AWS IoT endpoint')).controller!.text,
      'draft.example.com',
    );
    final save = find.widgetWithText(FilledButton, 'Save & Reconnect');
    await tester.scrollUntilVisible(
      save,
      300,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(service.saved.single.kind, ProfileKind.cloud);
    expect(service.saved.single.host, 'draft.example.com');
    expect(service.active, ProfileKind.cloud);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('invalid settings stay unsaved and show inline field errors', (
    tester,
  ) async {
    final service = await mount(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Broker IP address'), 'https://example.com');
    await tester.enterText(field('Port'), '0');
    final save = find.widgetWithText(FilledButton, 'Save & Reconnect');
    await tester.scrollUntilVisible(
      save,
      300,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(service.saved, isEmpty);
    await tester.scrollUntilVisible(
      field('Broker IP address'),
      -300,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    expect(find.text('Enter a port from 1 to 65535.'), findsOneWidget);
    expect(
      find.text('Enter a hostname or IP without a URL scheme or spaces.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'dashboard shortcuts navigate and unknown modes stay unselected',
    (tester) async {
      await mount(tester);
      await tester.tap(find.byTooltip('Gate details'));
      await tester.pumpAndSettle();
      expect(find.text('Smart gate'), findsOneWidget);
      await tester.tap(find.text('Door').last);
      await tester.pumpAndSettle();
      final doorMode = find.byWidgetPredicate(
        (w) => w is SegmentedButton && w.segments.length == 2,
      );
      expect(
        tester.widget<SegmentedButton<dynamic>>(doorMode).selected,
        isEmpty,
      );
      await tester.tap(find.text('Lamp').last);
      await tester.pumpAndSettle();
      final lampMode = find.byWidgetPredicate(
        (w) => w is SegmentedButton && w.segments.length == 3,
      );
      expect(
        tester.widget<SegmentedButton<dynamic>>(lampMode).selected,
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('activity filters combine and clearing requires confirmation', (
    tester,
  ) async {
    final service = await mount(tester);
    service.addEvents([
      HouseEvent(
        feature: 'gate',
        level: 'warning',
        code: 'GATE_OBSTRUCTION',
        message: 'Gateway obstructed',
        uptime: 1,
        receivedAt: DateTime(2026, 11, 29, 12),
      ),
      HouseEvent(
        feature: 'door',
        level: 'info',
        code: 'DOOR_OPEN',
        message: 'Door opened',
        uptime: 2,
        receivedAt: DateTime(2026, 11, 29, 11),
      ),
    ]);
    await tester.tap(find.text('Activity').last);
    await tester.pumpAndSettle();
    expect(find.text('Gateway obstructed'), findsOneWidget);
    expect(find.text('Door opened'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Door'));
    await tester.pumpAndSettle();
    expect(find.text('Gateway obstructed'), findsNothing);
    expect(find.text('Door opened'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilterChip, 'Warnings & alerts'));
    await tester.pumpAndSettle();
    expect(find.text('No matching events'), findsOneWidget);
    await tester.tap(find.text('Reset filters'));
    await tester.pumpAndSettle();
    expect(find.text('Gateway obstructed'), findsOneWidget);
    await tester.tap(find.text('Clear activity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep activity'));
    await tester.pumpAndSettle();
    expect(service.events, hasLength(2));
    await tester.tap(find.text('Clear activity'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(service.events, isEmpty);
    expect(find.text('No activity yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
