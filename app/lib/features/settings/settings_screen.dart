import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/connection_profile.dart';
import '../../core/mqtt_service.dart';
import '../../core/ui.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late ProfileKind selected;
  final host = TextEditingController(),
      port = TextEditingController(),
      deviceId = TextEditingController(),
      username = TextEditingController(),
      password = TextEditingController();
  String? validation;
  late Future<bool> certs;
  @override
  void initState() {
    super.initState();
    final s = context.read<MqttService>();
    selected = s.active;
    _load(s.profiles[selected]!);
    certs = s.certificatesFound();
  }

  void _load(ConnectionProfile p) {
    host.text = p.host;
    port.text = '${p.port}';
    deviceId.text = p.deviceId;
    username.text = p.username;
    password.text = p.password;
    validation = null;
  }

  Future<void> _save() async {
    final p = ConnectionProfile(
      kind: selected,
      host: host.text.trim(),
      port: int.tryParse(port.text) ?? 0,
      deviceId: deviceId.text.trim(),
      username: username.text,
      password: password.text,
    );
    if (p.validationError != null) {
      setState(() => validation = p.validationError);
      return;
    }
    setState(() => validation = null);
    await context.read<MqttService>().saveProfile(p);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<MqttService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Connections')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const ConnectionBanner(),
          const SizedBox(height: 20),
          SegmentedButton<ProfileKind>(
            segments: const [
              ButtonSegment(
                value: ProfileKind.cloud,
                label: Text('Cloud (AWS)'),
              ),
              ButtonSegment(
                value: ProfileKind.local,
                label: Text('Local (Hotspot)'),
              ),
            ],
            selected: {selected},
            onSelectionChanged: (values) {
              setState(() {
                selected = values.first;
                _load(s.profiles[selected]!);
              });
              perform(context, () => s.saveProfile(s.profiles[selected]!));
            },
          ),
          const SizedBox(height: 20),
          TextField(
            controller: host,
            decoration: InputDecoration(
              labelText: selected == ProfileKind.cloud
                  ? 'AWS IoT endpoint'
                  : 'Broker IP address',
            ),
          ),
          TextField(
            controller: port,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Port'),
          ),
          TextField(
            controller: deviceId,
            decoration: const InputDecoration(labelText: 'Device ID'),
          ),
          if (selected == ProfileKind.local) ...[
            TextField(
              controller: username,
              decoration: const InputDecoration(
                labelText: 'Username (optional)',
              ),
            ),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password (optional)',
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Enter the IP address of the laptop running Mosquitto on the hotspot.',
              ),
            ),
          ] else ...[
            const SizedBox(height: 16),
            FutureBuilder<bool>(
              future: certs,
              builder: (context, snapshot) => Text(
                snapshot.data == true
                    ? 'Certificate files found in app assets.'
                    : 'Certificate files missing. See the certificate setup instructions.',
              ),
            ),
          ],
          if (validation != null)
            Text(validation!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 20),
          ActionButton(
            label: 'Save & Reconnect',
            icon: Icons.sync,
            action: _save,
          ),
          const SizedBox(height: 16),
          Text('Test connection: ${s.connectionLabel}'),
          if (s.error != null)
            Text(s.error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          const Text(
            'Cloud validates certificates. Local uses plain MQTT on your private hotspot. The house may take tens of seconds to be marked offline after a sudden power loss.',
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    for (final c in [host, port, deviceId, username, password]) {
      c.dispose();
    }
    super.dispose();
  }
}
