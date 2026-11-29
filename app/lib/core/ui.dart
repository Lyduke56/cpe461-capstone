import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'mqtt_service.dart';
import 'app_theme.dart';
import 'connection_status.dart';
import 'motion.dart';
import '../features/settings/settings_screen.dart';

const gateColor = houseGreen, doorColor = houseWood, lampColor = houseClay;
Color featureColor(String f) => f == 'gate'
    ? gateColor
    : f == 'door'
    ? doorColor
    : lampColor;
IconData featureIcon(String f) => f == 'gate'
    ? Icons.fence
    : f == 'door'
    ? Icons.door_front_door
    : Icons.light;
String readable(String value) =>
    value.isEmpty ? value : '${value[0].toUpperCase()}${value.substring(1)}';

String lampModeLabel(String value) => switch (value) {
  'auto' => 'Automatic',
  'forcedOn' => 'Manual on',
  'forcedOff' => 'Manual off',
  _ => value,
};

void openSettings(BuildContext context) =>
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
Future<void> perform(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is TimeoutException
                ? 'The house did not respond. Check its status and try again.'
                : '$e',
          ),
        ),
      );
    }
  }
}

class ActionButton extends StatefulWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.action,
    this.enabled = true,
    this.secondary = false,
    this.busyLabel = 'Sending…',
  });
  final String label;
  final IconData icon;
  final Future<void> Function() action;
  final bool enabled;
  final bool secondary;
  final String busyLabel;
  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool busy = false;
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final onPressed = !widget.enabled || busy
        ? null
        : () async {
            setState(() => busy = true);
            await perform(context, widget.action);
            if (mounted) setState(() => busy = false);
          };
    final icon = AnimatedSwitcher(
      duration: motionDuration(context, 160),
      child: busy
          ? const SizedBox(
              key: ValueKey('busy'),
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'Sending command',
              ),
            )
          : Icon(widget.icon, key: ValueKey(widget.icon), size: 20),
    );
    final label = Text(
      busy ? widget.busyLabel : widget.label,
      textAlign: TextAlign.center,
    );
    final button = widget.secondary
        ? OutlinedButton.icon(onPressed: onPressed, icon: icon, label: label)
        : FilledButton.icon(onPressed: onPressed, icon: icon, label: label);
    return Listener(
      onPointerDown: onPressed == null
          ? null
          : (_) => setState(() => pressed = true),
      onPointerUp: (_) => setState(() => pressed = false),
      onPointerCancel: (_) => setState(() => pressed = false),
      child: AnimatedScale(
        scale: pressed ? .975 : 1,
        duration: motionDuration(context, 100),
        curve: Curves.easeOut,
        child: button,
      ),
    );
  }
}

class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({super.key, this.showSettingsAction = true});
  final bool showSettingsAction;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<MqttService>();
    final connecting = s.broker == BrokerState.connecting;
    final ready = s.controlsEnabled;
    final title = ready
        ? 'Your house is connected'
        : connecting
        ? 'Connecting to your house'
        : s.broker == BrokerState.connected
        ? s.houseOnline
              ? 'Syncing device status'
              : 'House is offline'
        : 'Let’s connect your house';
    final color = ready ? houseGreen : houseWarning;
    return AnimatedContainer(
      duration: motionDuration(context, 280),
      decoration: BoxDecoration(
        color: ready ? const Color(0xffe8eadf) : const Color(0xfff0e7d7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: ready ? const Color(0xffd7ddcb) : const Color(0xffe3d4bb),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  ready ? Icons.wifi : Icons.wifi_off,
                  color: color,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${s.profile.label} · ${s.connectionLabel}',
                        style: TextStyle(color: color, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (!ready) ...[
              const SizedBox(height: 10),
              Text(s.disabledReason, style: TextStyle(color: color)),
              if (connecting) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(semanticsLabel: 'Connecting'),
              ],
              if (showSettingsAction)
                TextButton.icon(
                  onPressed: () => openSettings(context),
                  icon: const Icon(Icons.tune, size: 18),
                  label: const Text('Connection settings'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class FeaturePage extends StatelessWidget {
  const FeaturePage({
    super.key,
    required this.title,
    required this.color,
    required this.children,
    this.subtitle,
    this.eyebrow = 'HOUSE / CONTROLS',
    this.alert,
  });
  final String title;
  final Color color;
  final List<Widget> children;
  final String? subtitle;
  final String eyebrow;
  final Widget? alert;
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 800),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Entrance(child: Eyebrow(eyebrow)),
          const SizedBox(height: 8),
          Entrance(
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(color: houseInk),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, style: const TextStyle(color: houseMuted)),
          ],
          const SizedBox(height: 20),
          if (alert != null) ...[alert!, const SizedBox(height: 16)],
          const Entrance(order: 1, child: ConnectionBanner()),
          const SizedBox(height: 20),
          for (var i = 0; i < children.length; i++) ...[
            Entrance(order: i + 2, child: children[i]),
            const SizedBox(height: 16),
          ],
        ],
      ),
    ),
  );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      fontSize: 10,
      letterSpacing: 2.1,
      fontWeight: FontWeight.w500,
      color: houseMuted,
    ),
  );
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.subtitle,
    required this.child,
  });
  final String? title, subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: motionDuration(context, 200),
    alignment: Alignment.topCenter,
    curve: Curves.easeOutCubic,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Text(title!, style: Theme.of(context).textTheme.titleMedium),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: const TextStyle(color: houseMuted)),
              ],
              const SizedBox(height: 16),
            ],
            child,
          ],
        ),
      ),
    ),
  );
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, this.color = houseGreen});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: motionDuration(context, 200),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .065),
      border: Border.all(color: color.withValues(alpha: .18)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: AnimatedSwitcher(
      duration: motionDuration(context, 180),
      child: Text(
        label,
        key: ValueKey(label),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}

class DeviceOverview extends StatelessWidget {
  const DeviceOverview({
    super.key,
    required this.state,
    required this.color,
    required this.drawing,
  });
  final String? state;
  final Color color;
  final Widget drawing;
  @override
  Widget build(BuildContext context) {
    final available = context.watch<MqttService>().controlsEnabled;
    return SectionCard(
      child: Column(
        children: [
          if (state == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Icon(
                Icons.sensors_off,
                size: 64,
                color: color.withValues(alpha: .4),
              ),
            )
          else
            ExcludeSemantics(
              child: Container(
                decoration: BoxDecoration(
                  color: houseBackground,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(70),
                    bottom: Radius.circular(12),
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: drawing,
              ),
            ),
          const SizedBox(height: 12),
          StatusPill(
            state ?? 'Waiting for status',
            color: state == null ? houseMuted : color,
          ),
          const SizedBox(height: 8),
          Text(
            available
                ? 'Reported by your house'
                : 'Live status unavailable${state == null ? '' : ' · last reported state'}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: houseMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class CommandProgress extends StatelessWidget {
  const CommandProgress({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: const Padding(
      padding: EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(),
          SizedBox(height: 8),
          Text(
            'Waiting for the house to confirm…',
            style: TextStyle(color: houseMuted, fontSize: 12),
          ),
        ],
      ),
    ),
  );
}

class SensorBadge extends StatelessWidget {
  const SensorBadge(this.label, this.active, {super.key});
  final String label;
  final bool? active;
  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(
      active == true ? Icons.sensors : Icons.sensors_off,
      color: active == true ? houseGreen : houseMuted,
    ),
    label: Text(
      '$label: ${active == null
          ? "waiting"
          : active!
          ? "detected"
          : "clear"}',
    ),
  );
}

class Pulse extends StatefulWidget {
  const Pulse({super.key, required this.active, required this.child});
  final bool active;
  final Widget child;
  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    lowerBound: .75,
    upperBound: 1,
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Pulse old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (widget.active && !MediaQuery.disableAnimationsOf(context)) {
      if (!controller.isAnimating) controller.repeat(reverse: true);
    } else {
      controller.stop();
      controller.value = 1;
    }
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: controller, child: widget.child);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}
