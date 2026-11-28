#pragma once
#include "config.h"
#include "types.h"
class Lamp {
 public:
  enum class Mode { AUTO, FORCED_ON, FORCED_OFF };
  explicit Lamp(EventSink sink) : sink_(sink) {}
  void command(Action a, Source source, uint32_t now);
  void sample(int reading, uint32_t now);
  const char* modeName() const;
  Mode mode = Mode::AUTO;
  bool on = false;
  int ldr = 0;

 private:
  EventSink sink_;
  int readings_[cfg::LDR_SAMPLES] = {}, count_ = 0, index_ = 0, sum_ = 0;
  bool pending_ = false;
  uint32_t since_ = 0;
};
