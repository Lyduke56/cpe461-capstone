#include "lamp.h"
const char* Lamp::modeName() const {
  static const char* n[] = {"AUTO", "FORCED_ON", "FORCED_OFF"};
  return n[int(mode)];
}
void Lamp::command(Action a, Source s, uint32_t n) {
  Mode next = a == Action::On ? Mode::FORCED_ON : a == Action::Off ? Mode::FORCED_OFF : Mode::AUTO;
  if (next == mode)
    return;
  mode = next;
  pending_ = false;
  if (mode != Mode::AUTO)
    on = mode == Mode::FORCED_ON;
  if (sink_)
    sink_(Feature::Lamp, "info", "LAMP_MODE_CHANGED", "Lamp mode changed", s, n);
}
void Lamp::sample(int reading, uint32_t n) {
  sum_ -= readings_[index_];
  readings_[index_] = reading;
  sum_ += reading;
  index_ = (index_ + 1) % cfg::LDR_SAMPLES;
  if (count_ < cfg::LDR_SAMPLES)
    ++count_;
  ldr = sum_ / count_;
  if (mode != Mode::AUTO)
    return;
  bool crossing = cfg::LDR_HIGHER_IS_DARKER
                      ? (on ? ldr < cfg::LAMP_OFF_THRESHOLD : ldr > cfg::LAMP_ON_THRESHOLD)
                      : (on ? ldr > cfg::LAMP_OFF_THRESHOLD : ldr < cfg::LAMP_ON_THRESHOLD);
  if (!crossing) {
    pending_ = false;
    return;
  }
  if (!pending_) {
    pending_ = true;
    since_ = n;
  }
  if (elapsed(n, since_, cfg::LAMP_SWITCH_DELAY_MS)) {
    on = !on;
    pending_ = false;
    if (sink_)
      sink_(Feature::Lamp, "info", on ? "LAMP_NIGHT" : "LAMP_DAYLIGHT",
            on ? "Night detected, lamp turned on" : "Daylight detected, lamp turned off",
            Source::Automatic, n);
  }
}
