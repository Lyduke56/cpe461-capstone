# Acceptance checklist

Leave target-dependent items unchecked until observed. Record date, tester and evidence
when checking an item. Native logic tests are supporting evidence, not Wokwi results.

## Phase 1 — Wokwi and AWS

- [ ] 1. gate open: both gate servos sweep open smoothly and an event prints.
- [ ] 2. With the gate open and both IR sensors clear for 1 s, turn on A or B (car parked); the gate shows WARNING for 1.5 s and closes even though the sensor stays on.
- [ ] 3. With A or B already on (car parked), open the gate; turn the sensors off and on again within 1 s. The gate stays open.
- [ ] 4. Turning A or B on while the gate is closed does not open it.
- [ ] 5. With A and B on, gate close still closes the gate.
- [ ] 6. Send `gate open` / `gate close` (via app or Serial). It opens/closes.
- [ ] 7. In NORMAL, putting a hand `<= 15 cm` from the door sensor does **not** move the door; `status` shows `"near":true`.
- [ ] 8. `door open` opens the door and it stays open; `door close` (or `door lock`) locks it, even with someone near.
- [ ] 9. `mode security`: someone near the door for one continuous second sets `"visitor":true` and prints one `DOOR_VISITOR` event; the door does not move.
- [ ] 10. Move away for two seconds: `visitor` returns to `false`. Brief gaps under one second do not raise it.
- [ ] 11. `mode normal` clears `visitor`; the door stays where it is.
- [ ] 12. `disarm` is no longer a command (prints an unknown-command warning).
- [ ] 13. In SECURITY, `door open` / `door close` still work and the mode stays Security.
- [ ] 14. Servos move smoothly while the door visitor indicator is on.
- [ ] 15. Lower photoresistor light; after smoothing and threshold delay, lamp switches on with an event.
- [ ] 16. Raise light; lamp switches off with an event.
- [ ] 17. Keep readings around the boundary; hysteresis prevents flickering.
- [ ] 18. lamp on/off override light; lamp auto restores sensor control.
- [ ] 19. status prints all feature states; net info confirms AWS, ESP32 IP, broker endpoint and connected MQTT.
- [ ] 20. Make the broker unreachable. Every feature still works through Serial and sensors; no hardware freeze during TLS/reconnect.
- [ ] 21. Flicker sensors. Identical event codes appear no more than once per five seconds.
- [ ] 22. Cloud app shows Connected, online house and all simulation statuses within two seconds after MQTT setup completes.
- [ ] 23. Every app control changes the simulated hardware; the UI only follows new status topics. Already-matching commands also receive a fresh status.
- [ ] 24. Simulation switches, ultrasonic distance, and light changes update the app within two seconds (LDR-only publication is capped at two seconds).
- [ ] 25. In Security, stand near the door: a "Door visitor" phone notification and the "Someone is near your door" banner appear; they clear after you leave.
- [ ] 26. Stop simulation: app receives offline and disables controls after broker Last Will timeout (approved revision: tens of seconds). Restart: state recovers automatically.
- [ ] 27. Disable/restore phone internet. App reconnects, subscribes and syncs automatically.

## Phase 2 — physical build on local hotspot

- [ ] 1. esp32dev connects to the 2.4 GHz hotspot and Mosquitto; net info shows LOCAL, ESP32 IP and correct broker.
- [ ] 2. Turn hotspot internet off; all app/hardware interactions continue working.
- [ ] 3. Change broker IP/port through Serial without rebuilding; power-cycle and verify persistence.
- [ ] 4. Choose Local in app Settings; repeat Phase 1 integration tests 22–26 on real hardware, including permission/notification checks.
- [ ] 5. Stop/restart Mosquitto; both clients reconnect and recover current state. No stale online indication remains after the applicable timeout.

## Additional regression checks

- [ ] The door sensor never opens or closes the door in either mode.
- [ ] Short door sensor gaps restart the one-second visitor timer; the indicator needs two seconds clear to turn off.
- [ ] Changing door mode never moves the door.
- [ ] Profile switching disconnects the old broker and clears old feature state.
- [ ] Invalid payloads do not crash either client or change hardware state.
- [ ] Five-second command timeout appears when the house cannot satisfy a command.
- [ ] Missing/invalid AWS certificates fail visibly without accepting untrusted certificates.
- [ ] 443 ALPN fallback connects successfully if used; do not mark passed based on compilation.
- [ ] LOCAL build and demo work with no AWS certificates present.
- [ ] No credentials, real certificates or private keys appear in git status/staged files.
