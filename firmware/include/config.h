#pragma once
#include <stdint.h>
namespace cfg {
constexpr int GATE_LEFT_PIN = 18, GATE_RIGHT_PIN = 19, DOOR_PIN = 21;
constexpr int GATE_A_PIN = 34, GATE_B_PIN = 35, OUTSIDE_TRIG_PIN = 26, OUTSIDE_ECHO_PIN = 33,
              INSIDE_PIN = -1;
constexpr int GATE_BUTTON_PIN = -1, DOOR_BUTTON_PIN = -1;
constexpr int LAMP_PIN = 25, LDR_PIN = 32;
constexpr bool IR_ACTIVE_LOW = true, DOOR_ACTIVE_LOW = false;
// No hardware buzzer: the intruder alarm and gate warning are signalled in software only
// (MQTT events/status for the app and Serial logs). There are no mode/alarm LEDs.
constexpr bool LDR_HIGHER_IS_DARKER = true;
constexpr int GATE_LEFT_CLOSED = 0, GATE_LEFT_OPEN = 90;
constexpr int GATE_RIGHT_CLOSED = 180, GATE_RIGHT_OPEN = 90;
constexpr int DOOR_CLOSED = 0, DOOR_OPEN = 90;
constexpr uint32_t SERVO_STEP_MS = 15, DEBOUNCE_MS = 50;
constexpr uint32_t ULTRASONIC_SAMPLE_MS = 70, ULTRASONIC_TIMEOUT_US = 12000;
constexpr uint32_t ULTRASONIC_DEBOUNCE_MS = 120;
constexpr float DOOR_DETECT_CM = 15.0f;
constexpr int SERVO_STEP_DEGREES = 1;
constexpr uint32_t GATE_CLEAR_DELAY_MS = 1500, GATE_WARNING_MS = 1500;
constexpr uint32_t DOOR_CLOSE_DELAY_MS = 3000, VISITOR_NOTIFY_MS = 2000;
constexpr uint32_t INTRUDER_ALARM_MS = 10000, VISIT_CLEAR_MS = 2000;
constexpr char DEFAULT_DOOR_MODE[] = "AUTO";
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
