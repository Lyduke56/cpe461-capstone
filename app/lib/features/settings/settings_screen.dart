import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/connection_profile.dart';
import '../../core/connection_status.dart';
import '../../core/mqtt_service.dart';
import '../../core/ui.dart';
import '../../core/motion.dart';

typedef _Draft = ({
  String host,
  String port,
  String deviceId,
  String username,
  String password,
});

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  var form = GlobalKey<FormState>();
  var fieldKeys = List.generate(3, (_) => GlobalKey<FormFieldState<String>>());
  final drafts = <ProfileKind, _Draft>{};
  final originals = <ProfileKind, _Draft>{};
  late ProfileKind selected;
  final host = TextEditingController(),
      port = TextEditingController(),
      deviceId = TextEditingController(),
      username = TextEditingController(),
      password = TextEditingController();
  bool saving = false, showPassword = false;
  bool allowExit = false, confirmingExit = false;
  String? saveResult;
  late Future<bool> certs;

  @override
  void initState() {
    super.initState();
    final s = context.read<MqttService>();
    selected = s.active;
    for (final p in s.profiles.values) {
      drafts[p.kind] = (
        host: p.host,
        port: '${p.port}',
        deviceId: p.deviceId,
        username: p.username,
        password: p.password,
      );
    }
    _load(drafts[selected]!);
    originals.addAll(drafts);
    for (final c in [host, port, deviceId, username, password]) {
      c.addListener(_draftChanged);
    }
    certs = s.certificatesFound();
  }

  _Draft get currentDraft => (
    host: host.text,
    port: port.text,
    deviceId: deviceId.text,
    username: username.text,
    password: password.text,
  );

  bool get hasUnsavedChanges => drafts.keys.any(
    (kind) =>
        (kind == selected ? currentDraft : drafts[kind]) != originals[kind],
  );

  void _draftChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _confirmExit() async {
    if (confirmingExit || saving) return;
    confirmingExit = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave your edits?'),
        content: const Text(
          'Your connection edits have not been saved. Keep editing, or discard them to leave.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard edits'),
          ),
        ],
      ),
    );
    confirmingExit = false;
    if (discard == true && mounted) {
      setState(() => allowExit = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    }
  }

  void _load(_Draft draft) {
    host.text = draft.host;
    port.text = draft.port;
    deviceId.text = draft.deviceId;
    username.text = draft.username;
    password.text = draft.password;
  }

  Future<void> _save() async {
    if (!form.currentState!.validate()) {
      for (final key in fieldKeys) {
        if (key.currentState?.hasError == true) {
          await Scrollable.ensureVisible(
            key.currentContext!,
            alignment: .15,
            duration: motionDuration(context),
          );
          break;
        }
      }
      return;
    }
    FocusScope.of(context).unfocus();
    final s = context.read<MqttService>();
    final p = ConnectionProfile(
      kind: selected,
      host: host.text.trim(),
      port: int.parse(port.text.trim()),
      deviceId: deviceId.text.trim(),
      username: username.text,
      password: password.text,
    );
    setState(() {
      saving = true;
      saveResult = null;
    });
    try {
      await s.saveProfile(p);
      if (mounted) {
        drafts[selected] = currentDraft;
        originals[selected] = currentDraft;
        setState(
          () => saveResult = s.broker == BrokerState.connected
              ? 'Profile saved. Broker connected; device status is shown above.'
              : 'Profile saved. The connection is not ready yet; check the result below.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<MqttService>();
    final cloud = selected == ProfileKind.cloud;
    return PopScope(
      canPop: allowExit || saving || !hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Connections')),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            decoration: const BoxDecoration(
              color: houseSurface,
              border: Border(top: BorderSide(color: houseLine)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hasUnsavedChanges || saveResult != null) ...[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            hasUnsavedChanges
                                ? 'Unsaved connection edits'
                                : 'Profile saved · ${s.connectionLabel}',
                            style: const TextStyle(
                              color: houseMuted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      ActionButton(
                        label: 'Save & Reconnect',
                        busyLabel: 'Connecting…',
                        icon: Icons.sync,
                        action: _save,
                        enabled: !saving,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Form(
                key: form,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Eyebrow('HOME / CONNECTIONS'),
                      const SizedBox(height: 8),
                      Text(
                        'Make yourself at home',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Choose how this app reaches your house.',
                        style: TextStyle(color: houseMuted),
                      ),
                      const SizedBox(height: 20),
                      const ConnectionBanner(showSettingsAction: false),
                      const SizedBox(height: 20),
                      SectionCard(
                        title: 'Connection profile',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SegmentedButton<ProfileKind>(
                              segments: const [
                                ButtonSegment(
                                  value: ProfileKind.cloud,
                                  icon: Icon(Icons.cloud_outlined),
                                  label: Text('Cloud'),
                                ),
                                ButtonSegment(
                                  value: ProfileKind.local,
                                  icon: Icon(Icons.wifi),
                                  label: Text('Local'),
                                ),
                              ],
                              showSelectedIcon: false,
                              selected: {selected},
                              onSelectionChanged: saving
                                  ? null
                                  : (values) {
                                      drafts[selected] = currentDraft;
                                      setState(() {
                                        form = GlobalKey<FormState>();
                                        fieldKeys = List.generate(
                                          3,
                                          (_) =>
                                              GlobalKey<
                                                FormFieldState<String>
                                              >(),
                                        );
                                        selected = values.first;
                                        _load(drafts[selected]!);
                                        saveResult = null;
                                        showPassword = false;
                                      });
                                    },
                            ),
                            const SizedBox(height: 16),
                            Text(
                              cloud
                                  ? 'Cloud connects through AWS IoT using your app certificates and an internet connection.'
                                  : 'Local connects to the laptop running Mosquitto. Keep your phone, laptop, and house on the same hotspot.',
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Edits apply only when you Save & Reconnect.',
                              style: TextStyle(color: houseMuted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      SectionCard(
                        title: cloud
                            ? 'AWS broker details'
                            : 'Local broker details',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              key: fieldKeys[0],
                              controller: host,
                              enabled: !saving,
                              keyboardType: TextInputType.url,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              enableSuggestions: false,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              decoration: InputDecoration(
                                labelText: cloud
                                    ? 'AWS IoT endpoint'
                                    : 'Broker IP address',
                                hintText: cloud
                                    ? 'example-ats.iot.region.amazonaws.com'
                                    : '192.168.43.100',
                                helperText: cloud
                                    ? 'Hostname only, without https:// or a port.'
                                    : 'Use the laptop’s hotspot IP, rather than 127.0.0.1.',
                              ),
                              validator: (value) {
                                final v = value?.trim() ?? '';
                                return v.isEmpty ||
                                        v.contains('://') ||
                                        RegExp(r'\s').hasMatch(v)
                                    ? 'Enter a hostname or IP without a URL scheme or spaces.'
                                    : null;
                              },
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              key: fieldKeys[1],
                              controller: port,
                              enabled: !saving,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              decoration: InputDecoration(
                                labelText: 'Port',
                                helperText: cloud
                                    ? 'Usually 8883; use 443 only if configured.'
                                    : 'Usually 1883 for a local broker.',
                              ),
                              validator: (value) {
                                final n = int.tryParse(value?.trim() ?? '');
                                return n == null || n < 1 || n > 65535
                                    ? 'Enter a port from 1 to 65535.'
                                    : null;
                              },
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              key: fieldKeys[2],
                              controller: deviceId,
                              enabled: !saving,
                              textInputAction: cloud
                                  ? TextInputAction.done
                                  : TextInputAction.next,
                              autocorrect: false,
                              enableSuggestions: false,
                              autovalidateMode:
                                  AutovalidateMode.onUserInteraction,
                              decoration: const InputDecoration(
                                labelText: 'Device ID',
                                helperText: 'Must match the device ID configured on your ESP32.',
                              ),
                              validator: (value) =>
                                  RegExp(r'^[a-zA-Z0-9_-]{1,48}$')
                                      .hasMatch(value?.trim() ?? '')
                                  ? null
                                  : 'Use 1–48 letters, numbers, underscores or hyphens.',
                            ),
                            if (!cloud) ...[
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: username,
                                enabled: !saving,
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                enableSuggestions: false,
                                decoration: const InputDecoration(
                                  labelText: 'Username (optional)',
                                ),
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: password,
                                enabled: !saving,
                                obscureText: !showPassword,
                                textInputAction: TextInputAction.done,
                                autocorrect: false,
                                enableSuggestions: false,
                                decoration: InputDecoration(
                                  labelText: 'Password (optional)',
                                  suffixIcon: IconButton(
                                    tooltip: showPassword
                                        ? 'Hide password'
                                        : 'Show password',
                                    onPressed: saving
                                        ? null
                                        : () => setState(
                                            () => showPassword = !showPassword,
                                          ),
                                    icon: Icon(
                                      showPassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (cloud) ...[
                        const SizedBox(height: 16),
                        SectionCard(
                          title: 'App certificates',
                          child: FutureBuilder<bool>(
                            future: certs,
                            builder: (context, snapshot) => Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  snapshot.data == true
                                      ? Icons.verified_user_outlined
                                      : Icons.info_outline,
                                  color: snapshot.data == true
                                      ? houseGreen
                                      : houseMuted,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    snapshot.connectionState !=
                                            ConnectionState.done
                                        ? 'Checking certificate files…'
                                        : snapshot.data == true
                                        ? 'Certificate files found. The connection check will verify that they work.'
                                        : 'Certificate files are missing. Add the root CA, app certificate, and private key to the app assets before connecting.',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      if (saveResult != null) ...[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            saveResult!,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (s.error != null)
                        SectionCard(
                          title: 'Connection needs attention',
                          child: Text(
                            s.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      const Text(
                        'Cloud validates certificates. Local uses plain MQTT on your private hotspot. After a sudden power loss, the house may take tens of seconds to be marked offline.',
                        style: TextStyle(color: houseMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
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
