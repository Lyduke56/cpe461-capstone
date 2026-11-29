import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/mqtt_service.dart';
import '../../core/ui.dart';
import '../../core/motion.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String filter = 'all';
  bool alertsOnly = false;

  Future<void> clearActivity(MqttService service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear activity?'),
        content: const Text(
          'This removes all events from this app session, including events hidden by filters.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep activity'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) service.clearEvents();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<MqttService>();
    final events = s.events
        .where(
          (e) =>
              (filter == 'all' || e.feature == filter) &&
              (!alertsOnly || e.level != 'info'),
        )
        .toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('HOME / JOURNAL'),
                    const SizedBox(height: 8),
                    Text(
                      'Activity',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Updates and alerts from this app session.',
                      style: TextStyle(color: houseMuted),
                    ),
                    const SizedBox(height: 20),
                    const ConnectionBanner(),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final value in ['all', 'gate', 'door', 'lamp'])
                          ChoiceChip(
                            label: Text(
                              value == 'all' ? 'All devices' : readable(value),
                            ),
                            selected: filter == value,
                            onSelected: (_) => setState(() => filter = value),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        FilterChip(
                          avatar: const Icon(
                            Icons.warning_amber_rounded,
                            size: 18,
                          ),
                          label: const Text('Warnings & alerts'),
                          selected: alertsOnly,
                          onSelected: (value) =>
                              setState(() => alertsOnly = value),
                        ),
                        TextButton.icon(
                          onPressed: s.events.isEmpty
                              ? null
                              : () => clearActivity(s),
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Clear activity'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${events.length} ${events.length == 1 ? 'event' : 'events'} · newest first',
                      style: const TextStyle(color: houseMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            if (events.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                sliver: SliverToBoxAdapter(
                  child: SectionCard(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.history,
                            size: 44,
                            color: houseMuted,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            s.events.isEmpty
                                ? 'No activity yet'
                                : 'No matching events',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.events.isEmpty
                                ? 'Device updates will appear here when your house sends them.'
                                : 'Try another device or reset your filters.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: houseMuted),
                          ),
                          if (filter != 'all' || alertsOnly) ...[
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: () => setState(() {
                                filter = 'all';
                                alertsOnly = false;
                              }),
                              child: const Text('Reset filters'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                sliver: SliverList.builder(
                  itemCount: events.length,
                  itemBuilder: (context, index) {
                    final e = events[index];
                    final color = e.level == 'alert'
                        ? houseDanger
                        : e.level == 'warning'
                        ? houseWarning
                        : featureColor(e.feature);
                    final date = MaterialLocalizations.of(context)
                        .formatShortDate(e.receivedAt);
                    final time = TimeOfDay.fromDateTime(e.receivedAt)
                        .format(context);
                    return Entrance(
                      key: ValueKey(e),
                      order: index,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Icon(
                                    e.level == 'info'
                                        ? featureIcon(e.feature)
                                        : Icons.warning_amber_rounded,
                                    color: color,
                                    size: 20,
                                  ),
                                  Text(
                                    readable(e.feature),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  StatusPill(readable(e.level), color: color),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(e.message),
                              const SizedBox(height: 8),
                              Text(
                                '$date · $time',
                                style: const TextStyle(
                                  color: houseMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
