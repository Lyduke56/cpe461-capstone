import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/mqtt_service.dart';
import 'core/app_theme.dart';
import 'core/motion.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/gate/gate_screen.dart';
import 'features/gate/gate_provider.dart';
import 'features/door/door_screen.dart';
import 'features/door/door_provider.dart';
import 'features/lamp/lamp_screen.dart';
import 'features/lamp/lamp_provider.dart';
import 'features/activity/activity_screen.dart';
import 'features/settings/settings_screen.dart';

class HouseApp extends StatefulWidget {
  const HouseApp({
    super.key,
    required this.service,
    this.connectOnStart = true,
  });
  final MqttService service;
  final bool connectOnStart;
  @override
  State<HouseApp> createState() => _HouseAppState();
}

class _HouseAppState extends State<HouseApp> {
  final messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<dynamic>? subscription;
  @override
  void initState() {
    super.initState();
    subscription = widget.service.eventStream.listen((e) {
      if (e.level == 'info' &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        messenger.currentState?.showSnackBar(
          SnackBar(
            content: Text(e.message),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });
    if (widget.connectOnStart) {
      unawaited(widget.service.notifications.initialize());
      unawaited(widget.service.connect());
    }
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: widget.service),
      ChangeNotifierProvider(create: (_) => GateProvider(widget.service)),
      ChangeNotifierProvider(create: (_) => DoorProvider(widget.service)),
      ChangeNotifierProvider(create: (_) => LampProvider(widget.service)),
    ],
    child: MaterialApp(
      title: 'Barto-Balay',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messenger,
      theme: houseTheme(),
      home: const _Shell(),
    ),
  );
  @override
  void dispose() {
    unawaited(subscription?.cancel());
    widget.service.dispose();
    super.dispose();
  }
}

class _Shell extends StatefulWidget {
  const _Shell();
  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int index = 0;
  void select(int value) => setState(() => index = value);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final screens = [
      DashboardScreen(onNavigate: select),
      const GateScreen(),
      const DoorScreen(),
      const LampScreen(),
      const ActivityScreen(),
    ];
    final content = PageReveal(
      page: index,
      child: IndexedStack(index: index, children: screens),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.spa_outlined, color: houseGreen, size: 22),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'Barto-Balay',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: index,
                    onDestinationSelected: select,
                    labelType: NavigationRailLabelType.all,
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home),
                        label: Text('Home'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.fence),
                        label: Text('Gate'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.door_front_door),
                        label: Text('Door'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.light),
                        label: Text('Lamp'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.history),
                        label: Text('Activity'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
      bottomNavigationBar: wide
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: houseLine)),
              ),
              child: NavigationBar(
                selectedIndex: index,
                onDestinationSelected: select,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home),
                    label: 'Home',
                  ),
                  NavigationDestination(icon: Icon(Icons.fence), label: 'Gate'),
                  NavigationDestination(
                    icon: Icon(Icons.door_front_door),
                    label: 'Door',
                  ),
                  NavigationDestination(icon: Icon(Icons.light), label: 'Lamp'),
                  NavigationDestination(
                    icon: Icon(Icons.history),
                    label: 'Activity',
                  ),
                ],
              ),
            ),
    );
  }
}
