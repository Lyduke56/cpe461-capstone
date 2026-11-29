import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../config/app_defaults.dart';
import '../../core/mqtt_service.dart';
import '../../core/ui.dart';
import '../../core/app_theme.dart';
import '../../core/device_illustrations.dart';
import '../../core/motion.dart';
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
      subtitle: 'Manage outdoor lighting, or let the light sensor take over.',
      color: lampColor,
      children: [
        DeviceOverview(
          state: status == null
              ? null
              : on
              ? 'On'
              : 'Off',
          color: lampColor,
          drawing: LampDrawing(on: on),
        ),
        SectionCard(
          title: 'Lighting mode',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<LampMode>(
                showSelectedIcon: false,
                emptySelectionAllowed: status == null,
                segments: const [
                  ButtonSegment(value: LampMode.auto, label: Text('Auto')),
                  ButtonSegment(value: LampMode.forcedOn, label: Text('On')),
                  ButtonSegment(value: LampMode.forcedOff, label: Text('Off')),
                ],
                selected: status == null ? {} : {status.mode},
                onSelectionChanged: s.controlsEnabled && !p.pending
                    ? (v) => perform(context, () => p.mode(v.first))
                    : null,
              ),
              const SizedBox(height: 12),
              Text(
                status == null
                    ? 'The current mode will appear when the house reports its status.'
                    : status.mode == LampMode.auto
                    ? 'Automatic lighting turns on when it gets dark and off when daylight returns.'
                    : 'Manual override is active. Choose Auto to follow the light sensor again.',
              ),
              if (p.pending) const CommandProgress(),
            ],
          ),
        ),
        SectionCard(
          title: 'Ambient light',
          subtitle: s.controlsEnabled
              ? 'Live sensor reading'
              : 'Live reading unavailable',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${s.controlsEnabled ? status?.ldr ?? "—" : "—"} / 4095',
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
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(
                            begin: 0,
                            end: s.controlsEnabled
                                ? (status?.ldr ?? 0) / 4095
                                : 0,
                          ),
                          duration: motionDuration(context, 400),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) =>
                              LinearProgressIndicator(
                                value: value,
                                minHeight: 10,
                                borderRadius: BorderRadius.circular(8),
                                color: lampColor,
                                semanticsLabel: 'Ambient light sensor',
                              ),
                        ),
                      ),
                      for (final entry in [
                        (lampOnThreshold, houseGreen),
                        (lampOffThreshold, houseWood),
                      ])
                        Positioned(
                          top: 5,
                          left: (entry.$1 / 4095 * constraints.maxWidth).clamp(
                            0,
                            constraints.maxWidth - 2,
                          ),
                          child: Container(
                            width: 2,
                            height: 30,
                            color: entry.$2,
                          ),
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
                    style: const TextStyle(color: houseGreen),
                  ),
                  Text(
                    'Off: $lampOffThreshold',
                    style: const TextStyle(color: houseWood),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Higher readings mean ${ldrHigherIsDarker ? "darker" : "brighter"}. '
                'A moving average, separate thresholds and a one-second delay prevent flickering.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
