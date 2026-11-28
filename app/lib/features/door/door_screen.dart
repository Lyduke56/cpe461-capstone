import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/mqtt_service.dart';
import '../../core/ui.dart';
import '../../models/door_status.dart';
import 'door_provider.dart';

class DoorScreen extends StatelessWidget {
  const DoorScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.watch<DoorProvider>(), s = context.watch<MqttService>();
    final status = p.status, enabled = s.controlsEnabled && !p.pending;
    return FeaturePage(
      title: 'Door security',
      color: doorColor,
      children: [
        if (status?.alarm == true) AlarmCard(provider: p),
        SizedBox(
          height: 160,
          child: TweenAnimationBuilder<double>(
            tween: Tween(
              begin: 0,
              end:
                  status?.state == DoorState.open ||
                      status?.state == DoorState.opening
                  ? 1
                  : 0,
            ),
            duration: const Duration(milliseconds: 1350),
            builder: (context, value, _) => Center(
              child: Transform(
                alignment: Alignment.centerLeft,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, .002)
                  ..rotateY(-value * 1.25),
                child: Container(
                  width: 90,
                  height: 145,
                  decoration: BoxDecoration(
                    color: doorColor.withValues(alpha: .2),
                    border: Border.all(color: doorColor, width: 5),
                  ),
                  child: const Align(
                    alignment: Alignment.centerRight,
                    child: Icon(Icons.circle, size: 12, color: doorColor),
                  ),
                ),
              ),
            ),
          ),
        ),
        Text(
          status?.state.name.toUpperCase() ?? 'WAITING FOR STATUS',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        SegmentedButton<DoorMode>(
          segments: const [
            ButtonSegment(
              value: DoorMode.auto,
              label: Text('Auto Door'),
              icon: Icon(Icons.sensor_door),
            ),
            ButtonSegment(
              value: DoorMode.security,
              label: Text('Security'),
              icon: Icon(Icons.shield),
            ),
          ],
          selected: {status?.mode ?? DoorMode.auto},
          onSelectionChanged: enabled
              ? (v) => perform(context, () => p.mode(v.first))
              : null,
        ),
        if (p.pending) const LinearProgressIndicator(),
        if (status?.visitor == true)
          const Card(
            child: ListTile(
              leading: Icon(Icons.person),
              title: Text('Visitor at the door'),
            ),
          ),
        Wrap(
          spacing: 8,
          children: [
            SensorBadge('Outside', status?.outside),
            SensorBadge('Inside', status?.inside),
          ],
        ),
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
              label: 'Close Door',
              icon: Icons.lock,
              action: p.close,
              enabled: enabled,
            ),
          ],
        ),
        const Text(
          'Auto Door gives detected people priority over a close command. Security mode keeps the door closed until you open it.',
        ),
      ],
    );
  }
}

class AlarmCard extends StatelessWidget {
  const AlarmCard({super.key, required this.provider});
  final DoorProvider provider;
  @override
  Widget build(BuildContext context) => Pulse(
    active: true,
    child: Card(
      color: const Color(0xffffd9d9),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 46,
              color: Colors.red,
            ),
            const Text(
              'HOUSE ALARM',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 24,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 12),
            ActionButton(
              label: 'Disarm Alarm',
              icon: Icons.shield_outlined,
              action: provider.disarm,
              enabled:
                  context.watch<MqttService>().controlsEnabled &&
                  !provider.pending,
            ),
          ],
        ),
      ),
    ),
  );
}
