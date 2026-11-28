# Smart house MQTT contract

Both network modes use MQTT 3.1.1 and these identical topics. Prefix:
`smarthouse/<DEVICE_ID>/`. Never use QoS 2.

## Approved changes to the brief

The class-taught **PubSubClient 2.8** is retained. It publishes **QoS 0 only**.
ESP32 statuses and events therefore use QoS 0, rather than the brief's QoS 1.
App commands use QoS 1 and the ESP32 subscribes at QoS 1. Last Will uses QoS 1.
A successful publish is not proof of delivery; retained state and `sync` restore
current state, but an event lost during an outage cannot be recovered.
Revisit the library if event loss proves unacceptable. See the
[upstream limitations](https://github.com/knolleary/pubsubclient#limitations).

## Status (ESP32 → app, retained, QoS 0)

| Suffix | Full JSON example |
| --- | --- |
| status/gate | `{"state":"CLOSED","sensorA":false,"sensorB":false}` |
| status/door | `{"state":"CLOSED","mode":"AUTO","alarm":false,"visitor":false,"outside":false,"inside":false}` |
| status/lamp | `{"on":false,"mode":"AUTO","ldr":1834}` |
| status/online | Plain text `online` or `offline` |

Gate states: CLOSED, OPENING, OPEN, WARNING, CLOSING.
Door states: CLOSED, OPENING, OPEN, CLOSING; modes: AUTO, SECURITY.
Lamp modes: AUTO, FORCED_ON, FORCED_OFF. LDR is a 12-bit ADC average (0–4095).

Full snapshots are sent on changes, connect and sync. LDR changes alone are
published at most every two seconds; lamp on/mode changes publish immediately.
Snapshots are coalesced to the latest values while networking is unavailable.

The ESP32 connects with a retained QoS 1 Last Will of `offline`, then publishes
retained `online`. Intentional broker changes publish offline before disconnect.
Keepalive is 30 seconds. Abrupt power/network loss is detected on the broker's
timeout (often tens of seconds), not a guaranteed few seconds. No heartbeat
extension has been added. Retained online state can briefly be stale; controls
also require a fresh complete snapshot following every app connection.

## Commands (app → ESP32, not retained, QoS 1)

| Suffix | Exact plain-text payloads |
| --- | --- |
| cmd/gate | open, close |
| cmd/door | open, close, mode_auto, mode_security, disarm |
| cmd/lamp | auto, on, off |
| cmd/system | sync |

The app subscribes to `status/#` and `events`, waits for subscription confirmation,
then sends sync. It never derives hardware state from a tap. Completion means a
subsequent status matches the requested final state/mode/alarm, with a five-second
timeout. A refused/overridden command may time out without changing hardware.
Repeated commands are absolute/idempotent, not toggle commands.

Unknown commands produce UNKNOWN_COMMAND. Commands must never be retained.
Serial commands use the same internal queue; buttons run on the hardware loop.

## Events (ESP32 → app, not retained, QoS 0)

`{"feature":"door","level":"alert","code":"INTRUDER_ALARM","message":"Possible intruder at the door","uptime":123456,"source":"automatic"}`

feature: gate, door or lamp. level: info, warning or alert.
uptime: unsigned milliseconds since boot, wrapping after about 49.7 days.
source is an additional optional field: automatic, app, button or serial.
The app stamps local receipt time; no internet clock is required in LOCAL mode.
The message is displayed as received. Each code is throttled globally to once
per five seconds, including Serial event output. State changes are not throttled.

| Feature | Code | Level | Meaning |
| --- | --- | --- | --- |
| gate | GATE_OPENED | info | Finished opening |
| gate | GATE_ENTRY | info | Entry completed; warning/automatic closure begins |
| gate | GATE_CLOSED | info | Finished closing |
| gate | GATE_OBSTRUCTION | warning | Warning/closing interrupted by Sensor A |
| gate | GATE_CLOSE_REFUSED | warning | Close requested while Sensor A is blocked |
| door | DOOR_MODE_AUTO | info | Switched to Auto Door |
| door | DOOR_MODE_SECURITY | info | Switched to Security |
| door | DOOR_OPENED | info | Finished opening |
| door | DOOR_CLOSED | info | Finished closing |
| door | DOOR_VISITOR | info | Continuous outside detection reached two seconds |
| door | INTRUDER_ALARM | alert | Unacknowledged outside detection reached ten seconds |
| door | ALARM_DISARMED | info | Owner silenced alarm |
| lamp | LAMP_MODE_CHANGED | info | App/Serial changed lamp mode |
| lamp | LAMP_NIGHT | info | Automatic lamp switched on |
| lamp | LAMP_DAYLIGHT | info | Automatic lamp switched off |
| originating feature* | UNKNOWN_COMMAND | warning | Unsupported topic/payload ignored |

*An invalid system command uses door as the notification category, keeping the
three-feature event schema unchanged. It does not change the door.

Events are bounded live notifications, not an audit database. Pending events are
discarded offline rather than replaying stale alarms. Queue overflow is logged.
Current alarm/state is always recovered from the latest snapshot.

## Client IDs and transports

ESP32: `<DEVICE_ID>-esp32`.
App: `<DEVICE_ID>-app-<saved-random-suffix>`; the suffix persists per installation.
Only one ESP32 should use a DEVICE_ID.

AWS: X.509 mutual TLS, ATS endpoint, port 8883. Port 443 requires
`x-amzn-mqtt-ca` ALPN on both clients. LOCAL: plain TCP port 1883, optional login.
Device ID and endpoint belong in connection configuration, never feature logic.

## Door behavior decisions

In AUTO, detected people override a manual close; reopening remains enabled.
Changing to SECURITY closes an open door. Opening does not silently disarm a
latched alarm. Only disarm (or the inside button during an alarm) clears it.
Disarming acknowledges the current visit; another alarm requires a new visit.
A visit ends after two seconds of outside clearance. Brief detection gaps reset
the continuous detection timer but do not generate a second visitor notification.
Owner openings in either mode close after both sensors remain clear for three
seconds. A Security opening acknowledges the current visit.
