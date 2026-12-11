#pragma once
#include "config.h"
#include "servo_motion.h"
#include "types.h"
// A manual door: it only opens or locks (closes) on a command from the app, Serial or button.
// The single HC-SR04 sensor never moves it. In Security mode the sensor acts as a presence
// indicator: someone near the door raises `visitor` and a DOOR_VISITOR event.
class Door {
 public:
  enum class State { CLOSED, OPENING, OPEN, CLOSING };
  explicit Door(EventSink sink) : security(cfg::DEFAULT_DOOR_SECURITY), sink_(sink) {}
  void command(Action action, Source source, uint32_t now);
  void toggle(uint32_t now);
  void update(uint32_t now, const Inputs& in);
  const char* stateName() const;
  const char* modeName() const {
    return security ? "SECURITY" : "NORMAL";
  }
  void onTransition(TransitionSink sink) {
    transitions_ = sink;
  }
  State state = State::CLOSED;
  bool security, visitor = false;
  ServoMotion servo{cfg::DOOR_CLOSED};

 private:
  void setState(State next);
  TransitionSink transitions_ = nullptr;
  void move(bool open, Source source);
  void event(const char*, const char*, const char*, Source, uint32_t);
  EventSink sink_;
  Source source_ = Source::Automatic;
  bool detecting_ = false, clearing_ = false;
  uint32_t detectedSince_ = 0, clearSince_ = 0;
};
