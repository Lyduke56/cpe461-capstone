import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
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
  const DashboardScreen({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;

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
    final cards = [
      _DeviceCard(
        feature: 'gate',
        title: 'Gate',
        state: g.status == null
            ? 'Waiting for status'
            : readable(g.status!.state.name),
        detail: 'Driveway access',
        onDetails: () => onNavigate(1),
        action: ActionButton(
          label: gateOpen ? 'Close Gate' : 'Open Gate',
          icon: Icons.fence,
          action: gateOpen ? g.close : g.open,
          enabled: s.controlsEnabled && !g.pending,
        ),
        pending: g.pending,
      ),
      _DeviceCard(
        feature: 'door',
        title: 'Door',
        state: d.status == null
            ? 'Waiting for status'
            : doorStateLabel(d.status!.state),
        detail: d.status == null
            ? 'Entry & security'
            : d.status!.mode == DoorMode.normal
            ? 'Normal mode'
            : d.status!.visitor
            ? 'Someone is near the door'
            : 'Security mode',
        onDetails: () => onNavigate(2),
        action: ActionButton(
          label: doorOpen ? 'Lock Door' : 'Open Door',
          icon: Icons.door_front_door,
          action: doorOpen ? d.lock : d.open,
          enabled: s.controlsEnabled && !d.pending,
        ),
        pending: d.pending,
      ),
      _DeviceCard(
        feature: 'lamp',
        title: 'Lamp post',
        state: l.status == null
            ? 'Waiting for status'
            : l.status!.on
            ? 'On'
            : 'Off',
        detail: l.status == null
            ? 'Outdoor lighting'
            : lampModeLabel(l.status!.mode.name),
        onDetails: () => onNavigate(3),
        action: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionButton(
              label: l.status?.on == true ? 'Turn off' : 'Turn on',
              icon: Icons.light,
              action: () => l.mode(
                l.status?.on == true ? LampMode.forcedOff : LampMode.forcedOn,
              ),
              enabled: s.controlsEnabled && !l.pending,
            ),
            if (l.status?.mode != LampMode.auto)
              ActionButton(
                label: 'Auto',
                icon: Icons.auto_awesome,
                secondary: true,
                action: () => l.mode(LampMode.auto),
                enabled: s.controlsEnabled && !l.pending,
              ),
          ],
        ),
        pending: l.pending,
      ),
    ];
    return FeaturePage(
      title: 'Your smart house',
      eyebrow: 'HOME / OVERVIEW',
      color: houseInk,
      subtitle: 'Your home, at a glance.',
      alert: s.controlsEnabled && d.status?.visitor == true
          ? const VisitorCard()
          : null,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Your devices',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Text(
              '3 devices',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: houseMuted),
            ),
          ],
        ),
        if (!s.controlsEnabled &&
            (g.status != null || d.status != null || l.status != null))
          const Text(
            'Showing last reported states. Controls will return when the house reconnects.',
            style: TextStyle(color: houseMuted),
          ),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final card in cards)
                SizedBox(
                  width: constraints.maxWidth >= 620
                      ? (constraints.maxWidth - 16) / 2
                      : constraints.maxWidth,
                  child: card,
                ),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                'Recent activity',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton(
              onPressed: () => onNavigate(4),
              child: const Text('View all'),
            ),
          ],
        ),
        SectionCard(
          child: s.events.isEmpty
              ? const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.history, color: houseMuted),
                    SizedBox(height: 12),
                    Text(
                      'A quiet start',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Updates from your house will appear here.',
                      style: TextStyle(color: houseMuted),
                    ),
                  ],
                )
              : Column(
                  children: [
                    for (final e in s.events.take(3))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          e.level == 'alert'
                              ? Icons.warning_amber_rounded
                              : featureIcon(e.feature),
                          color: e.level == 'alert'
                              ? Theme.of(context).colorScheme.error
                              : featureColor(e.feature),
                        ),
                        title: Text(e.message),
                        subtitle: Text(
                          '${readable(e.feature)} · ${TimeOfDay.fromDateTime(e.receivedAt).format(context)}',
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.feature,
    required this.title,
    required this.state,
    required this.detail,
    required this.onDetails,
    required this.action,
    required this.pending,
  });
  final String feature, title, state, detail;
  final VoidCallback onDetails;
  final Widget action;
  final bool pending;
  @override
  Widget build(BuildContext context) {
    final color = featureColor(feature);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tooltip(
            message: '$title details',
            child: InkWell(
              onTap: onDetails,
              borderRadius: BorderRadius.circular(10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(featureIcon(feature), color: color, size: 26),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            detail,
                            style: const TextStyle(
                              color: houseMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: houseMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(
                state,
                color: state == 'Waiting for status'
                    ? houseMuted
                    : state == 'Warning'
                    ? houseWarning
                    : color,
              ),
              action,
            ],
          ),
          if (pending) const CommandProgress(),
        ],
      ),
    );
  }
}
