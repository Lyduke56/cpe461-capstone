#include "buzzer.h"

#include <Arduino.h>

#include "config.h"
void Buzzer::begin() {
#ifdef SIMULATION
  ledcSetup(cfg::BUZZER_CHANNEL, cfg::BUZZER_HZ, 8);
  ledcAttachPin(cfg::BUZZER_PIN, cfg::BUZZER_CHANNEL);
#else
  pinMode(cfg::BUZZER_PIN, OUTPUT);
#endif
  output(false);
}
void Buzzer::output(bool on) {
#ifdef SIMULATION
  ledcWriteTone(cfg::BUZZER_CHANNEL, on ? cfg::BUZZER_HZ : 0);
#else
  digitalWrite(cfg::BUZZER_PIN, (on != cfg::BUZZER_ACTIVE_LOW) ? HIGH : LOW);
#endif
  sounding_ = on;
}
void Buzzer::update(uint32_t n, bool alarm, bool warning) {
  bool on = alarm ? (n % cfg::ALARM_BEEP_PERIOD_MS < cfg::ALARM_BEEP_ON_MS)
                  : warning && (n % cfg::GATE_BEEP_PERIOD_MS < cfg::GATE_BEEP_ON_MS);
  if (on != sounding_)
    output(on);  // Door alarm always owns the shared buzzer first.
}
