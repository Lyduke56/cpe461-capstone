# Smart House companion

See the [root setup guide](../README.md), [MQTT contract](../docs/mqtt-contract.md)
and [certificate instructions](assets/certs/README.md).
Copy lib/config/app_defaults.example.dart to lib/config/app_defaults.dart before
running pub get. The setup script at ../tools/setup.ps1 does this without
overwriting existing settings.

Run `flutter pub get`, `flutter analyze`, `flutter test`, then `flutter run` on an
Android device. Android SDK/Java setup is checked by `flutter doctor`.
Cloud requires the app's own certificate assets; Local needs none.
Settings stores both profiles and the active profile locally.

Android minSdk is 23; the notification permission is requested at runtime.
The main manifest explicitly allows local cleartext transport. Cloud still uses
a validating SecurityContext and mutual TLS. Certificate presence does not prove
validity; the connection result reports TLS/authentication failures.

Notifications depend on the app process receiving MQTT. Android/iOS can suspend
it in the background. Fully closed-app push delivery and a foreground service
are outside this classroom build. Return to the app to reconnect and synchronize.

iOS scaffolding is included; signing, Xcode build and real-device local-network
permission behavior must be verified on macOS before claiming iOS support.
