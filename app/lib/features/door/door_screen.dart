import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/mqtt_service.dart';
import '../../core/ui.dart';
import '../../core/app_theme.dart';
import '../../core/device_illustrations.dart';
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
      subtitle: 'Welcome visitors and choose how your entry responds.',
      color: doorColor,
      alert: status?.alarm == true ? AlarmCard(provider: p) : null,
      children: [
        DeviceOverview(
          state: status == null ? null : readable(status.state.name),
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
          subtitle: s.controlsEnabled && status?.visitor == true
              ? 'A visitor is at the door.'
              : null,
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
                    label: 'Close Door',
                    icon: Icons.lock,
                    action: p.close,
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
          title: 'Entry mode',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<DoorMode>(
                showSelectedIcon: false,
                emptySelectionAllowed: status == null,
                segments: const [
                  ButtonSegment(value: DoorMode.auto, label: Text('Auto')),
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
                    : status.mode == DoorMode.auto
                    ? 'Auto opens for detected people. A person at the door takes priority over a close command.'
                    : 'Security keeps the door closed until you open it. Outside detection announces a visitor.',
              ),
              if (p.pending) const CommandProgress(),
            ],
          ),
        ),
        SectionCard(
          title: 'Entry sensors',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SensorBadge(
                'Outside',
                s.controlsEnabled ? status?.outside : null,
              ),
              SensorBadge('Inside', s.controlsEnabled ? status?.inside : null),
            ],
          ),
        ),
      ],
    );
  }
}

class AlarmCard extends StatelessWidget {
  const AlarmCard({super.key, required this.provider});
  final DoorProvider provider;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Card(
      color: const Color(0xfff2dfd7),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 46,
              color: houseDanger,
            ),
            const Text(
              'House alarm is active',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 24,
                color: houseDanger,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Check your entry, then disarm the alarm when it is safe.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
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
