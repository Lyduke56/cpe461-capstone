# Beginner Breadboard Wiring & Laptop Test Guide

Step-by-step visual wiring guide matching the integrated breadboard schematic in [firmware/diagram.json](../firmware/diagram.json) and [firmware/include/config.h](../firmware/include/config.h).  
**Do all wiring with the ESP32 unplugged from your laptop and the external 5V power supply turned off.**

---

## 1. Visual Breadboard Layout (At a Glance)

Your breadboard uses the **Top rail** for **`3.3V` logic** and the **Bottom rail** for **`5V` servo power**, with **both `-` (`GND`) rails bridged together**:

```text
  TOP RAIL (3.3V Logic) — cols 1..60
  [tp +] = 3.3V (from ESP32 3V3)       <-- 0.1uF Cap across tp.28 & tn.28 -->
  [tn -] = GND  (from ESP32 GND.1)     <-- bridged to bn at col 18 & col 45 -->
  ================================================================================
   bb1 Breadboard (ESP32 sits off to the side/below with jumper wires to rails)
   - Lamp LED (-) -> tn.24         - LDR VCC -> tp.19, GND -> tn.20
   - Buzzer (-)   -> tn.26         - HC-SR04 VCC -> bp.30 (5V), GND -> tn.34
   - Gate IR A    -> tp.6 / tn.6   - Gate IR B -> tp.9 / tn.9
   - Auto LED (-) -> bn.48         - Security LED (-) -> bn.42
  ================================================================================
  [bp +] = 5V (External 5V 2A supply)  <-- 470uF-1000uF Cap across bp.26 & bn.26 -->
  [bn -] = GND  (Common GND)           <-- Servos V+/GND at cols 32, 38, 44 -->
  BOTTOM RAIL (5V Servo Power) — cols 1..60

                +-----------------------------------------------+
                |              ESP32 DEVKIT                     |
                |                                               |
   LDR (AO) --->| GPIO 32                               GPIO 23 |---> Buzzer (+)
   Echo (3.3V)>| GPIO 33 (via 1k/2k divider)            GPIO 22 |---> [220R] -> Green LED
   Gate IR A -->| GPIO 34                               GPIO 21 |---> Door Servo (PWM)
   Gate IR B -->| GPIO 35                               GPIO 19 |---> Gate R Servo (PWM)
   Lamp LED <---| GPIO 25 <-- [220R]                    GPIO 18 |---> Gate L Servo (PWM)
   HC-SR04 TRIG<| GPIO 26                               GPIO 4  |---> [220R] -> Red LED
                +-----------------------------------------------+
```

> [!NOTE]
> In Wokwi ([diagram.json](../firmware/diagram.json)), `esp:5V` feeds `bb1:bp.20` for convenience. On your **real physical breadboard**, feed the bottom `+` rail (`bp`) from an **external `5V 2A` supply** (not `esp:5V`), and keep the common `GND` bridges (`tn` ↔ `bn`).

### Complete Signal & Power Flow

```mermaid
flowchart LR
  subgraph PWR["Power Rails (Shared GND Only)"]
    ESP33["ESP32 3V3 & GND + 0.1uF Cap"] --> LRAIL["Top Rail: 3.3V (tp) / GND (tn)"]
    EXT5V["External 5V 2A + 470uF-1000uF Cap"] --> RRAIL["Bottom Rail: 5V (bp) / GND (bn)"]
    LRAIL ---|"Common GND Bridges (tn <-> bn)"| RRAIL
  end

  subgraph IN["Inputs & Ultrasonic -> ESP32"]
    LDR["LDR (VCC 3.3V, AO)"] -->|"GPIO 32"| ESP["ESP32 DevKit"]
    ESP -->|"GPIO 26 (TRIG)"| US["Door HC-SR04 (VCC 5V, <= 15 cm)"]
    US -->|"ECHO via 1k/2k divider -> GPIO 33"| ESP
    IRA["Gate IR A (VCC 3.3V, LOW=detect)"] -->|"GPIO 34"| ESP
    IRB["Gate IR B (VCC 3.3V, LOW=detect)"] -->|"GPIO 35"| ESP
  end

  subgraph OUT["ESP32 -> Outputs"]
    ESP -->|"GPIO 22 + 220R"| LEDG["Green LED (Auto)"]
    ESP -->|"GPIO 4 + 220R"| LEDR["Red LED (Security/Alarm)"]
    ESP -->|"GPIO 25 + 220R"| LEDW["White LED (Lamp)"]
    ESP -->|"GPIO 23"| BUZ["Active Buzzer"]
    ESP -->|"GPIO 18, 19, 21 (PWM)"| SRV["3x SG90 Servos (5V from Bottom Rail)"]
  end
```

---

## 2. Quick Crash Course (How Breadboards & Parts Work)

### 2.1 How holes are connected underneath

```text
  TOP RAIL:     [tp +] o--o--o--o--o--o--o--o--o--o  (connected left-to-right)
                [tn -] o--o--o--o--o--o--o--o--o--o  (connected left-to-right)

  MIDDLE GRID:  Col 1   Col 2   Col 3 ...
                  a       a       a
                  |       |       |   <-- 5 holes connected VERTICALLY in each half-column
                  e       e       e
                ======================= (center gap splits top a-e from bottom f-j)
                  f       f       f
                  |       |       |   <-- 5 holes connected VERTICALLY in each half-column
                  j       j       j

  BOTTOM RAIL:  [bp +] o--o--o--o--o--o--o--o--o--o  (connected left-to-right)
                [bn -] o--o--o--o--o--o--o--o--o--o  (connected left-to-right)
```

- **Tip:** If your breadboard has a split in the middle of the `+`/`-` rails (some full-size boards split at column 30), bridge the left half and right half of each rail with small jumper wires!

### 2.2 How to tell `+` and `-` on each part

```text
  LED                         470uF / 1000uF Capacitor      0.1uF Ceramic Cap
     .---.                        .-------.                    .-----.
    (     )                       |  | |  |                   (  104  )
    |_____|  <- flat rim on (-)   |  | | -| <- grey stripe     '--+--'
     |   |                        |  | | -|    = (-) short        | |
     |   |                        '--+--+-'                     (no polarity)
     |   |  short (-)               |   |
     |      long (+)                |   short (-)
                                    long (+)
```

| Part | Positive (`+`) / Signal | Negative (`-`) / Ground | Notes |
| --- | --- | --- | --- |
| **LED** | **Long leg** (Anode) | **Short leg + flat rim edge** (Cathode) | Always put a `220 Ω` resistor in series |
| **Resistor** (`220 Ω`, `10 kΩ`) | *None (either way works)* | *None (either way works)* | `220 Ω` = red-red-brown; `10 kΩ` = brown-black-orange |
| **`470 µF–1000 µF` Capacitor** | **Long leg** (no stripe) | **Short leg + white/grey `-` stripe** | Never put backwards! Goes on Bottom `5V` rail |
| **`0.1 µF` Capacitor (`104`)** | *None (either way works)* | *None (either way works)* | Goes across Top `3.3V` and `GND` rail |
| **SG90 Servo** | **Red wire** (`+5V`), **Orange/Yellow** (`Signal`) | **Brown or Black wire** (`GND`) | Signal goes to GPIO; Red goes to Bottom `5V` rail |
| **LDR Module** (`VCC`, `GND`, `AO`) | `VCC` → `3.3V`, `AO` → **`GPIO 32`** | `GND` → `GND` | Use `AO` (Analog Out), not `DO` |
| **Bare 2-leg LDR** | *None (either way works)* | *None (either way works)* | Use with a `10 kΩ` resistor divider to `GPIO 32` |

---

## 3. Step-by-Step Wiring

### Step 1: Power Rails & Capacitors (Most Important)

| Connection | From | To |
| --- | --- | --- |
| ESP32 logic `3.3V` | ESP32 **`3V3`** pin | **Top `+` rail (`tp`)** |
| ESP32 logic `GND` | ESP32 **`GND`** pin | **Top `-` rail (`tn`)** |
| Servo power `+5V` | External `5V 2A` supply **`+` (red)** | **Bottom `+` rail (`bp`)** |
| Servo power `GND` | External `5V 2A` supply **`-` (black)** | **Bottom `-` rail (`bn`)** |
| **Common Ground** | **Top `-` rail (`tn`)** | **Bottom `-` rail (`bn`)** *(e.g. col 18 & col 45)* |
| Logic decoupling cap | **`0.1 µF`** leg 1 & leg 2 | **Top `+` (`tp`)** and **Top `-` (`tn`)** |
| Servo bulk cap `+` | **`470 µF–1000 µF`** **long leg (`+`)** | **Bottom `+` rail (`bp`)** |
| Servo bulk cap `-` | **`470 µF–1000 µF`** **striped short leg (`-`)** | **Bottom `-` rail (`bn`)** |

> [!CAUTION]
> **NEVER connect Top `+` (`3.3V`) to Bottom `+` (`5V`).** Only the `-` (`GND`) rails connect together.

---

### Step 2: Wire the 3 LEDs & Active Buzzer

#### 2.1 The 3 LEDs

```text
  ESP32 GPIO ----[ 220 Ω Resistor ]----( Empty Column )----( + Long Leg | LED | Short Leg - )---- GND Rail
```

| LED | ESP32 Pin | Resistor | LED Long Leg (`+`) | LED Short Leg (`-`) |
| --- | :---: | --- | --- | --- |
| **White LED** (Lamp post) | **`GPIO 25`** | `220 Ω` → Column A | Column A | **Top `-` rail (`tn`)** |
| **Green LED** (Auto mode) | **`GPIO 22`** | `220 Ω` → Column B | Column B | **Bottom `-` rail (`bn`)** |
| **Red LED** (Security / Alarm) | **`GPIO 4`** | `220 Ω` → Column C | Column C | **Bottom `-` rail (`bn`)** |

#### 2.2 Active Buzzer

- **2-pin buzzer:** **`+` leg** (or longer leg) → **`GPIO 23`**; **`-` leg** → **Top `-` rail (`tn`)**.
- **3-pin buzzer module:** `VCC` → **Top `+` (`tp`)**, `GND` → **Top `-` (`tn`)**, `I/O` / `SIG` → **`GPIO 23`**.

*(No physical push buttons are wired (`GATE_BUTTON_PIN = -1`, `DOOR_BUTTON_PIN = -1`); manual open/close and disarming are done via the app or Serial.)*

---

### Step 3: Wire the Sensors

#### 3.1 Lamp LDR (`GPIO 32`)

- **3-pin or 4-pin LDR module (matches Wokwi `ldr`):**
  - `VCC` → **Top `+` rail (`tp`, `3.3V`)**
  - `GND` → **Top `-` rail (`tn`, `GND`)**
  - **`AO`** (Analog Out) → **`GPIO 32`** *(do NOT use `DO`)*
- **Bare 2-leg LDR + `10 kΩ` resistor:**
  ```text
  Top [+] (3.3V) ----[ 10 kΩ ]----+----[ LDR ]---- Top [-] (GND)
                                  |
                            Jumper to GPIO 32
  ```

#### 3.2 Door Ultrasonic Sensor — HC-SR04 (`GPIO 26` & `GPIO 33`)

The firmware triggers `GPIO 26` every `70 ms` and detects presence (`outside = true`) when an object is **`<= 15 cm`** (`DOOR_DETECT_CM = 15.0` in [config.h](../firmware/include/config.h)).

| Pin | Connect To | Notes |
| --- | --- | --- |
| `VCC` | **Bottom `+` (`bp`, `5V`)** | Standard 5V HC-SR04 needs `5V` power |
| `GND` | **Top or Bottom `-` rail (`GND`)** | Common ground |
| `TRIG` | **`GPIO 26`** | ESP32 `3.3V` output triggers HC-SR04 `TRIG` directly |
| `ECHO` | **`GPIO 33` via `5V → 3.3V` voltage divider** *(direct to `GPIO 33` in Wokwi)* | HC-SR04 `ECHO` outputs **`5V`** — **never** wire `ECHO` directly to `GPIO 33` on a real ESP32! |

**Real Breadboard `ECHO` Voltage Divider (`5V → 3.3V`):**

```text
  HC-SR04 ECHO (5V) ----[ 1 kΩ ]----+----[ 2 kΩ ]---- GND Rail (tn/bn)
                                    |
                            Jumper to GPIO 33 (~3.3V max)
```

*(Tip: If you don't have a `2 kΩ` resistor, wire two `1 kΩ` resistors in series from `GPIO 33` to `GND`.)*

#### 3.3 Two Gate IR Sensors (`GPIO 34` & `GPIO 35`)

| Sensor | `VCC` | `GND` | `OUT` / `DO` |
| --- | --- | --- | :---: |
| **Gate IR A** (outer / gateway) | **Top `+` rail (`tp`, `3.3V`)** | **Top `-` rail (`tn`, `GND`)** | **`GPIO 34`** |
| **Gate IR B** (inner) | **Top `+` rail (`tp`, `3.3V`)** | **Top `-` rail (`tn`, `GND`)** | **`GPIO 35`** |

> [!WARNING]
> Power the Gate IR modules from **3.3V** (`tp`) so `OUT` never sends `5V` into `GPIO 34`/`35`. These two pins have no internal pull-up, so make sure the IR modules are wired and driving `HIGH` when clear / `LOW` when blocked.

---

### Step 4: Wire the 3 Servos (Last Step)

| Servo | **Red (`+5V`)** | **Brown/Black (`GND`)** | **Orange/Yellow (`Signal`)** |
| --- | --- | --- | :---: |
| **Gate Left** | **Bottom `+` rail (`bp`)** | **Bottom `-` rail (`bn`)** | **`GPIO 18`** |
| **Gate Right** | **Bottom `+` rail (`bp`)** | **Bottom `-` rail (`bn`)** | **`GPIO 19`** |
| **Door** | **Bottom `+` rail (`bp`)** | **Bottom `-` rail (`bn`)** | **`GPIO 21`** |

---

## 4. Pre-Power Checklist & Laptop Test

### 10-Second Visual Check (Before Plugging Anything In)
- [ ] **Top `+` (`3.3V`)** and **Bottom `+` (`5V`)** are **NOT** connected to each other.
- [ ] **Top `-` (`GND`)** and **Bottom `-` (`GND`)** **ARE** bridged together.
- [ ] `470 µF–1000 µF` capacitor `-` stripe is on **Bottom `-` (`bn`)**.
- [ ] All 3 LEDs have a `220 Ω` resistor and their short leg (`-`) goes to `GND`.
- [ ] All 3 servo **Red** wires are on **Bottom `+` (`bp`)**.

### Option A: Test in Wokwi Simulator First
1. Build the `wokwi` firmware:
   ```powershell
   & "$env:USERPROFILE\.platformio\penv\Scripts\pio.exe" run -d firmware -e wokwi
   ```
2. Open [firmware/diagram.json](../firmware/diagram.json) in VS Code and run **Wokwi: Start Simulator**.
3. Use the `gateA` / `gateB` slide switches (`GND` = detected), click **ultrasonic** (`HC-SR04`) and drag its distance slider `<= 15 cm` to simulate door presence, and adjust the **LDR** lux slider.

### Option B: Upload & Test on Real ESP32
1. Turn on the **external 5V servo supply**, then plug the **ESP32 USB cable** into your laptop.
2. Upload using **PlatformIO** (not Arduino IDE):
   - **VS Code:** Open [smart-house.code-workspace](../smart-house.code-workspace), choose **`env:esp32dev`** in the bottom bar, and click **Upload (`→`)**.
   - **PowerShell (from repo root):**
     ```powershell
     & "$env:USERPROFILE\.platformio\penv\Scripts\pio.exe" run -d firmware -e esp32dev -t upload
     ```
   *(If it hangs on `Connecting........_____.....`, hold the **BOOT** button on the ESP32 until writing starts.)*
3. Open the Serial Monitor (`115200` baud) via the **Plug icon (`🔌`)** in VS Code or:
   ```powershell
   & "$env:USERPROFILE\.platformio\penv\Scripts\pio.exe" device monitor -b 115200
   ```
4. Test each feature one at a time (type a command + press **Enter**):
   - `status` — inspect live sensor readings (`gate`, `door`, `lamp`).
   - `lamp on` / `lamp off` / `lamp auto` — verify White LED (`GPIO 25`) and `[LDR] average=...` readings (`GPIO 32`).
   - `mode security` / `mode auto` — verify Red (`GPIO 4`) and Green (`GPIO 22`) LEDs, and place a hand/object `<= 15 cm` in front of the Door HC-SR04 (`GPIO 26`/`33`).
   - `gate open` — servos (`GPIO 18`/`19`) swing open; trigger **Gate IR A** (`GPIO 34`) → **Gate IR B** (`GPIO 35`) → clear; after `1.5 s`, buzzer (`GPIO 23`) beeps for `1.5 s` and gate closes.
   - `door open` — Door servo (`GPIO 21`) opens and auto-closes after `3 s`.
