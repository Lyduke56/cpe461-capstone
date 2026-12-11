# Breadboard Wiring Guide: Step-by-Step With a Test After Each Stage

This guide matches the hardware we actually use:

- **Lamp:** 1 white LED (GPIO 22) and 1 LDR module (GPIO 32)
- **Gate:** 2 IR obstacle modules (GPIO 34 and 35) and 2 servos (GPIO 18 and 19)
- **Door:** 1 HC-SR04 ultrasonic sensor (GPIO 26 and 33) and 1 servo (GPIO 21)
- **Not used:** buzzer, green/red mode LEDs. The door visitor indicator shows in Serial and the app only.

**Rule for every stage:** wire with the USB cable **unplugged** and the 5V supply **off**. Then plug in and run the test. Do not move to the next stage until the test passes. If a test fails, the mistake is in the wiring you just added.

Always use the **printed pin labels** on the ESP32 (`D22`, `22`, `GPIO22`), never a count of header positions.

---

## Parts list

| Qty | Part | Used for | How to recognise it |
| :---: | --- | --- | --- |
| 1 | ESP32 DevKit + **data** USB cable | Brain | Some cables only charge; use one that uploads |
| 1 | Breadboard + jumper wires | | |
| 1 | External **5V 2A** supply | Servos and HC-SR04 | |
| 1 | White LED | Lamp | Long leg = `+` |
| 1 | **220 Ω** resistor | Lamp LED | Red-red-brown |
| 1 | **1 kΩ** resistor | HC-SR04 ECHO divider | Brown-black-red |
| 1 | **2 kΩ** resistor (or 2 more 1 kΩ in series) | HC-SR04 ECHO divider | Red-black-red |
| 1 | **0.1 µF** ceramic capacitor | Smooths 3.3V | Small disc, marked `104`, no polarity |
| 1 | **470–1000 µF** electrolytic capacitor, **10V or higher** | Smooths servo 5V | Can shape, stripe = `−` leg |
| 1 | LDR module (`VCC`, `GND`, and `AO` and/or `DO`) | Lamp light sensor | |
| 2 | IR obstacle modules (`VCC`, `GND`, `OUT`) | Gate A and B | Blue potentiometer on top |
| 1 | HC-SR04 (`VCC`, `TRIG`, `ECHO`, `GND`) | Door sensor | Two silver "eyes" |
| 3 | SG90 servos | Gate left, gate right, door | Brown/red/orange wires |

Resistor colours are for 4-band resistors. If yours have 5 bands, check them with a multimeter.

---

## Final wiring at a glance

```text
 ESP32 pin   ->  goes to                                   in between
 ---------       -----------------------------------       ---------------------
 3V3         ->  TOP + rail     (3.3V for the sensors)
 GND         ->  TOP - rail
 GPIO 22     ->  Lamp LED long leg                         220 Ω resistor
 GPIO 32     <-  LDR module AO (or DO if the module has no AO)
 GPIO 34     <-  IR sensor A  OUT   (parking spot, layer 1)
 GPIO 35     <-  IR sensor B  OUT   (parking spot, layer 2)
 GPIO 26     ->  HC-SR04 TRIG
 GPIO 33     <-  HC-SR04 ECHO                              1 kΩ + 2 kΩ divider
 GPIO 18     ->  Gate LEFT servo  orange wire
 GPIO 19     ->  Gate RIGHT servo orange wire
 GPIO 21     ->  Door servo       orange wire

 External 5V + ->  BOTTOM + rail  (5V for servos and HC-SR04)
 External 5V - ->  BOTTOM - rail
 TOP - rail  <-> BOTTOM - rail    (shared ground: REQUIRED)
 TOP + rail  X   BOTTOM + rail    (NEVER connect these)

 Leave EMPTY: GPIO 0, 1, 2, 3, 4, 6-11, 12, 15, 23, 25, EN, VIN/5V
```

```text
  TOP + rail  (3.3V) ==========================================  <- ESP32 3V3
  TOP - rail  (GND)  ==========================================  <- ESP32 GND
                 |  [0.1 µF across TOP + and TOP -]
                 |
      LED, LDR module, IR A, IR B use the TOP rails
                 |
      common-ground jumper: TOP - <-> BOTTOM -
                 |
      HC-SR04 and 3 servos use the BOTTOM rails
                 |  [470-1000 µF across BOTTOM + and BOTTOM -, stripe on -]
  BOTTOM + rail (5V) ==========================================  <- External 5V +
  BOTTOM - rail (GND)==========================================  <- External 5V -
```

> [!CAUTION]
> Never connect the external 5V to the ESP32's `VIN`/`5V` pin, and never join the two `+` rails. The ESP32 gets its power from USB; the 5V supply feeds only the servos and the HC-SR04. The **only** link between the two halves is the ground (`−`) jumper.

> [!TIP]
> Many long breadboards have a **break in the middle of each rail**: look for a gap in the printed red/blue line. If yours does, add a short jumper across the gap on all four rails, or keep everything on one half.

---

## Stage 0: The ESP32 alone (nothing on the breadboard)

1. Plug in only the USB cable.
2. Upload and open the monitor from the repository root:
   ```powershell
   pio run -d firmware -e esp32dev -t upload --upload-port COM8
   pio device monitor -b 115200 -p COM8
   ```
   If the upload stalls at `Connecting.....`, hold **BOOT** until it says `Writing at ...`.

**Test passes when:** you see `[HOUSE] Ready on core 1...` after a reset (press `EN`), then `[LDR] average=...` once per second. Type `status` and press Enter; a `[STATUS] ...` line should appear.

At this stage the LDR number and `sensorA`/`sensorB` are meaningless because nothing is connected yet. Ignore them.

Close the monitor with **Ctrl+C** before you upload again.

---

## Stage 1: Power rails and capacitors

Unplug the USB cable. Do **not** connect the external 5V supply yet.

| Wire / part | From | To |
| --- | --- | --- |
| Jumper | ESP32 **3V3** | **TOP +** rail |
| Jumper | ESP32 **GND** | **TOP −** rail |
| Jumper | **TOP −** rail | **BOTTOM −** rail (common ground) |
| **0.1 µF** capacitor (`104`) | one leg in **TOP +** | other leg in **TOP −**. Either way round. Put it near the 3V3 jumper |
| **470–1000 µF** capacitor | **long leg** (no stripe) in **BOTTOM +** | **striped short leg** in **BOTTOM −** |

> [!WARNING]
> The big electrolytic capacitor **must** have its striped leg on `−`. Backwards, it can get hot, bulge or pop.

**Test passes when:** with USB plugged back in, Serial still prints `[LDR] average=...` and the ESP32 does not feel hot. If you have a multimeter, the TOP rails read about **3.3V**.

If the board stops printing or gets warm, something is shorting 3.3V to GND. Unplug and recheck this stage.

---

## Stage 2: Lamp LED (GPIO 22)

```text
  ESP32 GPIO 22 --- jumper ---[ 220 Ω ]---+--- LED long leg (+)
                                          |
                                LED short leg (-) --- TOP - rail (GND)
```

1. Put the **220 Ω** resistor across two free columns, for example column 10 and column 14.
2. Jumper from **GPIO 22** to the resistor's first column (10).
3. Put the LED's **long leg** in the resistor's other column (14), and the **short leg** in a **different** free column (15).
4. Jumper from the short leg's column (15) to the **TOP −** rail.

Each column of 5 holes is connected underneath. The two LED legs must **not** share a column, or the LED is bypassed.

**Test passes when:**
- `lamp on` turns the LED on immediately.
- `lamp off` turns it off.
- Then type `lamp auto` to give control back to the LDR.

**If it doesn't light:** move the GPIO 22 jumper to the **3V3** pin for a moment.
- If it lights there, the LED is fine and the GPIO 22 jumper is in the wrong pin or column.
- If it doesn't, the LED is backwards or not grounded.
- If it lights but is very dim, replace the 220 Ω with **100 Ω**. White LEDs are dim on 3.3V.

---

## Stage 3: LDR module (GPIO 32)

| LDR module pin | Connect to |
| --- | --- |
| `VCC` | **TOP +** (3.3V). **Not 5V**, or the output sends 5V into GPIO 32 |
| `GND` | **TOP −** |
| `AO` (analog out), **if your module has it** | **GPIO 32**. Leave `DO` empty |
| `DO` (digital out), **if it has only `DO`** | **GPIO 32** |

No resistor is needed: the module has its own. The firmware works with either output; no code change is needed.

### If you used `AO` (smooth reading)

**Test passes when:** `[LDR] average=` changes smoothly as the light changes.
- **Cover the LDR fully with your hand:** the number should go **up**.
- **Shine a phone light on it:** the number should go **down**.

With `lamp auto`, the lamp turns **on** when the average stays above **2400** for 1 second, and **off** below **1800**.

If covering it never gets above 2400, write down the room and covered values and adjust `LAMP_ON_THRESHOLD` / `LAMP_OFF_THRESHOLD` in [config.h](../firmware/include/config.h). Keep ON above OFF.

If the number goes **down** when covered, your module is wired the other way round inside. Set `LDR_HIGHER_IS_DARKER = false` in config.h and swap the thresholds so ON is below OFF.

### If you used `DO` (on/off reading)

`DO` is either about 0V or 3.3V, so the reading jumps between about **0** and about **4095** instead of changing smoothly. That still crosses the 2400 / 1800 thresholds, so the lamp switches correctly.

**The module's blue potentiometer sets how dark it must get.** The module's `DO` LED shows which side of the threshold it is on.

**Test passes when:**
1. Run `lamp auto`.
2. Turn the potentiometer until the `DO` LED is just at the edge of switching in room light.
3. Cover the LDR: `[LDR] average=` climbs towards **4095**, and the lamp LED turns on about 2 seconds later.
4. Uncover it: the reading drops towards **0**, and the lamp turns off.

If it works **backwards** (lamp on in light, off in the dark), your module's `DO` is inverted. Set `LDR_HIGHER_IS_DARKER = false` in config.h and swap the thresholds (`LAMP_ON_THRESHOLD = 1800`, `LAMP_OFF_THRESHOLD = 2400`), then upload again.

With `DO`, the app and Serial show only about 0 or 4095, not a real brightness value. For a smooth value, use a bare LDR with a `10 kΩ` resistor (below).

> [!NOTE]
> **Using a bare 2-leg LDR instead of a module?** Build the divider yourself:
> ```text
>   TOP + (3.3V) ---[ 10 kΩ ]---+---[ LDR ]--- TOP - (GND)
>                               |
>                           GPIO 32
> ```

---

## Stage 4: Gate IR sensors (GPIO 34 and 35)

| Module | `VCC` | `GND` | `OUT` |
| --- | --- | --- | :---: |
| **IR A** (parking spot, layer 1) | **TOP +** (3.3V) | **TOP −** | **GPIO 34** |
| **IR B** (parking spot, layer 2) | **TOP +** (3.3V) | **TOP −** | **GPIO 35** |

No resistors are needed.

> [!WARNING]
> Power these from **3.3V, not 5V**. On 5V their `OUT` pin sends 5V into the ESP32, which can damage it.
>
> GPIO 34 and 35 have nothing holding them HIGH. If an `OUT` wire is loose, the pin floats and the firmware may see "detected" all the time.

Each module has two small LEDs: a **power** LED that is always on, and a **detect** LED that lights when something is in front.

**Test passes when:** `status` shows
- `"sensorA":false,"sensorB":false` with nothing in front of them, and
- `true` for that sensor while your hand is about 5 cm in front of it.

**If one is stuck on `true`** (its detect LED is always on):
1. Turn its blue potentiometer **anticlockwise** with a small screwdriver until the detect LED goes off.
2. Slowly turn it back until your hand triggers it at the distance you want.
3. Point it at open space, not at the table, a wall or a shiny surface.

---

## Stage 5: External 5V and the HC-SR04 (GPIO 26 and 33)

Now connect the external 5V supply to the **BOTTOM** rails: `+` to BOTTOM +, `−` to BOTTOM −. Check the polarity before switching it on.

| HC-SR04 pin | Connect to |
| --- | --- |
| `VCC` | **BOTTOM +** (5V). The HC-SR04 needs 5V |
| `GND` | **BOTTOM −** |
| `TRIG` | **GPIO 26** directly, no resistor |
| `ECHO` | **Voltage divider** (below), then **GPIO 33** |

The HC-SR04's `ECHO` outputs **5V**, which is too much for the ESP32. Two resistors cut it down to about 3.3V:

```text
  HC-SR04 ECHO ---[ 1 kΩ ]---+---[ 2 kΩ ]--- BOTTOM - (GND)
                             |
                          GPIO 33
```

1. Put the **1 kΩ** resistor from the ECHO wire's column to a free middle column (call it column M).
2. Put the **2 kΩ** resistor from column M to the **−** rail.
3. Jumper from column M to **GPIO 33**.

If you have no 2 kΩ, use **two 1 kΩ in series** in its place: M → 1 kΩ → free column → 1 kΩ → GND.

> [!CAUTION]
> **Never** wire `ECHO` straight to GPIO 33. Also check that the 1 kΩ is on the ECHO side and the 2 kΩ is on the GND side; swapped, GPIO 33 gets too little voltage and never sees the echo.

**Test passes when:** `status` shows
- `"near":false` with nothing in front, and
- `"near":true` while your hand is **15 cm or closer**.

The door servo isn't connected yet, so nothing moves. That's expected.

---

## Stage 6: Servos (GPIO 18, 19 and 21). Connect them one at a time

| Servo | Red (`+5V`) | Brown/black (`GND`) | Orange/yellow (signal) |
| --- | --- | --- | :---: |
| **Gate left** | **BOTTOM +** | **BOTTOM −** | **GPIO 18** |
| **Gate right** | **BOTTOM +** | **BOTTOM −** | **GPIO 19** |
| **Door** | **BOTTOM +** | **BOTTOM −** | **GPIO 21** |

No resistors are needed. Connect **one servo**, test it, then add the next.

**Test passes when:**
- `gate open` swings both gate horns up (left servo to 180°, right to 0°), and `gate close` brings both back to 90°.
- `door open` swings the door 70° inward (servo 90° → 20°) and it stays open. `door close` (or `door lock`) locks it again. The HC-SR04 never moves the door.
- **The ESP32 does not reset when a servo moves.** If `[HOUSE] Ready...` reappears in Serial, it reset.

**If the ESP32 resets or the USB disconnects when servos move:**
- Check that the servo red wires are on the external 5V (BOTTOM +), not on the ESP32.
- Check that the TOP − to BOTTOM − ground jumper is in place.
- Check that the big capacitor sits on the BOTTOM rails with its stripe on −.

Mount the servo horns **only after** the angles look right, so nothing pushes against a stop.

---

## Before every power-on: 30-second check

- [ ] The TOP + (3.3V) and BOTTOM + (5V) rails are **not** connected anywhere.
- [ ] The TOP − and BOTTOM − rails **are** connected.
- [ ] The big capacitor's stripe is on **BOTTOM −**.
- [ ] The LED's long leg is on the resistor side and its short leg goes to GND.
- [ ] The LDR module and both IR modules take power from **3.3V** (TOP +).
- [ ] HC-SR04 ECHO goes through **1 kΩ** to GPIO 33, with **2 kΩ** from GPIO 33 to GND.
- [ ] All servo red wires are on **BOTTOM +** (external 5V), not on the ESP32.
- [ ] Nothing is plugged into EN, VIN, TX/RX (GPIO 1/3) or GPIO 0, 2, 12 or 15.

## Serial commands for testing

| Command | What it does |
| --- | --- |
| `status` | Prints all sensor readings and states |
| `lamp on` / `lamp off` / `lamp auto` | Controls the lamp LED |
| `gate open` / `gate close` | Moves the gate servos |
| `door open` / `door close` / `door lock` | Opens or locks the door |
| `mode normal` / `mode security` | Door mode (Security = visitor indicator) |
| `net info` | Wi-Fi and MQTT state |
| `help` | Lists the commands |
