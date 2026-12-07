#pragma once
#include "types.h"
class DebouncedInput {
 public:
  void begin(int pin, bool activeLow, bool pullup, uint32_t now);
  bool update(uint32_t now);
  bool active() const {
    return stable_;
  }

 private:
  int pin_ = 0;
  bool low_ = true, raw_ = false, stable_ = false;
  uint32_t since_ = 0;
};
class UltrasonicInput {
 public:
  void begin(int trigPin, int echoPin, uint32_t now);
  bool update(uint32_t now);
  bool active() const {
    return stable_;
  }

 private:
  int trig_ = -1, echo_ = -1;
  bool raw_ = false, stable_ = false;
  uint32_t lastSample_ = 0, since_ = 0;
};
class Sensors {
 public:
  void begin(uint32_t now);
  Inputs update(uint32_t now);

 private:
  DebouncedInput a_, b_, inside_;
  UltrasonicInput outside_;
};
