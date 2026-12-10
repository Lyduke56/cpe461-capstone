# Local Hotspot User Manual (App → Laptop Broker → ESP32 Hardware)

Step-by-step guide for running the Smart House system over a **2.4 GHz mobile hotspot** with **no internet connection** and **no AWS account**.

---

## How the connection works

```text
[Flutter App on Phone] <--- Wi-Fi (TCP 1883) ---> [Mosquitto on Laptop] <--- Wi-Fi (TCP 1883) ---> [Real ESP32]
```

- All three devices (**Phone**, **Laptop**, **ESP32**) must join the **same 2.4 GHz Wi-Fi hotspot**.
- The **Laptop** runs the local MQTT broker (`Mosquitto`) on port `1883`.
- Both the **ESP32** and the **Flutter App** connect to the **Laptop's Wi-Fi IPv4 address** (never `127.0.0.1` and never the phone's gateway IP).
- No certificates or internet access are needed in `Local (Hotspot)` mode.

> [!NOTE]
> Some phones block the hotspot-hosting phone from talking directly to devices connected to its own hotspot. If the app works from a laptop `mosquitto_sub` test but cannot reach the laptop from the hotspot phone itself, install/run the app on a **second phone** joined to the hotspot.

---

## Before you start (Checklist)

- **Laptop (Windows):**
  - [Eclipse Mosquitto](https://mosquitto.org/download/) installed (including client tools).
  - PlatformIO CLI or VS Code PlatformIO IDE installed, plus USB-to-UART driver (CP210x or CH340) for your ESP32 board.
- **Hardware:**
  - SG90 servos powered from a **separate 5V 2A supply** with **common GND** shared with the ESP32 (plus a `470 µF–1000 µF` capacitor across servo `+5V`/`GND` and `0.1 µF` across `3.3V`/`GND`).
  - All ESP32 sensor inputs kept at **3.3V max** (GPIO `32`, `33`, `34`, `35`).
  - Firmware is configured for **2 active-LOW Gate IR sensors** (`GPIO 34`/`35`), **1 Door HC-SR04 ultrasonic sensor** (`TRIG` = `GPIO 26`, `ECHO` = `GPIO 33` via `5V→3.3V` voltage divider, triggers at `<= 15 cm`, `INSIDE_PIN = -1`), and **1 Lamp LDR** (`GPIO 32`).

---

## Step 1: Start the 2.4 GHz Hotspot

1. On the phone providing the hotspot, open **Hotspot / Tethering settings**.
2. Set the Wi-Fi band to **2.4 GHz** explicitly.
   - The ESP32 **cannot** see or connect to a 5 GHz-only hotspot.
3. Turn off **Client Isolation / AP Isolation** if your phone has that setting.
4. Connect your **Laptop** to this hotspot.
   - Optional: Once connected and tested, you can turn off mobile data on the phone—the local system does not need internet.

---

## Step 2: Start the Mosquitto Broker on the Laptop

1. **Check for a conflicting Mosquitto service (Windows):**
   - If Mosquitto was installed as a Windows background service, it may already hold port `1883` with default loopback-only settings (which block the ESP32 and phone).
   - Open `services.msc` (or an Administrator PowerShell) and stop the **Mosquitto Broker** service if it is running:
     ```powershell
     Stop-Service mosquitto
     ```
2. **Start the project broker** from the repository root:
   ```powershell
   .\local-broker\start.ps1
   ```
   - This runs `mosquitto -c mosquitto.conf -v` using [local-broker/mosquitto.conf](file:///c:/Users/ASUS/Desktop/bartobalay/cpe461-capstone/local-broker/mosquitto.conf) (`listener 1883 0.0.0.0`, `allow_anonymous true`).
   - **Keep this terminal window open** while using the system.
3. **Find the Laptop's hotspot IPv4 address** in a second terminal:
   ```powershell
   ipconfig
   ```
   - Look under **Wireless LAN adapter Wi-Fi** → **IPv4 Address** (for example, `192.168.43.100` or `172.20.10.4`).
   - Write this down—this is your `LAPTOP_IP`.
4. **Allow port `1883` in Windows Defender Firewall:**
   - When Windows prompts for firewall access, allow **Public** and **Private** networks (or create an Inbound Rule for **TCP port 1883** on the active network profile).
   - Without this rule, the ESP32 and phone will fail to reach the broker even though the laptop itself can connect.

---

## Step 3: Configure & Upload Firmware to the ESP32

### 3.1 Edit `secrets.h`
Open [firmware/include/secrets.h](file:///c:/Users/ASUS/Desktop/bartobalay/cpe461-capstone/firmware/include/secrets.h) and fill in your hotspot and broker values:

```cpp
constexpr char DEVICE_ID[] = "cpe461-house-demo";
constexpr char HOTSPOT_SSID[] = "YOUR_2_4_GHZ_HOTSPOT_NAME";
constexpr char HOTSPOT_PASSWORD[] = "YOUR_HOTSPOT_PASSWORD";
constexpr char LOCAL_BROKER_HOST[] = "192.168.43.100";  // Replace with your LAPTOP_IP
constexpr unsigned short LOCAL_BROKER_PORT = 1883;
constexpr char LOCAL_USERNAME[] = "";
constexpr char LOCAL_PASSWORD[] = "";
```

- `DEVICE_ID` must match the **Device ID** you enter in the Flutter app (letters, numbers, `_`, `-`, max 48 chars).
- Keep `LOCAL_USERNAME` and `LOCAL_PASSWORD` empty `""` unless you enabled `password_file` in [local-broker/mosquitto.conf](file:///c:/Users/ASUS/Desktop/bartobalay/cpe461-capstone/local-broker/mosquitto.conf).

### 3.2 Flash the ESP32 (`esp32dev`)
Plug the ESP32 into the laptop via USB, then run from the repository root:

```powershell
pio run -d firmware -e esp32dev -t upload
```

- `esp32dev` builds with `-D NET_MODE_LOCAL` (configured in [firmware/platformio.ini](file:///c:/Users/ASUS/Desktop/bartobalay/cpe461-capstone/firmware/platformio.ini)).
- If upload waits on `Connecting........`, hold the **BOOT** button on the ESP32 until flashing begins.

### 3.3 Verify in Serial Monitor
Open the Serial Monitor at `115200` baud:

```powershell
pio device monitor -b 115200
```

Type these commands (one per line, press Enter):
- `net info` — confirm `LOCAL` mode, Wi-Fi connected, ESP32 IP, broker `LAPTOP_IP:1883`, and MQTT connected.
- `status` — prints the current JSON snapshots for `gate`, `door`, and `lamp`.

> [!TIP]
> **Changing the Laptop IP later without reflashing:**  
> If your laptop gets a new hotspot IP on demo day, just plug in USB, open Serial Monitor, and run:
> ```text
> broker 192.168.x.x
> net info
> ```
> The new broker IP is saved in ESP32 non-volatile `Preferences` across reboots. Use `broker reset` to revert to `LOCAL_BROKER_HOST` from `secrets.h`.

---

## Step 4: Set Up & Connect the Flutter App

### 4.1 Install / run the app on your Android phone
1. Enable **USB Debugging** on your Android phone and connect it to the laptop (or confirm `flutter devices` detects it).
2. *(Optional)* Update `defaultLocalHost` and `defaultDeviceId` in [app/lib/config/app_defaults.dart](file:///c:/Users/ASUS/Desktop/bartobalay/cpe461-capstone/app/lib/config/app_defaults.dart) so they pre-fill on first launch.
3. From [app/](file:///c:/Users/ASUS/Desktop/bartobalay/cpe461-capstone/app):
   ```powershell
   flutter pub get
   flutter run
   ```
   - Accept the notification permission prompt on Android 13+ so visitor/intruder alerts appear.

### 4.2 Switch the app to `Local (Hotspot)`
1. Connect the phone running the app to the **2.4 GHz hotspot**.
2. Open the app and go to **Connections** (Settings icon).
3. Select **Local (Hotspot)** at the top.
4. Fill in the fields:
   - **Broker IP address:** `<LAPTOP_IP>` (the IPv4 address from Step 2)
   - **Port:** `1883`
   - **Device ID:** exact same `DEVICE_ID` from `secrets.h` (e.g., `cpe461-house-demo`)
   - **Username (optional)** / **Password (optional):** leave blank
5. Tap **Save & Reconnect**.
6. Verify:
   - **Test connection** reports **Connected**.
   - The Dashboard shows the house **Online** and live states for **Gate**, **Door**, and **Lamp**.

---

## Step 5: Quick Functional Test

Once both the ESP32 and App show **Connected** and **Online**:

1. **Gate:** Tap **Open** in the app → both gate servos sweep to `90°`, then trigger Gate IR A → Gate IR B and clear both → after `1.5 s` clear delay + `1.5 s` `WARNING` state (shown in the app/Serial; no buzzer), the gate closes automatically.
2. **Door:**
   - In **Auto** mode (green LED on): trigger the Door sensor → door opens, then closes `3 s` after clear.
   - Switch to **Security** mode (red LED solid): trigger the outside sensor continuously for `2 s` → `DOOR_VISITOR` notification; keep active `10 s` → `INTRUDER_ALARM` notification in the app and the red LED flashes (software alarm, no buzzer); tap **Disarm** in the app to clear it.
3. **Lamp:** Test **On** / **Off** / **Auto** in the app, then cover/uncover the LDR in **Auto** mode and verify updates appear in the app within ~`2 s`.
4. **Offline test:** Turn off mobile data on the hotspot phone and repeat controls—everything should continue working.

---

## Troubleshooting

| Symptom | Likely Cause | Fix |
| --- | --- | --- |
| ESP32 never connects to Wi-Fi | Hotspot is **5 GHz** or SSID/password typo | Switch hotspot to **2.4 GHz** and double-check `HOTSPOT_SSID` / `HOTSPOT_PASSWORD` in `secrets.h`. |
| Laptop `mosquitto_sub` works, but ESP32 or phone cannot connect | **Windows Firewall** blocking port `1883`, or hotspot **Client Isolation** is on | Allow inbound **TCP 1883** in Windows Firewall; disable client isolation; test app on a second phone if using the hotspot host phone. |
| `start.ps1` fails on port `1883` | Windows Mosquitto service already running on `1883` | Stop the Windows `mosquitto` service (`Stop-Service mosquitto`), then re-run `.\local-broker\start.ps1`. |
| App says **Connected** to broker, but house stays **Offline** / controls disabled | `DEVICE_ID` mismatch, or ESP32 is pointed at old laptop IP | Check `net info` in Serial Monitor; verify `DEVICE_ID` matches in `secrets.h` and app Settings; run `broker <LAPTOP_IP>` in Serial if IP changed. |
| App or ESP32 configured with `127.0.0.1` or `192.168.43.1` | Loopback or phone gateway IP used instead of laptop IP | Run `ipconfig` on the **laptop** and use the laptop's Wi-Fi IPv4 address. |
| Door opens or alarms randomly on its own | Loose `TRIG`/`ECHO` wire, missing voltage divider, or object within `15 cm` | Confirm `TRIG` (`GPIO 26`), `ECHO` (`GPIO 33` via `1 kΩ`/`2 kΩ` divider), `5V` `VCC`, and `GND` are firmly wired, and nothing is within `15 cm` (`DOOR_DETECT_CM` in [config.h](file:///c:/Users/ASUS/Desktop/bartobalay/cpe461-capstone/firmware/include/config.h)). |
| Power brownout / ESP32 resets when gate or door moves | Servos powered from ESP32 3.3V/5V pin | Power all 3 servos from the **external 5V 2A supply** with shared GND and `470 µF–1000 µF` capacitor. |
