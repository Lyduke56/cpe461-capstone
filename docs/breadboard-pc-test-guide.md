# Breadboard Wiring & PC-to-Hardware Test Guide

Guide for wiring the Smart House components on a breadboard and testing them directly from a **Windows laptop/PC** (via USB Serial and local Mosquitto CLI) before connecting the phone app.

---

## 1. Breadboard Wiring Reference

Every pin is defined in [firmware/include/config.h](../firmware/include/config.h). Use **GPIO numbers** printed on your ESP32 DevKit, not physical pin positions.

### 1.1 Pinout Table

| Component | ESP32 GPIO | Breadboard / Hardware Connection | Expected Behavior |
| --- | :---: | --- | --- |
| **Gate Left Servo** | `18` | Signal (orange/yellow) → GPIO `18`; **+5V & GND to external 5V 2A supply** | `0°` closed, `90°` open |
| **Gate Right Servo** | `19` | Signal → GPIO `19`; **+5V & GND to external 5V 2A supply** | `180°` closed, `90°` open |
| **Door Servo** | `21` | Signal → GPIO `21`; **+5V & GND to external 5V 2A supply** | `0°` closed, `90°` open |
| **Gate IR A** | `32` | Module digital `OUT` → GPIO `32` (3.3V logic) | `LOW` = detected, `HIGH` = clear |
| **Gate IR B** | `33` | Module digital `OUT` → GPIO `33` (3.3V logic) | `LOW` = detected, `HIGH` = clear |
| **Door Outside Sensor** | `34` | Sensor `OUT` → GPIO `34` *(input-only, no internal pull-up)* | Default firmware: `LOW` = detected |
| **Door Inside Sensor** | `35` | Sensor `OUT` → GPIO `35` *(input-only, no internal pull-up)* | Default firmware: `LOW` = detected |
| **Gate Push Button** | `27` | Button leg 1 → GPIO `27`, leg 2 → `GND` (`INPUT_PULLUP`) | Press pulls `LOW` to toggle gate |
| **Door Push Button** | `14` | Button leg 1 → GPIO `14`, leg 2 → `GND` (`INPUT_PULLUP`) | Press pulls `LOW` to disarm or toggle |
| **Active Buzzer** | `23` | Signal / `+` → GPIO `23`, `-` → `GND` | `HIGH` = sound (`BUZZER_ACTIVE_LOW = false`) |
| **Auto Green LED** | `22` | GPIO `22` → `220 Ω` resistor → LED anode (`+`), cathode (`-`) → `GND` | ON in `AUTO` mode (unless alarm) |
| **Security Red LED** | `4` | GPIO `4` → `220 Ω` resistor → LED anode (`+`), cathode (`-`) → `GND` | Solid ON in `SECURITY`; flashes on alarm |
| **Lamp White LED** | `25` | GPIO `25` → `220 Ω` resistor → LED anode (`+`), cathode (`-`) → `GND` | Mirrors `lamp.on` |
| **LDR Divider** | `36` | `3.3V` → `10 kΩ` resistor → GPIO `36` junction → LDR → `GND` | Higher ADC (`0–4095`) = darker |

> [!CAUTION]
> **Critical Breadboard Safety Rules:**
> 1. **External 5V power for servos:** Power all 3 SG90 servos from a **separate 5V 2A supply**, NOT the ESP32's `3.3V` or `VIN/5V` USB pin. Tie the external supply's **GND** to the ESP32 **GND** rail (common ground), and place a **1000 µF 16V electrolytic capacitor** across the servo `+5V` and `GND` rails (watch `+`/`-` polarity).
> 2. **3.3V max on all inputs:** Never feed a `5V` sensor output directly into `GPIO 32–36`. Power IR modules from `3.3V` if they support it, or use a voltage divider / level shifter.
> 3. **Never leave GPIO `34` or `35` floating:** They are input-only pins with **no internal pull-up or pull-down**. If you only wire one sensor on `GPIO 34`, tie unused `GPIO 35` to idle (`3.3V` for active-LOW, `GND` for active-HIGH) or disable `inside_` in [sensors.cpp](../firmware/src/sensors.cpp).
> 4. **Door motion sensor polarity:** Most PIR motion sensors output `HIGH` when triggered, while [sensors.cpp](../firmware/src/sensors.cpp) currently sets `cfg::IR_ACTIVE_LOW` (`true`) for all 4 sensors. Verify your sensor's idle/triggered voltage with a multimeter or Serial test before finalizing.
> 5. **Avoid strap/flash pins:** Do not move signals onto `GPIO 0, 2, 12, 15` or `6–11`.

---

## 2. Stage 1 — Flash Firmware & Smoke Check

1. Connect the ESP32 to your PC over USB (keep servo 5V supply off during initial wiring check, or ensure common GND is connected first).
2. Flash the local firmware environment (`esp32dev`) from the repository root:
   ```powershell
   pio run -d firmware -e esp32dev -t upload
   ```
3. Open the Serial Monitor (`115200` baud):
   ```powershell
   pio device monitor -b 115200
   ```
4. Confirm you see periodic `[LDR] average=...` lines every second. Type `help` and press Enter to verify Serial input works.

---

## 3. Stage 2 — PC-to-Hardware Test via USB Serial (No Wi-Fi Needed)

Hardware logic runs independently of Wi-Fi/MQTT, so you can validate every servo, sensor, LED, button, and the buzzer over USB Serial first.

### 3.1 Actuator & LED Test Commands
Send one command per line in the Serial Monitor:

| Command | Expected Hardware Result |
| --- | --- |
| `status` | Prints current JSON for `gate`, `door`, and `lamp` |
| `gate open` | Gate Left (`GPIO 18`) sweeps `0° → 90°`, Gate Right (`GPIO 19`) sweeps `180° → 90°`; prints `[GATE] CLOSED -> OPENING`, then `OPENING -> OPEN` |
| `gate close` | Both gate servos sweep back (`0°` / `180°`) unless `Gate IR A` is blocked |
| `door open` | Door servo (`GPIO 21`) sweeps `0° → 90°`; closes automatically `3 s` after both `GPIO 34` and `35` are clear |
| `mode security` | Green LED (`GPIO 22`) turns OFF, Red LED (`GPIO 4`) turns solid ON, door closes if open |
| `mode auto` | Green LED turns ON, Red LED turns OFF (unless alarm is active) |
| `lamp on` | White LED (`GPIO 25`) turns ON immediately |
| `lamp off` | White LED turns OFF immediately |
| `lamp auto` | Lamp returns to LDR threshold control |

> [!TIP]
> Check that no servo strains or buzzes at its end-stop (`0°`, `90°`, `180°`). Adjust angles in [config.h](../firmware/include/config.h#L11-L13) before gluing or mounting servo horns onto the diorama.

### 3.2 Breadboard Sensor & Button Checks

1. **Gate IR A (`GPIO 32`) & Gate IR B (`GPIO 33`):**
   - Run `gate open`.
   - Wave an object in front of **IR A**, then **IR B**, then clear **A** then **B**.
   - Expected: after `1.5 s` clear delay (`GATE_CLEAR_DELAY_MS`), the buzzer (`GPIO 23`) beeps for `1.5 s` (`WARNING`), then the gate closes.
   - Re-open with `gate open`, trigger **IR B** then **IR A**, and clear both → gate **stays open**.
   - While closing, block **IR A** → gate immediately reopens and logs `GATE_OBSTRUCTION`.
2. **Buttons (`GPIO 27` & `GPIO 14`):**
   - Press the Gate button → toggles gate open/close (refuses close if IR A is blocked).
   - Press the Door button → toggles door open/close, or silences `INTRUDER_ALARM` when alarming.
3. **Door Sensor (`GPIO 34`, and `GPIO 35` if used):**
   - Run `mode auto`, trigger the Door sensor → door opens immediately, then closes `3 s` after clearing.
   - Run `mode security`, trigger `GPIO 34` continuously:
     - At `2 s`: `DOOR_VISITOR` event prints; door stays closed.
     - At `10 s`: `INTRUDER_ALARM` prints, Red LED flashes, Buzzer sounds (`300 ms ON / 300 ms OFF`).
     - Send `disarm` (or press Door button) → alarm stops; run `mode auto` if needed.
4. **LDR Calibration (`GPIO 36`):**
   - Run `lamp auto` and watch `[LDR] average=...` in Serial Monitor:
     - Note the average in normal room light and when covered/dark.
     - Default thresholds in [config.h](../firmware/include/config.h#L22): turns **ON** above `2400` after `1 s`, turns **OFF** below `1800` after `1 s`.
     - If your breadboard room light is already `> 1800` or dark is `< 2400`, update `LAMP_ON_THRESHOLD` and `LAMP_OFF_THRESHOLD` in both [config.h](../firmware/include/config.h#L22) and [app_defaults.dart](../app/lib/config/app_defaults.dart).

---

## 4. Stage 3 — PC-to-Hardware Test via Local Mosquitto (PC as MQTT Client)

Once Serial tests pass, test Wi-Fi + MQTT directly from your PC without needing the phone app yet.

1. Connect both your **PC** and the **ESP32** (`HOTSPOT_SSID` / `HOTSPOT_PASSWORD` in [secrets.h](../firmware/include/secrets.h)) to the same 2.4 GHz network/hotspot.
2. Start Mosquitto on the PC from the repository root:
   ```powershell
   .\local-broker\start.ps1
   ```
3. Find your PC's Wi-Fi IPv4 address with `ipconfig`, allow **TCP 1883** in Windows Firewall, and verify in the ESP32 Serial Monitor:
   ```text
   broker <PC_IP>
   net info
   ```
   Confirm `net info` shows `WiFi connected` and `MQTT connected`.
4. **Terminal A (Watch all hardware statuses and events live):**
   ```powershell
   mosquitto_sub -h <PC_IP> -p 1883 -t "smarthouse/<DEVICE_ID>/#" -v
   ```
   (Replace `<PC_IP>` and `<DEVICE_ID>`, e.g. `cpe461-house-demo`. Keep double quotes in Windows PowerShell.)
5. **Terminal B (Send commands from PC to ESP32):**
   Never pass `-r` (retained) on command topics.
   ```powershell
   # Request a fresh full status snapshot
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/system" -m "sync"

   # Gate commands
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/gate" -m "open"
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/gate" -m "close"

   # Door commands
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/door" -m "mode_security"
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/door" -m "disarm"
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/door" -m "mode_auto"
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/door" -m "open"
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/door" -m "close"

   # Lamp commands
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/lamp" -m "on"
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/lamp" -m "off"
   mosquitto_pub -h <PC_IP> -p 1883 -q 1 -t "smarthouse/<DEVICE_ID>/cmd/lamp" -m "auto"
   ```
6. Verify **Terminal A** receives `status/online online`, updated JSON on `status/gate`, `status/door`, `status/lamp`, and live JSON events on `events` when sensors/buttons/commands trigger.

---

## 5. Breadboard Sign-Off Checklist

- [ ] Servos run on external `5V 2A` + `1000 µF` capacitor + shared GND; ESP32 never resets when all servos move together.
- [ ] All sensor signals at ESP32 pins stay `<= 3.3V` and `GPIO 34`/`35` are never left floating.
- [ ] Gate `A -> B` closes after `1.5 s` + warning beep; `B -> A` stays open; blocking `A` stops closing.
- [ ] Door sensor triggers correctly in `AUTO` and `SECURITY` (polarity matches your PIR/IR hardware).
- [ ] LDR `[LDR] average` values calibrated against `LAMP_ON_THRESHOLD` and `LAMP_OFF_THRESHOLD`.
- [ ] PC `mosquitto_sub` / `mosquitto_pub` commands control the hardware and publish updated snapshots.
