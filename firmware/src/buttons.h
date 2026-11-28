#pragma once
#include "sensors.h"
class Buttons {
 public:
  void begin(uint32_t now);
  void update(uint32_t now, bool& gatePressed, bool& doorPressed);

 private:
  DebouncedInput gate_, door_;
  bool oldGate_ = false, oldDoor_ = false;
};
