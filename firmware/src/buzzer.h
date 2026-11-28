#pragma once
#include <stdint.h>
class Buzzer {
 public:
  void begin();
  void update(uint32_t now, bool alarm, bool gateWarning);

 private:
  bool sounding_ = false;
  void output(bool on);
};
