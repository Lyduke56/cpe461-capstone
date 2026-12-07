#include "buttons.h"

#include "config.h"
void Buttons::begin(uint32_t n) {
  if (cfg::GATE_BUTTON_PIN >= 0) {
    gate_.begin(cfg::GATE_BUTTON_PIN, true, true, n);
    oldGate_ = gate_.active();
  }
  if (cfg::DOOR_BUTTON_PIN >= 0) {
    door_.begin(cfg::DOOR_BUTTON_PIN, true, true, n);
    oldDoor_ = door_.active();
  }
}
void Buttons::update(uint32_t n, bool& g, bool& d) {
  bool a = cfg::GATE_BUTTON_PIN >= 0 ? gate_.update(n) : false;
  bool b = cfg::DOOR_BUTTON_PIN >= 0 ? door_.update(n) : false;
  g = a && !oldGate_;
  d = b && !oldDoor_;
  oldGate_ = a;
  oldDoor_ = b;
}
