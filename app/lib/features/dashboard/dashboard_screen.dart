import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/mqtt_service.dart';
import '../../core/ui.dart';
import '../../models/gate_status.dart';
import '../../models/door_status.dart';
import '../../models/lamp_status.dart';
import '../gate/gate_provider.dart';
import '../door/door_provider.dart';
import '../door/door_screen.dart';
import '../lamp/lamp_provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<MqttService>(),
        g = context.watch<GateProvider>(),
        d = context.watch<DoorProvider>(),
        l = context.watch<LampProvider>();
    final gateOpen =
        g.status?.state == GateState.open ||
        g.status?.state == GateState.opening;
    final doorOpen =
        d.status?.state == DoorState.open ||
        d.status?.state == DoorState.opening;
    return FeaturePage(
      title: 'Your smart house',
      color: const Color(0xff24463e),
      children: [
        if (d.status?.alarm == true) AlarmCard(provider: d),
        _card(
          'gate',
          'Gate',
          g.status?.state.name.toUpperCase() ?? 'Waiting',
          ActionButton(
            label: gateOpen ? 'Close Gate' : 'Open Gate',
            icon: Icons.fence,
            action: gateOpen ? g.close : g.open,
            enabled: s.controlsEnabled && !g.pending,
          ),
        ),
        _card(
          'door',
          'Door',
          '${d.status?.state.name.toUpperCase() ?? "Waiting"} · ${d.status?.mode.name ?? "—"}',
          ActionButton(
            label: doorOpen ? 'Close Door' : 'Open Door',
            icon: Icons.door_front_door,
            action: doorOpen ? d.close : d.open,
            enabled: s.controlsEnabled && !d.pending,
          ),
        ),
        _card(
          'lamp',
          'Lamp post',
          l.status == null
              ? 'Waiting for status'
              : '${l.status!.on ? "ON" : "OFF"} · ${l.status!.mode.name}',
          Wrap(
            spacing: 8,
            children: [
              ActionButton(
                label: 'Auto',
                icon: Icons.auto_awesome,
                action: () => l.mode(LampMode.auto),
                enabled: s.controlsEnabled && !l.pending,
              ),
              ActionButton(
                label: l.status?.on == true ? 'Off' : 'On',
                icon: Icons.light,
                action: () => l.mode(
                  l.status?.on == true ? LampMode.forcedOff : LampMode.forcedOn,
                ),
                enabled: s.controlsEnabled && !l.pending,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card(String f, String title, String state, Widget action) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(featureIcon(f), color: featureColor(f)),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  color: featureColor(f),
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(state),
          const SizedBox(height: 16),
          action,
        ],
      ),
    ),
  );
}
