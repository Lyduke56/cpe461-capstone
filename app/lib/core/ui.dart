import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'mqtt_service.dart';

const gateColor = Color(0xff147d92),
    doorColor = Color(0xff6551a3),
    lampColor = Color(0xffa56915);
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
  });
  final String label;
  final IconData icon;
  final Future<void> Function() action;
  final bool enabled;
  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: !widget.enabled || busy
        ? null
        : () async {
            setState(() => busy = true);
            await perform(context, widget.action);
            if (mounted) setState(() => busy = false);
          },
    icon: busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(widget.icon),
    label: Text(widget.label),
  );
}

class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<MqttService>();
    return Card(
      color: s.controlsEnabled
          ? const Color(0xffdcefe6)
          : const Color(0xffffebcf),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${s.profile.label} · ${s.connectionLabel}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('House ${s.houseOnline ? "online" : "offline"}'),
            if (!s.controlsEnabled) Text(s.disabledReason),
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
  });
  final String title;
  final Color color;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
    children: [
      const ConnectionBanner(),
      const SizedBox(height: 20),
      Text(
        title,
        style: Theme.of(context).textTheme.headlineMedium
            ?.copyWith(color: color),
      ),
      const SizedBox(height: 20),
      ...children.expand((w) => [w, const SizedBox(height: 16)]),
    ],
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
      color: active == true ? Colors.green.shade700 : Colors.grey,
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
    lowerBound: .45,
    upperBound: 1,
  );
  @override
  void initState() {
    super.initState();
    if (widget.active) {
      controller.repeat(reverse: true);
    } else {
      controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(Pulse old) {
    super.didUpdateWidget(old);
    if (old.active == widget.active) return;
    if (widget.active) {
      controller.repeat(reverse: true);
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
