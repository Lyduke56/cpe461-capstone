#include "house.h"

#include <Arduino.h>
#include <ArduinoJson.h>
#include <ESP32Servo.h>

#include "buttons.h"
#include "buzzer.h"
#include "door.h"
#include "event_limiter.h"
#include "gate.h"
#include "lamp.h"
#include "mqtt_task.h"
#include "sensors.h"
#include "serial_commands.h"
namespace {
EventLimiter limiter;
void event(Feature f, const char* l, const char* c, const char* m, Source s, uint32_t n) {
  if (!limiter.accept(c, n))
    return;
  Serial.printf("[EVENT] %s %s %s source=%s: %s\n", featureName(f), l, c, sourceName(s), m);
  submitEvent(f == Feature::System ? Feature::Door : f, l, c, m, s, n);
}
Gate gate(event);
Door door(event);
Lamp lamp(event);
Sensors sensors;
Buttons buttons;
Buzzer buzzer;
Servo left, right, doorServo;
HouseSnapshot previous{};
uint32_t lastSample = 0, lastLog = 0, lastLdrPublish = 0;
bool first = true;
void snapshot(bool force, uint32_t n, const Inputs& i) {
  HouseSnapshot s;
  JsonDocument g, d, l;
  g["state"] = gate.stateName();
  g["sensorA"] = i.gateA;
  g["sensorB"] = i.gateB;
  d["state"] = door.stateName();
  d["mode"] = door.security ? "SECURITY" : "AUTO";
  d["alarm"] = door.alarm;
  d["visitor"] = door.visitor;
  d["outside"] = i.outside;
  d["inside"] = i.inside;
  l["on"] = lamp.on;
  l["mode"] = lamp.modeName();
  l["ldr"] = lamp.ldr;
  serializeJson(g, s.gate, sizeof(s.gate));
  serializeJson(d, s.door, sizeof(s.door));
  serializeJson(l, s.lamp, sizeof(s.lamp));
  static bool lastOn = false;
  static Lamp::Mode lastMode = Lamp::Mode::AUTO;
  bool lampImmediate = first || lamp.on != lastOn || lamp.mode != lastMode;
  bool ldrDue = elapsed(n, lastLdrPublish, cfg::LDR_PUBLISH_MS);
  // Preserve the last published LDR value if another feature changes sooner.
  if (!force && !lampImmediate && !ldrDue)
    strlcpy(s.lamp, previous.lamp, sizeof(s.lamp));
  if (force || lampImmediate || ldrDue) {
    lastLdrPublish = n;
    lastOn = lamp.on;
    lastMode = lamp.mode;
  }
  if (first || force || strcmp(s.gate, previous.gate) || strcmp(s.door, previous.door) ||
      strcmp(s.lamp, previous.lamp)) {
    submitSnapshot(s);
    previous = s;
    first = false;
    if (force)
      Serial.printf("[STATUS] gate=%s door=%s lamp=%s\n", s.gate, s.door, s.lamp);
  }
}
}  // namespace
void beginHouse() {
  uint32_t n = millis();
  gate.onTransition([](Feature, const char* from, const char* to) {
    Serial.printf("[GATE] %s -> %s\n", from, to);
  });
  door.onTransition([](Feature, const char* from, const char* to) {
    Serial.printf("[DOOR] %s -> %s\n", from, to);
  });
  sensors.begin(n);
  buttons.begin(n);
  ESP32PWM::allocateTimer(cfg::SERVO_TIMER);
  left.setPeriodHertz(50);
  right.setPeriodHertz(50);
  doorServo.setPeriodHertz(50);
  left.attach(cfg::GATE_LEFT_PIN, 500, 2400);
  right.attach(cfg::GATE_RIGHT_PIN, 500, 2400);
  doorServo.attach(cfg::DOOR_PIN, 500, 2400);
  left.write(gate.left.angle());
  right.write(gate.right.angle());
  doorServo.write(door.servo.angle());
  pinMode(cfg::GREEN_PIN, OUTPUT);
  pinMode(cfg::RED_PIN, OUTPUT);
  pinMode(cfg::LAMP_PIN, OUTPUT);
  buzzer.begin();
}
void updateHouse() {
  uint32_t n = millis();
  Inputs i = sensors.update(n);
  bool g, d;
  buttons.update(n, g, d);
  if (g)
    gate.toggle(n, i);
  if (d)
    door.toggle(n, i);
  bool force = false;
  Command c;
  // Bounded processing keeps hardware updates responsive under message bursts.
  for (int j = 0; j < 8 && takeCommand(c); ++j) {
    if (c.action == Action::Unknown) {
      event(c.feature, "warning", "UNKNOWN_COMMAND", "Unknown command ignored", c.source, n);
      continue;
    }
    if (c.action == Action::Sync) {
      force = true;
      continue;
    }
    force = true;  // Acknowledge commands that already match the current state.
    if (c.feature == Feature::Gate)
      gate.command(c.action, c.source, n, i);
    if (c.feature == Feature::Door)
      door.command(c.action, c.source, n, i);
    if (c.feature == Feature::Lamp)
      lamp.command(c.action, c.source, n);
  }
  gate.update(n, i);
  door.update(n, i);
  if (elapsed(n, lastSample, cfg::LDR_SAMPLE_MS)) {
    lastSample = n;
    lamp.sample(analogRead(cfg::LDR_PIN), n);
  }
  if (elapsed(n, lastLog, cfg::LDR_LOG_MS)) {
    lastLog = n;
    Serial.printf("[LDR] average=%d\n", lamp.ldr);
  }
  left.write(gate.left.angle());
  right.write(gate.right.angle());
  doorServo.write(door.servo.angle());
  digitalWrite(cfg::GREEN_PIN, !door.security && !door.alarm);
  digitalWrite(cfg::RED_PIN, door.alarm ? (n / cfg::ALARM_FLASH_MS) % 2 : door.security);
  digitalWrite(cfg::LAMP_PIN, lamp.on);
  buzzer.update(n, door.alarm, gate.state == Gate::State::WARNING);
  static uint32_t lastStatus = 0;
  if (force || first || elapsed(n, lastStatus, 20)) {
    lastStatus = n;
    snapshot(force, n, i);
  }
  pollSerial();
}
