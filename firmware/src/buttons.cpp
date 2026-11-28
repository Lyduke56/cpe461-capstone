#include "buttons.h"

#include "config.h"
void Buttons::begin(uint32_t n) {
  gate_.begin(cfg::GATE_BUTTON_PIN, true, true, n);
  door_.begin(cfg::DOOR_BUTTON_PIN, true, true, n);
  oldGate_ = gate_.active();
  oldDoor_ = door_.active();
}
void Buttons::update(uint32_t n, bool& g, bool& d) {
  bool a = gate_.update(n), b = door_.update(n);
  g = a && !oldGate_;
  d = b && !oldDoor_;
  oldGate_ = a;
  oldDoor_ = b;
}
