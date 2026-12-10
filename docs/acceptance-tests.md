# Acceptance checklist

Leave target-dependent items unchecked until observed. Record date, tester and evidence
when checking an item. Native logic tests are supporting evidence, not Wokwi results.

## Phase 1 — Wokwi and AWS

- [ ] 1. gate open: both gate servos sweep open smoothly and an event prints.
- [ ] 2. Trigger A then B, clear A then B; after the clear delay the warning sounds and the gate closes.
- [ ] 3. Open the gate; trigger B then A and clear both. The gate stays open.
- [ ] 4. Detect an object on A during WARNING or CLOSING. The gate reopens and reports obstruction.
- [ ] 5. With A detected, gate close is refused and reports why.
- [ ] 6. Send `gate open` / `gate close` (via app or Serial). It opens/closes, respecting obstruction safety.
- [ ] 7. In AUTO (green LED), Door ultrasonic proximity detection (`outside`, `<= 15 cm`) opens the door; clearance (`> 15 cm`) closes it after three seconds.
- [ ] 8. (If an inside sensor is enabled) Repeat Auto opening/closing with the inside sensor; otherwise verify `inside` stays `false`.
- [ ] 9. mode security sets red on/green off; outside detection produces one visitor event after two continuous seconds while the door stays shut.
- [ ] 10. Keep outside detected for ten seconds. The alarm sounds, red flashes and the intruder event prints.
- [ ] 11. Send `disarm` (via app or Serial) to silence the alarm without opening the door; it stays silenced until this visit ends.
- [ ] 12. End the visit, trigger another alarm, then disarm over Serial.
- [ ] 13. In SECURITY, door open opens and then closes after both sensors clear; mode stays Security.
- [ ] 14. Servos move smoothly while the intruder alarm is active (red LED flashing, `INTRUDER_ALARM` event in Serial/app; no hardware buzzer).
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
- [ ] 25. Trigger alarm: phone notification and app alarm banner appear; app disarm stops the alarm.
- [ ] 26. Stop simulation: app receives offline and disables controls after broker Last Will timeout (approved revision: tens of seconds). Restart: state recovers automatically.
- [ ] 27. Disable/restore phone internet. App reconnects, subscribes and syncs automatically.

## Phase 2 — physical build on local hotspot

- [ ] 1. esp32dev connects to the 2.4 GHz hotspot and Mosquitto; net info shows LOCAL, ESP32 IP and correct broker.
- [ ] 2. Turn hotspot internet off; all app/hardware interactions continue working.
- [ ] 3. Change broker IP/port through Serial without rebuilding; power-cycle and verify persistence.
- [ ] 4. Choose Local in app Settings; repeat Phase 1 integration tests 22–26 on real hardware, including permission/notification checks.
- [ ] 5. Stop/restart Mosquitto; both clients reconnect and recover current state. No stale online indication remains after the applicable timeout.

## Additional regression checks

- [ ] AUTO manual close while a person is detected leaves/reopens the door safely.
- [ ] Short outside detection gaps reset the continuous timer; a new visit needs two seconds clear.
- [ ] Changing door mode does not silently disarm a latched alarm.
- [ ] Profile switching disconnects the old broker and clears old feature state.
- [ ] Invalid payloads do not crash either client or change hardware state.
- [ ] Five-second command timeout appears when the house cannot satisfy a command.
- [ ] Missing/invalid AWS certificates fail visibly without accepting untrusted certificates.
- [ ] 443 ALPN fallback connects successfully if used; do not mark passed based on compilation.
- [ ] LOCAL build and demo work with no AWS certificates present.
- [ ] No credentials, real certificates or private keys appear in git status/staged files.
