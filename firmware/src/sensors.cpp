#include "sensors.h"

#include <Arduino.h>

#include "config.h"
void DebouncedInput::begin(int pin, bool low, bool pullup, uint32_t n) {
  pin_ = pin;
  low_ = low;
  pinMode(pin, pullup ? INPUT_PULLUP : INPUT);
  raw_ = stable_ = low_ ? !digitalRead(pin_) : digitalRead(pin_);
  since_ = n;
}
bool DebouncedInput::update(uint32_t n) {
  bool r = low_ ? !digitalRead(pin_) : digitalRead(pin_);
  if (r != raw_) {
    raw_ = r;
    since_ = n;
  }
  if (raw_ != stable_ && elapsed(n, since_, cfg::DEBOUNCE_MS))
    stable_ = raw_;
  return stable_;
}
void Sensors::begin(uint32_t n) {
  a_.begin(cfg::GATE_A_PIN, cfg::IR_ACTIVE_LOW, false, n);
  b_.begin(cfg::GATE_B_PIN, cfg::IR_ACTIVE_LOW, false, n);
  outside_.begin(cfg::OUTSIDE_PIN, cfg::DOOR_ACTIVE_LOW, false, n);
  if (cfg::INSIDE_PIN >= 0)
    inside_.begin(cfg::INSIDE_PIN, cfg::DOOR_ACTIVE_LOW, false, n);
  pinMode(cfg::LDR_PIN, INPUT);
  analogReadResolution(12);
}
Inputs Sensors::update(uint32_t n) {
  return {
      a_.update(n),
      b_.update(n),
      outside_.update(n),
      cfg::INSIDE_PIN >= 0 ? inside_.update(n) : false,
  };
}
