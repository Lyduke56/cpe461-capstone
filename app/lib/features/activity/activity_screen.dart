import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/mqtt_service.dart';
import '../../core/ui.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String filter = 'all';
  @override
  Widget build(BuildContext context) {
    final s = context.watch<MqttService>();
    final events = s.events
        .where((e) => filter == 'all' || e.feature == filter)
        .toList();
    return Column(
      children: [
        const Padding(padding: EdgeInsets.all(8), child: ConnectionBanner()),
        Wrap(
          spacing: 8,
          children: [
            for (final value in ['all', 'gate', 'door', 'lamp'])
              FilterChip(
                label: Text(value),
                selected: filter == value,
                onSelected: (_) => setState(() => filter = value),
              ),
            IconButton(
              tooltip: 'Clear activity',
              onPressed: s.clearEvents,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        Expanded(
          child: events.isEmpty
              ? const Center(child: Text('No events received this session.'))
              : ListView.builder(
                  itemCount: events.length,
                  itemBuilder: (context, index) {
                    final e = events[index],
                        t = TimeOfDay.fromDateTime(events[index].receivedAt)
                            .format(context);
                    final color = e.level == 'alert'
                        ? Colors.red
                        : e.level == 'warning'
                        ? Colors.orange.shade800
                        : featureColor(e.feature);
                    return ListTile(
                      leading: Icon(
                        featureIcon(e.feature),
                        color: featureColor(e.feature),
                      ),
                      title: Text(e.message),
                      subtitle: Text('${e.feature} · $t'),
                      trailing: Chip(
                        label: Text(e.level, style: TextStyle(color: color)),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
