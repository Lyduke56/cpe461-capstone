# Smart House Feature Truth Tables

Reference truth tables derived from the firmware implementation in [firmware/src/](../firmware/src/) and pin/threshold constants in [firmware/include/config.h](../firmware/include/config.h).

- Gate IR sensors (`gateA` on GPIO `34`, `gateB` on GPIO `35`) are **active-LOW** (`IR_ACTIVE_LOW = true`, debounced for `50 ms`): `1` (`true`) = detected / blocked, `0` (`false`) = clear.
- Door ultrasonic sensor (`outside`: HC-SR04 `TRIG` on GPIO `26`, `ECHO` on GPIO `33`, sampled every `70 ms` with `120 ms` debounce): `1` (`true`) = object detected at `<= 15 cm` (`DOOR_DETECT_CM = 15.0`), `0` (`false`) = clear (`> 15 cm` or echo timeout). `inside` is disabled (`INSIDE_PIN = -1`, always `0` / `false` in hardware).
- Physical buttons are disabled (`GATE_BUTTON_PIN = -1`, `DOOR_BUTTON_PIN = -1`); manual open/close and disarming are performed via the app or Serial commands (`toggle()` remains available in firmware unit tests).
- Event codes are rate-limited per code by `EVENT_COOLDOWN_MS` (`5000 ms`).

---

## 1. Smart Gate (`gate.h` / `gate.cpp`)

**States:** `CLOSED`, `OPENING`, `OPEN`, `WARNING`, `CLOSING`  
**Servos:** Left (GPIO 18: `0°` closed, `90°` open), Right (GPIO 19: `180°` closed, `90°` open)

### 1.1 Gate Command Truth Table

Commands come from the app or Serial (`Open`, `Close`). (`toggle()` in firmware unit tests maps `CLOSED`/`CLOSING` to `Open` and `OPENING`/`OPEN`/`WARNING` to `Close`.)

| Current `state` | Command (`Open` / `Close`) | `gateA` (Blocked) | Next `state` | Servo Target (L / R) | Event Emitted |
| --- | --- | :---: | --- | --- | --- |
| `CLOSED` | `Open` | `0` or `1` | `OPENING` | `90° / 90°` | — (on completion: `GATE_OPENED`) |
| `CLOSING` | `Open` | `0` or `1` | `OPENING` | `90° / 90°` | — (on completion: `GATE_OPENED`) |
| `WARNING` | `Open` | `0` or `1` | `OPENING` | `90° / 90°` | — (on completion: `GATE_OPENED`) |
| `OPENING` | `Open` | `0` or `1` | `OPENING` | `90° / 90°` | None (already opening) |
| `OPEN` | `Open` | `0` or `1` | `OPEN` | `90° / 90°` | None (already open) |
| `OPENING` | `Close` | `0` | `CLOSING` | `0° / 180°` | — (on completion: `GATE_CLOSED`) |
| `OPEN` | `Close` | `0` | `CLOSING` | `0° / 180°` | — (on completion: `GATE_CLOSED`) |
| `WARNING` | `Close` | `0` | `CLOSING` | `0° / 180°` | — (on completion: `GATE_CLOSED`) |
| `CLOSED` | `Close` | `0` | `CLOSED` | `0° / 180°` | None (already closed) |
| `CLOSING` | `Close` | `0` | `CLOSING` | `0° / 180°` | None (already closing) |
| Any | `Close` | `1` | *Unchanged* | *Unchanged* | `GATE_CLOSE_REFUSED` (`warning`) |

### 1.2 Gate Sensor, Passage & Timer Truth Table

Passage tracking only runs while `state == OPEN`:
- **Entry (`A -> B`):** `gateA` rising first sets `first_ = 1`; `gateB` rising next sets `pass_ = 1`. Once both `gateA == 0` and `gateB == 0` continuously for `1500 ms` (`GATE_CLEAR_DELAY_MS`), the gate enters `WARNING`.
- **Exit (`B -> A`):** `gateB` rising first sets `first_ = 2`; `gateA` rising next sets `pass_ = 2`. Does **not** auto-close.
- **Simultaneous edges (`a && b` on same tick):** ignored while `first_ == 0`.

| Current `state` | `gateA` | `gateB` | Passage / Timer Condition | Next `state` | Event Emitted |
| --- | :---: | :---: | --- | --- | --- |
| `OPENING` | `0` or `1` | `0` or `1` | `left.done() && right.done()` is `0` | `OPENING` | — |
| `OPENING` | `0` or `1` | `0` or `1` | `left.done() && right.done()` is `1` | `OPEN` | `GATE_OPENED` (`info`) |
| `OPEN` | `0` | `0` | `pass_ == 1` (`A -> B` completed) and clear `< 1500 ms` | `OPEN` | — |
| `OPEN` | `0` | `0` | `pass_ == 1` (`A -> B` completed) and clear `>= 1500 ms` | `WARNING` | `GATE_ENTRY` (`info`) |
| `OPEN` | `0` | `0` | `pass_ != 1` (none, or `B -> A` exit `pass_ == 2`) | `OPEN` | — |
| `OPEN` | `1` or `0` | `1` or `0` | Either sensor `1` (resets clear timer) | `OPEN` | — |
| `WARNING` | `1` | `0` or `1` | Obstruction detected | `OPENING` | `GATE_OBSTRUCTION` (`warning`) |
| `WARNING` | `0` | `0` or `1` | `< 1500 ms` (`GATE_WARNING_MS`) | `WARNING` | — |
| `WARNING` | `0` | `0` or `1` | `>= 1500 ms` (`GATE_WARNING_MS`) | `CLOSING` | — |
| `CLOSING` | `1` | `0` or `1` | Obstruction detected | `OPENING` | `GATE_OBSTRUCTION` (`warning`) |
| `CLOSING` | `0` | `0` or `1` | `left.done() && right.done()` is `0` | `CLOSING` | — |
| `CLOSING` | `0` | `0` or `1` | `left.done() && right.done()` is `1` | `CLOSED` | `GATE_CLOSED` (`info`) |

---

## 2. Smart Door Security (`door.h` / `door.cpp`)

**Modes:** `AUTO` (`security = false`, default), `SECURITY` (`security = true`)  
**States:** `CLOSED`, `OPENING`, `OPEN`, `CLOSING`  
**Servo:** Door (GPIO 21: `0°` closed, `90°` open)

### 2.1 Door Command Truth Table

Commands come from the app or Serial (`Open`, `Close`, `Auto`, `Security`, `Disarm`). (`toggle()` in firmware unit tests disarms when `alarm == 1`, otherwise dispatches `Open` or `Close`.)

| Current Mode (`security`) | `alarm` | Current `state` | `outside \|\| inside` | Command | Next Mode | Next `state` | Next `alarm` | Side Effects / Event |
| :---: | :---: | --- | :---: | --- | :---: | --- | :---: | --- |
| Any | `1` | Any | `0` or `1` | `Disarm` | *Unchanged* | *Unchanged* | `0` | `acknowledged_ = 1`; `ALARM_DISARMED` (`info`) |
| Any | `0` | Any | `0` or `1` | `Disarm` | *Unchanged* | *Unchanged* | `0` | No-op |
| `AUTO` (`0`) | `0` or `1` | `CLOSED` | `0` or `1` | `Security` | `SECURITY` (`1`) | `CLOSED` | *Unchanged* | Clears `visit_`/`visitor`/`acknowledged_`; `DOOR_MODE_SECURITY` |
| `AUTO` (`0`) | `0` or `1` | `OPENING` / `OPEN` / `CLOSING` | `0` or `1` | `Security` | `SECURITY` (`1`) | `CLOSING` | *Unchanged* | Clears `visit_`/`visitor`/`acknowledged_`; `DOOR_MODE_SECURITY` |
| `SECURITY` (`1`) | `0` or `1` | Any | `0` or `1` | `Auto` | `AUTO` (`0`) | *Unchanged* | *Unchanged* | Clears `visit_`/`visitor`/`acknowledged_`; `DOOR_MODE_AUTO` |
| `AUTO` (`0`) | `0` or `1` | `CLOSED` / `CLOSING` | `0` or `1` | `Open` | `AUTO` (`0`) | `OPENING` | *Unchanged* | Target `90°` |
| `SECURITY` (`1`) | `0` or `1` | `CLOSED` / `CLOSING` | `0` or `1` | `Open` | `SECURITY` (`1`) | `OPENING` | *Unchanged* | `acknowledged_ = 1`; target `90°` |
| `SECURITY` (`1`) | `0` or `1` | `OPEN` / `OPENING` | `0` or `1` | `Open` | `SECURITY` (`1`) | *Unchanged* | *Unchanged* | `acknowledged_ = 1` |
| `AUTO` (`0`) | `0` or `1` | `OPEN` / `OPENING` | `1` | `Close` | `AUTO` (`0`) | *Unchanged* | *Unchanged* | Ignored (never closes on a person in `AUTO`) |
| `AUTO` (`0`) | `0` or `1` | `OPEN` / `OPENING` | `0` | `Close` | `AUTO` (`0`) | `CLOSING` | *Unchanged* | Target `0°` |
| `SECURITY` (`1`) | `0` or `1` | `OPEN` / `OPENING` | `0` or `1` | `Close` | `SECURITY` (`1`) | `CLOSING` | *Unchanged* | Target `0°` |

> Note: Switching between `AUTO` and `SECURITY` does **not** clear a latched `alarm`.

### 2.2 Door Sensor & Timer Truth Table — `AUTO` Mode (`security == false`)

| Current `state` | `outside \|\| inside` (`present`) | Servo / Timer Condition | Next `state` | Event Emitted |
| --- | :---: | --- | --- | --- |
| `CLOSED` | `0` | — | `CLOSED` | — |
| `CLOSED` | `1` | — | `OPENING` | — |
| `CLOSING` | `1` | — | `OPENING` | — |
| `CLOSING` | `0` | `servo.done() == 0` | `CLOSING` | — |
| `CLOSING` | `0` | `servo.done() == 1` | `CLOSED` | `DOOR_CLOSED` (`info`) |
| `OPENING` | `0` or `1` | `servo.done() == 0` | `OPENING` | — |
| `OPENING` | `0` or `1` | `servo.done() == 1` | `OPEN` | `DOOR_OPENED` (`info`) |
| `OPEN` | `1` | Clear timer reset | `OPEN` | — |
| `OPEN` | `0` | Both clear `< 3000 ms` (`DOOR_CLOSE_DELAY_MS`) | `OPEN` | — |
| `OPEN` | `0` | Both clear `>= 3000 ms` (`DOOR_CLOSE_DELAY_MS`) | `CLOSING` | — |

### 2.3 Door Sensor, Visit & Alarm Truth Table — `SECURITY` Mode (`security == true`)

In `SECURITY` mode:
- Sensors never auto-open the door.
- If the door is `OPEN` (e.g., via manual `Open`) and both `outside` and `inside` are `0` for `3000 ms`, it auto-closes (`CLOSING`), while staying in `SECURITY`.
- `outside == 1` drives visit/alarm detection (`inside` does not trigger visitor/intruder alerts):
  - When a new visit starts (`visit_ == 0` -> `1`), `acknowledged_` is initialized to `state != CLOSED`.
  - Brief gaps where `outside == 0` reset the continuous detection timer (`detecting_`), so `2000 ms` and `10000 ms` require **continuous** detection; the visit itself clears only after `outside == 0` continuously for `2000 ms` (`VISIT_CLEAR_MS`).

| `outside` | `visit_` (before) | `acknowledged_` | `alarm` (before) | Continuous / Clear Timer | Next `visit_` | Next `visitor` | Next `alarm` | Event Emitted |
| :---: | :---: | :---: | :---: | --- | :---: | :---: | :---: | --- |
| `1` | `0` | *(init: `state != CLOSED`)* | `0` or `1` | `< 2000 ms` | `1` | `0` | *Unchanged* | — |
| `1` | `1` | `0` or `1` | `0` or `1` | `outside == 1` continuously `>= 2000 ms` (`VISITOR_NOTIFY_MS`) | `1` | `1` | *Unchanged* | `DOOR_VISITOR` (`info`, once per visit) |
| `1` | `1` | `0` | `0` | `outside == 1` continuously `>= 10000 ms` (`INTRUDER_ALARM_MS`) | `1` | `1` | `1` | `INTRUDER_ALARM` (`alert`) |
| `1` | `1` | `1` | `0` | `outside == 1` continuously `>= 10000 ms` | `1` | `1` | `0` | Suppressed (door opened or alarm disarmed during visit) |
| `0` | `0` | `0` | `0` or `1` | — | `0` | `0` | *Unchanged* | — |
| `0` | `1` | `0` or `1` | `0` or `1` | `outside == 0` `< 2000 ms` | `1` | *Unchanged* | *Unchanged* | `detecting_` reset (continuous timer cleared) |
| `0` | `1` | `0` or `1` | `0` or `1` | `outside == 0` `>= 2000 ms` (`VISIT_CLEAR_MS`) | `0` | `0` | *Unchanged* | `acknowledged_ = 0` (visit ended; `alarm` stays latched until `Disarm`) |

---

## 3. Smart Lamp Post (`lamp.h` / `lamp.cpp`)

**Modes:** `AUTO` (default), `FORCED_ON`, `FORCED_OFF`  
**Input:** 12-bit LDR ADC (GPIO 32, `0–4095`), sampled every `200 ms` (`LDR_SAMPLE_MS`) into a 10-sample moving average (`ldr`).  
**Polarity & Thresholds:** `LDR_HIGHER_IS_DARKER = true`, `LAMP_ON_THRESHOLD = 2400`, `LAMP_OFF_THRESHOLD = 1800`, `LAMP_SWITCH_DELAY_MS = 1000 ms`.  
**Output:** Lamp pin (GPIO 25 = `lamp.on`).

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

## 4. Shared Hardware Outputs Truth Table (`house.cpp` / `buzzer.cpp`)

The Green LED, Red LED, and Buzzer are shared across Door and Gate states:

| `door.security` | `door.alarm` | `gate.state == WARNING` | Green LED (GPIO 22) | Red LED (GPIO 4) | Buzzer (GPIO 23) |
| :---: | :---: | :---: | --- | --- | --- |
| `0` (`AUTO`) | `0` | `0` | **ON** (`1`) | **OFF** (`0`) | **OFF** |
| `0` (`AUTO`) | `0` | `1` | **ON** (`1`) | **OFF** (`0`) | **Gate Warning Beep** (`120 ms ON / 180 ms OFF`) |
| `1` (`SECURITY`) | `0` | `0` | **OFF** (`0`) | **ON** (solid `1`) | **OFF** |
| `1` (`SECURITY`) | `0` | `1` | **OFF** (`0`) | **ON** (solid `1`) | **Gate Warning Beep** (`120 ms ON / 180 ms OFF`) |
| `0` or `1` | `1` | `0` or `1` | **OFF** (`0`) | **Flashing** (`250 ms` half-period) | **Alarm Beep** (`300 ms ON / 300 ms OFF`, overrides gate warning) |
