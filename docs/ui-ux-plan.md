# Smart House UI/UX improvement plan

## Goals

Make device state easy to understand, reduce effort for common controls, and give
people a clear next step when the house cannot be controlled. Preserve the MQTT
contract and the existing broker, online-state, and command-acknowledgement checks.

## Implementation

1. **Shared visual system:** Japandi-inspired ivory surfaces, muted olive actions,
   walnut and clay accents, bundled Lora headings, readable hierarchy, and
   minimum 48-pixel action targets. Constrain reading width on large displays and
   use a navigation rail where space permits.
2. **Home:** readable state and mode labels, explicit unavailable/last-reported
   state, device shortcuts, and recent activity. Keep alarm access prominent.
3. **Device pages:** group the live visualization, state, controls, and sensors;
   explain modes in plain language; show command progress; avoid presenting a
   default device state or mode as a real reading before status arrives.
4. **Connection feedback:** distinguish disconnected, connecting, synchronizing,
   house offline, and ready states. Provide a direct route to connection settings.
5. **Activity:** feature and severity filters, readable event cards with dates and
   times, useful empty states, and confirmation before clearing session history.
6. **Settings:** maintain independent profile drafts, validate fields inline,
   reveal passwords on demand, and apply changes only through Save & Reconnect.
   Profile selection must not trigger a connection or discard another draft.
   Keep Save & Reconnect visible while scrolling, scroll invalid fields into view,
   and confirm before discarding unsaved edits when leaving settings.
7. **Motion:** brief page fades and slides preserve each page's scroll position;
   sections reveal gently, buttons respond to presses, and reported device state
   changes animate. Use timber gate/door illustrations and a soft lamp glow.
   Custom motion respects system reduced-motion preferences. Alarm messages are
   placed before connection status and bypass staggered entrance animations.

## Design details

Use warm paper tones and fine borders without heavy shadows. Pair serif headings
with simple sans-serif controls; maintain dark, readable text and generous touch
targets. Keep everyday actions close to device status and reserve red for alarms.
The bundled Lora font works offline and includes its [SIL Open Font License](../app/assets/fonts/OFL-Lora.txt).

## Verification

- Run Flutter analysis and the existing model, MQTT, and widget tests.
- Exercise profile draft switching, inline validation, activity filtering and
  clearing, dashboard shortcuts, scroll preservation, reduced-motion navigation,
  and protection of unsaved settings in widget tests.
- Check narrow phone, large text, and tablet layouts for overflow.
- Export and inspect representative phone previews, including offline and alarm
  states. Hardware, Android permissions, and actual MQTT connectivity still need
  target-device validation.

## Future work

After real phone testing, consider system dark mode and persisted activity history.
Push notifications when the app is terminated require additional infrastructure.

## Completed validation (2026-11-29)

- Implemented all seven improvement areas above, including the Japandi refinement.
- Flutter analysis: no issues.
- All 26 tests pass, including the existing MQTT integration tests, UI interaction
  and responsive layout checks, reduced-motion navigation, preserved scroll
  positions, and unsaved-edit protection with a persistent Save action.
- Checked every screen at 320 × 740, 390 × 844 with 180% text, and 1180 × 860.
- Exported phone previews for Home, Gate, Door, Lamp, Activity, both connection
  profiles, an active alarm, and offline state. Inspected the rendered layouts and
  adjusted card density, typography, and the position of common device actions.
- Actual phone/hardware operation remains a separate acceptance step.
