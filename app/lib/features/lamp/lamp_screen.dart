import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/app_defaults.dart';
import '../../core/mqtt_service.dart';
import '../../core/ui.dart';
import '../../models/lamp_status.dart';
import 'lamp_provider.dart';

class LampScreen extends StatelessWidget {
  const LampScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = context.watch<LampProvider>(), s = context.watch<MqttService>();
    final status = p.status, on = status?.on ?? false;
    return FeaturePage(
      title: 'Lamp post',
      color: lampColor,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          height: 165,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? const Color(0xffffefb0) : const Color(0xffe5e7eb),
            boxShadow: on
                ? [
                    BoxShadow(
                      color: Colors.amber.withValues(alpha: .3),
                      blurRadius: 36,
                      spreadRadius: 12,
                    ),
                  ]
                : [],
          ),
          child: Icon(
            Icons.light,
            size: 105,
            color: on ? lampColor : Colors.grey,
          ),
        ),
        Text(
          status == null
              ? 'WAITING FOR STATUS'
              : on
              ? 'ON'
              : 'OFF',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        SegmentedButton<LampMode>(
          segments: const [
            ButtonSegment(value: LampMode.auto, label: Text('Auto')),
            ButtonSegment(value: LampMode.forcedOn, label: Text('On')),
            ButtonSegment(value: LampMode.forcedOff, label: Text('Off')),
          ],
          selected: {status?.mode ?? LampMode.auto},
          onSelectionChanged: s.controlsEnabled && !p.pending
              ? (v) => perform(context, () => p.mode(v.first))
              : null,
        ),
        if (p.pending) const LinearProgressIndicator(),
        Text(
          'Light sensor · ${status?.ldr ?? "—"} / 4095',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        SizedBox(
          height: 40,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                Positioned(
                  top: 12,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    value: (status?.ldr ?? 0) / 4095,
                    minHeight: 16,
                    color: lampColor,
                  ),
                ),
                for (final entry in [
                  (lampOnThreshold, Colors.blue.shade700),
                  (lampOffThreshold, Colors.deepOrange.shade700),
                ])
                  Positioned(
                    top: 5,
                    left: (entry.$1 / 4095 * constraints.maxWidth).clamp(
                      0,
                      constraints.maxWidth - 2,
                    ),
                    child: Container(width: 2, height: 30, color: entry.$2),
                  ),
              ],
            ),
          ),
        ),
        Wrap(
          spacing: 24,
          runSpacing: 8,
          children: [
            Text(
              'On: $lampOnThreshold',
              style: TextStyle(color: Colors.blue.shade700),
            ),
            Text(
              'Off: $lampOffThreshold',
              style: TextStyle(color: Colors.deepOrange.shade700),
            ),
          ],
        ),
        Text(
          'Higher readings mean ${ldrHigherIsDarker ? "darker" : "brighter"}. '
          'A moving average, separate thresholds and a one-second delay prevent flickering.',
        ),
      ],
    );
  }
}
