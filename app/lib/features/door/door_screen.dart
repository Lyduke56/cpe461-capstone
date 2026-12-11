import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/mqtt_service.dart';
import '../../core/ui.dart';
import '../../core/app_theme.dart';
import '../../core/device_illustrations.dart';
import '../../models/door_status.dart';
import 'door_provider.dart';

/// The door has no automatic movement, so "closed" is shown as locked.
String doorStateLabel(DoorState s) => switch (s) {
  DoorState.closed => 'Locked',
  DoorState.opening => 'Opening',
  DoorState.open => 'Open',
  DoorState.closing => 'Locking',
};

class DoorScreen extends StatelessWidget {
  const DoorScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.watch<DoorProvider>(), s = context.watch<MqttService>();
    final status = p.status, enabled = s.controlsEnabled && !p.pending;
    return FeaturePage(
      title: 'Door',
      subtitle: 'Open or lock your door, and see when someone is near it.',
      color: doorColor,
      alert: s.controlsEnabled && status?.visitor == true
          ? const VisitorCard()
          : null,
      children: [
        DeviceOverview(
          state: status == null ? null : doorStateLabel(status.state),
          color: doorColor,
          drawing: SizedBox(
            height: 130,
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: 0,
                end:
                    status?.state == DoorState.open ||
                        status?.state == DoorState.opening
                    ? 1
                    : 0,
              ),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 1350),
              builder: (context, value, _) => Center(
                child: Transform(
                  alignment: Alignment.centerLeft,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, .002)
                    ..rotateY(-value * 1.25),
                  child: const SizedBox(
                    width: 90,
                    height: 120,
                    child: TimberPanel(door: true),
                  ),
                ),
              ),
            ),
          ),
        ),
        SectionCard(
          title: 'Door controls',
          subtitle: 'The door only moves when you tap a button.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ActionButton(
                    label: 'Open Door',
                    icon: Icons.door_front_door,
                    action: p.open,
                    enabled: enabled,
                  ),
                  ActionButton(
                    label: 'Lock Door',
                    icon: Icons.lock,
                    action: p.lock,
                    secondary: true,
                    enabled: enabled,
                  ),
                ],
              ),
              if (p.pending) const CommandProgress(),
            ],
          ),
        ),
        SectionCard(
          title: 'Security mode',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<DoorMode>(
                showSelectedIcon: false,
                emptySelectionAllowed: status == null,
                segments: const [
                  ButtonSegment(value: DoorMode.normal, label: Text('Normal')),
                  ButtonSegment(
                    value: DoorMode.security,
                    label: Text('Security'),
                  ),
                ],
                selected: status == null ? {} : {status.mode},
                onSelectionChanged: enabled
                    ? (v) => perform(context, () => p.mode(v.first))
                    : null,
              ),
              const SizedBox(height: 12),
              Text(
                status == null
                    ? 'The current mode will appear when the house reports its status.'
                    : status.mode == DoorMode.normal
                    ? 'Normal: the door sensor is shown below but does not alert you.'
                    : 'Security: you get a notification when someone stays near the door.',
              ),
              if (p.pending) const CommandProgress(),
            ],
          ),
        ),
        SectionCard(
          title: 'Door sensor',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SensorBadge(
                'Someone near',
                s.controlsEnabled ? status?.near : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class VisitorCard extends StatelessWidget {
  const VisitorCard({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: const Card(
      color: Color(0xffefe1c9),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.person_pin_circle, size: 46, color: houseWarning),
            Text(
              'Someone is near your door',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: houseWarning,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Security mode detected a person at the door. The door stays as it is until you open or lock it.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
