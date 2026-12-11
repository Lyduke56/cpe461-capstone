# Smart House Feature Truth Tables

Reference truth tables derived from the firmware implementation in [firmware/src/](../firmware/src/) and pin/threshold constants in [firmware/include/config.h](../firmware/include/config.h).

- Gate IR sensors (`gateA` on GPIO `34`, `gateB` on GPIO `35`) are **active-LOW** (`IR_ACTIVE_LOW = true`, debounced for `50 ms`): `1` (`true`) = detected / blocked, `0` (`false`) = clear.
- Door ultrasonic sensor (`near`, the only door sensor: HC-SR04 `TRIG` on GPIO `26`, `ECHO` on GPIO `33`, sampled every `70 ms` with `120 ms` debounce): `1` (`true`) = object detected at `<= 15 cm` (`DOOR_DETECT_CM = 15.0`), `0` (`false`) = clear (`> 15 cm` or echo timeout).
- Physical buttons are disabled (`GATE_BUTTON_PIN = -1`, `DOOR_BUTTON_PIN = -1`); manual open/close is performed via the app or Serial commands (`toggle()` remains available in firmware unit tests).
- Event codes are rate-limited per code by `EVENT_COOLDOWN_MS` (`5000 ms`).

---

## 1. Smart Gate (`gate.h` / `gate.cpp`)

**States:** `CLOSED`, `OPENING`, `OPEN`, `WARNING`, `CLOSING`  
**Servos:** Left (GPIO 18: `90°` closed, `180°` open), Right (GPIO 19: `90°` closed, `0°` open)

### 1.1 Gate Command Truth Table

Commands come from the app or Serial (`Open`, `Close`). The IR sensors never block a command: `Close` works even while a car is parked in front of them. (`toggle()` in firmware unit tests maps `CLOSED`/`CLOSING` to `Open` and `OPENING`/`OPEN`/`WARNING` to `Close`.)

| Current `state` | Command (`Open` / `Close`) | Next `state` | Servo Target (L / R) | Event Emitted |
| --- | --- | --- | --- | --- |
| `CLOSED` | `Open` | `OPENING` | `180° / 0°` | — (on completion: `GATE_OPENED`) |
| `CLOSING` | `Open` | `OPENING` | `180° / 0°` | — (on completion: `GATE_OPENED`) |
| `WARNING` | `Open` | `OPENING` | `180° / 0°` | — (on completion: `GATE_OPENED`) |
| `OPENING` | `Open` | `OPENING` | `180° / 0°` | None (already opening) |
| `OPEN` | `Open` | `OPEN` | `180° / 0°` | None (already open) |
| `OPENING` | `Close` | `CLOSING` | `90° / 90°` | — (on completion: `GATE_CLOSED`) |
| `OPEN` | `Close` | `CLOSING` | `90° / 90°` | — (on completion: `GATE_CLOSED`) |
| `WARNING` | `Close` | `CLOSING` | `90° / 90°` | — (on completion: `GATE_CLOSED`) |
| `CLOSED` | `Close` | `CLOSED` | `90° / 90°` | None (already closed) |
| `CLOSING` | `Close` | `CLOSING` | `90° / 90°` | None (already closing) |

### 1.2 Gate Sensor & Timer Truth Table

The gate **only opens on a manual command** (app, Serial or button); the sensors never open it. `IR A` (`gateA`) and `IR B` (`gateB`) are two layers of the same parking-spot sensor inside the garage, so `detected = gateA || gateB`. Automatic closing only runs while `state == OPEN`:
- **Arming:** once `detected == 0` continuously for `1000 ms` (`GATE_ARM_MS`, the garage is empty) the gate is armed (`armed_ = 1`).
- **Car parked:** the first `detected == 1` while armed starts `WARNING` and emits `GATE_ENTRY`. The sensors may stay blocked (the car stays parked).
- **Leaving:** a manual `Open` clears `armed_`. A car already parked when the gate opens therefore does not close it, and short gaps (`< 1000 ms`) while it pulls out do not re-arm it.
- There is no gateway sensor, so there is no obstruction reopen and no close refusal.

| Current `state` | `detected` (`A \|\| B`) | Arm / Timer Condition | Next `state` | Event Emitted |
| --- | :---: | --- | --- | --- |
| `OPENING` | `0` or `1` | `left.done() && right.done()` is `0` | `OPENING` | — |
| `OPENING` | `0` or `1` | `left.done() && right.done()` is `1` | `OPEN` | `GATE_OPENED` (`info`) |
| `OPEN` | `0` | Clear `< 1000 ms` | `OPEN` | — |
| `OPEN` | `0` | Clear `>= 1000 ms` (`GATE_ARM_MS`) → `armed_ = 1` | `OPEN` | — |
| `OPEN` | `1` | `armed_ == 0` (car already parked, or leaving) | `OPEN` | — |
| `OPEN` | `1` | `armed_ == 1` (a car has just parked) | `WARNING` | `GATE_ENTRY` (`info`) |
| `WARNING` | `0` or `1` | `< 1500 ms` (`GATE_WARNING_MS`) | `WARNING` | — |
| `WARNING` | `0` or `1` | `>= 1500 ms` (`GATE_WARNING_MS`) | `CLOSING` | — |
| `CLOSING` | `0` or `1` | `left.done() && right.done()` is `0` | `CLOSING` | — |
| `CLOSING` | `0` or `1` | `left.done() && right.done()` is `1` | `CLOSED` | `GATE_CLOSED` (`info`) |

---

## 2. Door (`door.h` / `door.cpp`)

**States:** `CLOSED` (shown as *Locked* in the app), `OPENING`, `OPEN`, `CLOSING`  
**Modes:** `NORMAL` (default), `SECURITY`  
**Servo:** Door (GPIO 21: `90°` closed, `20°` open, 70° inward)

The door is **manual**: only `Open` / `Close` commands move it. The `near` sensor never opens or closes it, and a close is never refused. In `SECURITY`, the sensor only drives the `visitor` indicator.

### 2.1 Door Command Truth Table

| Current `state` | Command | Next `state` | Servo Target | Event Emitted |
| --- | --- | --- | --- | --- |
| `CLOSED` / `CLOSING` | `Open` | `OPENING` | `20°` | — (on completion: `DOOR_OPENED`) |
| `OPENING` / `OPEN` | `Open` | *Unchanged* | `20°` | None |
| `OPEN` / `OPENING` | `Close` (`lock`) | `CLOSING` | `90°` | — (on completion: `DOOR_CLOSED`) |
| `CLOSED` / `CLOSING` | `Close` (`lock`) | *Unchanged* | `90°` | None |
| Any | `mode_normal` (from `SECURITY`) | *Unchanged* | *Unchanged* | `DOOR_MODE_NORMAL`; `visitor = 0` |
| Any | `mode_security` (from `NORMAL`) | *Unchanged* | *Unchanged* | `DOOR_MODE_SECURITY`; `visitor = 0` |
| Any | Mode already selected | *Unchanged* | *Unchanged* | None |

### 2.2 Door Visitor Indicator Truth Table (`SECURITY` only)

In `NORMAL`, `visitor` is always `0` and `near` is only reported in the status.

| `near` | Condition | `visitor` | Event Emitted |
| :---: | --- | :---: | --- |
| `1` | Continuously `< 1000 ms` | *Unchanged* | — |
| `1` | Continuously `>= 1000 ms` (`VISITOR_NOTIFY_MS`) and `visitor == 0` | `1` | `DOOR_VISITOR` (`warning`, phone notification) |
| `1` → `0` → `1` | Gap of any length restarts the `1000 ms` timer | *Unchanged* | — |
| `0` | `visitor == 1`, clear `< 2000 ms` | `1` | — |
| `0` | `visitor == 1`, clear `>= 2000 ms` (`VISIT_CLEAR_MS`) | `0` | — |

---

## 3. Smart Lamp Post (`lamp.h` / `lamp.cpp`)

**Modes:** `AUTO` (default), `FORCED_ON`, `FORCED_OFF`  
**Input:** 12-bit LDR ADC (GPIO 32, `0–4095`), sampled every `200 ms` (`LDR_SAMPLE_MS`) into a 10-sample moving average (`ldr`).  
**Polarity & Thresholds:** `LDR_HIGHER_IS_DARKER = true`, `LAMP_ON_THRESHOLD = 2400`, `LAMP_OFF_THRESHOLD = 1800`, `LAMP_SWITCH_DELAY_MS = 1000 ms`.  
**Output:** Lamp pin (GPIO 22 = `lamp.on`).

### 3.1 Lamp Command Truth Table

| Current `mode` | Current `on` | Command (`Auto` / `On` / `Off`) | Next `mode` | Next `on` | Event Emitted |
| --- | :---: | --- | --- | :---: | --- |
| `AUTO` | `0` or `1` | `Auto` | `AUTO` | *Unchanged* | None (no change) |
| `FORCED_ON` / `FORCED_OFF` | `1` / `0` | `Auto` | `AUTO` | *Held until LDR triggers* | `LAMP_MODE_CHANGED` (`info`) |
| `AUTO` / `FORCED_OFF` | `0` or `1` | `On` | `FORCED_ON` | `1` | `LAMP_MODE_CHANGED` (`info`) |
| `FORCED_ON` | `1` | `On` | `FORCED_ON` | `1` | None (no change) |
| `AUTO` / `FORCED_ON` | `0` or `1` | `Off` | `FORCED_OFF` | `0` | `LAMP_MODE_CHANGED` (`info`) |
| `FORCED_OFF` | `0` | `Off` | `FORCED_OFF` | `0` | None (no change) |

### 3.2 Lamp Sensor & Hysteresis Truth Table

| `mode` | Current `on` | Moving Average `ldr` (`0–4095`) | `crossing` | Duration Condition | Next `on` | Event Emitted |
| --- | :---: | --- | :---: | --- | :---: | --- |
| `FORCED_ON` | `1` | Any | — | — | `1` | — (LDR ignored) |
| `FORCED_OFF` | `0` | Any | — | — | `0` | — (LDR ignored) |
| `AUTO` | `0` | `ldr <= 2400` | `0` | — (pending timer reset) | `0` | — |
| `AUTO` | `0` | `ldr > 2400` (`LAMP_ON_THRESHOLD`) | `1` | `< 1000 ms` | `0` | — |
| `AUTO` | `0` | `ldr > 2400` (`LAMP_ON_THRESHOLD`) | `1` | `>= 1000 ms` (`LAMP_SWITCH_DELAY_MS`) | `1` | `LAMP_NIGHT` (`info`) |
| `AUTO` | `1` | `ldr >= 1800` | `0` | — (pending timer reset) | `1` | — (hysteresis prevents flicker in `1800–2400`) |
| `AUTO` | `1` | `ldr < 1800` (`LAMP_OFF_THRESHOLD`) | `1` | `< 1000 ms` | `1` | — |
| `AUTO` | `1` | `ldr < 1800` (`LAMP_OFF_THRESHOLD`) | `1` | `>= 1000 ms` (`LAMP_SWITCH_DELAY_MS`) | `0` | `LAMP_DAYLIGHT` (`info`) |

---

## 4. Shared Hardware Outputs Truth Table (`house.cpp`)

There are no shared indicator outputs: no buzzer and no Normal/Security mode LEDs.
The door mode, the door visitor indicator and the gate `WARNING` state are signalled in
software only (MQTT status/events → app notifications, Serial logs and `status`).
The only non-servo output is the lamp LED (GPIO 22), which mirrors `lamp.on`.
