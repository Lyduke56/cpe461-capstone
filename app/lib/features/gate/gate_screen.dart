import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/mqtt_service.dart';
import '../../core/ui.dart';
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
      color: gateColor,
      children: [
        GateDrawing(state: status?.state ?? GateState.closed),
        Text(
          status?.state.name.toUpperCase() ?? 'WAITING FOR STATUS',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        if (last?.code == 'GATE_OBSTRUCTION' ||
            last?.code == 'GATE_CLOSE_REFUSED')
          Card(
            color: const Color(0xffffe0b2),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(last!.message),
            ),
          ),
        Wrap(
          spacing: 8,
          children: [
            SensorBadge('Sensor A', status?.sensorA),
            SensorBadge('Sensor B', status?.sensorB),
          ],
        ),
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
              enabled: s.controlsEnabled && !p.pending,
            ),
          ],
        ),
        const Text(
          'Entry: A then B. Exit: B then A. The gateway sensor prevents closing onto an obstruction.',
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
      height: 170,
      child: TweenAnimationBuilder<double>(
        tween: Tween(
          begin: 0,
          end: state == GateState.closed || state == GateState.closing ? 0 : 1,
        ),
        duration: const Duration(milliseconds: 1350),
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
                  child: Container(
                    width: 115,
                    height: 125,
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: gateColor.withValues(alpha: .12),
                      border: Border.all(color: gateColor, width: 5),
                    ),
                    child: const Icon(Icons.fence, size: 90, color: gateColor),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
