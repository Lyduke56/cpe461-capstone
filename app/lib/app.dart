import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/mqtt_service.dart';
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
      title: 'Smart House',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messenger,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff266653)),
        scaffoldBackgroundColor: const Color(0xfff5f6f2),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xfff5f6f2)),
      ),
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
  final screens = const [
    DashboardScreen(),
    GateScreen(),
    DoorScreen(),
    LampScreen(),
    ActivityScreen(),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(
        'Smart House',
        style: TextStyle(fontWeight: FontWeight.w700),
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
    body: IndexedStack(index: index, children: screens),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (value) => setState(() => index = value),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Dashboard',
        ),
        NavigationDestination(icon: Icon(Icons.fence), label: 'Gate'),
        NavigationDestination(icon: Icon(Icons.door_front_door), label: 'Door'),
        NavigationDestination(icon: Icon(Icons.light), label: 'Lamp'),
        NavigationDestination(icon: Icon(Icons.history), label: 'Activity'),
      ],
    ),
  );
}
