#pragma once
#include "config.h"
#include "servo_motion.h"
#include "types.h"
class Gate {
 public:
  enum class State { CLOSED, OPENING, OPEN, WARNING, CLOSING };
  explicit Gate(EventSink sink) : sink_(sink) {}
  void command(Action action, Source source, uint32_t now, const Inputs& in);
  void toggle(uint32_t now, const Inputs& in);
  void update(uint32_t now, const Inputs& in);
  const char* stateName() const;
  void onTransition(TransitionSink sink) {
    transitions_ = sink;
  }
  State state = State::CLOSED;
  ServoMotion left{cfg::GATE_LEFT_CLOSED}, right{cfg::GATE_RIGHT_CLOSED};

 private:
  void setState(State next);
  TransitionSink transitions_ = nullptr;
  void move(bool open, Source source, uint32_t now);
  void event(const char* code, const char* text, const char* level, uint32_t now);
  EventSink sink_;
  Source source_ = Source::Automatic;
  // True once both IR layers read clear for GATE_ARM_MS while open; the next detection
  // auto-closes. clearing_ tracks the current clear stretch that started at clearSince_.
  bool armed_ = false, clearing_ = false;
  uint32_t clearSince_ = 0, warningSince_ = 0;
};
