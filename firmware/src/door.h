#pragma once
#include "config.h"
#include "servo_motion.h"
#include "types.h"
class Door {
 public:
  enum class State { CLOSED, OPENING, OPEN, CLOSING };
  explicit Door(EventSink sink) : security(cfg::DEFAULT_DOOR_SECURITY), sink_(sink) {}
  void command(Action action, Source source, uint32_t now, const Inputs& in);
  void toggle(uint32_t now, const Inputs& in);
  void update(uint32_t now, const Inputs& in);
  const char* stateName() const;
  void onTransition(TransitionSink sink) {
    transitions_ = sink;
  }
  State state = State::CLOSED;
  bool security, alarm = false, visitor = false;
  ServoMotion servo{cfg::DOOR_CLOSED};

 private:
  void setState(State next);
  TransitionSink transitions_ = nullptr;
  void move(bool open, Source source);
  void event(const char*, const char*, const char*, Source, uint32_t);
  EventSink sink_;
  Source source_ = Source::Automatic;
  bool visit_ = false, acknowledged_ = false, clearingVisit_ = false, clearingDoor_ = false;
  bool detecting_ = false;
  uint32_t detectedSince_ = 0, visitClearSince_ = 0, doorClearSince_ = 0;
};
