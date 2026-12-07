# CPE461 Smart House

One ESP32 controls a two-panel gate, an Auto/Security door and an automatic lamp
post. The Flutter Android app monitors the house and sends absolute commands.
Hardware continues working through sensors and Serial when networking is down.

## Network modes

Simulation:

```mermaid
flowchart LR
  W[Wokwi ESP32 on Wokwi-GUEST] <-->|MQTT mutual TLS 8883| A[AWS IoT Core]
  P[Flutter app on internet] <-->|MQTT mutual TLS 8883| A
```

Physical demo:

```mermaid
flowchart LR
  E[Real ESP32] <-->|MQTT TCP 1883| M[Mosquitto on laptop]
  P[Flutter app on phone] <-->|MQTT TCP 1883| M
  H[2.4 GHz phone hotspot] --- E
  H --- M
  H --- P
```

The local diagram represents the hotspot network; the host phone can run the app.
If it cannot reach connected clients, use another phone for the app. Disable
client isolation if the hotspot exposes that setting. Internet is unnecessary.

Both modes share the [MQTT contract](docs/mqtt-contract.md). PubSubClient is kept
to match classroom work: **firmware publishes QoS 0**, app commands use QoS 1.
Retained snapshots and sync recover current status; missed events are not
guaranteed. Offline detection uses the broker's Last Will timeout, typically
tens of seconds after abrupt loss, rather than the brief's few-second target.

## Ownership and layout

| Owner | Feature | Firmware | Flutter |
| --- | --- | --- | --- |
| Member 1 | Smart Gate | firmware/src/gate.h and gate.cpp | app/lib/features/gate/ |
| Member 2 | Smart Door Security | firmware/src/door.h and door.cpp | app/lib/features/door/ |
| Member 3 | Smart Lamp Post | firmware/src/lamp.h and lamp.cpp | app/lib/features/lamp/ |

Shared hardware drivers, integration and networking are separate. Each member
should implement, explain, wire and demonstrate their feature on both sides.

Open [smart-house.code-workspace](smart-house.code-workspace). The firmware and
app are separate roots; project docs/broker are available in the third root.
The root [platformio.ini](platformio.ini) is a compatibility entry point for the
original checkout. Use the firmware root for Wokwi so its relative paths resolve.

## Tools and first setup

1. Install [VS Code](https://code.visualstudio.com/) and the PlatformIO IDE,
   Wokwi Simulator and Flutter extensions recommended by the workspace.
   PlatformIO manages the pinned ESP32 framework/toolchain.
2. Install [Flutter stable](https://docs.flutter.dev/install) and follow
   `flutter doctor` to install the Android SDK, accept Android licenses and
   configure an emulator or USB-debugging phone. This app is validated against
   **Flutter 3.50.1 / Dart 3.14.0**.
3. In VS Code, run **Wokwi: Request a new License** and activate it through your
   account. The [official guide](https://docs.wokwi.com/vscode/getting-started)
   covers browser-to-editor activation. Check the current
   [license terms](https://wokwi.com/license): a free trial/open-source license
   is not the same as unrestricted perpetual commercial use.
4. From this repository root in PowerShell, run `./tools/setup.ps1`.
   This copies example configurations only when real files do not already exist.
   Fill the network values in firmware/include/secrets.h and app/lib/config/app_defaults.dart.
   Both sides must use the same DEVICE_ID.
5. On macOS/Linux, copy the three example configuration files manually:
   firmware/include/secrets.example.h → secrets.h,
   firmware/include/aws_certs.example.h → aws_certs.h,
   app/lib/config/app_defaults.example.dart → app_defaults.dart.
6. In app/, run `flutter pub get`. Keep pubspec.lock committed.

The framework is Arduino-ESP32 2.0.17 through espressif32 6.10.0. ESP32Servo 1.1.2
is pinned to its upstream Git tag because that older version was unavailable in
the PlatformIO registry during setup. It matches this framework's LEDC API.
PubSubClient 2.8 and ArduinoJson 7.3.1 are also pinned.

Flutter 3.50 moves Material into the official material_ui package. The app pins
material_ui 1.11.1 and uses its imports, following the
[official migration](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui).

## AWS provisioning

First check whether the school's account permits AWS IoT Core in the selected
region. For an AWS Academy Learner Lab, inspect its current allowed-services
list and ask the lab administrator if IoT Core is unavailable. No cloud fallback
is silently substituted: the classroom simulation needs the agreed AWS broker.

1. In AWS IoT Core, create two things: one for the ESP32 and one for the app.
2. Create a separate X.509 certificate/key pair for each thing. Download the
   certificate and private key during creation; keep them separated and activate
   both certificates.
3. Download **Amazon Root CA 1** from
   [Amazon Trust Services](https://www.amazontrust.com/repository/).
4. Copy [docs/aws-iot-policy.json](docs/aws-iot-policy.json), replacing REGION,
   ACCOUNT_ID and DEVICE_ID with your region, account's 12-digit ID and the
   agreed device ID. Create the policy in IoT Core and attach it to both
   certificates. Attach each certificate to its corresponding thing.
   The supplied policy restricts client IDs and project topics; do not replace
   it with a wildcard policy for the whole account.
5. Copy the ATS device data endpoint from IoT Core Settings into both configs.
   Use its hostname, without mqtt:// or https://.
6. In firmware/include/aws_certs.h, place the ESP32 Root CA, certificate and key
   in the corresponding string constants using raw multiline PEM strings.
7. Place the **app** identity files at:
   app/assets/certs/AmazonRootCA1.pem,
   app/assets/certs/app-certificate.pem.crt,
   app/assets/certs/app-private.pem.key.
   See [the asset instructions](app/assets/certs/README.md).
8. Use the AWS IoT MQTT test client to subscribe to
   `smarthouse/YOUR_DEVICE_ID/#`. Send non-retained commands on the exact
   cmd topics in the contract. Verify retained state, events and command results.

See [AWS resource creation](https://docs.aws.amazon.com/iot/latest/developerguide/create-iot-resources.html)
and [certificate attachments](https://docs.aws.amazon.com/iot/latest/developerguide/attach-to-cert.html).
Firmware synchronizes time before TLS validation. LOCAL does not need time,
certificates, internet or an AWS account.

If port 8883 is blocked, change AWS_PORT to 443 and rebuild the firmware, and
change the Cloud profile's port to 443. Both clients enable `x-amzn-mqtt-ca`
ALPN on that port. This fallback needs an actual connectivity test; it is not
automatically assumed to work.

Secrets, private keys and certificates are ignored by Git. Bundling an app key
is only suitable for this private classroom demo, not public APK distribution.

## Build and simulate

From a PlatformIO terminal at the repository root:

```sh
pio run -d firmware -e wokwi
pio run -d firmware -e esp32dev
pio run -d firmware -e esp32dev-aws
```

The default firmware environment is esp32dev (LOCAL). wokwi adds SIMULATION and
NET_MODE_AWS. esp32dev-aws uses real hardware plus AWS with the configured cloud
WiFi credentials. Exactly one network-mode flag is required.

After building wokwi, open firmware/diagram.json and run **Wokwi: Start Simulator**.
Its configuration points to firmware/.pio/build/wokwi/firmware.bin and .elf.
The slide switches (`gateA` / `gateB`) simulate LOW-active Gate IR sensors; select the
GND position for detected. Both side contacts are driven, including GPIO 34 and
35 which have no internal pull-ups. The Door uses `ultrasonic` (`wokwi-hc-sr04`:
`TRIG` on GPIO 26, `ECHO` on GPIO 33; detected when distance `<= 15 cm`), and the
photoresistor (`ldr:AO`) feeds GPIO 32. Use the photoresistor and ultrasonic
distance controls to vary light and door presence.

Servos use explicitly allocated timer 0 (channels 0, 1 and 8). The simulated
buzzer uses channel 6/timer 3 at 2 kHz. Real hardware drives the active buzzer as
a digital output. Confirm simultaneous motion and sound in the simulator.

Placeholders let the firmware compile without credentials. AWS intentionally
stays disconnected until valid settings/certificates exist; hardware tests
through Serial and sensors remain usable.

## Flash and Serial

```sh
pio run -d firmware -e esp32dev -t upload
pio device monitor -b 115200
```

Select the board's serial port if automatic discovery fails. Acceptable commands
are case-insensitive, one per line:

```text
gate open
gate close
door open
door close
mode auto
mode security
disarm
lamp auto
lamp on
lamp off
status
net info
broker 192.168.43.100
broker port 1883
broker reset
help
```

Broker commands affect LOCAL only. Host/port persist in ESP32 Preferences.
Use net info to confirm mode, WiFi, the ESP32 IP, broker and MQTT connectivity.
Events include their source; state changes and LDR averages print separately.

## Run the app

From app/, run `flutter analyze`, `flutter test`, then `flutter run`.
Choose an Android phone/emulator with `flutter devices` if necessary.
Settings keeps separate Cloud and Local profiles. Switching profile tabs preserves
drafts without changing the active connection; Save & Reconnect saves and activates
the selected profile. Connection feedback reports broker/device readiness and
errors, and missing certificate assets are reported in Cloud.

Home shows broker/device availability, quick controls, device shortcuts and recent
activity. Feature screens group status, controls, sensors, mode guidance and alarm
disarming. Activity holds the newest 200 events from this app session, with device
and severity filters and confirmation before clearing history. Controls require
a connected broker, online house and all three feature statuses. Commands wait
for a new matching status and time out after five seconds.

The [UI/UX improvement plan](docs/ui-ux-plan.md) describes the shared visual system
and validation. Phone navigation adapts to a rail on larger displays; layouts are
checked on narrow phones, with enlarged text, and on tablets.

Android INTERNET and notification permissions are declared. Android 13+
notification permission is requested at runtime. Cleartext transport is explicitly
allowed for the Local profile; Cloud still validates TLS. Android requires
API 23 or newer. Java desugaring is enabled for notifications.

Warnings and alerts produce phone notifications while the app is running and
receiving MQTT. Android/iOS may suspend a background app, so background delivery
is best effort. Fully terminated-app delivery would require a push service;
a foreground service/push backend is not included. Info events go to Activity
and a short snackbar while the app is visible.

An iOS scaffold and local-network usage description are included. iOS signing,
Xcode build, permissions and device behavior require macOS validation.

## Local broker and demo

Follow [local-broker/README.md](local-broker/README.md) for Windows/macOS installs,
the listener configuration, persistence and optional password authentication.

1. Enable a **2.4 GHz** hotspot; ESP32 cannot join a 5 GHz-only hotspot.
2. Connect the laptop and start Mosquitto with the supplied config.
3. Find the laptop's hotspot-facing IPv4 address.
4. Power the ESP32. Run `broker LAPTOP_IP` then `net info` over Serial.
5. In app Settings choose Local (Hotspot), enter that IP and matching device ID,
   then Save & Reconnect.
6. Check Connected, house online and current feature states.
7. Disable hotspot internet and verify the system still works.

Mosquitto 2.x needs `listener 1883 0.0.0.0` for other devices to reach it.
The laptop firewall must allow inbound TCP 1883 on the hotspot's network profile.
Do not use 127.0.0.1 in the phone/ESP32: it refers to each device itself.

## Real wiring and power

Every GPIO is centralized in [firmware/include/config.h](firmware/include/config.h).

| Component | GPIO | Connection |
| --- | --- | --- |
| Gate left servo | 18 | Signal; separate 5V power |
| Gate right servo | 19 | Signal; mirrored angles |
| Door servo | 21 | Signal; remains attached to hold shut |
| Gate IR A | 34 | Module digital OUT; LOW = detected (input-only, no pull-up) |
| Gate IR B | 35 | Module digital OUT; LOW = detected (input-only, no pull-up) |
| Door ultrasonic TRIG | 26 | HC-SR04 `TRIG` output (`OUTSIDE_TRIG_PIN = 26`) |
| Door ultrasonic ECHO | 33 | HC-SR04 `ECHO` via `5V→3.3V` voltage divider (`1 kΩ` / `2 kΩ`); detected `<= 15 cm` |
| Inside door sensor | — | Disabled (`INSIDE_PIN = -1`); single-sensor Door setup |
| Gate button | — | Disabled (`GATE_BUTTON_PIN = -1`); manual control via app/Serial |
| Door button | — | Disabled (`DOOR_BUTTON_PIN = -1`); manual control/disarm via app/Serial |
| Active buzzer | 23 | Module signal; polarity configurable |
| Auto green LED | 22 | GPIO → 220Ω → anode; cathode to GND |
| Security red LED | 4 | GPIO → 220Ω → anode; cathode to GND |
| Lamp white LED | 25 | GPIO → 220Ω → anode; cathode to GND |
| LDR divider / AO | 32 | ADC1 input; 0–3.3V only |

Use GPIO labels, not physical header positions; the simulated board has a
different header layout from a 30-pin real DevKit. GPIO 34 and 35 have no internal
pull-ups. Do not use GPIO 0/2/12/15 or flash pins 6–11.

Power all three SG90 servos from the **separate 5V 2A supply**, not the ESP32's
3.3V regulator. Join the servo supply ground and ESP32 ground. Place a 470µF–1000µF
electrolytic capacitor across servo +5V and ground, observing capacitor polarity,
and a 0.1µF decoupling capacitor across 3.3V and ground.
Avoid connecting two independent +5V outputs together; join grounds and route
servo power separately. This helps prevent ESP32 resets as motors start.

Power IR modules in a configuration that produces a maximum 3.3V GPIO signal;
if a module needs 5V and outputs 5V (such as the 5V HC-SR04 `ECHO` pin), use a
voltage divider (e.g. `1 kΩ` from `ECHO` to `GPIO 33` and `2 kΩ` from `GPIO 33`
to `GND`) or level shifter. Do not feed 5V into any ESP32 input. Verify the active
buzzer module's input current/interface.

For the default higher-is-darker LDR configuration: 3.3V → 10kΩ resistor →
GPIO36/divider junction → LDR → GND. Reversing the divider changes polarity.

## Calibration

- Read the one-second [LDR] averages at room brightness and in darkness.
  Adjust LAMP_ON_THRESHOLD and LAMP_OFF_THRESHOLD in firmware config, keeping
  ON > OFF when higher means darker. If polarity is reversed, flip
  LDR_HIGHER_IS_DARKER and use ON < OFF.
- Copy the same thresholds/polarity to the app defaults for the display.
- Tune each FC-51 potentiometer for the actual toy car/figure distance.
  Confirm idle HIGH and detected LOW at the ESP32 input, not just the module LED.
- Position Gate A at the gateway and Gate B about one car length inside.
  Verify A→B for entry and B→A for exit.
- Calibrate servo angles mechanically before fastening panels. Avoid forcing
  an SG90 against a stop. Default mirrored gate angles are 0/180 closed, 90/90 open.

## Verification

Run `./tools/test-firmware.ps1` with g++ available to test the real feature state
machines without Arduino or hardware. The tests compile with warnings as errors.
Flutter tests also include a real loopback TCP MQTT peer, covering subscriptions,
sync, reported-state acknowledgements, malformed payload handling and event limits.

Use the full [acceptance checklist](docs/acceptance-tests.md) for the Wokwi/AWS
and physical phases. Build/test results do not substitute for servo, sensor,
certificate, hotspot, notification and power tests on the actual target.

### Results in this checkout (2026-11-28)

- All three firmware environments compile successfully using example credentials.
- Native feature, motion, event-cooldown and timer-rollover assertions pass.
- Flutter analysis reports no issues; all 16 tests pass, including the TCP MQTT
  peer, reconnect, profile switching, command timeout and phone layouts.
- Phone previews were rendered and inspected; LDR threshold labels were adjusted
  to remain readable on a narrow screen.
- Android APK and asset-bundle builds are blocked by the missing Android SDK.
  Install it using Android Studio/Flutter doctor, then retry on an Android phone.
- Wokwi execution, live AWS TLS/ALPN, real Mosquitto/hotspot integration, physical
  sensors/servos and phone notifications still require target validation. None
  of the unchecked acceptance items should be presented as completed.

An ignored local Flutter SDK is available under .tooling/flutter in this checkout.
From app/ on Windows, use ../.tooling/flutter/bin/flutter.bat in place of flutter
until you install Flutter on PATH. This SDK and temporary preview images are not
part of the repository; other checkouts need their own Flutter installation.