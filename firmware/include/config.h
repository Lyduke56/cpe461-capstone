#pragma once
#include <stdint.h>
namespace cfg {
constexpr int GATE_LEFT_PIN = 18, GATE_RIGHT_PIN = 19, DOOR_PIN = 21;
constexpr int GATE_A_PIN = 34, GATE_B_PIN = 35, DOOR_TRIG_PIN = 26, DOOR_ECHO_PIN = 33;
constexpr int GATE_BUTTON_PIN = -1, DOOR_BUTTON_PIN = -1;
constexpr int LAMP_PIN = 22, LDR_PIN = 32;
constexpr bool IR_ACTIVE_LOW = true;
// No hardware buzzer: the door visitor indicator and gate warning are signalled in software only
// (MQTT events/status for the app and Serial logs). There are no mode/alarm LEDs.
constexpr bool LDR_HIGHER_IS_DARKER = true;
// Both gates rest closed at 90° and swing UP to open: the left by turning to 180°,
// the right to 0°. (Swap these open angles if the horns ever swing downward.)
constexpr int GATE_LEFT_CLOSED = 90, GATE_LEFT_OPEN = 180;
constexpr int GATE_RIGHT_CLOSED = 90, GATE_RIGHT_OPEN = 0;
// The door rests closed at 90° and swings 70° INWARD by turning to 20°. Seat the horn with the
// door shut while the servo holds 90°. (Use 90/160 instead if it ever swings outward.)
constexpr int DOOR_CLOSED = 90, DOOR_OPEN = 20;
constexpr uint32_t SERVO_STEP_MS = 15, DEBOUNCE_MS = 50;
constexpr uint32_t ULTRASONIC_SAMPLE_MS = 70, ULTRASONIC_TIMEOUT_US = 12000;
constexpr uint32_t ULTRASONIC_DEBOUNCE_MS = 120;
constexpr float DOOR_DETECT_CM = 15.0f;
constexpr int SERVO_STEP_DEGREES = 1;
// Both IR layers must read clear this long (garage empty) before a detection can auto-close.
constexpr uint32_t GATE_ARM_MS = 1000, GATE_WARNING_MS = 1500;
// The door only moves on command. In Security mode, someone near the door for VISITOR_NOTIFY_MS
// raises the visitor indicator; it clears after the sensor reads clear for VISIT_CLEAR_MS.
constexpr uint32_t VISITOR_NOTIFY_MS = 1000, VISIT_CLEAR_MS = 2000;
constexpr char DEFAULT_DOOR_MODE[] = "NORMAL";
constexpr bool DEFAULT_DOOR_SECURITY = DEFAULT_DOOR_MODE[0] == 'S';
constexpr uint32_t LDR_SAMPLE_MS = 200, LDR_LOG_MS = 1000, LAMP_SWITCH_DELAY_MS = 1000;
constexpr int LDR_SAMPLES = 10, LAMP_ON_THRESHOLD = 2400, LAMP_OFF_THRESHOLD = 1800;
constexpr uint32_t LDR_PUBLISH_MS = 2000, EVENT_COOLDOWN_MS = 5000;
constexpr uint32_t MAX_RETRY_MS = 30000;
constexpr uint16_t MQTT_KEEPALIVE_SECONDS = 30, MQTT_BUFFER_SIZE = 1024;
// ESP32Servo timer 0 uses channels 0,1,8.
constexpr int SERVO_TIMER = 0;
constexpr int MQTT_TASK_STACK = 12288, COMMAND_QUEUE_SIZE = 24, EVENT_QUEUE_SIZE = 32;
}  // namespace cfg
