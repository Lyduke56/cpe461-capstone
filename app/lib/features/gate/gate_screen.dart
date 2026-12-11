import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/mqtt_service.dart';
import '../../core/ui.dart';
import '../../core/device_illustrations.dart';
import '../../core/app_theme.dart';
import '../../models/gate_status.dart';
import 'gate_provider.dart';

class GateScreen extends StatelessWidget {
  const GateScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.watch<GateProvider>(), s = context.watch<MqttService>();
    final status = p.status;
    final warnings = s.events.where((e) => e.feature == 'gate');
    final last = warnings.isEmpty ? null : warnings.first;
    return FeaturePage(
      title: 'Smart gate',
      subtitle: 'Open the gate for a car; it closes once the car is parked.',
      color: gateColor,
      children: [
        DeviceOverview(
          state: status == null ? null : readable(status.state.name),
          color: status?.state == GateState.warning ? houseWarning : gateColor,
          drawing: GateDrawing(state: status?.state ?? GateState.closed),
        ),
        if (last?.code == 'GATE_OBSTRUCTION' ||
            last?.code == 'GATE_CLOSE_REFUSED')
          Card(
            color: const Color(0xffefe1c9),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(last!.message),
            ),
          ),
        SectionCard(
          title: 'Gate controls',
          subtitle: 'Opening is manual. The gate closes by itself when a parked car is detected.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  ActionButton(
                    label: 'Open Gate',
                    icon: Icons.open_in_full,
                    action: p.open,
                    enabled: s.controlsEnabled && !p.pending,
                  ),
                  ActionButton(
                    label: 'Close Gate',
                    icon: Icons.close_fullscreen,
                    action: p.close,
                    secondary: true,
                    enabled: s.controlsEnabled && !p.pending,
                  ),
                ],
              ),
              if (p.pending) const CommandProgress(),
            ],
          ),
        ),
        SectionCard(
          title: 'Parking sensors',
          subtitle: 'Two IR layers at the parking spot. Either one detecting a car closes the gate.',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SensorBadge(
                'Sensor A',
                s.controlsEnabled ? status?.sensorA : null,
              ),
              SensorBadge(
                'Sensor B',
                s.controlsEnabled ? status?.sensorB : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class GateDrawing extends StatelessWidget {
  const GateDrawing({super.key, required this.state});
  final GateState state;
  @override
  Widget build(BuildContext context) => Pulse(
    active: state == GateState.warning,
    child: SizedBox(
      height: 104,
      child: TweenAnimationBuilder<double>(
        tween: Tween(
          begin: 0,
          end: state == GateState.closed || state == GateState.closing ? 0 : 1,
        ),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 1350),
        builder: (context, value, _) => Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final left in [true, false])
                Transform(
                  alignment: left
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, .002)
                    ..rotateY((left ? -1 : 1) * value * math.pi / 2.2),
                  child: const Padding(
                    padding: EdgeInsets.all(2),
                    child: SizedBox(
                      width: 115,
                      height: 88,
                      child: TimberPanel(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
